import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/mensagem_erro.dart';
import '../../data/documento_modelos.dart';
import '../../data/documentos_geral_datasource.dart';
import '../../domain/documento_filtro.dart';

final documentosGeralDataSourceProvider = Provider<DocumentosGeralDataSource>(
  (ref) => DocumentosGeralDataSource(ref.watch(apiClientProvider)),
);

/// Estado da lista paginada.
class ListaDocumentos {
  const ListaDocumentos({
    this.itens = const [],
    this.temMais = false,
    this.carregando = true,
    this.carregandoMais = false,
    this.erro,
    this.pagina = 1,
  });

  final List<DocumentoLinha> itens;
  final bool temMais, carregando, carregandoMais;
  final String? erro;
  final int pagina;

  ListaDocumentos copyWith({
    List<DocumentoLinha>? itens,
    bool? temMais,
    bool? carregando,
    bool? carregandoMais,
    Object? erro = _n,
    int? pagina,
  }) => ListaDocumentos(
    itens: itens ?? this.itens,
    temMais: temMais ?? this.temMais,
    carregando: carregando ?? this.carregando,
    carregandoMais: carregandoMais ?? this.carregandoMais,
    erro: identical(erro, _n) ? this.erro : erro as String?,
    pagina: pagina ?? this.pagina,
  );
}

const Object _n = Object();

/// Carrega páginas da lista. O filtro de período não entra aqui (é aplicado
/// na tela sobre o que já veio), então a chave deve ter `periodo: todos`.
class ListaDocumentosNotifier extends StateNotifier<ListaDocumentos> {
  ListaDocumentosNotifier(this._ds, this._f) : super(const ListaDocumentos()) {
    recarregar();
  }

  final DocumentosGeralDataSource _ds;
  final FiltroDocumentos _f;

  Future<PaginaDocumentos> _buscar(int pagina) => _ds.listar(
    pagina: pagina,
    busca: _f.busca,
    tipo: _f.tipo,
    demandaId: _f.demandaId,
    eleitorId: _f.eleitorId,
  );

  Future<void> recarregar() async {
    state = state.copyWith(carregando: true, erro: null);
    try {
      final p = await _buscar(1);
      if (!mounted) return;
      state = ListaDocumentos(
        itens: p.itens,
        temMais: p.temMais,
        carregando: false,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(carregando: false, erro: mensagemDoErro(e));
    }
  }

  Future<void> carregarMais() async {
    if (state.carregando || state.carregandoMais || !state.temMais) return;
    state = state.copyWith(carregandoMais: true);
    try {
      final prox = state.pagina + 1;
      final p = await _buscar(prox);
      if (!mounted) return;
      final ids = state.itens.map((d) => d.id).toSet();
      state = state.copyWith(
        itens: [...state.itens, ...p.itens.where((d) => !ids.contains(d.id))],
        temMais: p.temMais,
        carregandoMais: false,
        pagina: prox,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(carregandoMais: false, erro: mensagemDoErro(e));
    }
  }
}

final listaDocumentosProvider = StateNotifierProvider.autoDispose
    .family<ListaDocumentosNotifier, ListaDocumentos, FiltroDocumentos>(
      (ref, f) => ListaDocumentosNotifier(
        ref.watch(documentosGeralDataSourceProvider),
        f,
      ),
    );

final detalheDocumentoProvider = FutureProvider.autoDispose
    .family<DocumentoDetalhe, int>(
      (ref, id) => ref.watch(documentosGeralDataSourceProvider).detalhe(id),
    );
