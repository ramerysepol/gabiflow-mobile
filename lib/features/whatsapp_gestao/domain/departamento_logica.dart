// Logica pura dos departamentos do WhatsApp: leitura da API, horarios por dia
// e corpo enviado ao salvar (mesmos campos do DepartmentFormModal da web).

/// Um turno de atendimento ("08:00" a "18:00").
class Turno {
  const Turno(this.inicio, this.fim);
  final String inicio;
  final String fim;

  Map<String, String> toJson() => {'start': inicio, 'end': fim};
  Turno copiar({String? inicio, String? fim}) =>
      Turno(inicio ?? this.inicio, fim ?? this.fim);
}

/// Dias da semana na ordem da web (chave 0 = domingo).
const List<(int, String)> diasDaSemana = [
  (1, 'Seg'),
  (2, 'Ter'),
  (3, 'Qua'),
  (4, 'Qui'),
  (5, 'Sex'),
  (6, 'Sáb'),
  (0, 'Dom'),
];

const List<String> coresDepartamento = [
  '#3B82F6',
  '#10B981',
  '#EF4444',
  '#F59E0B',
  '#8B5CF6',
  '#F97316',
  '#EC4899',
  '#14B8A6',
];

const Turno turnoPadrao = Turno('08:00', '18:00');

/// Horario por dia: chave "0".."6" -> turnos (so dias com turno ficam ativos).
Map<String, List<Turno>> horariosPadrao() => {
  for (final d in [1, 2, 3, 4, 5]) '$d': [turnoPadrao],
};

Map<String, List<Turno>> horariosDeJson(dynamic bruto) {
  if (bruto is! Map) return horariosPadrao();
  final saida = <String, List<Turno>>{};
  bruto.forEach((k, v) {
    if (v is! List || v.isEmpty) return;
    final turnos = [
      for (final t in v)
        if (t is Map)
          Turno(
            t['start']?.toString() ?? '08:00',
            t['end']?.toString() ?? '18:00',
          ),
    ];
    if (turnos.isNotEmpty) saida['$k'] = turnos;
  });
  return saida;
}

Map<String, dynamic> horariosParaJson(Map<String, List<Turno>> h) => {
  for (final e in h.entries)
    if (e.value.isNotEmpty) e.key: [for (final t in e.value) t.toJson()],
};

/// "09:30" valido? (HH:mm de 00:00 a 23:59)
bool horaValida(String h) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(h);
  if (m == null) return false;
  return int.parse(m.group(1)!) < 24 && int.parse(m.group(2)!) < 60;
}

int _minutos(String h) {
  final p = h.split(':');
  return int.parse(p[0]) * 60 + int.parse(p[1]);
}

/// Mensagem de erro dos horarios (null = tudo certo).
String? validarHorarios(Map<String, List<Turno>> h) {
  for (final e in h.entries) {
    for (final t in e.value) {
      if (!horaValida(t.inicio) || !horaValida(t.fim))
        return 'Horário inválido';
      if (_minutos(t.fim) <= _minutos(t.inicio)) {
        return 'O fim do turno deve ser depois do início';
      }
    }
  }
  return null;
}

/// "a, b ,, c" -> ["a","b","c"]
List<String> palavrasChave(String texto) =>
    texto.split(',').map((k) => k.trim()).where((k) => k.isNotEmpty).toList();

class MembroDepartamento {
  const MembroDepartamento({
    required this.userId,
    required this.nome,
    this.email,
    this.supervisor = false,
    this.disponivel = true,
  });
  final int userId;
  final String nome;
  final String? email;
  final bool supervisor;

  /// `is_available`: false = não recebe conversas pelo roteamento, mas segue
  /// membro. Ausente na resposta = disponível.
  final bool disponivel;

  MembroDepartamento comSupervisor(bool v) => MembroDepartamento(
    userId: userId,
    nome: nome,
    email: email,
    supervisor: v,
    disponivel: disponivel,
  );

  MembroDepartamento comDisponivel(bool v) => MembroDepartamento(
    userId: userId,
    nome: nome,
    email: email,
    supervisor: supervisor,
    disponivel: v,
  );

  factory MembroDepartamento.fromJson(Map<String, dynamic> j) =>
      MembroDepartamento(
        userId: int.tryParse('${j['user_id']}') ?? 0,
        nome: (j['name'] ?? j['user_name'] ?? 'Usuário').toString(),
        email: (j['email'] ?? j['user_email'])?.toString(),
        supervisor: j['is_supervisor'] == true,
        disponivel: j['is_available'] != false,
      );

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'is_supervisor': supervisor,
    'is_available': disponivel,
  };
}

int _int(dynamic v, [int padrao = 0]) => int.tryParse('$v') ?? padrao;

