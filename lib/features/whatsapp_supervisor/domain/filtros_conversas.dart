/// Filtros da lista de conversas do supervisor — mesmos parametros da web
/// (/api/whatsapp/supervisor/conversations).
class FiltrosConversas {
  const FiltrosConversas({
    this.status = 'all',
    this.atendente = 'all',
    this.busca = '',
    this.departamento,
    this.de,
    this.ate,
    this.sentimento,
    this.prioridade,
    this.slaEstado,
    this.apenasBot = false,
  });

  /// all | waiting | active | closed
  final String status;

  /// all | unassigned | id do atendente (texto)
  final String atendente;
  final String busca;
  final String? departamento;
  final DateTime? de;
  final DateTime? ate;
  final String? sentimento;
  final int? prioridade;

  /// breached | ok
  final String? slaEstado;
  final bool apenasBot;

  static const vazio = FiltrosConversas();

  /// Quantidade de filtros alem de status/atendente/busca (badge do botao).
  int get avancadosAtivos => [
    departamento,
    de,
    ate,
    sentimento,
    prioridade,
    slaEstado,
    apenasBot ? true : null,
  ].where((e) => e != null).length;

  FiltrosConversas copiar({
    String? status,
    String? atendente,
    String? busca,
    Object? departamento = _n,
    Object? de = _n,
    Object? ate = _n,
    Object? sentimento = _n,
    Object? prioridade = _n,
    Object? slaEstado = _n,
    bool? apenasBot,
  }) => FiltrosConversas(
    status: status ?? this.status,
    atendente: atendente ?? this.atendente,
    busca: busca ?? this.busca,
    departamento: identical(departamento, _n)
        ? this.departamento
        : departamento as String?,
    de: identical(de, _n) ? this.de : de as DateTime?,
    ate: identical(ate, _n) ? this.ate : ate as DateTime?,
    sentimento: identical(sentimento, _n)
        ? this.sentimento
        : sentimento as String?,
    prioridade: identical(prioridade, _n)
        ? this.prioridade
        : prioridade as int?,
    slaEstado: identical(slaEstado, _n) ? this.slaEstado : slaEstado as String?,
    apenasBot: apenasBot ?? this.apenasBot,
  );

  static const Object _n = Object();

  static String _dia(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toQuery({int limit = 50, int offset = 0}) => {
    if (status != 'all') 'status': status,
    if (atendente != 'all') 'assigned_to': atendente,
    if (busca.trim().isNotEmpty) 'search': busca.trim(),
    if (departamento != null && departamento!.isNotEmpty)
      'department': departamento,
    if (de != null) 'from_date': _dia(de!),
    if (ate != null) 'to_date': _dia(ate!),
    if (sentimento != null) 'sentiment': sentimento,
    if (prioridade != null) 'priority': prioridade,
    if (slaEstado != null) 'sla_state': slaEstado,
    if (apenasBot) 'bot_only': 'true',
    'limit': limit,
    'offset': offset,
  };

  @override
  bool operator ==(Object other) =>
      other is FiltrosConversas &&
      other.status == status &&
      other.atendente == atendente &&
      other.busca == busca &&
      other.departamento == departamento &&
      other.de == de &&
      other.ate == ate &&
      other.sentimento == sentimento &&
      other.prioridade == prioridade &&
      other.slaEstado == slaEstado &&
      other.apenasBot == apenasBot;

  @override
  int get hashCode => Object.hash(
    status,
    atendente,
    busca,
    departamento,
    de,
    ate,
    sentimento,
    prioridade,
    slaEstado,
    apenasBot,
  );
}
