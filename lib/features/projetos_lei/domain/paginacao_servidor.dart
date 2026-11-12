// Paginação devolvida por GET /api/ai/projetos-lei/save: `pagination:
// { total, page, limit, offset, hasMore }`. Servidor antigo não manda o bloco
// (nulo) e a rolagem cai na detecção por página curta/repetida.
import '../../ideias/domain/lista_paginada.dart';

class PaginacaoServidor {
  const PaginacaoServidor({required this.total, required this.temMais});
  final int total;
  final bool temMais;

  static PaginacaoServidor? fromBody(dynamic corpo) {
    if (corpo is! Map) return null;
    final p = corpo['pagination'];
    if (p is! Map || p['hasMore'] is! bool) return null;
    final t = p['total'];
    return PaginacaoServidor(
      total: t is num ? t.toInt() : int.tryParse('$t') ?? 0,
      temMais: p['hasMore'] as bool,
    );
  }
}

ListaPaginada<T> primeiraPaginaProjetos<T>(
  List<T> itens,
  PaginacaoServidor? p,
  int limite,
) => p == null
    ? ListaPaginada.primeira(itens, limite)
    : ListaPaginada(itens, fim: !p.temMais);

ListaPaginada<T> anexarPaginaProjetos<T>(
  ListaPaginada<T> atual,
  List<T> pagina,
  PaginacaoServidor? p,
  int limite,
  Object Function(T) chave,
) {
  final base = atual.anexar(pagina, limite, chave);
  if (p == null) return base;
  // O servidor manda: só para quando não há mais, ou a página não trouxe nada novo.
  final semNovos = base.itens.length == atual.itens.length;
  return ListaPaginada(
    base.itens,
    proxima: base.proxima,
    fim: !p.temMais || semNovos || base.itens.length >= p.total,
  );
}
