import '../data/models/lancamento_models.dart';
import 'status_logica.dart';

enum AcaoMassa { pagar, cancelar }

/// Lancamentos da selecao que a acao realmente afeta: "pagar" so os previstos;
/// "cancelar" so os ainda nao cancelados.
List<LancamentoResumo> alvosAcaoMassa(
  AcaoMassa acao,
  List<LancamentoResumo> selecionados,
) => switch (acao) {
  AcaoMassa.pagar =>
    selecionados
        .where((l) => l.status == 'previsto' && l.tipo != 'estorno')
        .toList(),
  AcaoMassa.cancelar =>
    selecionados.where((l) => l.status != 'cancelado').toList(),
};

String perguntaAcaoMassa(AcaoMassa acao, int n) => switch (acao) {
  AcaoMassa.pagar =>
    'Marcar $n lançamento(s) previsto(s) como pago/recebido com a data de hoje?',
  AcaoMassa.cancelar =>
    'Cancelar $n lançamento(s)? Eles deixam de contar no saldo.',
};

/// Status e motivo que a acao aplica a [l].
({String status, String? motivo}) statusDaAcaoMassa(
  AcaoMassa acao,
  LancamentoResumo l,
) => acao == AcaoMassa.pagar
    ? (status: statusRealizado(l.tipo), motivo: null)
    : (status: 'cancelado', motivo: 'Cancelado em massa');
