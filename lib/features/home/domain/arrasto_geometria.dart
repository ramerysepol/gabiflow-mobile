/// Geometria do arrasto: em que posicao da grade do Acesso rapido o dedo esta
/// (inclusive com a ultima linha incompleta centralizada) e a velocidade da
/// rolagem automatica perto das bordas. Dart puro.
library;

import 'dart:math' as math;

import 'acesso_rapido_layout.dart';

class AcertoGrade {
  const AcertoGrade(this.indice, {required this.sobreCartao});

  /// Posicao (0-based) da celula mais proxima do dedo.
  final int indice;

  /// True quando o dedo esta DENTRO do cartao (e nao no espaco entre eles).
  final bool sobreCartao;

  @override
  bool operator ==(Object other) =>
      other is AcertoGrade &&
      other.indice == indice &&
      other.sobreCartao == sobreCartao;
  @override
  int get hashCode => Object.hash(indice, sobreCartao);
  @override
  String toString() => 'AcertoGrade($indice, sobre=$sobreCartao)';
}

const margemSuperiorArrasto = 24.0;
const margemInferiorArrasto = 16.0;
const margemLateralArrasto = 16.0;

/// [x]/[y] relativos ao canto superior esquerdo da grade; [largura] = largura
/// da grade; [slots] = celulas desenhadas; [alturaLinha] = altura de uma linha.
/// Retorna `null` quando o dedo esta fora da grade (alem das margens).
AcertoGrade? acertarSlot({
  required double x,
  required double y,
  required double largura,
  required int slots,
  required double alturaLinha,
}) {
  if (largura <= 0 || alturaLinha <= 0) return null;
  if (x < -margemLateralArrasto || x > largura + margemLateralArrasto) {
    return null;
  }
  if (slots <= 0) {
    final ok =
        y >= -margemSuperiorArrasto && y <= alturaLinha + margemInferiorArrasto;
    return ok ? const AcertoGrade(0, sobreCartao: true) : null;
  }
  final g = calcularGrade(largura, slots);
  final passoV = alturaLinha + espacoAcessoRapido;
  final altura = g.linhas * alturaLinha + (g.linhas - 1) * espacoAcessoRapido;
  if (y < -margemSuperiorArrasto || y > altura + margemInferiorArrasto) {
    return null;
  }
  final dentroY = y >= 0 && y <= altura;
  final yc = y.clamp(0.0, altura);
  final linha = math.min(g.linhas - 1, (yc / passoV).floor());
  final sobreY = dentroY && (yc - linha * passoV) <= alturaLinha;

  final naLinha = math.min(g.colunas, slots - linha * g.colunas);
  final larguraLinha =
      naLinha * g.larguraAtalho + (naLinha - 1) * espacoAcessoRapido;
  final inicio = (largura - larguraLinha) / 2; // linha incompleta centralizada
  final rel = x - inicio;
  final passoH = g.larguraAtalho + espacoAcessoRapido;
  final coluna = (rel / passoH).floor().clamp(0, naLinha - 1);
  final sobreX =
      rel >= 0 &&
      rel <= larguraLinha &&
      (rel - coluna * passoH) <= g.larguraAtalho;
  return AcertoGrade(linha * g.colunas + coluna, sobreCartao: sobreY && sobreX);
}

const zonaRolagemAutomatica = 88.0;
const velocidadeMaximaRolagem = 900.0;

/// Velocidade (px/s) da rolagem automatica: negativa = para cima. Zero longe
/// das bordas; cresce linearmente ate o maximo na propria borda (ou alem).
double velocidadeRolagem({
  required double y,
  required double topo,
  required double base,
  double zona = zonaRolagemAutomatica,
  double maxima = velocidadeMaximaRolagem,
}) {
  final doTopo = y - topo;
  final daBase = base - y;
  double fator(double d) => (1 - d.clamp(0.0, zona) / zona);
  if (doTopo < zona && doTopo <= daBase) return -maxima * fator(doTopo);
  if (daBase < zona) return maxima * fator(daBase);
  return 0;
}
