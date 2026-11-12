// Paginacao dos destinatarios (logs) da campanha: o polling pede so' o
// resumo e a lista cresce sob demanda. Logica pura, sem Flutter.
import '../data/models/campanha_models.dart';

class EstadoLogs {
  const EstadoLogs(this.itens, {required this.completos});
  final List<LogEnvio> itens;

  /// Nao ha mais o que buscar no servidor.
  final bool completos;
}

/// Aplica uma resposta de logs ([recebidos], pedida com [limite] e
/// [deslocamento]) sobre os [atuais]. [total] e' o total no servidor, quando
/// ele informa. Servidor antigo ignora `logs_limit` e devolve TODOS os logs
/// (mais que [limite]): nesse caso a lista inteira ja' esta' completa.
EstadoLogs aplicarPaginaLogs({
  required List<LogEnvio> atuais,
  required List<LogEnvio> recebidos,
  required int limite,
  required int deslocamento,
  int? total,
}) {
  if (deslocamento == 0 && recebidos.length > limite) {
    return EstadoLogs(recebidos, completos: true);
  }
  final itens = deslocamento == 0
      ? (atuais.length > recebidos.length
            ? [...recebidos, ...atuais.skip(recebidos.length)]
            : recebidos)
      : [...atuais.take(deslocamento), ...recebidos];
  final completos = total != null
      ? itens.length >= total
      : recebidos.length < limite &&
            (deslocamento > 0 || atuais.length <= recebidos.length);
  return EstadoLogs(itens, completos: completos);
}
