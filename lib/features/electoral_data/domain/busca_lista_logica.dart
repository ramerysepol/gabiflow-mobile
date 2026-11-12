import '../../../core/utils/texto.dart';

/// Filtra [itens] pelo nome (sem acento, sem caixa). Busca vazia devolve tudo.
List<T> filtrarPorNome<T>(
  List<T> itens,
  String busca,
  Iterable<String> Function(T) textos,
) {
  final q = semAcento(busca.trim());
  if (q.isEmpty) return itens;
  return itens
      .where((i) => textos(i).any((t) => semAcento(t).contains(q)))
      .toList();
}

/// Cabeçalho "N de total" das listas completas.
String rotuloContagem(int exibidos, int total) {
  final t = total < exibidos ? exibidos : total;
  return '$exibidos de $t';
}
