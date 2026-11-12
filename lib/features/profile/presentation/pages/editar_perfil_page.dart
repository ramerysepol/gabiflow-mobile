import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/app_messenger.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/reducao_imagem.dart';
import '../../domain/salvar_perfil_fluxo.dart';
import '../../domain/validacao_perfil.dart';
import '../providers/perfil_providers.dart';
import '../widgets/escolher_imagem.dart';

Uint8List _reduzir(Uint8List b) => reduzirParaLimite(b);

/// Editar nome, e-mail e foto — espelha settings/profile da web.
class EditarPerfilPage extends ConsumerStatefulWidget {
  const EditarPerfilPage({super.key});

  @override
  ConsumerState<EditarPerfilPage> createState() => _EditarPerfilPageState();
}

class _EditarPerfilPageState extends ConsumerState<EditarPerfilPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _nome;
  late final TextEditingController _email;
  Uint8List? _novaFoto;
  bool _preparandoFoto = false;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final u = ref.read(authProvider).user;
    _nome = TextEditingController(text: u?.name ?? '');
    _email = TextEditingController(text: u?.email ?? '');
  }

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _trocarFoto() async {
    try {
      final bytes = await escolherImagem(context);
      if (bytes == null || !mounted) return;
      setState(() => _preparandoFoto = true);
      final reduzida = await compute(_reduzir, bytes);
      if (!mounted) return;
      setState(() => _novaFoto = reduzida);
    } on FormatException {
      AppMessenger.mostrar('Escolha um arquivo de imagem válido.');
    } catch (_) {
      AppMessenger.mostrar(
        'Não foi possível abrir a imagem. Verifique a permissão de câmera/galeria.',
      );
    } finally {
      if (mounted) setState(() => _preparandoFoto = false);
    }
  }

  Future<void> _salvar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _salvando = true);
    final repo = ref.read(perfilRepositorioProvider);
    try {
      final auth = ref.read(authProvider.notifier);
      final foto = _novaFoto;
      final r = await salvarPerfilDepoisFoto(
        salvarPerfil: () => repo.salvarPerfil(_nome.text, _email.text),
        enviarFoto: foto == null ? null : () => repo.enviarAvatar(foto),
        nomeDigitado: _nome.text.trim(),
        emailDigitado: _email.text.trim(),
        aplicarLocal: ({nome, email, avatar}) =>
            auth.atualizarUsuario(name: nome, email: email, avatar: avatar),
      );
      if (r.fotoFalhou) {
        AppMessenger.mostrar(
          'Dados salvos, mas a foto não foi enviada: ${r.erroFoto}',
        );
        if (mounted) setState(() => _salvando = false);
        return;
      }
      AppMessenger.mostrar('Perfil atualizado com sucesso');
      if (mounted) context.pop();
    } catch (e) {
      AppMessenger.mostrar(e.toString());
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenH),
            children: [
              Center(
                child: GestureDetector(
                  onTap: _salvando ? null : _trocarFoto,
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      _novaFoto != null
                          ? CircleAvatar(
                              radius: 52,
                              backgroundImage: MemoryImage(_novaFoto!),
                            )
                          : UserAvatar(
                              avatarData: user?.avatar,
                              userName: user?.name ?? 'Usuário',
                              radius: 52,
                            ),
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: cs.primary,
                        child: _preparandoFoto
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.photo_camera,
                                size: 16,
                                color: Colors.white,
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  _novaFoto == null
                      ? 'Toque na foto para trocar'
                      : 'Nova foto (${(_novaFoto!.length / 1024).round()} KB) — salve para enviar',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _nome,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nome'),
                validator: ValidacaoPerfil.nome,
                enabled: !_salvando,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: const InputDecoration(labelText: 'E-mail'),
                validator: ValidacaoPerfil.email,
                enabled: !_salvando,
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: _salvando ? null : _salvar,
                child: _salvando
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Salvar alterações'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
