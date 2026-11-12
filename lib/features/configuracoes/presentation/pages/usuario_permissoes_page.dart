import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/config_http.dart';
import '../../data/providers.dart';
import '../../data/seguranca_repositorio.dart';
import '../../domain/grupos_permissoes.dart';
import '../../domain/permissoes_logica.dart';
import '../../domain/permissoes_tipos.dart';
import '../providers/config_providers.dart';
import '../widgets/comuns.dart';
import '../widgets/grupos_checklist.dart';

/// Permissões personalizadas de UM usuário. Com personalização, valem SÓ as
/// marcadas (o papel é ignorado); lista vazia volta a valer o papel.
class UsuarioPermissoesPage extends ConsumerStatefulWidget {
  const UsuarioPermissoesPage({super.key, required this.usuario});
  final UsuarioPermissoes usuario;

  @override
  ConsumerState<UsuarioPermissoesPage> createState() => _State();
}

class _State extends ConsumerState<UsuarioPermissoesPage> {
  late final Set<String> _atual = {...widget.usuario.personalizadas};
  bool _salvando = false;

  Set<String> get _doPapel =>
      ref.read(papeisProvider).valueOrNull?.doPapel(widget.usuario.papel) ??
      <String>{};

  bool get _souEu => '${ref.read(authProvider).user?.id}' == widget.usuario.id;

  Future<void> _salvar() async {
    final diff = diffPermissoes(widget.usuario.personalizadas, _atual);
    if (diff.vazio) return;
    if (_souEu) {
      final trava = travaAutoBloqueio(
        novas: _atual,
        doPapel: _doPapel,
        vazioUsaPapel: true,
      );
      if (trava != null) {
        avisar(context, trava, erro: true);
        return;
      }
    }
    final ok = await confirmar(
      context,
      titulo: 'Salvar permissões de ${widget.usuario.nome}?',
      rotuloConfirmar: 'Salvar',
      conteudo: Text(
        _atual.isEmpty
            ? 'A personalização será removida: o usuário volta a usar as '
                  'permissões do papel ${rotuloDoPapel(widget.usuario.papel)}.'
            : '${diff.adicionadas.length} permissão(ões) adicionada(s) e '
                  '${diff.removidas.length} removida(s). A partir de agora valem '
                  'SOMENTE as ${_atual.length} permissões marcadas.',
      ),
    );
    if (!ok || !mounted) return;
    setState(() => _salvando = true);
    try {
      await ref
          .read(segurancaRepositorioProvider)
          .salvarPermissoesUsuario(widget.usuario.id, _atual.toList()..sort());
      if (mounted) {
        avisar(context, 'Permissões do usuário atualizadas.');
        Navigator.of(context).pop(true);
      }
    } on ConfigErro catch (e) {
      if (mounted) avisar(context, e.mensagem, erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.usuario;
    final mudou = !diffPermissoes(u.personalizadas, _atual).vazio;
    final base = _doPapel;
    return Scaffold(
      appBar: AppBar(title: Text(u.nome)),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(u.email),
                const SizedBox(height: 4),
                Text(
                  'Papel: ${rotuloDoPapel(u.papel)} (alterado na tela de usuários)',
                ),
                const SizedBox(height: 12),
                CaixaAviso(
                  _atual.isEmpty
                      ? 'Sem personalização: vale o que o papel permite.'
                      : 'Personalizado: valem SOMENTE as permissões marcadas '
                            'abaixo, e não as do papel.',
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    if (base.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => setState(() {
                          _atual
                            ..clear()
                            ..addAll(base);
                        }),
                        icon: const Icon(Icons.copy_all_rounded),
                        label: const Text('Começar do papel'),
                      ),
                    if (_atual.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => setState(_atual.clear),
                        icon: const Icon(Icons.restore_rounded),
                        label: const Text('Voltar ao papel'),
                      ),
                  ],
                ),
                GruposChecklist(
                  grupos: gruposPermissoes,
                  ativas: _atual,
                  aoAlterar: (id, ligar) => setState(
                    () => ligar ? _atual.add(id) : _atual.remove(id),
                  ),
                  aoAlterarGrupo: (g, ligar) => setState(() {
                    final n = alternarGrupo(_atual, g, ligar);
                    _atual
                      ..clear()
                      ..addAll(n);
                  }),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: (!mudou || _salvando) ? null : _salvar,
                  icon: _salvando
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: const Text('Salvar permissões'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
