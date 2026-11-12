/// Geometria da grade do Acesso rapido. A ALTURA nunca e' fixa: cada linha
/// tem a altura do proprio conteudo (ver AcessoRapido); aqui so se decide
/// quantas colunas e a largura de cada atalho.
library;

import 'dart:math' as math;

const espacoAcessoRapido = 8.0;
const larguraMaxAtalho = 180.0;
const larguraTelaLarga = 600.0;

class GradeAcessoRapido {
  const GradeAcessoRapido(this.colunas, this.larguraAtalho, this.linhas);
  final int colunas;
  final double larguraAtalho;
  final int linhas;
}

/// [largura] = largura util (ja sem as margens da tela).
/// Estreita (< 600): ate 3 colunas (6 itens = 2 linhas de 3; 4 itens = 2x2).
/// Larga (dobravel aberto): tudo numa linha.
GradeAcessoRapido calcularGrade(double largura, int itens) {
  if (itens <= 0) return const GradeAcessoRapido(1, 0, 0);
  final int colunas;
  if (largura >= larguraTelaLarga) {
    colunas = itens;
  } else if (itens == 4) {
    colunas = 2;
  } else {
    colunas = math.min(itens, 3);
  }
  final bruta = (largura - espacoAcessoRapido * (colunas - 1)) / colunas;
  return GradeAcessoRapido(
    colunas,
    math.min(bruta, larguraMaxAtalho),
    (itens / colunas).ceil(),
  );
}
