import '../data/models/municipio_comparado_model.dart';
import 'comparativo_logica.dart';

/// Totais, placar (municípios vencidos por candidato) e empates.
class ResumoMunicipios {
  final List<int> totais;
  final List<int> placar;
  final int empates;

  const ResumoMunicipios(this.totais, this.placar, this.empates);
}

/// Monta um município a partir de votos brutos (fallback p/ API antiga A×B).
MunicipioComparadoModel montarMunicipio({
  required String id,
  required String nome,
  required List<int> votos,
}) {
  final an = analisarVotos(votos);
  final String rotulo;
  if (an.vencedor != null) {
    rotulo = rotuloCandidato(an.vencedor!);
  } else if (an.temEmpate) {
    rotulo = rotuloEmpate(an.empatados);
  } else {
    rotulo = '';
  }
  return MunicipioComparadoModel(
    idMunicipio: id,
    nome: nome,
    votos: votos,
    total: votos.fold<int>(0, (a, b) => a + b),
    vencedorIdx: an.vencedor,
    empate: an.temEmpate,
    rotuloVencedor: rotulo,
    diferencaLider: an.diferenca.abs(),
  );
}

ResumoMunicipios resumirMunicipios(
  List<MunicipioComparadoModel> municipios,
  int qtd,
) {
  final totais = List<int>.filled(qtd, 0);
  final placar = List<int>.filled(qtd, 0);
  var empates = 0;
  for (final m in municipios) {
    for (var i = 0; i < qtd && i < m.votos.length; i++) {
      totais[i] += m.votos[i];
    }
    final v = m.vencedorIdx;
    if (v != null && v < qtd) placar[v]++;
    if (m.empate) empates++;
  }
  return ResumoMunicipios(totais, placar, empates);
}

/// Chave de ordenação. Colunas: 0 município, 1..qtd candidatos, qtd+1 diferença.
Comparable<dynamic> chaveMunicipioComparado(
  MunicipioComparadoModel m,
  int col,
  int qtd,
) {
  if (col == 0) return m.nome.toLowerCase();
  if (col <= qtd) return col - 1 < m.votos.length ? m.votos[col - 1] : 0;
  return m.diferencaLider;
}

/// Texto do placar: "Municípios vencidos: A 201 · B 88 · Empates: 4".
String textoPlacar(List<int> placar, int empates) =>
    'Municípios vencidos: '
    '${[for (var i = 0; i < placar.length; i++) '${rotuloCandidato(i)} ${placar[i]}'].join(' · ')}'
    ' · Empates: $empates';
