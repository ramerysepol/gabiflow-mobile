/// Models de eventos — sem geração de código.
class EventParticipantModel {
  final String id;
  final String nome;
  final String? telefone;
  final String? email;
  final bool confirmado;

  const EventParticipantModel({
    required this.id,
    required this.nome,
    this.telefone,
    this.email,
    this.confirmado = false,
  });

  factory EventParticipantModel.fromJson(Map<String, dynamic> json) =>
      EventParticipantModel(
        id: json['id']?.toString() ?? '',
        nome: json['nome']?.toString() ?? json['name']?.toString() ?? '',
        telefone: json['telefone']?.toString(),
        email: json['email']?.toString(),
        confirmado: json['confirmado'] == true,
      );
}

class EventModel {
  final String id;
  final String titulo;
  final String? descricao;
  final String startDate;
  final String? endDate;
  final String? location;

  /// Valor de `agendas.agenda_tipo` — ver [agendaTipos] para a lista oficial.
  final String type;
  final int participantCount;
  final List<EventParticipantModel> participants;
  final String? createdAt;

  /// Compromisso que ocupa o dia inteiro: nao mostrar horario.
  final bool diaTodo;

  /// Visivel apenas para a equipe; nao vai para a agenda publica.
  final bool privado;

  /// Tem vinculo com o Google Calendar (`google_event_id` preenchido). O app
  /// exibe um selo para deixar claro que a alteracao vai repercutir la'.
  final bool sincronizadoGoogle;

  final String? status;
  final String? notasInternas;
  final String? urlEvento;

  /// Cor escolhida no formulario (`#RRGGBB`), se houver.
  final String? cor;

  /// RRULE no formato do painel (`FREQ=WEEKLY;BYDAY=MO,WE;UNTIL=...`).
  /// Depende da rota mobile devolver `recurrence_rule`.
  final String? recurrenceRule;

  /// Datas (ISO) de ocorrências removidas da série (EXDATE do Google).
  /// Servidor antigo não envia o campo: lista vazia.
  final List<String> recurrenceExceptionDates;

  /// Vínculo opcional com um munícipe e com uma demanda.
  final int? eleitorId;
  final String? eleitorNome;
  final int? demandaId;
  final String? demandaTitulo;

  const EventModel({
    required this.id,
    required this.titulo,
    this.descricao,
    required this.startDate,
    this.endDate,
    this.location,
    this.type = 'outro',
    this.participantCount = 0,
    this.participants = const [],
    this.createdAt,
    this.diaTodo = false,
    this.privado = false,
    this.sincronizadoGoogle = false,
    this.status,
    this.notasInternas,
    this.urlEvento,
    this.cor,
    this.recurrenceRule,
    this.recurrenceExceptionDates = const [],
    this.eleitorId,
    this.eleitorNome,
    this.demandaId,
    this.demandaTitulo,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    final rawParticipants = json['participants'];
    final participants = rawParticipants is List
        ? rawParticipants
              .map(
                (e) =>
                    EventParticipantModel.fromJson(e as Map<String, dynamic>),
              )
              .toList()
        : <EventParticipantModel>[];

    return EventModel(
      id: json['id']?.toString() ?? '',
      titulo: json['titulo']?.toString() ?? json['title']?.toString() ?? '',
      descricao:
          json['descricao']?.toString() ?? json['description']?.toString(),
      startDate:
          json['start_date']?.toString() ?? DateTime.now().toIso8601String(),
      endDate: json['end_date']?.toString(),
      location: json['location']?.toString(),
      // A API devolve `agenda_tipo` sob a chave `type` (ver mapEventListRow).
      type:
          json['type']?.toString() ??
          json['agenda_tipo']?.toString() ??
          'outro',
      participantCount: _parseInt(json['participant_count']),
      participants: participants,
      createdAt: json['created_at']?.toString(),
      diaTodo: json['dia_todo'] == true,
      privado: json['privado'] == true,
      sincronizadoGoogle: json['sincronizado_google'] == true,
      status: json['status']?.toString(),
      notasInternas: json['notas_internas']?.toString(),
      urlEvento: json['url_evento']?.toString(),
      cor: json['cor']?.toString(),
      recurrenceRule: _textoOuNulo(json['recurrence_rule']),
      recurrenceExceptionDates: _listaDeTextos(
        json['recurrence_exception_dates'],
      ),
      eleitorId: _idOuNulo(json['eleitor_id']),
      eleitorNome: _textoOuNulo(json['eleitor_nome']),
      demandaId: _idOuNulo(json['demanda_id']),
      demandaTitulo: _textoOuNulo(json['demanda_titulo']),
    );
  }
}

class EventListResponse {
  final List<EventModel> items;

  const EventListResponse({required this.items});

  factory EventListResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
              .map((e) => EventModel.fromJson(e as Map<String, dynamic>))
              .toList()
        : <EventModel>[];
    return EventListResponse(items: items);
  }
}

int _parseInt(dynamic v) {
  if (v is int) return v;
  if (v is String) return int.tryParse(v) ?? 0;
  return 0;
}

int? _idOuNulo(dynamic v) {
  final n = v is num ? v.toInt() : int.tryParse('${v ?? ''}');
  return (n == null || n <= 0) ? null : n;
}

String? _textoOuNulo(dynamic v) {
  final t = v?.toString().trim();
  return t == null || t.isEmpty ? null : t;
}

List<String> _listaDeTextos(dynamic v) => v is List
    ? v
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toList()
    : const [];
