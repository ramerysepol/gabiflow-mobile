/// Regras puras do arrasto para o Acesso rapido: dado a lista atual, o atalho
/// arrastado e o alvo sob o dedo, decide a nova lista (ou o motivo da recusa).
/// Sem Flutter: tudo testavel em Dart puro.
library;

import 'acesso_rapido_selecao.dart';
import 'arrasto_geometria.dart';

/// Onde o dedo esta, ja traduzido para uma intencao.
sealed class AlvoArrasto {
  const AlvoArrasto();
}

/// O atalho vai ficar na posicao [indice] da lista resultante.
class AlvoLacuna extends AlvoArrasto {
  const AlvoLacuna(this.indice);
  final int indice;
  @override
  bool operator ==(Object other) =>
      other is AlvoLacuna && other.indice == indice;
  @override
  int get hashCode => Object.hash('lacuna', indice);
}

/// Lista cheia: o atalho em [indice] sera trocado pelo arrastado.
class AlvoSubstituir extends AlvoArrasto {
  const AlvoSubstituir(this.indice);
  final int indice;
  @override
  bool operator ==(Object other) =>
      other is AlvoSubstituir && other.indice == indice;
  @override
  int get hashCode => Object.hash('substituir', indice);
}

/// Zona "Remover" (so para atalhos que ja estao no Acesso rapido).
class AlvoRemover extends AlvoArrasto {
  const AlvoRemover();
  @override
  bool operator ==(Object other) => other is AlvoRemover;
  @override
  int get hashCode => 7;
}

/// Lista cheia e o dedo entre atalhos: nao insere, avisa.
class AlvoLimite extends AlvoArrasto {
  const AlvoLimite();
  @override
  bool operator ==(Object other) => other is AlvoLimite;
  @override
  int get hashCode => 11;
}

enum MotivoRecusaArrasto { limite }

const avisoLimiteArrasto =
    'Limite de $limiteAcessoRapido atalhos — solte sobre um atalho para '
    'substituir';

class ResultadoArrasto {
  const ResultadoArrasto(this.ids, {required this.mudou, this.recusa});
  final List<String> ids;
  final bool mudou;
  final MotivoRecusaArrasto? recusa;
}

bool _igual(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Move (ou insere) [id] para a posicao final [indice].
List<String> _colocarEm(List<String> ids, String id, int indice) {
  final sem = removerAtalho(ids, id);
  return [...sem]..insert(indice.clamp(0, sem.length), id);
}

/// Resultado de soltar [id] sobre [alvo]. `alvo == null` = fora de tudo:
/// cancela sem alterar nada. Nunca passa de [limiteAcessoRapido].
ResultadoArrasto aplicarSoltar(List<String> ids, String id, AlvoArrasto? alvo) {
  ResultadoArrasto sem() => ResultadoArrasto(ids, mudou: false);
  final presente = ids.contains(id);
  switch (alvo) {
    case null:
      return sem();
    case AlvoRemover():
      if (!presente) return sem();
      return ResultadoArrasto(removerAtalho(ids, id), mudou: true);
    case AlvoLimite():
      return presente
          ? sem()
          : ResultadoArrasto(
              ids,
              mudou: false,
              recusa: MotivoRecusaArrasto.limite,
            );
    case AlvoLacuna(:final indice):
      if (!presente && atingiuLimite(ids)) {
        return ResultadoArrasto(
          ids,
          mudou: false,
          recusa: MotivoRecusaArrasto.limite,
        );
      }
      final novo = _colocarEm(ids, id, indice);
      return ResultadoArrasto(novo, mudou: !_igual(novo, ids));
    case AlvoSubstituir(:final indice):
      if (presente) {
        final novo = _colocarEm(ids, id, indice);
        return ResultadoArrasto(novo, mudou: !_igual(novo, ids));
      }
      if (indice < 0 || indice >= ids.length) return sem();
      final novo = [...ids]..[indice] = id;
      return ResultadoArrasto(novo, mudou: true);
  }
}

/// Quantas posicoes a grade mostra durante o arrasto de [id] (inclui a vaga
/// aberta para um atalho novo, enquanto houver espaco).
int quantidadeSlots(List<String> ids, String id) =>
    ids.contains(id) || atingiuLimite(ids) ? ids.length : ids.length + 1;

/// O que a grade desenha durante o arrasto.
class PreviaGrade {
  const PreviaGrade(this.ids, {this.indiceVaga, this.indiceSubstituir});

  /// Ordem exibida (ja com os demais abrindo espaco).
  final List<String> ids;

  /// Posicao da vaga/marcador onde o atalho vai cair.
  final int? indiceVaga;

  /// Atalho destacado como "substituir".
  final int? indiceSubstituir;
}

PreviaGrade previaDaGrade(List<String> ids, String id, AlvoArrasto? alvo) {
  final presente = ids.contains(id);
  if (alvo is AlvoLacuna && (presente || !atingiuLimite(ids))) {
    final novo = _colocarEm(ids, id, alvo.indice);
    return PreviaGrade(novo, indiceVaga: novo.indexOf(id));
  }
  if (alvo is AlvoSubstituir && presente) {
    final novo = _colocarEm(ids, id, alvo.indice);
    return PreviaGrade(novo, indiceVaga: novo.indexOf(id));
  }
  if (alvo is AlvoSubstituir && !presente) {
    return PreviaGrade(ids, indiceSubstituir: alvo.indice);
  }
  // Sem alvo valido: o atalho "levantado" segue marcado onde estava.
  return PreviaGrade(ids, indiceVaga: presente ? ids.indexOf(id) : null);
}

/// Junta o que o dedo esta tocando em uma intencao.
/// [acerto] = posicao na grade (nulo = fora dela).
AlvoArrasto? decidirAlvo({
  required List<String> ids,
  required String id,
  required bool podeRemover,
  required bool sobreRemover,
  required AcertoGrade? acerto,
}) {
  if (podeRemover && sobreRemover) return const AlvoRemover();
  if (acerto == null) return null;
  if (ids.contains(id) || !atingiuLimite(ids)) {
    return AlvoLacuna(acerto.indice);
  }
  return acerto.sobreCartao
      ? AlvoSubstituir(acerto.indice)
      : const AlvoLimite();
}
