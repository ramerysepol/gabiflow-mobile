import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/config_http.dart';
import '../../data/providers.dart';
import '../../domain/grupos_permissoes.dart';
import '../../domain/papeis_carregados.dart';
import '../../domain/permissoes_logica.dart';
import '../../domain/permissoes_tipos.dart';
import '../providers/config_providers.dart';
import 'comuns.dart';
import 'grupos_checklist.dart';

/// Aba "Papéis": liga/desliga permissões de cada papel. Só administradores
/// salvam (o servidor exige); o papel admin vem protegido por um bloqueio.
class SegurancaPapeisAba extends ConsumerStatefulWidget {
  const SegurancaPapeisAba({super.key});

  @override
  ConsumerState<SegurancaPapeisAba> createState() => _State();
}

class _State extends ConsumerState<SegurancaPapeisAba>
    with AutomaticKeepAliveClientMixin {
  /// Mantém as edições ao alternar para a aba Usuários.
  @override
  bool get wantKeepAlive => true;

  Map<String, Set<String>>? _original;
  Map<String, Set<String>> _editado = {};
  String _papel = 'admin';
  bool _bloqueioAdmin = true;
  bool _salvando = false;

  void _iniciar(PapeisCarregados dados) {
    _original = {
      for (final e in dados.porPapel.entries) e.key: {...e.value},
    };
    _editado = {
      for (final e in dados.porPapel.entries) e.key: {...e.value},
    };
  }

  /// Avisa a página (para confirmar a saída) quando há edição pendente.
  void _publicarPendencia() {
    final pendente = _alterados.isNotEmpty;
    Future.microtask(() {
      if (!mounted) return;
      final n = ref.read(papeisPendentesProvider.notifier);
      if (n.state != pendente) n.state = pendente;
    });
  }

  Set<String> get _atual => _editado.putIfAbsent(_papel, () => <String>{});

  Map<String, DiffPermissoes> get _alterados {
    final r = <String, DiffPermissoes>{};
    for (final e in _editado.entries) {
      final d = diffPermissoes(_original?[e.key] ?? <String>{}, e.value);
      if (!d.vazio) r[e.key] = d;
    }
    return r;
  }

  bool get _ehAdmin => ref.read(authProvider).user?.role == 'admin';
  bool get _travado => !_ehAdmin || (_papel == 'admin' && _bloqueioAdmin);

  Future<void> _salvar() async {
    final alterados = _alterados;
    if (alterados.isEmpty) return;
    final vazio = papeisSemPermissao(_editado, alterados.keys);
    if (vazio != null) {
      avisar(context, vazio, erro: true);
      return;
    }
    if (alterados.containsKey('admin')) {
      final adm = travaPapelAdmin(_editado['admin']!);
      if (adm != null) {
        avisar(context, adm, erro: true);
        return;
      }
    }
    // `parlamentar` guarda as permissões em `gestor` (alias do servidor).
    final papeis = ref.read(papeisProvider).valueOrNull;
    final bruto = ref.read(authProvider).user?.role;
    final meuPapel = papeis?.papelEfetivo(bruto) ?? bruto;
    final minha = alterados[meuPapel];
    if (minha != null) {
      final trava = travaAutoBloqueio(
        novas: _editado[meuPapel]!,
        doPapel: _original?[meuPapel] ?? <String>{},
      );
      if (trava != null) {
        avisar(context, trava, erro: true);
        return;
      }
    }
    final ok = await confirmar(
      context,
      titulo: 'Salvar permissões?',
      rotuloConfirmar: 'Salvar',
      conteudo: _ResumoMudancas(alterados),
    );
    if (!ok || !mounted) return;
    setState(() => _salvando = true);
    try {
      await ref.read(segurancaRepositorioProvider).salvarPapeis({
        for (final k in alterados.keys) k: _editado[k]!.toList()..sort(),
      });
      _original = {
        for (final e in _editado.entries) e.key: {...e.value},
      };
      ref.invalidate(papeisProvider);
      if (mounted) {
        avisar(
          context,
          'Permissões salvas. Quem já está logado precisa sair e entrar '
          'de novo para receber as mudanças.',
        );
      }
    } on ConfigErro catch (e) {
      if (mounted) avisar(context, e.mensagem, erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _limparCache() async {
    try {
      await ref.read(segurancaRepositorioProvider).limparCache();
      if (mounted) avisar(context, 'Cache de permissões limpo.');
    } on ConfigErro catch (e) {
      if (mounted) avisar(context, e.mensagem, erro: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final async = ref.watch(papeisProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EstadoErro(
        mensagem: e is ConfigErro ? e.mensagem : 'Erro ao carregar os papéis.',
        aoTentar: () => ref.invalidate(papeisProvider),
      ),
      data: (dados) {
        if (_original == null) _iniciar(dados);
        final papel = papeisSistema.firstWhere(
          (p) => p.id == _papel,
          orElse: () => papeisSistema.first,
        );
        final mudancas = _alterados.length;
        _publicarPendencia();
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (!_ehAdmin)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: CaixaAviso(
                        'Somente administradores podem alterar os papéis. '
                        'Você está vendo em modo leitura.',
                      ),
                    ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final p in papeisSistema)
                        ChoiceChip(
                          label: Text(p.rotulo),
                          selected: p.id == _papel,
                          onSelected: (_) => setState(() => _papel = p.id),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    papel.descricao,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (_papel == 'admin' && _ehAdmin)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Bloqueio do administrador'),
                      subtitle: const Text(
                        'Modificar este papel pode afetar o seu próprio acesso.',
                      ),
                      value: _bloqueioAdmin,
                      onChanged: (v) => setState(() => _bloqueioAdmin = v),
                    ),
                  const SizedBox(height: 12),
                  GruposChecklist(
                    grupos: gruposPermissoes,
                    ativas: _atual,
                    bloqueado: _travado,
                    aoAlterar: (id, ligar) => setState(
                      () => ligar ? _atual.add(id) : _atual.remove(id),
                    ),
                    aoAlterarGrupo: (g, ligar) => setState(
                      () => _editado[_papel] = alternarGrupo(_atual, g, ligar),
                    ),
                  ),
                  if (_ehAdmin)
                    TextButton.icon(
                      onPressed: _salvando ? null : _limparCache,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Limpar cache de permissões'),
                    ),
                ],
              ),
            ),
            if (_ehAdmin)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: (mudancas == 0 || _salvando) ? null : _salvar,
                      icon: _salvando
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        mudancas == 0
                            ? 'Nada para salvar'
                            : 'Salvar alterações ($mudancas ${mudancas == 1 ? 'papel' : 'papéis'})',
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ResumoMudancas extends StatelessWidget {
  const _ResumoMudancas(this.alterados);
  final Map<String, DiffPermissoes> alterados;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final e in alterados.entries) ...[
          Text(
            rotuloDoPapel(e.key),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          for (final id in e.value.adicionadas)
            Text(
              '+ ${rotuloDaPermissao(gruposPermissoes, id)}',
              style: const TextStyle(fontSize: 13),
            ),
          for (final id in e.value.removidas)
            Text(
              '− ${rotuloDaPermissao(gruposPermissoes, id)}',
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
