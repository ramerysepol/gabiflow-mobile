import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../documentos/presentation/providers/documentos_geral_providers.dart';
import '../../../documentos/presentation/providers/salvador_documento.dart';
import '../../../documentos/presentation/widgets/oficio_passo1.dart';
import '../../../documentos/presentation/widgets/oficio_passo2.dart';
import '../../../documentos/presentation/widgets/oficio_rodape.dart';
import '../../../electoral_data/presentation/widgets/pdf_acao_button.dart';
import '../../data/datasources/erro_api.dart';
import '../../data/models/demanda_model.dart';
import '../../data/models/documento_model.dart';
import '../../domain/documento_logica.dart';
import '../providers/documentos_providers.dart';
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

/// "Gerar ofício" com IA em 2 passos: 1) o que pedir; 2) revisar o texto,
/// abrir o PDF e salvar.
class DemandaDocumentoSheet extends ConsumerStatefulWidget {
  const DemandaDocumentoSheet({super.key, required this.demanda});
  final DemandaDetalhe demanda;

  @override
  ConsumerState<DemandaDocumentoSheet> createState() => _State();
}

class _State extends ConsumerState<DemandaDocumentoSheet> {
  final _c = ControladoresOficio();
  final _texto = TextEditingController();
  late String _tipo, _tom;
  late final SalvadorDocumento _salvador;
  Map<String, String> _erros = {};
  DocumentoGerado? _gerado;
  bool _salvo = false;
  bool _ocupado = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    final f = preencherDocumento(widget.demanda);
    _tipo = f.tipo;
    _tom = f.tom;
    _c.assunto.text = f.assunto;
    _c.destinatario.text = f.destinatarioInstituicao;
    _c.pedido.text = f.pedido;
    _salvador = SalvadorDocumento(
      criar: (texto) => ref
          .read(documentosDataSourceProvider)
          .salvar(
            montarCorpoSalvar(
              tipo: _gerado!.tipo,
              titulo: _gerado!.tituloSugerido,
              conteudo: texto,
              html: _gerado!.html,
              numero: _gerado!.numero,
              demandaId: widget.demanda.id,
              assunto: _c.assunto.text.trim(),
              destinatario: _c.nome.text,
              instituicao: _c.destinatario.text,
              eleitorId: widget.demanda.municipe?.id,
            ),
          ),
      editar: (id, texto) => ref.read(documentosGeralDataSourceProvider).editar(
        id,
        {'conteudo': texto},
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    _texto.dispose();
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
    setState(() => _c.prazo.text = '${dois(d.day)}/${dois(d.month)}/${d.year}');
  }

  DocumentoForm get _form => DocumentoForm(
    tipo: _tipo,
    assunto: _c.assunto.text,
    destinatarioNome: _c.nome.text,
    destinatarioCargo: _c.cargo.text,
    destinatarioInstituicao: _c.destinatario.text,
    tratamento: _c.tratamento.text,
    pedido: _c.pedido.text,
    instrucoes: _c.instrucoes.text,
    tom: _tom,
    prazo: _c.prazo.text,
  );

  Future<void> _gerar() async {
    final erros = validarGeracao(tipo: _tipo, assunto: _c.assunto.text);
    setState(() {
      _erros = erros;
      _erro = null;
    });
    if (erros.isNotEmpty) return;
    setState(() => _ocupado = true);
    try {
      final g = await ref
          .read(documentosDataSourceProvider)
          .gerar(
            montarCorpoGeracao(
              _form,
              demandaId: widget.demanda.id,
              eleitorId: widget.demanda.municipe?.id,
            ),
          );
      if (!mounted) return;
      _texto.text = g.texto;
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

  /// Grava (ou atualiza) o texto revisado. Null se falhou ou está vazio.
  Future<int?> _gravar() async {
    if (_texto.text.trim().isEmpty) {
      setState(() => _erro = 'O texto do documento não pode ficar vazio.');
      return null;
    }
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      final id = await _salvador.garantir(_texto.text);
      ref.invalidate(documentosDaDemandaProvider(widget.demanda.id));
      if (mounted) setState(() => _ocupado = false);
      return id;
    } catch (e) {
      if (mounted) {
        setState(() {
          _ocupado = false;
          _erro = e is ErroApi ? e.mensagem : mensagemAmigavel(e);
        });
      }
      return null;
    }
  }

  Future<void> _salvar() async {
    if (await _gravar() != null && mounted) setState(() => _salvo = true);
  }

  Future<void> _abrirPdf() async {
    final id = await _gravar();
    if (id == null || !mounted) return;
    await abrirPdfServidor(
      context,
      ref.read(documentosDataSourceProvider).baixarPdf(id),
      nomeArquivo: 'documento-$id.pdf',
    );
  }

  Widget _passo1() => Column(
    children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            OficioPasso1(
              c: _c,
              tipo: _tipo,
              tipos: tiposDocumento,
              aoMudarTipo: (v) => setState(() => _tipo = v),
              tom: _tom,
              tons: tonsDocumento,
              aoMudarTom: (v) => setState(() => _tom = v),
              erros: _erros,
              habilitado: !_ocupado,
              dicaDestinatario: widget.demanda.orgao != null
                  ? 'Preenchido com o órgão da demanda. Pode trocar.'
                  : null,
              dicaPedido: 'Veio da demanda, já limpo. Edite se quiser.',
              aviso: avisoNaoVaiParaOficio,
              aoEscolherPrazo: _escolherPrazo,
              aoLimparPrazo: () => setState(_c.prazo.clear),
            ),
          ],
        ),
      ),
      OficioRodape(
        erro: _erro,
        filhos: [
          BotaoGerarIa(
            ocupado: _ocupado,
            rotulo: _ocupado
                ? 'Gerando… pode levar até 1 minuto'
                : 'Gerar com IA',
            aoTocar: _gerar,
          ),
        ],
      ),
    ],
  );

  Widget _passo2() {
    final g = _gerado!;
    final dest = g.destinatarioInstituicao.isNotEmpty
        ? g.destinatarioInstituicao
        : _c.destinatario.text;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              OficioPasso2(
                rotuloTipo: rotuloTipoDocumento(g.tipo),
                numero: g.numero,
                destinatario: dest,
                assunto: _c.assunto.text.trim(),
                texto: _texto,
                habilitado: !_ocupado,
              ),
            ],
          ),
        ),
        OficioRodape(
          erro: _erro,
          filhos: [
            BotoesRevisao(
              ocupado: _ocupado,
              aoAbrirPdf: _abrirPdf,
              aoSalvar: _salvar,
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final revisando = _gerado != null && !_salvo;
    final tt = Theme.of(context).textTheme;
    return PopScope(
      canPop: !_ocupado,
      onPopInvokedWithResult: (_, __) {},
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _salvo
                ? 'Documento salvo'
                : (revisando ? 'Revisar ofício' : 'Gerar ofício'),
          ),
          leading: revisando
              ? IconButton(
                  tooltip: 'Voltar ao passo 1',
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _ocupado
                      ? null
                      : () => setState(() => _gerado = null),
                )
              : CloseButton(
                  onPressed: _ocupado
                      ? null
                      : () => Navigator.pop(context, _salvador.id != null),
                ),
          actions: [
            if (!_salvo)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(
                    revisando ? 'Passo 2 de 2' : 'Passo 1 de 2',
                    style: tt.labelMedium,
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: _salvo
              ? DemandaDocumentoSucesso(
                  id: _salvador.id!,
                  numero: _salvador.numero ?? _gerado!.numero,
                )
              : (_gerado == null ? _passo1() : _passo2()),
        ),
      ),
    );
  }
}
