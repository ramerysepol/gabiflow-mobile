import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/app_messenger.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/validacao_perfil.dart';
import '../providers/perfil_providers.dart';

/// Trocar senha — espelha settings/password da web. Depois de trocar, a
/// sessão local é encerrada e o usuário volta ao login (como a web).
/// As senhas nunca são registradas em log.
class TrocarSenhaPage extends ConsumerStatefulWidget {
  const TrocarSenhaPage({super.key});

  @override
  ConsumerState<TrocarSenhaPage> createState() => _TrocarSenhaPageState();
}

class _TrocarSenhaPageState extends ConsumerState<TrocarSenhaPage> {
  final _form = GlobalKey<FormState>();
  final _atual = TextEditingController();
  final _nova = TextEditingController();
  final _confirma = TextEditingController();
  bool _ver = false;
  bool _salvando = false;

  @override
  void dispose() {
    _atual.dispose();
    _nova.dispose();
    _confirma.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _salvando = true);
    try {
      await ref
          .read(perfilRepositorioProvider)
          .trocarSenha(_atual.text, _nova.text);
    } catch (e) {
      AppMessenger.mostrar(e.toString());
      if (mounted) setState(() => _salvando = false);
      return;
    }
    _atual.clear();
    _nova.clear();
    _confirma.clear();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Senha alterada com sucesso'),
        content: const Text(
          'Sua senha foi alterada. Você será levado ao login para entrar novamente.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Entrar novamente'),
          ),
        ],
      ),
    );
    await ref.read(authProvider.notifier).logout();
    if (mounted) context.go('/');
  }

  Widget _campo(
    TextEditingController c,
    String rotulo,
    String? Function(String?) validar,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: TextFormField(
        controller: c,
        obscureText: !_ver,
        enableSuggestions: false,
        autocorrect: false,
        enabled: !_salvando,
        decoration: InputDecoration(
          labelText: rotulo,
          suffixIcon: IconButton(
            tooltip: _ver ? 'Ocultar senhas' : 'Mostrar senhas',
            icon: Icon(_ver ? Icons.visibility_off : Icons.visibility),
            onPressed: () => setState(() => _ver = !_ver),
          ),
        ),
        validator: validar,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Alterar senha')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenH),
            children: [
              Text(
                'Escolha uma senha forte com pelo menos 8 caracteres, incluindo letras, números e caracteres especiais.',
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
              ),
              const SizedBox(height: AppSpacing.lg),
              _campo(_atual, 'Senha atual', ValidacaoPerfil.senhaAtual),
              _campo(_nova, 'Nova senha', ValidacaoPerfil.novaSenha),
              _campo(
                _confirma,
                'Confirme a nova senha',
                (v) => ValidacaoPerfil.confirmacao(_nova.text, v),
              ),
              const SizedBox(height: AppSpacing.sm),
              FilledButton(
                onPressed: _salvando ? null : _salvar,
                child: _salvando
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Alterar senha'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
