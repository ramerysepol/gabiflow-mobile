import '../data/models/comparativo_bairro_model.dart';

/// Resultado da análise de uma linha de votos (espelha `analisarVotos`
/// de lib/eleitoral/comparar-candidatos.ts da web).
class AnaliseVotos {
  /// Índice do vencedor; null em empate (ou todos zerados).
  final int? vencedor;

  /// 2 candidatos: A − B (assinada). 3+: vantagem do líder sobre o 2º (>= 0).
  final int diferenca;

  /// Índices empatados na liderança (máximo > 0); vazio se há vencedor.
  final List<int> empatados;

  const AnaliseVotos(this.vencedor, this.diferenca, this.empatados);

  bool get temEmpate => empatados.length > 1;
}

AnaliseVotos analisarVotos(List<int> votos) {
  var maximo = 0;
  for (final v in votos) {
    if (v > maximo) maximo = v;
  }
  final empatados = maximo > 0
      ? [
          for (var i = 0; i < votos.length; i++)
            if (votos[i] == maximo) i,
        ]
      : <int>[];
  final haEmpate = empatados.length > 1;
  if (votos.length <= 2) {
    final a = votos.isNotEmpty ? votos[0] : 0;
    final b = votos.length > 1 ? votos[1] : 0;
    final d = a - b;
    return AnaliseVotos(
      d > 0 ? 0 : (d < 0 ? 1 : null),
      d,
      haEmpate ? empatados : const [],
    );
  }
  final ordem = [for (var i = 0; i < votos.length; i++) (votos[i], i)]
    ..sort((x, y) => y.$1.compareTo(x.$1));
  final margem = ordem[0].$1 - ordem[1].$1;
  return AnaliseVotos(
    margem > 0 ? ordem[0].$2 : null,
    margem,
    haEmpate ? empatados : const [],
  );
}

/// 0 -> "A", 1 -> "B", 2 -> "C", 3 -> "D".
String rotuloCandidato(int indice) => String.fromCharCode(65 + indice);

/// "Empate B/C".
String rotuloEmpate(List<int> empatados) =>
    'Empate ${empatados.map(rotuloCandidato).join('/')}';

/// Seções de uma zona com totais (espelha `agruparPorZona` da web).
class ZonaSecoes {
  final String zona;
  final List<SecaoComparativoItem> secoes;
  final int votosA;
  final int votosB;
  final int soA;
  final int soB;
  final int ambos;
  final int nenhum;

  const ZonaSecoes({
    required this.zona,
    required this.secoes,
    required this.votosA,
    required this.votosB,
    required this.soA,
    required this.soB,
    required this.ambos,
    required this.nenhum,
  });

  int get qtdSecoes => secoes.length;
  int get diferenca => votosA - votosB;
}

int _numeroZona(String zona) => int.tryParse(zona) ?? 1 << 52;

/// Agrupa por zona; ordena por votos (A+B) desc e, em empate, pelo nº da zona.
List<ZonaSecoes> agruparPorZona(List<SecaoComparativoItem> secoes) {
  final mapa = <String, List<SecaoComparativoItem>>{};
  for (final s in secoes) {
    mapa.putIfAbsent(s.zona, () => []).add(s);
  }
  final zonas = mapa.entries.map((e) {
    var votosA = 0, votosB = 0, soA = 0, soB = 0, ambos = 0, nenhum = 0;
    for (final s in e.value) {
      votosA += s.votosA;
      votosB += s.votosB;
      final temA = s.votosA > 0, temB = s.votosB > 0;
      if (temA && temB) {
        ambos++;
      } else if (temA) {
        soA++;
      } else if (temB) {
        soB++;
      } else {
        nenhum++;
      }
    }
    return ZonaSecoes(
      zona: e.key,
      secoes: e.value,
      votosA: votosA,
      votosB: votosB,
      soA: soA,
      soB: soB,
      ambos: ambos,
      nenhum: nenhum,
    );
  }).toList();
  zonas.sort((a, b) {
    final r = (b.votosA + b.votosB).compareTo(a.votosA + a.votosB);
    return r != 0 ? r : _numeroZona(a.zona).compareTo(_numeroZona(b.zona));
  });
  return zonas;
}

int contarZonas(List<SecaoComparativoItem> secoes) =>
    secoes.map((s) => s.zona).toSet().length;
