import '../data/models/estatisticas_model.dart';

/// Lógica pura da lista de partidos — porte de analise/partidos-view.tsx.

enum OrdemPartido { votos, candidatos, eleitos, taxa, sigla }

/// Taxa de eleição em % inteiro (eleitos / candidatos), como na web.
int taxaEleicaoPartido(PartidoRankingItem p) =>
    p.candidatos > 0 ? ((p.eleitos / p.candidatos) * 100).round() : 0;

/// Desempenho textual: >=50 Excelente, >=30 Bom, senão Regular.
String desempenhoPartido(int taxa) {
  if (taxa >= 50) return 'Excelente';
  if (taxa >= 30) return 'Bom';
  return 'Regular';
}

String _semAcento(String s) {
  const de = 'àáâãäçèéêëìíîïñòóôõöùúûüÀÁÂÃÄÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜ';
  const para = 'aaaaaceeeeiiiinooooouuuuAAAAACEEEEIIIINOOOOOUUUU';
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    final i = de.indexOf(c);
    b.write(i >= 0 ? para[i] : c);
  }
  return b.toString().toLowerCase();
}

/// Filtra por sigla (sem acento) e ordena. Sigla ordena crescente; as
/// demais, decrescente.
List<PartidoRankingItem> filtrarOrdenarPartidos(
  List<PartidoRankingItem> todos, {
  String busca = '',
  OrdemPartido ordem = OrdemPartido.votos,
}) {
  final q = _semAcento(busca.trim());
  final lista = todos
      .where((p) => p.sigla.isNotEmpty && _semAcento(p.sigla).contains(q))
      .toList();
  int cmp(PartidoRankingItem a, PartidoRankingItem b) => switch (ordem) {
    OrdemPartido.votos => b.votos.compareTo(a.votos),
    OrdemPartido.candidatos => b.candidatos.compareTo(a.candidatos),
    OrdemPartido.eleitos => b.eleitos.compareTo(a.eleitos),
    OrdemPartido.taxa => taxaEleicaoPartido(b).compareTo(taxaEleicaoPartido(a)),
    OrdemPartido.sigla => a.sigla.compareTo(b.sigla),
  };
  lista.sort(cmp);
  return lista;
}
