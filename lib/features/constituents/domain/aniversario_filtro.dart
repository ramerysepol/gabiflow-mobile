/// Regras puras do filtro de aniversário da lista de munícipes: rótulo do
/// chip, descrição do período e validação dos campos dd/MM. Coberto por teste.
library;

import '../data/models/constituent_filters.dart';
import 'filtros_query.dart';

/// Há algum filtro de aniversário ligado (atalho hoje/mês, dia ou período)?
bool temFiltroAniversario(ConstituentFilters f) =>
    f.aniversariantes != null || f.temAniversarioPorData;

/// "hoje", "este mês", "12/11" ou "01/11 a 30/11". Nulo sem filtro.
String? descricaoAniversario(ConstituentFilters f) {
  if (f.aniversariantes == 'hoje') return 'hoje';
  if (f.aniversariantes == 'mes') return 'este mês';
  if (f.aniversariantes != null) return 'no período';
  if (f.temAniversarioPorData) {
    return f.modoAniversario == ModoAniversario.dia
        ? f.aniversarioDia
        : '${f.aniversarioDe} a ${f.aniversarioAte}';
  }
  return null;
}

/// Texto do chip único de aniversário na barra de filtros.
String rotuloChipAniversario(ConstituentFilters f) {
  final d = descricaoAniversario(f);
  return d == null ? 'Aniversariantes' : 'Aniversário: $d';
}

/// Título da lista vazia quando o filtro de aniversário não achou ninguém.
String tituloSemAniversariantes(ConstituentFilters f) {
  if (f.aniversariantes == 'hoje') return 'Nenhum aniversariante hoje';
  if (f.aniversariantes == 'mes') return 'Nenhum aniversariante neste mês';
  if (f.aniversariantes == null && f.temAniversarioPorData) {
    return f.modoAniversario == ModoAniversario.dia
        ? 'Nenhum aniversariante em ${f.aniversarioDia}'
        : 'Nenhum aniversariante entre ${f.aniversarioDe} e ${f.aniversarioAte}';
  }
  return 'Nenhum aniversariante no período';
}

/// Remove só o filtro de aniversário, preservando os demais.
ConstituentFilters semAniversario(ConstituentFilters f) => f.copyWith(
  aniversariantes: null,
  modoAniversario: ModoAniversario.nenhum,
  aniversarioDia: null,
  aniversarioDe: null,
  aniversarioAte: null,
);

/// Resultado da validação: ou o filtro normalizado ou a mensagem de erro.
class ResultadoAniversario {
  const ResultadoAniversario.ok(ConstituentFilters this.filtros) : erro = null;
  const ResultadoAniversario.erro(String this.erro) : filtros = null;

  final ConstituentFilters? filtros;
  final String? erro;
}

/// Mensagem do dia/mês digitado; nulo quando está vazio ou certo.
String? erroCampoDiaMes(String texto) {
  final t = texto.trim();
  if (t.isEmpty || normalizarDiaMes(t) != null) return null;
  final formatoOk = RegExp(r'^\d{1,2}\s*/\s*\d{1,2}$|^\d{4}$').hasMatch(t);
  return formatoOk
      ? 'A data $t não existe. Confira o dia e o mês.'
      : 'Use o formato dd/MM (ex.: 15/03).';
}

/// Valida os campos digitados conforme o modo escolhido em [f] e devolve o
/// filtro com as datas normalizadas (dd/MM). Com [exigirPreenchido], campo
/// vazio no modo "dia" ou "período" é erro (folha de aniversário); sem ele, é
/// só ignorado (folha de filtros geral).
ResultadoAniversario validarAniversario(
  ConstituentFilters f, {
  required String dia,
  required String de,
  required String ate,
  bool exigirPreenchido = false,
}) {
  if (f.modoAniversario == ModoAniversario.dia) {
    final erro = erroCampoDiaMes(dia);
    if (erro != null) return ResultadoAniversario.erro(erro);
    final d = normalizarDiaMes(dia);
    if (d == null && exigirPreenchido) {
      return const ResultadoAniversario.erro(
        'Informe o dia e o mês (ex.: 12/11).',
      );
    }
    return ResultadoAniversario.ok(
      f.copyWith(aniversarioDia: d, aniversariantes: null),
    );
  }
  if (f.modoAniversario == ModoAniversario.intervalo) {
    final erro = erroCampoDiaMes(de) ?? erroCampoDiaMes(ate);
    if (erro != null) return ResultadoAniversario.erro(erro);
    final d1 = normalizarDiaMes(de);
    final d2 = normalizarDiaMes(ate);
    if ((d1 == null) != (d2 == null) || (exigirPreenchido && d1 == null)) {
      return const ResultadoAniversario.erro(
        'Informe as duas datas do período (de e até).',
      );
    }
    return ResultadoAniversario.ok(
      f.copyWith(aniversarioDe: d1, aniversarioAte: d2, aniversariantes: null),
    );
  }
  return ResultadoAniversario.ok(f);
}
