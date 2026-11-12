import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../demands/presentation/widgets/seletores/ufs_brasil.dart';
import '../../domain/colaborador_filtros.dart';
import '../../domain/colaborador_form_logica.dart';
import '../../domain/colaborador_modelo.dart';
import '../providers/equipe_providers.dart';
import 'equipe_comuns.dart';

/// Cadastro/edicao de colaborador. Devolve o registro salvo (ou null).
Future<Colaborador?> abrirColaboradorForm(
  BuildContext context, {
  Colaborador? existente,
}) {
  return showModalBottomSheet<Colaborador>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _Form(existente: existente),
  );
}

class _Form extends ConsumerStatefulWidget {
  const _Form({this.existente});
  final Colaborador? existente;

  @override
  ConsumerState<_Form> createState() => _State();
}

class _State extends ConsumerState<_Form> {
  Colaborador? get _e => widget.existente;
  late final _c = <String, TextEditingController>{
    'nome': TextEditingController(text: _e?.nome),
    'email': TextEditingController(text: _e?.email),
    'telefone': TextEditingController(text: _e?.telefone),
    'telAd': TextEditingController(text: _e?.telefoneAdicional),
    'org': TextEditingController(text: _e?.organizacao),
    'cargo': TextEditingController(text: _e?.cargo),
    'nasc': TextEditingController(text: isoParaDataBr(_e?.dataNascimento)),
    'cep': TextEditingController(text: _e?.cep),
    'end': TextEditingController(text: _e?.endereco),
    'num': TextEditingController(text: _e?.numero),
    'comp': TextEditingController(text: _e?.complemento),
    'bairro': TextEditingController(text: _e?.bairro),
    'cidade': TextEditingController(text: _e?.cidade),
    'regiao': TextEditingController(text: _e?.regiao),
    'abr': TextEditingController(text: _e?.abrangencia),
    'obs': TextEditingController(text: _e?.observacoes),
  };
  late String _funcao = _e?.funcao.isNotEmpty == true
      ? _e!.funcao
      : 'Colaborador';
  late String? _uf = ufsBrasil.contains(_e?.estado) ? _e?.estado : null;
  late bool _assessor = _e?.assessor ?? false;
  late bool _ativo = _e?.ativo ?? true;
  bool _salvando = false;
  Map<String, String> _erros = {};
  String? _erroGeral;

  String _t(String k) => _c[k]!.text;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _salvar() async {
    final erros = validarColaborador(
      nome: _t('nome'),
      email: _t('email'),
      funcao: _funcao,
      nascimento: _t('nasc'),
    );
    setState(() {
      _erros = erros;
      _erroGeral = null;
    });
    if (erros.isNotEmpty) return;
    final corpo = montarCorpoColaborador(
      nome: _t('nome'),
      email: _t('email'),
      telefone: _t('telefone'),
      funcao: _funcao,
      organizacao: _t('org'),
      cargo: _t('cargo'),
      observacoes: _t('obs'),
      assessor: _assessor,
      ativo: _ativo,
      regiao: _t('regiao'),
      abrangencia: _t('abr'),
      nascimento: _t('nasc'),
      cep: _t('cep'),
      endereco: _t('end'),
      numero: _t('num'),
      complemento: _t('comp'),
      bairro: _t('bairro'),
      cidade: _t('cidade'),
      estado: _uf ?? '',
      telefoneAdicional: _t('telAd'),
    );
    setState(() => _salvando = true);
    try {
      final ds = ref.read(colaboradoresDsProvider);
      final salvo = _e == null
          ? await ds.criar(corpo)
          : await ds.editar(_e!.id, corpo);
      if (mounted) Navigator.pop(context, salvo);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _salvando = false;
        _erroGeral = erroEquipe(e);
      });
    }
  }

  Widget _campo(
    String k,
    String rotulo, {
    TextInputType? tipo,
    int linhas = 1,
    String? erro,
    TextCapitalization cap = TextCapitalization.none,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: _c[k],
      enabled: !_salvando,
      keyboardType: tipo,
      minLines: linhas,
      maxLines: linhas,
      textCapitalization: cap,
      decoration: decoracao(rotulo, erro: erro ?? _erros[k]),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final funcoes = {...funcoesPadrao, _funcao}.toList();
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
              _e == null ? 'Novo colaborador' : 'Editar colaborador',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            _campo('nome', 'Nome *', cap: TextCapitalization.words),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<String>(
                initialValue: _funcao,
                isExpanded: true,
                decoration: decoracao('Função *', erro: _erros['funcao']),
                items: [
                  for (final f in funcoes)
                    DropdownMenuItem(value: f, child: Text(f)),
                ],
                onChanged: _salvando
                    ? null
                    : (v) => setState(() => _funcao = v ?? _funcao),
              ),
            ),
            _campo('telefone', 'Telefone', tipo: TextInputType.phone),
            _campo('telAd', 'Telefone adicional', tipo: TextInputType.phone),
            _campo('email', 'E-mail', tipo: TextInputType.emailAddress),
            _campo('org', 'Organização'),
            _campo('cargo', 'Cargo'),
            _campo(
              'nasc',
              'Data de nascimento (dd/mm/aaaa)',
              tipo: TextInputType.datetime,
            ),
            const TituloSecao('Endereço'),
            _campo('cep', 'CEP', tipo: TextInputType.number),
            _campo('end', 'Endereço'),
            _campo('num', 'Número'),
            _campo('comp', 'Complemento'),
            _campo('bairro', 'Bairro'),
            _campo('cidade', 'Cidade'),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<String>(
                initialValue: _uf,
                isExpanded: true,
                decoration: decoracao('Estado'),
                items: [
                  for (final u in ufsBrasil)
                    DropdownMenuItem(value: u, child: Text(u)),
                ],
                onChanged: _salvando ? null : (v) => setState(() => _uf = v),
              ),
            ),
            const TituloSecao('Atuação'),
            _campo('regiao', 'Região personalizada'),
            _campo('abr', 'Abrangência de atuação'),
            _campo('obs', 'Observações', linhas: 3),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('É assessor'),
              value: _assessor,
              onChanged: _salvando
                  ? null
                  : (v) => setState(() => _assessor = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Ativo'),
              value: _ativo,
              onChanged: _salvando ? null : (v) => setState(() => _ativo = v),
            ),
            if (_erroGeral != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(_erroGeral!, style: TextStyle(color: cs.error)),
              ),
            FilledButton.icon(
              onPressed: _salvando ? null : _salvar,
              icon: _salvando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(_e == null ? 'Cadastrar' : 'Salvar alterações'),
            ),
          ],
        ),
      ),
    );
  }
}
