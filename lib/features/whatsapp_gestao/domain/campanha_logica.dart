// Regras de campanhas de envio em massa (espelham lib/campaigns/campaign-utils.ts
// e o PATCH de /api/whatsapp/campaigns/[id] da web). Logica pura, sem Flutter.

const limiteDestinatariosCampanha = 10000;

/// Rotulo do status de campanha (CampaignStatus da web).
String rotuloStatusCampanha(String s) => switch (s) {
  'rascunho' => 'Rascunho',
  'agendada' => 'Agendada',
  'pausada' => 'Pausada',
  'em_andamento' => 'Em andamento',
  'concluida' => 'Concluída',
  'cancelada' => 'Cancelada',
  _ => s,
};

const statusCampanhaFiltro = <String>[
  'em_andamento',
  'agendada',
  'pausada',
  'concluida',
  'cancelada',
];

bool podeCancelarCampanha(String s) =>
    s == 'agendada' || s == 'em_andamento' || s == 'pausada';
bool podePausarCampanha(String s) => s == 'agendada';
bool podeRetomarCampanha(String s) => s == 'pausada';
bool podeReagendarCampanha(String s) => s == 'agendada' || s == 'pausada';
bool campanhaEmAndamento(String s) => s == 'em_andamento';

/// Percentual parte/total (0 quando total e zero), com 1 casa.
double taxaPercentual(num parte, num total) =>
    total <= 0 ? 0 : (parte / total * 1000).round() / 10;

String rotuloStatusEnvio(String s) => switch (s) {
  'pendente' => 'Pendente',
  'enviando' => 'Enviando',
  'enviado' => 'Enviado',
  'entregue' => 'Entregue',
  'lido' => 'Lido',
  'erro' => 'Erro',
  _ => s,
};

// ── Telefones ──────────────────────────────────────────────────────────────

String limparTelefone(String t) => t.replaceAll(RegExp(r'\D'), '');

/// Coloca o 55 quando o numero vem so com DDD (formatPhoneForMeta da web).
String telefoneParaMeta(String t) {
  final c = limparTelefone(t);
  if (c.isEmpty) return '';
  if (c.length >= 12 && c.startsWith('55')) return c;
  if (c.length == 10 || c.length == 11) return '55$c';
  return c;
}

/// Null quando valido; senao o motivo (validarTelefoneBR da web).
String? motivoTelefoneInvalido(String t) {
  final c = limparTelefone(t);
  if (c.isEmpty) return 'Número vazio';
  final f = telefoneParaMeta(c);
  if (f.length < 12) return 'Muito curto (${f.length} dígitos, mínimo 12)';
  if (f.length > 13) return 'Muito longo (${f.length} dígitos, máximo 13)';
  if (!f.startsWith('55')) return 'Deve começar com 55 (Brasil)';
  final ddd = int.parse(f.substring(2, 4));
  if (ddd < 11 || ddd > 99) return 'DDD inválido: ${f.substring(2, 4)}';
  return null;
}

bool telefoneValido(String t) => motivoTelefoneInvalido(t) == null;

/// "+55 (71) 99999-8888" para exibicao.
String telefoneBonito(String t) {
  final c = limparTelefone(t);
  if (c.length == 13) {
    return '+${c.substring(0, 2)} (${c.substring(2, 4)}) '
        '${c.substring(4, 9)}-${c.substring(9)}';
  }
  if (c.length == 12) {
    return '+${c.substring(0, 2)} (${c.substring(2, 4)}) '
        '${c.substring(4, 8)}-${c.substring(8)}';
  }
  return t;
}

// ── Destinatarios ──────────────────────────────────────────────────────────

class Destinatario {
  const Destinatario(this.telefone, this.variaveis);
  final String telefone;
  final List<String> variaveis;
}

