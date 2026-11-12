import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/demanda_model.dart';
import '../../../data/models/opcao_cadastro_model.dart';
import '../../providers/cadastro_opcoes_provider.dart';
import '../../providers/demanda_providers.dart';
import 'aviso_cadastro_existente.dart';
import 'erro_texto.dart';
import 'ufs_brasil.dart';

/// Cadastro completo de órgão (POST opcoes/orgaos). Devolve o órgão criado.
Future<DemandaOrgao?> abrirCadastroOrgao(
  BuildContext context, {
  String nomeInicial = '',
}) {
  return showModalBottomSheet<DemandaOrgao>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _CadastroOrgao(nomeInicial: nomeInicial),
  );
}

class _CadastroOrgao extends ConsumerStatefulWidget {
  const _CadastroOrgao({required this.nomeInicial});
  final String nomeInicial;

  @override
  ConsumerState<_CadastroOrgao> createState() => _CadastroOrgaoState();
}

class _CadastroOrgaoState extends ConsumerState<_CadastroOrgao> {
  final _form = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.nomeInicial);
  final _sigla = TextEditingController();
  final _responsavel = TextEditingController();
  final _telefone = TextEditingController();
  final _email = TextEditingController();
  final _endereco = TextEditingController();
  final _cidade = TextEditingController();
  final _cep = TextEditingController();
  final _obs = TextEditingController();
  String _tipo = 'orgao';
  String? _uf;
  bool _salvando = false;
  String? _erro;
  CadastroExistente? _existente;

  @override
  void dispose() {
    for (final c in [
      _nome,
      _sigla,
      _responsavel,
      _telefone,
      _email,
      _endereco,
      _cidade,
      _cep,
      _obs,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> _corpo() {
    final m = <String, dynamic>{'nome': _nome.text.trim(), 'tipo': _tipo};
    void put(String k, String v) {
      if (v.trim().isNotEmpty) m[k] = v.trim();
    }

    put('sigla', _sigla.text);
    put('responsavel', _responsavel.text);
    put('telefone', _telefone.text);
    put('email', _email.text);
    put('endereco', _endereco.text);
    put('cidade', _cidade.text);
    if (_uf != null) m['estado'] = _uf;
    put('cep', _cep.text);
    put('observacoes', _obs.text);
    return m;
  }

  Future<void> _salvar() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _salvando = true;
      _erro = null;
      _existente = null;
    });
    try {
      final criado = await ref
          .read(demandaDataSourceProvider)
          .cadastrarOrgao(_corpo());
      ref.read(cadastroOpcoesProvider).registrarOrgao(criado);
      if (mounted) Navigator.pop(context, criado);
    } catch (e) {
      if (mounted) {
        setState(() {
          _salvando = false;
          _erro = erroTexto(e);
          _existente = CadastroExistente.doErro(e);
        });
      }
    }
  }

  /// Atalho do 409: usa o órgão que já existe (sem cadastrar de novo).
  void _usarExistente(CadastroExistente e) {
    final orgao = DemandaOrgao(id: int.tryParse(e.id ?? ''), nome: e.nome);
    final cadastro = ref.read(cadastroOpcoesProvider);
    if (orgao.id != null) cadastro.registrarOrgao(orgao);
    Navigator.pop(context, orgao);
  }

  Future<void> _reativarEUsar(CadastroExistente e) async {
    setState(() => _salvando = true);
    try {
      await ref.read(cadastroOpcoesProvider).reativarOrgao(e);
      if (mounted) {
        Navigator.pop(
          context,
          DemandaOrgao(id: int.tryParse(e.id ?? ''), nome: e.nome),
        );
      }
    } catch (err) {
      if (mounted) {
        setState(() {
          _salvando = false;
          _erro = erroTexto(err);
          _existente = null;
        });
      }
    }
  }

  Widget _campo(
    String rotulo,
    TextEditingController c, {
    TextInputType? teclado,
    TextCapitalization cap = TextCapitalization.words,
    int? max,
    int linhas = 1,
    String? Function(String?)? validar,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: c,
      keyboardType: teclado,
      textCapitalization: cap,
      maxLength: max,
      minLines: linhas,
      maxLines: linhas,
      enabled: !_salvando,
      validator: validar,
      decoration: InputDecoration(
        labelText: rotulo,
        border: const OutlineInputBorder(),
        counterText: '',
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Cadastrar órgão', style: tt.titleMedium),
              Text(
                'Passa a existir no cadastro de Órgãos/Parceiros e fica disponível nas próximas buscas.',
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              _campo(
                'Nome do órgão *',
                _nome,
                max: 191,
                validar: (v) => (v ?? '').trim().length < 2
                    ? 'Informe o nome do órgão (mínimo 2 caracteres)'
                    : null,
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _campo(
                      'Sigla',
                      _sigla,
                      max: 20,
                      cap: TextCapitalization.characters,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DropdownButtonFormField<String>(
                        initialValue: _tipo,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Tipo',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'orgao',
                            child: Text('Órgão público'),
                          ),
                          DropdownMenuItem(
                            value: 'parceiro',
                            child: Text('Parceiro / entidade'),
                          ),
                          DropdownMenuItem(
                            value: 'outro',
                            child: Text('Outro'),
                          ),
                        ],
                        onChanged: _salvando
                            ? null
                            : (v) => setState(() => _tipo = v ?? _tipo),
                      ),
                    ),
                  ),
                ],
              ),
              _campo('Responsável', _responsavel),
              _campo('Telefone', _telefone, teclado: TextInputType.phone),
              _campo(
                'E-mail',
                _email,
                teclado: TextInputType.emailAddress,
                cap: TextCapitalization.none,
                validar: (v) {
                  final t = (v ?? '').trim();
                  return t.isEmpty ||
                          RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(t)
                      ? null
                      : 'E-mail inválido';
                },
              ),
              _campo('Endereço', _endereco),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: _campo('Cidade', _cidade)),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DropdownButtonFormField<String?>(
                        initialValue: _uf,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'UF',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('—'),
                          ),
                          for (final u in ufsBrasil)
                            DropdownMenuItem<String?>(value: u, child: Text(u)),
                        ],
                        onChanged: _salvando
                            ? null
                            : (v) => setState(() => _uf = v),
                      ),
                    ),
                  ),
                ],
              ),
              _campo(
                'CEP',
                _cep,
                teclado: TextInputType.number,
                validar: (v) {
                  final t = (v ?? '').trim();
                  return t.isEmpty || RegExp(r'^\d{5}-?\d{3}$').hasMatch(t)
                      ? null
                      : 'CEP no formato 00000-000';
                },
              ),
              _campo(
                'Observações',
                _obs,
                linhas: 3,
                cap: TextCapitalization.sentences,
              ),
              Padding(
                padding: EdgeInsets.only(bottom: _erro == null ? 0 : 10),
                child: AvisoCadastroExistente(
                  erro: _erro,
                  existente: _existente,
                  ocupado: _salvando,
                  aoUsar: _usarExistente,
                  aoReativar: ref.watch(podeEditarCadastrosProvider)
                      ? _reativarEUsar
                      : null,
                ),
              ),
              FilledButton.icon(
                onPressed: _salvando ? null : _salvar,
                icon: _salvando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.business_rounded),
                label: const Text('Cadastrar e selecionar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
