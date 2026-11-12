import '../../domain/leitura_json.dart';

class MetricasResumo {
  const MetricasResumo({
    this.ativas = 0,
    this.aguardando = 0,
    this.fechadasHoje = 0,
    this.fechadasSemana = 0,
    this.atendentesAtivos = 0,
    this.recebidasHoje = 0,
    this.enviadasHoje = 0,
  });

  final int ativas;
  final int aguardando;
  final int fechadasHoje;
  final int fechadasSemana;
  final int atendentesAtivos;
  final int recebidasHoje;
  final int enviadasHoje;

  factory MetricasResumo.fromJson(Map<String, dynamic> j) => MetricasResumo(
    ativas: inteiro(j['conversas_ativas']),
    aguardando: inteiro(j['conversas_aguardando']),
    fechadasHoje: inteiro(j['fechadas_hoje']),
    fechadasSemana: inteiro(j['fechadas_semana']),
    atendentesAtivos: inteiro(j['atendentes_ativos']),
    recebidasHoje: inteiro(j['mensagens_recebidas_hoje']),
    enviadasHoje: inteiro(j['mensagens_enviadas_hoje']),
  );
}

class AtendenteCarga {
  const AtendenteCarga({
    required this.id,
    required this.nome,
    required this.conversasAtivas,
  });
  final int id;
  final String nome;
  final int conversasAtivas;

  factory AtendenteCarga.fromJson(Map<String, dynamic> j) => AtendenteCarga(
    id: inteiro(j['id']),
    nome: textoOuNulo(j['nome']) ?? 'Sem nome',
    conversasAtivas: inteiro(j['conversas_ativas']),
  );
}

class ResumoSupervisor {
  const ResumoSupervisor({
    this.metricas = const MetricasResumo(),
    this.atendentes = const [],
  });
  final MetricasResumo metricas;
  final List<AtendenteCarga> atendentes;

  factory ResumoSupervisor.fromJson(Map<String, dynamic> j) => ResumoSupervisor(
    metricas: MetricasResumo.fromJson(
      Map<String, dynamic>.from((j['metricas'] as Map?) ?? const {}),
    ),
    atendentes: listaDeMapas(
      j['atendentes'],
    ).map(AtendenteCarga.fromJson).toList(),
  );
}

/// Conversa em que o cliente espera resposta ha mais de N minutos.
class PendenteResposta {
  const PendenteResposta({
    required this.id,
    required this.nome,
    required this.telefone,
    this.departamento,
    this.esperaMinutos = 0,
    this.atendenteNome,
  });
  final int id;
  final String? nome;
  final String telefone;
  final String? departamento;
  final int esperaMinutos;
  final String? atendenteNome;

  factory PendenteResposta.fromJson(Map<String, dynamic> j) => PendenteResposta(
    id: inteiro(j['id']),
    nome: textoOuNulo(j['contact_name']),
    telefone: textoOuNulo(j['whatsapp_phone']) ?? '',
    departamento: textoOuNulo(j['department']),
    esperaMinutos: inteiro(j['wait_minutes']),
    atendenteNome: textoOuNulo(j['atendente_nome']),
  );
}