/// Le o texto colado: um por linha, "telefone,var1,var2" (aceita ';'),
/// ignora cabecalho (linha com "telefone"/"phone") e numeros < 10 digitos.
/// Mesmo parseRecipients da web.
List<Destinatario> lerDestinatarios(String texto) {
  final saida = <Destinatario>[];
  for (final linha in texto.split(RegExp(r'\r?\n'))) {
    if (linha.trim().isEmpty) continue;
    final baixa = linha.toLowerCase();
    if (baixa.contains('telefone') || baixa.contains('phone')) continue;
    final sep = linha.contains(';') ? ';' : ',';
    final partes = linha
        .split(sep)
        .map((p) => p.trim().replaceAll(RegExp(r'''^["']|["']$'''), ''))
        .toList();
    final fone = limparTelefone(partes.first);
    if (fone.length < 10) continue;
    saida.add(Destinatario(fone, partes.sublist(1)));
  }
  return saida;
}

class ResumoDestinatarios {
  const ResumoDestinatarios({
    required this.total,
    required this.validos,
    required this.invalidos,
    required this.duplicados,
    required this.semVariaveis,
  });
  final int total;
  final int validos;
  final int invalidos;
  final int duplicados;

  /// Linhas com menos variaveis do que o template exige.
  final int semVariaveis;

  bool get excedeLimite => total > limiteDestinatariosCampanha;
}

ResumoDestinatarios resumirDestinatarios(
  List<Destinatario> lista, {
  int variaveisExigidas = 0,
}) {
  final vistos = <String>{};
  var dup = 0, validos = 0, faltando = 0;
  for (final d in lista) {
    if (telefoneValido(d.telefone)) validos++;
    if (!vistos.add(telefoneParaMeta(d.telefone))) dup++;
    if (d.variaveis.length < variaveisExigidas) faltando++;
  }
  return ResumoDestinatarios(
    total: lista.length,
    validos: validos,
    invalidos: lista.length - validos,
    duplicados: dup,
    semVariaveis: faltando,
  );
}

/// Corpo do POST em /campaigns/[id]/process e do payload_agendado.
List<Map<String, dynamic>> destinatariosParaEnvio(List<Destinatario> lista) => [
  for (final d in lista)
    {'phone': telefoneParaMeta(d.telefone), 'variables': d.variaveis},
];

/// Erro de agendamento (texto para o usuario) ou null quando ok.
String? validarAgendamento(DateTime? quando, DateTime agora) {
  if (quando == null) return 'Escolha a data e a hora do disparo';
  if (!quando.isAfter(agora)) {
    return 'A data de agendamento deve ser no futuro';
  }
  return null;
}

// ── Templates Meta (components da web) ─────────────────────────────────────

Map<String, dynamic>? _componente(List<dynamic> comps, String tipo) {
  for (final c in comps) {
    if (c is Map && c['type'] == tipo) return Map<String, dynamic>.from(c);
  }
  return null;
}

/// Quantas variaveis {{n}} o corpo do template tem.
int contarVariaveisTemplate(List<dynamic> comps) {
  final texto = _componente(comps, 'BODY')?['text']?.toString() ?? '';
  return RegExp(r'\{\{\d+\}\}').allMatches(texto).length;
}

/// 'IMAGE' | 'VIDEO' | 'DOCUMENT' ou null (cabecalho sem midia).
String? midiaDoCabecalho(List<dynamic> comps) {
  final f = _componente(comps, 'HEADER')?['format']?.toString().toUpperCase();
  return const ['IMAGE', 'VIDEO', 'DOCUMENT'].contains(f) ? f : null;
}

String corpoDoTemplate(List<dynamic> comps, {String reserva = ''}) =>
    _componente(comps, 'BODY')?['text']?.toString() ?? reserva;

/// Nome da chave de midia no payload agendado (headerImageUrl etc.).
String? chaveUrlMidia(String? formato) => switch (formato) {
  'IMAGE' => 'headerImageUrl',
  'VIDEO' => 'headerVideoUrl',
  'DOCUMENT' => 'headerDocumentUrl',
  _ => null,
};

/// Campanha "em andamento" cujo progresso (enviados + erros) nao muda ha mais
/// de [limite]: o polling para em vez de insistir a cada poucos segundos.
bool campanhaSemProgresso({
  required DateTime? ultimaMudanca,
  required DateTime agora,
  Duration limite = const Duration(minutes: 10),
}) => ultimaMudanca != null && agora.difference(ultimaMudanca) >= limite;
