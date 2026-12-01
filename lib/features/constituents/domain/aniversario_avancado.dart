/// Validação do campo "Aniversário (dia/mês)" do filtro avançado — a mesma
/// regra do servidor (lib/constituents/filtro-aniversario-avancado.ts): dia
/// que não existe é recusado, 29/02 é aceito, o intervalo precisa das duas
/// pontas. Lógica pura, coberta por teste.
library;

import 'aniversario_filtro.dart';
import 'filtro_avancado.dart';

const _semAsDuas = 'Informe as duas datas do intervalo (de e até).';

/// Erro da condição de aniversário; nulo se está certa ou não é aniversário.
String? erroCondicaoAniversario(FiltroAvancado f) {
  if (f.campo != campoAniversario || f.semValor) return null;
  if (f.operador == 'between') {
    if (f.valor.split(separadorIntervalo).length != 2) return _semAsDuas;
    final (de, ate) = separarIntervalo(f.valor);
    if (de.isEmpty || ate.isEmpty) return _semAsDuas;
    final erro = erroCampoDiaMes(de) ?? erroCampoDiaMes(ate);
    return erro == null ? null : 'Aniversário: $erro';
  }
  final t = f.valor.trim();
  if (t.isEmpty) return 'Informe o dia e o mês (ex.: 12/11).';
  return erroCampoDiaMes(t);
}

/// Primeiro erro entre as condições que seriam aplicadas (as válidas).
String? primeiroErroAniversario(List<FiltroAvancado> filtros) {
  for (final f in filtros.where((f) => f.valido)) {
    final erro = erroCondicaoAniversario(f);
    if (erro != null) return erro;
  }
  return null;
}
