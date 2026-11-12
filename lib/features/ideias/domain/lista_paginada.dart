// Lista paginada por `page`/`limit` (rolagem infinita). Pura e testável.
// Para quando a página vem menor que o limite ou só com itens já carregados
// (servidor que ainda ignora `page` devolve sempre a primeira página).

class ListaPaginada<T> {
  const ListaPaginada(this.itens, {this.proxima = 2, this.fim = false});

  final List<T> itens;
  final int proxima;
  final bool fim;

  factory ListaPaginada.primeira(List<T> pagina, int limite) =>
      ListaPaginada(pagina, fim: pagina.length < limite);

  ListaPaginada<T> anexar(
    List<T> pagina,
    int limite,
    Object Function(T) chave,
  ) {
    final vistas = itens.map(chave).toSet();
    final novos = <T>[];
    for (final e in pagina) {
      if (vistas.add(chave(e))) novos.add(e);
    }
    return ListaPaginada(
      [...itens, ...novos],
      proxima: proxima + 1,
      fim: pagina.length < limite || novos.isEmpty,
    );
  }
}
