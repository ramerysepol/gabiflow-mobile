// Regras de mudança de status da destinação (espelham transicaoPermitida em
// lib/emendas/validacao.ts e statusAlcancaveis em lib/emendas-ui/formatacao.ts).

import 'emendas_vocabulario.dart';

class OpcaoStatus {
  final String status;
  final bool retrocesso;
  const OpcaoStatus(this.status, {this.retrocesso = false});
}

class ResultadoTransicao {
  final bool permitida;
  final bool retrocesso;
  final String? motivo;
  const ResultadoTransicao(this.permitida, this.retrocesso, [this.motivo]);
}

ResultadoTransicao transicaoPermitida(String de, String para) {
  if (de == para) {
    return const ResultadoTransicao(
      false,
      false,
      'A destinação já está neste status',
    );
  }
  if (para == 'cancelada') {
    if (statusFinais.contains(de)) {
      return const ResultadoTransicao(
        false,
        false,
        'Destinação executada não pode ser cancelada',
      );
    }
    return const ResultadoTransicao(true, false);
  }
  if (de == 'cancelada') {
    if (para == 'solicitada') return const ResultadoTransicao(true, true);
    return const ResultadoTransicao(
      false,
      false,
      'Destinação cancelada só pode ser reativada como "Solicitada"',
    );
  }
  final iDe = ordemStatus.indexOf(de);
  final iPara = ordemStatus.indexOf(para);
  if (iDe < 0 || iPara < 0) {
    return const ResultadoTransicao(false, false, 'Status inválido');
  }
  if (iPara == iDe + 1) return const ResultadoTransicao(true, false);
  if (iPara == iDe - 1) return const ResultadoTransicao(true, true);
  return const ResultadoTransicao(
    false,
    false,
    'Avance ou volte um passo por vez',
  );
}

/// Destinos possíveis a partir de [atual]: próximo, anterior e cancelar.
List<OpcaoStatus> statusAlcancaveis(String atual) {
  if (atual == 'cancelada') {
    return const [OpcaoStatus('solicitada', retrocesso: true)];
  }
  final i = ordemStatus.indexOf(atual);
  final lista = <OpcaoStatus>[];
  if (i >= 0 && i < ordemStatus.length - 1) {
    lista.add(OpcaoStatus(ordemStatus[i + 1]));
  }
  if (i > 0) lista.add(OpcaoStatus(ordemStatus[i - 1], retrocesso: true));
  if (!statusFinais.contains(atual)) lista.add(const OpcaoStatus('cancelada'));
  return lista;
}

/// Mensagem de erro (ou null) antes de enviar a mudança de status.
String? validarMudancaStatus({
  required String atual,
  required String novo,
  String comentario = '',
  bool avisar = false,
  int destinatarios = 0,
}) {
  final t = transicaoPermitida(atual, novo);
  if (!t.permitida) return t.motivo ?? 'Escolha um status diferente do atual.';
  if (t.retrocesso && comentario.trim().isEmpty) {
    return 'Voltar um passo exige um comentário explicando o motivo.';
  }
  if (avisar && destinatarios == 0) {
    return 'Nenhum destinatário com telefone para avisar.';
  }
  return null;
}

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Corpo do POST /destinacoes/:id/status (só o que foi preenchido).
Map<String, dynamic> montarCorpoStatus({
  required String atual,
  required String novo,
  String comentario = '',
  DateTime? data,
  double? valor,
  bool avisar = false,
  String mensagem = '',
}) {
  final t = transicaoPermitida(atual, novo);
  final retrocesso = t.retrocesso;
  final corpo = <String, dynamic>{'status': novo};
  if (comentario.trim().isNotEmpty) corpo['comentario'] = comentario.trim();
  if (!retrocesso && novo != 'cancelada' && data != null) {
    corpo['data'] = _iso(data);
  }
  if (!retrocesso && valor != null && statusComValor.contains(novo)) {
    final chave = switch (novo) {
      'empenhada' => 'empenhado',
      'liquidada' => 'liquidado',
      _ => 'pago',
    };
    corpo['valores'] = {chave: valor};
  }
  if (avisar && !retrocesso && statusComAviso.contains(novo)) {
    corpo['avisarSolicitante'] = true;
    if (mensagem.trim().isNotEmpty) corpo['mensagem'] = mensagem.trim();
  }
  return corpo;
}

String rotuloValorStatus(String status) => switch (status) {
  'empenhada' => 'Valor empenhado',
  'liquidada' => 'Valor liquidado',
  _ => 'Valor pago',
};