class Departamento {
  const Departamento({
    required this.id,
    required this.nome,
    this.descricao = '',
    this.cor = '#3B82F6',
    this.icone,
    this.horarios = const {},
    this.autoAtribuir = false,
    this.padrao = false,
    this.ia = false,
    this.noMenuBot = true,
    this.slaPrimeiraResposta = 15,
    this.slaResolucao = 1440,
    this.palavras = const [],
    this.ativo = true,
    this.membros = const [],
    this.totalAgentes = 0,
    this.conversasAtivas = 0,
    this.conversasAguardando = 0,
  });

  final int id;
  final String nome;
  final String descricao;
  final String cor;
  final String? icone;
  final Map<String, List<Turno>> horarios;
  final bool autoAtribuir;
  final bool padrao;
  final bool ia;
  final bool noMenuBot;
  final int slaPrimeiraResposta;
  final int slaResolucao;
  final List<String> palavras;
  final bool ativo;
  final List<MembroDepartamento> membros;
  final int totalAgentes;
  final int conversasAtivas;
  final int conversasAguardando;

  factory Departamento.fromJson(Map<String, dynamic> j) {
    final kw = j['routing_keywords'];
    final membros = j['members'];
    return Departamento(
      id: _int(j['id']),
      nome: (j['name'] ?? '').toString(),
      descricao: (j['description'] ?? '').toString(),
      cor: (j['color'] ?? '#3B82F6').toString(),
      icone: j['icon']?.toString(),
      horarios: horariosDeJson(j['business_hours']),
      autoAtribuir: j['auto_assign'] == true,
      padrao: j['is_default'] == true,
      ia: j['is_ai_department'] == true,
      noMenuBot: j['show_in_bot_menu'] != false,
      slaPrimeiraResposta: _int(j['sla_first_response_minutes'], 15),
      slaResolucao: _int(j['sla_resolution_minutes'], 1440),
      palavras: kw is List ? kw.map((e) => '$e').toList() : const [],
      ativo: j['active'] != false,
      membros: membros is List
          ? [
              for (final m in membros)
                if (m is Map)
                  MembroDepartamento.fromJson(m.cast<String, dynamic>()),
            ]
          : const [],
      totalAgentes: _int(j['total_agentes'], _int(j['member_count'])),
      conversasAtivas: _int(j['conversas_ativas']),
      conversasAguardando: _int(j['conversas_aguardando']),
    );
  }

  /// Rotulo do horario: "Seg-Sex 08:00-18:00" ou "Sem horário".
  String get resumoHorario {
    if (horarios.isEmpty) return 'Sem horário definido';
    final dias = [
      for (final (d, r) in diasDaSemana)
        if (horarios.containsKey('$d')) r,
    ];
    return dias.join(', ');
  }
}

/// Corpo de POST/PATCH — exatamente os campos que a web envia.
Map<String, dynamic> corpoDepartamento({
  required String nome,
  required String descricao,
  required String cor,
  String? icone,
  required bool autoAtribuir,
  required bool padrao,

  /// Valor de `is_default` antes da edicao; nulo ao CRIAR. O servidor recusa
  /// (400) desmarcar o unico padrao, entao `is_default` so' vai no corpo quando
  /// muda (edicao) ou quando e' true (criacao).
  bool? padraoAnterior,
  required bool ia,
  required bool noMenuBot,
  required int slaPrimeiraResposta,
  required int slaResolucao,
  required String palavras,
  required Map<String, List<Turno>> horarios,
}) => {
  'name': nome.trim(),
  'description': descricao,
  'color': cor,
  'icon': (icone == null || icone.isEmpty) ? null : icone,
  'auto_assign': autoAtribuir,
  if (padraoAnterior == null ? padrao : padrao != padraoAnterior)
    'is_default': padrao,
  'is_ai_department': ia,
  'show_in_bot_menu': noMenuBot,
  'sla_first_response_minutes': slaPrimeiraResposta,
  'sla_resolution_minutes': slaResolucao,
  'routing_keywords': palavrasChave(palavras),
  'business_hours': horariosParaJson(horarios),
};

/// Formata minutos de SLA: 90 -> "1h30", 1440 -> "24h".
String minutosLegivel(int min) {
  if (min < 60) return '${min}min';
  final h = min ~/ 60;
  final r = min % 60;
  return r == 0 ? '${h}h' : '${h}h${r.toString().padLeft(2, '0')}';
}

/// Aviso antes de reativar: a desativacao apagou os membros no servidor.
String textoReativarDepartamento(String nome) =>
    'O departamento "$nome" volta a funcionar, mas SEM os agentes: a '
    'desativação removeu todos os membros. Depois de reativar, adicione os '
    'agentes de novo em "Membros".';
