// Paginação dos alertas depois de itens saírem da lista por "marcar como lido".
//
// Cada item removido localmente desloca em 1 a posição dos seguintes no
// servidor; pedir `pagina + 1` pularia [removidos] alertas. Repetindo a
// página atual (sem avançar) o trecho deslocado volta e a mesclagem por id
// descarta o que já está na tela.

int paginaParaCarregarMais(int paginaAtual, int removidos) =>
    removidos > 0 ? paginaAtual : paginaAtual + 1;

List<T> mesclarPorId<T>(List<T> atuais, List<T> novos, int Function(T) id) {
  final vistos = atuais.map(id).toSet();
  return [
    ...atuais,
    for (final n in novos)
      if (vistos.add(id(n))) n,
  ];
}
