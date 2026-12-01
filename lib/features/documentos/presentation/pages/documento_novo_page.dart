import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/modulos.dart';
import '../../../../core/auth/permissoes.dart';
import '../../../demands/data/models/documento_model.dart';
import '../../../demands/domain/documento_logica.dart' show mensagemErroGeracao;
import '../../../demands/data/datasources/erro_api.dart';
import '../../../demands/presentation/providers/documentos_providers.dart';
import '../../data/mensagem_erro.dart';
import '../../domain/documento_corpos.dart';
import '../providers/documentos_geral_providers.dart';
import '../../domain/documento_vocab.dart';
import '../../../electoral_data/presentation/widgets/pdf_acao_button.dart';
import '../providers/salvador_documento.dart';
import '../widgets/oficio_passo1.dart';
import '../widgets/oficio_passo2.dart';
import '../widgets/oficio_rodape.dart';

/// Novo documento avulso (/home/documentos/novo): formulário, geração por IA,
/// revisão e salvar. `constituentId` vincula ao munícipe; `demandId` à demanda.
class DocumentoNovoPage extends ConsumerStatefulWidget {
  const DocumentoNovoPage({
    super.key,
    this.eleitorId,
    this.demandaId,
    this.nomeMunicipe,
    this.assunto,
  });
  final int? eleitorId, demandaId;
  final String? nomeMunicipe, assunto;

  @override
  ConsumerState<DocumentoNovoPage> createState() => _State();
}

class _State extends ConsumerState<DocumentoNovoPage> {
  final _c = ControladoresOficio(tratamento: tratamentoPadrao);
  final _titulo = TextEditingController();
  final _texto = TextEditingController();
  late final SalvadorDocumento _salvador;
  String _tipo = 'oficio', _tom = 'formal';
  Map<String, String> _erros = {};
  DocumentoGerado? _gerado;
  bool _ocupado = false;
  String? _erro, _fase;

  @override
  void initState() {
    super.initState();
    _c.assunto.text = widget.assunto ?? '';
    _c.nome.text = widget.nomeMunicipe ?? '';
    _salvador = SalvadorDocumento(
      criar: (texto) => ref
          .read(documentosDataSourceProvider)
          .salvar(
            corpoSalvarAvulso(
              tipo: _gerado!.tipo,
              titulo: _titulo.text,
              assunto: _c.assunto.text,
              conteudo: texto,
              // O servidor troca o corpo deste HTML pelo texto revisado.
              html: _gerado!.html,
              numero: _gerado!.numero,
              destinatario: _c.nome.text,
              instituicao: _c.destinatario.text,
              eleitorId: widget.eleitorId,
              demandaId: widget.demandaId,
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
    _titulo.dispose();
    _texto.dispose();
    super.dispose();
  }

  FormDocumento get _form => FormDocumento(
    tipo: _tipo,
    assunto: _c.assunto.text,
    destinatarioNome: _c.nome.text,
    destinatarioCargo: _c.cargo.text,
    destinatarioInstituicao: _c.destinatario.text,
    tratamento: _c.tratamento.text,
    finalidade: _c.finalidade.text,
    prazo: _c.prazo.text,
    tom: _tom,
    pedido: _c.pedido.text,
    instrucoes: _c.instrucoes.text,
    informacoesExtras: _c.extras.text,
  );

  /// Como a web: corrige português dos campos curtos antes de gerar. Falha
  /// aqui nunca impede a geração.
  Future<void> _corrigirCampos() async {
    final ds = ref.read(documentosGeralDataSourceProvider);
    for (final ctl in [_c.assunto, _c.nome, _c.cargo, _c.destinatario]) {
      final t = ctl.text.trim();
      if (t.isEmpty) continue;
      try {
        final r = await ds.corrigirPortugues(t);
        if (r.trim().isNotEmpty && r.length <= t.length * 1.5 + 10) {
          ctl.text = r.trim();
        }
      } catch (_) {
        return;
      }
    }
  }

  Future<void> _gerar() async {
    final erros = validarForm(_form);
    setState(() {
      _erros = erros;
      _erro = null;
    });
    if (erros.isNotEmpty) return;
    setState(() {
      _ocupado = true;
      _fase = 'Revisando o português...';
    });
    await _corrigirCampos();
    if (!mounted) return;
    setState(() => _fase = 'Gerando o documento com IA...');
    try {
      final g = await ref
          .read(documentosDataSourceProvider)
          .gerar(
            corpoGerar(
              _form,
              eleitorId: widget.eleitorId,
              demandaId: widget.demandaId,
            ),
          );
      if (!mounted) return;
      _texto.text = g.texto;
      _titulo.text = g.tituloSugerido.isEmpty
          ? _c.assunto.text.trim()
          : g.tituloSugerido;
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
            : mensagemDoErro(e);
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
      _fase = 'Salvando...';
      _erro = null;
    });
    try {
      final id = await _salvador.garantir(_texto.text);
      if (mounted) setState(() => _ocupado = false);
      return id;
    } catch (e) {
      if (mounted) {
        setState(() {
          _ocupado = false;
          _erro = mensagemDoErro(e);
        });
      }
      return null;
    }
  }

  Future<void> _salvar() async {
    final id = await _gravar();
    if (id == null || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Documento salvo.')));
    context.pushReplacement('/home/documentos/$id');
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

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(moduloHabilitadoProvider(Modulos.documentos)) ||
        !ref.watch(temPermissaoProvider(Permissoes.documentosCriar)) ||
        !ref.watch(temPermissaoProvider(Permissoes.documentosGerar))) {
      return const SemPermissao(titulo: 'Novo documento');
    }
    final revisando = _gerado != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(revisando ? 'Revisar documento' : 'Novo documento'),
        leading: revisando
            ? IconButton(
                tooltip: 'Voltar ao passo 1',
                icon: const Icon(Icons.arrow_back),
                onPressed: _ocupado
                    ? null
                    : () => setState(() => _gerado = null),
              )
            : null,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                revisando ? 'Passo 2 de 2' : 'Passo 1 de 2',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (widget.eleitorId != null && !revisando)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Este documento ficará vinculado ao munícipe.',
                      ),
                    ),
                  if (revisando)
                    OficioPasso2(
                      rotuloTipo: rotuloTipo(_gerado!.tipo),
                      numero: _gerado!.numero,
                      destinatario: _gerado!.destinatarioInstituicao.isNotEmpty
                          ? _gerado!.destinatarioInstituicao
                          : _c.destinatario.text,
                      assunto: _c.assunto.text.trim(),
                      titulo: _titulo,
                      texto: _texto,
                      habilitado: !_ocupado,
                    )
                  else
                    OficioPasso1(
                      c: _c,
                      tipo: _tipo,
                      tipos: tiposCriacao,
                      aoMudarTipo: (v) => setState(() => _tipo = v),
                      tom: _tom,
                      tons: tonsDocumento,
                      aoMudarTom: (v) => setState(() => _tom = v),
                      erros: _erros,
                      habilitado: !_ocupado,
                      comFinalidadeEExtras: true,
                    ),
                ],
              ),
            ),
            OficioRodape(
              erro: _erro,
              filhos: [
                if (revisando)
                  BotoesRevisao(
                    ocupado: _ocupado,
                    aoAbrirPdf: _abrirPdf,
                    aoSalvar: _salvar,
                  )
                else
                  BotaoGerarIa(
                    ocupado: _ocupado,
                    rotulo: _ocupado ? (_fase ?? 'Aguarde...') : 'Gerar com IA',
                    aoTocar: _gerar,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
