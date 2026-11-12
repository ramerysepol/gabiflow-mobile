import '../../domain/leitura_json.dart';

class SlaViolado {
  const SlaViolado({
    required this.conversaId,
    this.protocolo,
    this.contato,
    required this.telefone,
    required this.tipo,
    required this.departamento,
    this.responsavel,
    required this.atrasoMinutos,
  });
  final int conversaId;
  final String? protocolo;
  final String? contato;
  final String telefone;
  final String tipo;
  final String departamento;
  final String? responsavel;
  final int atrasoMinutos;

  factory SlaViolado.fromJson(Map<String, dynamic> j) => SlaViolado(
    conversaId: inteiro(j['conversationId']),
    protocolo: textoOuNulo(j['protocolNumber']),
    contato: textoOuNulo(j['contactName']),
    telefone: textoOuNulo(j['whatsappPhone']) ?? '',
    tipo: textoOuNulo(j['slaType']) ?? '',
    departamento: textoOuNulo(j['department']) ?? 'Sem departamento',
    responsavel: textoOuNulo(j['assignedToName']),
    atrasoMinutos: inteiro(j['overdueMinutes']),
  );
}

class SentimentoContagem {
  const SentimentoContagem(this.sentimento, this.total);
  final String sentimento;
  final int total;
}

class DepartamentoDesempenho {
  const DepartamentoDesempenho({
    required this.nome,
    this.cor,
    this.ativas = 0,
    this.fechadasHoje = 0,
    this.tempoRespostaSeg,
    this.nota,
    this.atendentes = 0,
  });
  final String nome;
  final String? cor;
  final int ativas;
  final int fechadasHoje;
  final int? tempoRespostaSeg;
  final double? nota;
  final int atendentes;

  factory DepartamentoDesempenho.fromJson(Map<String, dynamic> j) =>
      DepartamentoDesempenho(
        nome: textoOuNulo(j['department']) ?? '-',
        cor: textoOuNulo(j['color']),
        ativas: inteiro(j['active_conversations']),
        fechadasHoje: inteiro(j['closed_today']),
        tempoRespostaSeg: inteiroOuNulo(j['avg_response_time']),
        nota: decimalOuNulo(j['avg_rating']),
        atendentes: inteiro(j['agent_count']),
      );
}

class AgenteDesempenho {
  const AgenteDesempenho({
    required this.id,
    required this.nome,
    this.online,
    this.ativas = 0,
    this.fechadasHoje = 0,
    this.mensagensHoje = 0,
    this.tempoRespostaSeg,
    this.nota,
    this.slaCumprido = 0,
    this.slaPerdido = 0,
  });
  final int id;
  final String nome;
  final String? online;
  final int ativas;
  final int fechadasHoje;
  final int mensagensHoje;
  final int? tempoRespostaSeg;
  final double? nota;
  final int slaCumprido;
  final int slaPerdido;

  /// Percentual de SLA cumprido nos ultimos 7 dias; nulo sem dados.
  int? get slaPercentual {
    final t = slaCumprido + slaPerdido;
    return t == 0 ? null : (slaCumprido * 100 / t).round();
  }

  factory AgenteDesempenho.fromJson(Map<String, dynamic> j) => AgenteDesempenho(
    id: inteiro(j['id']),
    nome: textoOuNulo(j['name']) ?? 'Sem nome',
    online: textoOuNulo(j['online_status']),
    ativas: inteiro(j['active_conversations']),
    fechadasHoje: inteiro(j['closed_today']),
    mensagensHoje: inteiro(j['messages_today']),
    tempoRespostaSeg: inteiroOuNulo(j['avg_response_time_7d']),
    nota: decimalOuNulo(j['avg_rating_30d']),
    slaCumprido: inteiro(j['sla_met_count']),
    slaPerdido: inteiro(j['sla_missed_count']),
  );
}

class FilaItem {
  const FilaItem({
    required this.id,
    this.contato,
    required this.telefone,
    this.protocolo,
    this.sentimento,
    this.prioridade = 1,
    required this.status,
    this.departamento,
    this.atendente,
    this.esperaMinutos = 0,
  });
  final int id;
  final String? contato;
  final String telefone;
  final String? protocolo;
  final String? sentimento;
  final int prioridade;
  final String status;
  final String? departamento;
  final String? atendente;
  final double esperaMinutos;

  factory FilaItem.fromJson(Map<String, dynamic> j) => FilaItem(
    id: inteiro(j['id']),
    contato: textoOuNulo(j['contact_name']),
    telefone: textoOuNulo(j['whatsapp_phone']) ?? '',
    protocolo: textoOuNulo(j['protocol_number']),
    sentimento: textoOuNulo(j['current_sentiment']),
    prioridade: inteiro(j['priority'], 1),
    status: textoOuNulo(j['status']) ?? '',
    departamento: textoOuNulo(j['department']),
    atendente: textoOuNulo(j['agent_name']),
    esperaMinutos: decimalOuNulo(j['wait_minutes']) ?? 0,
  );
}

class MetricasV2 {
  const MetricasV2({
    this.slaViolados = const [],
    this.sentimentos = const [],
    this.departamentos = const [],
    this.agentes = const [],
    this.fila = const [],
  });
  final List<SlaViolado> slaViolados;
  final List<SentimentoContagem> sentimentos;
  final List<DepartamentoDesempenho> departamentos;
  final List<AgenteDesempenho> agentes;
  final List<FilaItem> fila;

  int contagemSentimento(String s) => sentimentos
      .where((e) => e.sentimento == s)
      .fold(0, (a, e) => a + e.total);

  factory MetricasV2.fromJson(Map<String, dynamic> j) => MetricasV2(
    slaViolados: listaDeMapas(
      j['slaBreached'],
    ).map(SlaViolado.fromJson).toList(),
    sentimentos: [
      for (final e in listaDeMapas(j['sentimentDistribution']))
        SentimentoContagem(
          textoOuNulo(e['current_sentiment']) ?? 'unknown',
          inteiro(e['count']),
        ),
    ],
    departamentos: listaDeMapas(
      j['departmentPerformance'],
    ).map(DepartamentoDesempenho.fromJson).toList(),
    agentes: listaDeMapas(
      j['agentPerformance'],
    ).map(AgenteDesempenho.fromJson).toList(),
    fila: listaDeMapas(j['smartQueue']).map(FilaItem.fromJson).toList(),
  );
}
