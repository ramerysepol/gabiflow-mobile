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
import '../widgets/documento_form_campos.dart';
import '../widgets/documento_revisao.dart';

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
  final _c = ControladoresDocumento();
  final _titulo = TextEditingController();
  final _texto = TextEditingController();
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
    destinatarioInstituicao: _c.instituicao.text,
    tratamento: _c.tratamento.text,
    finalidade: _c.finalidade.text,
    prazo: _c.prazo.text,
    tom: _tom,
    detalhes: _c.detalhes.text,
    informacoesExtras: _c.extras.text,
  );

  /// Como a web: corrige português dos campos curtos antes de gerar. Falha
  /// aqui nunca impede a geração.
  Future<void> _corrigirCampos() async {
    final ds = ref.read(documentosGeralDataSourceProvider);
    for (final ctl in [_c.assunto, _c.nome, _c.cargo, _c.instituicao]) {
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
      _texto.text = g.conteudo;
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

  Future<void> _salvar() async {
    final g = _gerado!;
    if (_texto.text.trim().isEmpty) {
      setState(() => _erro = 'O texto do documento não pode ficar vazio.');
      return;
    }
    setState(() {
      _ocupado = true;
      _fase = 'Salvando...';
      _erro = null;
    });
    try {
      final s = await ref
          .read(documentosDataSourceProvider)
          .salvar(
            corpoSalvarAvulso(
              tipo: g.tipo,
              titulo: _titulo.text,
              assunto: _c.assunto.text,
              conteudo: _texto.text,
              // O HTML gerado traz o texto original; ao editar, o servidor deve
              // usar o texto revisado, então segue o HTML dos parágrafos.
              html: _texto.text == g.conteudo
                  ? g.html
                  : htmlDeTexto(_texto.text),
              numero: g.numero,
              destinatario: _c.nome.text,
              instituicao: _c.instituicao.text,
              eleitorId: widget.eleitorId,
              demandaId: widget.demandaId,
            ),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Documento salvo.')));
      context.pushReplacement('/home/documentos/${s.id}');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _ocupado = false;
        _erro = mensagemDoErro(e);
      });
    }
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
                icon: const Icon(Icons.arrow_back),
                onPressed: _ocupado
                    ? null
                    : () => setState(() => _gerado = null),
              )
            : null,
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
                    DocumentoRevisao(
                      titulo: _titulo,
                      texto: _texto,
                      numero: _gerado!.numero,
                    )
                  else
                    DocumentoFormCampos(
                      c: _c,
                      tipo: _tipo,
                      tom: _tom,
                      erros: _erros,
                      aoMudarTipo: (v) => setState(() => _tipo = v),
                      aoMudarTom: (v) => setState(() => _tom = v),
                    ),
                  if (_erro != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _erro!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _ocupado ? null : (revisando ? _salvar : _gerar),
                  icon: _ocupado
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          revisando ? Icons.save_outlined : Icons.auto_awesome,
                        ),
                  label: Text(
                    _ocupado
                        ? (_fase ?? 'Aguarde...')
                        : (revisando ? 'Salvar documento' : 'Gerar com IA'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
