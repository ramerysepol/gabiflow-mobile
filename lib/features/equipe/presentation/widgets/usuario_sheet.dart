import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../demands/data/datasources/erro_api.dart';
import '../../../demands/presentation/providers/documentos_providers.dart';
import '../../domain/permissoes_equipe.dart';
import '../../domain/usuario_form_logica.dart';
import '../../domain/usuario_modelo.dart';
import '../providers/equipe_providers.dart';
import 'equipe_comuns.dart';

/// Editar/excluir usuario. Devolve true quando algo mudou (recarregar lista).
Future<bool?> abrirUsuarioSheet(BuildContext context, UsuarioEquipe u) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _UsuarioSheet(usuario: u),
  );
}

class _UsuarioSheet extends ConsumerStatefulWidget {
  const _UsuarioSheet({required this.usuario});
  final UsuarioEquipe usuario;

  @override
  ConsumerState<_UsuarioSheet> createState() => _State();
}

class _State extends ConsumerState<_UsuarioSheet> {
  late final _nome = TextEditingController(text: widget.usuario.nome);
  late final _email = TextEditingController(text: widget.usuario.email);
  final _senha = TextEditingController();
  final _confirma = TextEditingController();
  late String? _papel = widget.usuario.papel;
  late String _pagina =
      paginasIniciais.containsKey(widget.usuario.paginaInicial)
      ? widget.usuario.paginaInicial
      : '/dashboard';
  bool _ver = false;
  bool _salvando = false;
  Map<String, String> _erros = {};
  String? _erroGeral;

  @override
  void dispose() {
    for (final c in [_nome, _email, _senha, _confirma]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _salvar() async {
    final erros = validarEdicaoUsuario(
      nome: _nome.text,
      email: _email.text,
      senha: _senha.text,
      confirmacao: _confirma.text,
      papel: _papel,
    );
    setState(() {
      _erros = erros;
      _erroGeral = null;
    });
    if (erros.isNotEmpty) return;
    setState(() => _salvando = true);
    try {
      await ref
          .read(usuariosEquipeDsProvider)
          .editar(
            widget.usuario.id,
            montarCorpoEdicaoUsuario(
              nome: _nome.text,
              email: _email.text,
              papel: _papel!,
              paginaInicial: _pagina,
              senha: _senha.text,
            ),
          );
      if (!mounted) return;
      avisar(context, 'Usuário atualizado');
      Navigator.pop(context, true);
    } catch (e) {
      _falhou(e);
    }
  }

  Future<void> _excluir() async {
    final ok = await confirmar(
      context,
      titulo: 'Excluir usuário?',
      texto:
          '"${widget.usuario.nome}" será excluído definitivamente e perderá '
          'o acesso ao sistema.',
    );
    if (!ok || !mounted) return;
    setState(() {
      _salvando = true;
      _erroGeral = null;
    });
    try {
      await ref.read(usuariosEquipeDsProvider).excluir(widget.usuario.id);
      if (!mounted) return;
      avisar(context, 'Usuário excluído');
      Navigator.pop(context, true);
    } catch (e) {
      _falhou(e);
    }
  }

  void _falhou(Object e) {
    if (!mounted) return;
    final texto = e is ErroApi
        ? mensagemRecusaUsuario(e.status, e.mensagem)
        : erroEquipe(e);
    setState(() {
      _salvando = false;
      if (texto.toLowerCase().contains('e-mail')) {
        _erros = {'email': texto};
      } else {
        _erroGeral = texto;
      }
    });
  }

  Widget _esp(Widget w) =>
      Padding(padding: const EdgeInsets.only(bottom: 12), child: w);

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final papeis = ref.watch(papeisUsuarioProvider);
    final eu = ref.watch(authProvider).user?.id;
    final souEu = eu == widget.usuario.id;
    final podeEditar = ref.watch(
      temPermissaoProvider(PermissoesEquipe.usuariosEditar),
    );
    final podeExcluir =
        !souEu &&
        ref.watch(temPermissaoProvider(PermissoesEquipe.usuariosExcluir));
    final habilitado = podeEditar && !_salvando;
    final olho = IconButton(
      tooltip: _ver ? 'Ocultar senha' : 'Mostrar senha',
      icon: Icon(_ver ? Icons.visibility_off : Icons.visibility),
      onPressed: () => setState(() => _ver = !_ver),
    );

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              podeEditar ? 'Editar usuário' : 'Usuário',
              style: tt.titleMedium,
            ),
            if (souEu)
              Text(
                'Esta é a sua conta.',
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            const SizedBox(height: 16),
            _esp(
              TextField(
                controller: _nome,
                enabled: habilitado,
                textCapitalization: TextCapitalization.words,
                decoration: decoracao('Nome *', erro: _erros['nome']),
              ),
            ),
            _esp(
              TextField(
                controller: _email,
                enabled: habilitado,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: decoracao('E-mail *', erro: _erros['email']),
              ),
            ),
            _esp(
              papeis.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text(
                  'Não foi possível carregar os papéis: ${erroEquipe(e)}',
                  style: TextStyle(color: cs.error),
                ),
                data: (lista) {
                  final valores = {for (final p in lista) p.valor};
                  return DropdownButtonFormField<String>(
                    initialValue: valores.contains(_papel) ? _papel : null,
                    isExpanded: true,
                    decoration: decoracao('Papel *', erro: _erros['papel']),
                    items: [
                      for (final p in lista)
                        DropdownMenuItem(value: p.valor, child: Text(p.nome)),
                    ],
                    onChanged: habilitado
                        ? (v) => setState(() => _papel = v)
                        : null,
                  );
                },
              ),
            ),
            _esp(
              DropdownButtonFormField<String>(
                initialValue: _pagina,
                isExpanded: true,
                decoration: decoracao('Página inicial ao entrar (painel web)'),
                items: [
                  for (final e in paginasIniciais.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: habilitado
                    ? (v) => setState(() => _pagina = v ?? '/dashboard')
                    : null,
              ),
            ),
            if (podeEditar) ...[
              const TituloSecao('Redefinir senha (opcional)'),
              _esp(
                TextField(
                  controller: _senha,
                  enabled: habilitado,
                  obscureText: !_ver,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: decoracao(
                    'Nova senha (vazio mantém a atual)',
                    erro: _erros['senha'],
                    sufixo: olho,
                  ),
                ),
              ),
              _esp(
                TextField(
                  controller: _confirma,
                  enabled: habilitado,
                  obscureText: !_ver,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: decoracao(
                    'Confirmar nova senha',
                    erro: _erros['confirmacao'],
                  ),
                ),
              ),
            ],
            if (_erroGeral != null)
              _esp(Text(_erroGeral!, style: TextStyle(color: cs.error))),
            if (podeEditar)
              FilledButton.icon(
                onPressed: _salvando ? null : _salvar,
                icon: _salvando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded),
                label: const Text('Salvar alterações'),
              ),
            if (podeExcluir)
              TextButton.icon(
                onPressed: _salvando ? null : _excluir,
                style: TextButton.styleFrom(foregroundColor: cs.error),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Excluir usuário'),
              ),
          ],
        ),
      ),
    );
  }
}
