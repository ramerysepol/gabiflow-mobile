import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/friendly_error.dart';
import '../../data/datasources/erro_api.dart';
import '../../data/models/demanda_model.dart';
import '../../data/models/documento_model.dart';
import '../../domain/documento_logica.dart';
import '../providers/documentos_providers.dart';
import 'demanda_documento_campos.dart';
import 'demanda_documento_sucesso.dart';

/// Abre o gerador em tela cheia. Devolve true quando o documento foi salvo.
Future<bool?> abrirDocumentoDaDemanda(BuildContext context, DemandaDetalhe d) {
  return Navigator.of(context).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => DemandaDocumentoSheet(demanda: d),
    ),
  );
}

/// "Gerar ofício / documento" com IA: 1) formulário, 2) revisão e salvar.
class DemandaDocumentoSheet extends ConsumerStatefulWidget {
  const DemandaDocumentoSheet({super.key, required this.demanda});
  final DemandaDetalhe demanda;

  @override
  ConsumerState<DemandaDocumentoSheet> createState() => _State();
}

class _State extends ConsumerState<DemandaDocumentoSheet> {
  late final DocumentoForm _f;
  late final TextEditingController _assunto, _nome, _cargo, _inst, _trat;
  late final TextEditingController _contexto;
  final _prazo = TextEditingController();
  final _texto = TextEditingController();
  late String _tipo, _tom;
  Map<String, String> _erros = {};
  DocumentoGerado? _gerado;
  DocumentoSalvo? _salvo;
  bool _ocupado = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _f = preencherDocumento(widget.demanda);
    _tipo = _f.tipo;
    _tom = _f.tom;
    _assunto = TextEditingController(text: _f.assunto);
    _nome = TextEditingController(text: _f.destinatarioNome);
    _cargo = TextEditingController(text: _f.destinatarioCargo);
    _inst = TextEditingController(text: _f.destinatarioInstituicao);
    _trat = TextEditingController(text: _f.tratamento);
    _contexto = TextEditingController(text: _f.contexto);
  }

  @override
  void dispose() {
    for (final c in [
      _assunto,
      _nome,
      _cargo,
      _inst,
      _trat,
      _contexto,
      _prazo,
      _texto,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _escolherPrazo() async {
    final hoje = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: hoje.add(const Duration(days: 15)),
      firstDate: hoje,
      lastDate: hoje.add(const Duration(days: 730)),
    );
    if (d == null) return;
    String dois(int n) => n.toString().padLeft(2, '0');
    setState(() => _prazo.text = '${dois(d.day)}/${dois(d.month)}/${d.year}');
  }

  Future<void> _gerar() async {
    final erros = validarGeracao(tipo: _tipo, assunto: _assunto.text);
    setState(() {
      _erros = erros;
      _erro = null;
    });
    if (erros.isNotEmpty) return;
    setState(() => _ocupado = true);
    try {
      final form = DocumentoForm(
        tipo: _tipo,
        assunto: _assunto.text,
        destinatarioNome: _nome.text,
        destinatarioCargo: _cargo.text,
        destinatarioInstituicao: _inst.text,
        tratamento: _trat.text,
        contexto: _contexto.text,
        tom: _tom,
        prazo: _prazo.text,
      );
      final g = await ref
          .read(documentosDataSourceProvider)
          .gerar(
            montarCorpoGeracao(
              form,
              demandaId: widget.demanda.id,
              eleitorId: widget.demanda.municipe?.id,
            ),
          );
      if (!mounted) return;
      _texto.text = g.conteudo;
      setState(() {
        _gerado = g;
        _ocupado = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _ocupado = false;
        _erro = e is ErroApi
            ? mensagemErroGeracao(e.status, e.codigo, e.mensagem)
            : mensagemAmigavel(e);
      });
    }
  }

  Future<void> _salvar() async {
    final g = _gerado!;
    if (_texto.text.trim().isEmpty) {
      setState(() => _erro = 'O texto do documento não pode ficar vazio.');
      return;
    }
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      final s = await ref
          .read(documentosDataSourceProvider)
          .salvar(
            montarCorpoSalvar(
              tipo: g.tipo,
              titulo: g.tituloSugerido,
              conteudo: _texto.text,
              html: g.html,
              numero: g.numero,
              demandaId: widget.demanda.id,
              assunto: _assunto.text.trim(),
              destinatario: _nome.text,
              instituicao: _inst.text,
              eleitorId: widget.demanda.municipe?.id,
            ),
          );
      ref.invalidate(documentosDaDemandaProvider(widget.demanda.id));
      if (mounted) {
        setState(() {
          _salvo = s;
          _ocupado = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _ocupado = false;
          _erro = e is ErroApi ? e.mensagem : mensagemAmigavel(e);
        });
      }
    }
  }

  Widget _rodapeErro() => _erro == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            _erro!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        );

  Widget _passo1() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      DemandaDocumentoCampos(
        tipo: _tipo,
        aoMudarTipo: (v) => setState(() => _tipo = v),
        tom: _tom,
        aoMudarTom: (v) => setState(() => _tom = v),
        assunto: _assunto,
        nome: _nome,
        cargo: _cargo,
        instituicao: _inst,
        tratamento: _trat,
        contexto: _contexto,
        prazo: _prazo,
        aoEscolherPrazo: _escolherPrazo,
        aoLimparPrazo: () => setState(_prazo.clear),
        erros: _erros,
        habilitado: !_ocupado,
      ),
      _rodapeErro(),
      FilledButton.icon(
        onPressed: _ocupado ? null : _gerar,
        icon: _ocupado ? _spinner : const Icon(Icons.auto_awesome),
        label: Text(
          _ocupado ? 'Gerando… pode levar até 1 minuto' : 'Gerar com IA',
        ),
      ),
    ],
  );

  static const _spinner = SizedBox(
    width: 18,
    height: 18,
    child: CircularProgressIndicator(strokeWidth: 2),
  );

  Widget _passo2() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text(
        '${rotuloTipoDocumento(_gerado!.tipo)} nº ${_gerado!.numero}',
        style: Theme.of(context).textTheme.titleSmall,
      ),
      const SizedBox(height: 4),
      Text(
        'Revise o texto antes de salvar. Você pode editar livremente.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _texto,
        enabled: !_ocupado,
        minLines: 14,
        maxLines: null,
        keyboardType: TextInputType.multiline,
        decoration: const InputDecoration(border: OutlineInputBorder()),
      ),
      const SizedBox(height: 12),
      _rodapeErro(),
      Row(
        children: [
          OutlinedButton(
            onPressed: _ocupado ? null : () => setState(() => _gerado = null),
            child: const Text('Voltar'),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              onPressed: _ocupado ? null : _salvar,
              icon: _ocupado ? _spinner : const Icon(Icons.save_outlined),
              label: const Text('Salvar'),
            ),
          ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final salvo = _salvo != null;
    return PopScope(
      canPop: !_ocupado,
      onPopInvokedWithResult: (_, __) {},
      child: Scaffold(
        appBar: AppBar(
          title: Text(salvo ? 'Documento salvo' : 'Gerar ofício / documento'),
          leading: CloseButton(
            onPressed: _ocupado ? null : () => Navigator.pop(context, salvo),
          ),
        ),
        body: SafeArea(
          child: salvo
              ? DemandaDocumentoSucesso(
                  id: _salvo!.id,
                  numero: _salvo!.numero ?? _gerado!.numero,
                )
              : (_gerado == null ? _passo1() : _passo2()),
        ),
      ),
    );
  }
}
