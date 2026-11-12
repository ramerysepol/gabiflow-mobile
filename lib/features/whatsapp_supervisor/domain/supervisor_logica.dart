// Regras puras do painel do supervisor (rotulos, cores semanticas, textos de
// confirmacao). Sem Flutter para poder ser testado direto.

/// Permissao exigida pela pagina web (PERMISSIONS.WHATSAPP_SUPERVISOR).
/// Nao existe em lib/core/auth/permissoes.dart; declarada aqui.
const String permissaoSupervisor = 'whatsapp:supervisor';

/// Natureza visual de um sentimento/estado, mapeada para cor no widget.
enum Tom { positivo, bom, neutro, ruim, critico, indefinido }

String rotuloSentimento(String? s) => switch (s) {
  'very_positive' => 'Muito positivo',
  'positive' => 'Positivo',
  'neutral' => 'Neutro',
  'negative' => 'Negativo',
  'very_negative' => 'Muito negativo',
  _ => 'Indefinido',
};

Tom tomSentimento(String? s) => switch (s) {
  'very_positive' => Tom.positivo,
  'positive' => Tom.bom,
  'neutral' => Tom.neutro,
  'negative' => Tom.ruim,
  'very_negative' => Tom.critico,
  _ => Tom.indefinido,
};

const sentimentosOrdem = [
  'very_positive',
  'positive',
  'neutral',
  'negative',
  'very_negative',
];

String rotuloStatus(String? s) => switch (s) {
  'waiting' => 'Aguardando',
  'active' => 'Ativa',
  'closed' => 'Encerrada',
  'archived' => 'Arquivada',
  _ => s ?? '-',
};

String rotuloPrioridade(int? p) => switch (p) {
  0 => 'Baixa',
  1 => 'Normal',
  2 => 'Alta',
  3 => 'Urgente',
  _ => 'Normal',
};

String rotuloSla(String tipo) =>
    tipo == 'first_response' ? '1ª resposta' : 'Resolução';

/// "45s", "12min", "2h 5min". Nulo/zero vira "--" (igual a web).
String formatarDuracao(num? segundos) {
  if (segundos == null || segundos <= 0) return '--';
  if (segundos < 60) return '${segundos.round()}s';
  if (segundos < 3600) return '${(segundos / 60).round()}min';
  final h = (segundos / 3600).floor();
  final m = ((segundos % 3600) / 60).round();
  return m > 0 ? '${h}h ${m}min' : '${h}h';
}

/// Minutos de espera/atraso: "35min", "2h 10min".
String formatarMinutos(num? minutos) {
  if (minutos == null || minutos < 0) return '--';
  final m = minutos.round();
  if (m < 60) return '${m}min';
  final r = m % 60;
  return r > 0 ? '${m ~/ 60}h ${r}min' : '${m ~/ 60}h';
}

/// Telefone legivel: 5571999998888 -> +55 (71) 99999-8888.
String formatarTelefone(String? t) {
  final d = (t ?? '').replaceAll(RegExp(r'\D'), '');
  if (d.length == 13 && d.startsWith('55')) {
    return '+55 (${d.substring(2, 4)}) ${d.substring(4, 9)}-${d.substring(9)}';
  }
  if (d.length == 12 && d.startsWith('55')) {
    return '+55 (${d.substring(2, 4)}) ${d.substring(4, 8)}-${d.substring(8)}';
  }
  return t ?? '-';
}

String plural(int n, String singular, String plural) =>
    '$n ${n == 1 ? singular : plural}';

/// Texto de confirmacao das acoes em massa (sempre diz quantas conversas).
String textoConfirmacaoEmMassa({
  required String verbo,
  required int quantidade,
  String? destino,
}) {
  final alvo = plural(quantidade, 'conversa', 'conversas');
  final fim = destino == null ? '' : ' para $destino';
  return 'Vamos $verbo $alvo$fim. Os clientes continuam recebendo mensagens '
      'normalmente; a ação fica registrada na auditoria.';
}

/// Texto do auto-encerramento, com o impacto real devolvido pelo teste.
String textoImpactoAutoEncerramento({
  required int quantidade,
  required int dias,
  required String status,
}) {
  final tipo = switch (status) {
    'waiting' => 'aguardando',
    'active' => 'ativas',
    _ => 'aguardando ou ativas',
  };
  if (quantidade == 0) {
    return 'Nenhuma conversa $tipo está parada há $dias dias ou mais.';
  }
  return '${plural(quantidade, 'conversa', 'conversas')} $tipo sem '
      'movimento há $dias dias ou mais ${quantidade == 1 ? 'será encerrada' : 'serão encerradas'}.';
}

String rotuloAcaoAuditoria(String a) => switch (a) {
  'close' => 'Encerrou',
  'bulk_close' => 'Encerrou em massa',
  'auto_close' => 'Encerramento automático',
  'transfer' => 'Transferiu',
  'bulk_transfer' => 'Transferência em massa',
  'reassign' => 'Reatribuiu',
  'bulk_reassign' => 'Reatribuição em massa',
  'archive' => 'Encerrou (legado)',
  'reopen' => 'Reabriu',
  'export' => 'Exportou',
  _ => a,
};

const acoesAuditoria = [
  'close',
  'bulk_close',
  'auto_close',
  'transfer',
  'bulk_transfer',
  'reassign',
  'bulk_reassign',
  'reopen',
  'export',
];

/// Resumo curto dos `details` de uma acao auditada.
String resumoDetalhes(Object? d) {
  if (d is! Map || d.isEmpty) return '';
  final partes = <String>[];
  if (d['reason'] != null) partes.add(d['reason'].toString());
  if (d['to_user_name'] != null) partes.add('para ${d['to_user_name']}');
  if (d['mode'] != null) partes.add('modo ${d['mode']}');
  final n = d['count'] ?? d['closed_count'] ?? d['rows'];
  if (n != null) partes.add('$n conversas');
  return partes.join(' · ');
}

/// Conversa encerrada pode ser reaberta (a web mostra "Reabrir" nesse caso).
bool podeReabrir(String status) => status == 'closed' || status == 'archived';

/// Corpo da acao individual de reabertura (POST .../conversations/:id).
Map<String, dynamic> corpoReabrir() => const {'action': 'reopen'};
