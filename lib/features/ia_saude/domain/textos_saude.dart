import 'alerta_ia.dart';
import 'situacao_ia.dart';

const textoUsuarioSemDetalhes =
    'A IA do gabinete está indisponível. Avise o administrador.';

String rotuloOrigem(String origem) =>
    origem == 'bot' ? 'Bot do WhatsApp' : 'Inteligência Artificial';

String rotuloProvedor(String provedor) =>
    provedor == 'anthropic' ? 'Anthropic (Claude)' : 'OpenAI';

/// "Bot do WhatsApp (OpenAI)".
String rotuloChave(AlertaIa a) =>
    '${rotuloOrigem(a.origem)} (${rotuloProvedor(a.provedor)})';

/// Título curto da situação (lista da folha).
String tituloSituacao(SituacaoIa s) => switch (s) {
  SituacaoIa.semCreditos => 'Sem créditos',
  SituacaoIa.creditosBaixos => 'Créditos baixos',
  SituacaoIa.chaveInvalida => 'Chave recusada',
  SituacaoIa.modeloIndisponivel => 'Modelo indisponível',
  SituacaoIa.indisponivel => 'Provedor fora do ar',
  SituacaoIa.ok => 'Funcionando',
  SituacaoIa.naoConfigurada => 'Não configurada',
  SituacaoIa.desconhecido => 'Situação desconhecida',
};

/// "04/11" ou nulo sem data.
String? textoDesde(DateTime? d) {
  if (d == null) return null;
  String dois(int n) => n.toString().padLeft(2, '0');
  return '${dois(d.day)}/${dois(d.month)}';
}

/// Título da faixa: um alerta usa o texto da situação; vários, a contagem.
String tituloFaixa(List<AlertaIa> alertas) {
  if (alertas.isEmpty) return '';
  if (alertas.length > 1) return '${alertas.length} IAs com problema';
  return switch (alertas.first.situacao) {
    SituacaoIa.semCreditos => 'IA sem créditos',
    SituacaoIa.creditosBaixos => 'Créditos de IA baixos',
    SituacaoIa.chaveInvalida => 'Chave de IA recusada',
    SituacaoIa.modeloIndisponivel => 'Modelo de IA indisponível',
    _ => 'Provedor de IA fora do ar',
  };
}

/// Linha de detalhe da faixa: chave mais grave + desde quando.
String detalheFaixa(List<AlertaIa> alertas) {
  if (alertas.isEmpty) return '';
  final a = alertas.first;
  final desde = textoDesde(a.desde);
  final base = desde == null
      ? rotuloChave(a)
      : '${rotuloChave(a)} · desde $desde';
  return alertas.length > 1 ? '$base e mais ${alertas.length - 1}' : base;
}

/// Pior situação entre os alertas (a lista já vem do mais grave ao menos).
SituacaoIa piorDosAlertas(List<AlertaIa> alertas) {
  var pior = SituacaoIa.ok;
  for (final a in alertas) {
    if (a.situacao.gravidade > pior.gravidade) pior = a.situacao;
  }
  return pior;
}

/// "Aguarde 42 s" a partir do cabeçalho Retry-After (segundos).
String textoAguarde(String? retryAfter) {
  final n = int.tryParse((retryAfter ?? '').trim());
  if (n == null || n <= 0) return 'Aguarde um instante para testar de novo.';
  return 'Aguarde $n s para testar de novo.';
}
