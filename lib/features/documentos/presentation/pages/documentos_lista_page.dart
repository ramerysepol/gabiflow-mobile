import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/modulos.dart';
import '../../../../core/auth/permissoes.dart';
import '../../../electoral_data/presentation/widgets/pdf_acao_button.dart';
import '../../../demands/presentation/providers/documentos_providers.dart';
import '../../data/documento_modelos.dart';
import '../../domain/documento_filtro.dart';
import '../providers/documentos_geral_providers.dart';
import '../widgets/cartao_documento.dart';
import '../widgets/documentos_filtros_barra.dart';

/// Lista geral de documentos do gabinete (/home/documentos).
class DocumentosListaPage extends ConsumerStatefulWidget {
  const DocumentosListaPage({super.key});

  @override
  ConsumerState<DocumentosListaPage> createState() => _State();
}

class _State extends ConsumerState<DocumentosListaPage> {
  final _busca = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;
  FiltroDocumentos _f = const FiltroDocumentos();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) _mais();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _busca.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Chave do servidor: o período é aplicado só na tela.
  FiltroDocumentos get _chave => _f.copyWith(periodo: PeriodoDocumento.todos);

  void _mais() =>
      ref.read(listaDocumentosProvider(_chave).notifier).carregarMais();

  void _aoBuscar(String v) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _f = _f.copyWith(busca: v));
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(moduloHabilitadoProvider(Modulos.documentos)) ||
        !ref.watch(temPermissaoProvider(Permissoes.documentosListar))) {
      return const SemPermissao(titulo: 'Documentos');
    }
    final lista = ref.watch(listaDocumentosProvider(_chave));
    final itens = filtrarPorPeriodo<DocumentoLinha>(
      lista.itens,
      _f.periodo,
      (d) => d.criadoEm,
    );
    // Com período ativo e poucos itens visíveis, busca mais páginas sozinha.
    if (_f.periodo != PeriodoDocumento.todos &&
        itens.length < 8 &&
        lista.temMais &&
        !lista.carregandoMais &&
        !lista.carregando) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _mais();
      });
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Documentos')),
      floatingActionButton: SePodeVer(
        permissao: Permissoes.documentosCriar,
        child: FloatingActionButton.extended(
          onPressed: () => context.push('/home/documentos/novo'),
          icon: const Icon(Icons.add),
          label: const Text('Novo documento'),
        ),
      ),
      body: Column(
        children: [
          DocumentosFiltrosBarra(
            busca: _busca,
            aoBuscar: _aoBuscar,
            filtro: _f,
            aoMudar: (f) => setState(() => _f = f),
          ),
          Expanded(child: _corpo(lista, itens)),
        ],
      ),
    );
  }

  Widget _corpo(ListaDocumentos lista, List<DocumentoLinha> itens) {
    final notifier = ref.read(listaDocumentosProvider(_chave).notifier);
    if (lista.carregando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (lista.erro != null && lista.itens.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(lista.erro!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: notifier.recarregar,
                child: const Text('Tentar de novo'),
              ),
            ],
          ),
        ),
      );
    }
    if (itens.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _f.temFiltro
                ? 'Nenhum documento com esses filtros.'
                : 'Nenhum documento ainda.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: notifier.recarregar,
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: itens.length + (lista.carregandoMais ? 1 : 0),
        itemBuilder: (_, i) {
          if (i >= itens.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final d = itens[i];
          return CartaoDocumento(
            doc: d,
            aoAbrir: () => context.push('/home/documentos/${d.id}'),
            trailing: PdfAcaoButton(
              tooltip: 'Abrir PDF',
              nomeArquivo: 'documento-${d.id}.pdf',
              gerar: () =>
                  ref.read(documentosDataSourceProvider).baixarPdf(d.id),
            ),
          );
        },
      ),
    );
  }
}
