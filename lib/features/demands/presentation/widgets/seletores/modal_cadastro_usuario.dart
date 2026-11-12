import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/datasources/erro_api.dart';
import '../../../data/models/demanda_model.dart';
import '../../../domain/usuario_logica.dart';
import '../../providers/cadastro_opcoes_provider.dart';
import '../../providers/documentos_providers.dart';
import 'erro_texto.dart';

/// Cadastro de usuário (POST /api/mobile/users). Devolve o usuário criado.
Future<DemandaPessoa?> abrirCadastroUsuario(
  BuildContext context, {
  String nomeInicial = '',
}) {
  return showModalBottomSheet<DemandaPessoa>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _CadastroUsuario(nomeInicial: nomeInicial),
  );
}

class _CadastroUsuario extends ConsumerStatefulWidget {
  const _CadastroUsuario({required this.nomeInicial});
  final String nomeInicial;

  @override
  ConsumerState<_CadastroUsuario> createState() => _State();
}

class _State extends ConsumerState<_CadastroUsuario> {
  late final _nome = TextEditingController(text: widget.nomeInicial);
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _confirma = TextEditingController();
  String? _papel;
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
    final erros = validarCadastroUsuario(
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
      final criado = await ref
          .read(usuariosDataSourceProvider)
          .criar(
            montarCorpoUsuario(
              nome: _nome.text,
              email: _email.text,
              senha: _senha.text,
              papel: _papel!,
            ),
          );
      ref.read(cadastroOpcoesProvider).registrarResponsavel(criado);
      if (mounted) Navigator.pop(context, criado);
    } catch (e) {
      if (!mounted) return;
      final campo = e is ErroApi ? erroDeCampoUsuario(e.codigo) : null;
      setState(() {
        _salvando = false;
        if (campo != null) {
          _erros = {campo.campo: campo.mensagem};
        } else {
          _erroGeral = erroTexto(e);
        }
      });
    }
  }

  InputDecoration _dec(String rotulo, String chave, {Widget? sufixo}) =>
      InputDecoration(
        labelText: rotulo,
        border: const OutlineInputBorder(),
        errorText: _erros[chave],
        suffixIcon: sufixo,
      );

  Widget _espaco(Widget w) =>
      Padding(padding: const EdgeInsets.only(bottom: 12), child: w);

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final papeis = ref.watch(papeisUsuarioProvider);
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
            Text('Cadastrar usuário', style: tt.titleMedium),
            Text(
              'O usuário poderá entrar no GabiFlow com este e-mail e senha.',
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            _espaco(
              TextField(
                controller: _nome,
                enabled: !_salvando,
                textCapitalization: TextCapitalization.words,
                decoration: _dec('Nome *', 'nome'),
              ),
            ),
            _espaco(
              TextField(
                controller: _email,
                enabled: !_salvando,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: _dec('E-mail *', 'email'),
              ),
            ),
            _espaco(
              TextField(
                controller: _senha,
                enabled: !_salvando,
                obscureText: !_ver,
                decoration: _dec('Senha *', 'senha', sufixo: olho),
              ),
            ),
            _espaco(
              TextField(
                controller: _confirma,
                enabled: !_salvando,
                obscureText: !_ver,
                decoration: _dec('Confirmar senha *', 'confirmacao'),
              ),
            ),
            _espaco(
              papeis.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text(
                  'Não foi possível carregar os papéis: ${erroTexto(e)}',
                  style: TextStyle(color: cs.error),
                ),
                data: (lista) => DropdownButtonFormField<String>(
                  initialValue: _papel,
                  isExpanded: true,
                  decoration: _dec('Papel *', 'papel'),
                  items: [
                    for (final p in lista)
                      DropdownMenuItem(value: p.valor, child: Text(p.nome)),
                  ],
                  onChanged: _salvando
                      ? null
                      : (v) => setState(() => _papel = v),
                ),
              ),
            ),
            if (_erroGeral != null)
              _espaco(Text(_erroGeral!, style: TextStyle(color: cs.error))),
            FilledButton.icon(
              onPressed: _salvando ? null : _salvar,
              icon: _salvando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Cadastrar e selecionar'),
            ),
          ],
        ),
      ),
    );
  }
}
