import 'dart:convert';

import 'json_ler.dart';

/// Interpretacao do stream SSE de /api/ai/projetos-lei/generate, no mesmo
/// criterio do hook web (useGeracaoProjeto.ts): blocos separados por linha em
/// branco, so "data: {json}" importa, comentarios (": keepalive") sao ignorados.

enum AgenteId { motor, researcher, drafter, reviewer, impact, editor }

enum StatusAgente { pendente, executando, concluido, erro }

class AgenteEstado {
  const AgenteEstado({
    required this.id,
    required this.nome,
    required this.descricao,
    this.status = StatusAgente.pendente,
    this.mensagem,
  });

  final AgenteId id;
  final String nome;
  final String descricao;
  final StatusAgente status;
  final String? mensagem;

  AgenteEstado copiaCom(StatusAgente status, String? mensagem) => AgenteEstado(
    id: id,
    nome: nome,
    descricao: descricao,
    status: status,
    mensagem: mensagem,
  );
}

const List<AgenteEstado> agentesIniciais = [
  AgenteEstado(
    id: AgenteId.motor,
    nome: 'Motor Constitucional',
    descricao: 'Verifica competência, iniciativa e quórum',
  ),
  AgenteEstado(
    id: AgenteId.researcher,
    nome: 'Pesquisador',
    descricao: 'Busca leis similares e precedentes',
  ),
  AgenteEstado(
    id: AgenteId.drafter,
    nome: 'Redator',
    descricao: 'Redige com raciocínio constitucional',
  ),
  AgenteEstado(
    id: AgenteId.reviewer,
    nome: 'Revisor Jurídico',
    descricao: 'Valida constitucionalidade e competência',
  ),
  AgenteEstado(
    id: AgenteId.impact,
    nome: 'Analista de Impacto',
    descricao: 'Calcula impacto orçamentário e social',
  ),
  AgenteEstado(
    id: AgenteId.editor,
    nome: 'Editor',
    descricao: 'Formata o documento final',
  ),
];

AgenteId? _agenteDe(Object? v) {
  for (final a in AgenteId.values) {
    if (a.name == v) return a;
  }
  return null;
}

class EventoGeracao {
  const EventoGeracao({
    required this.tipo,
    this.agente,
    this.mensagem,
    this.dados,
    this.instante,
  });

  final String tipo;
  final AgenteId? agente;
  final String? mensagem;
  final Object? dados;
  final DateTime? instante;
}

/// Converte o JSON de um evento; nulo se invalido (a web tambem ignora).
EventoGeracao? interpretarEvento(String json) {
  try {
    final d = jsonDecode(json);
    if (d is! Map || d['type'] is! String) return null;
    final ts = inteiro(d['timestamp']);
    return EventoGeracao(
      tipo: d['type'] as String,
      agente: _agenteDe(d['agent']),
      mensagem: texto(d['message']),
      dados: d['data'],
      instante: ts == null ? null : DateTime.fromMillisecondsSinceEpoch(ts),
    );
  } catch (_) {
    return null;
  }
}

/// Acumula pedacos de texto do stream e devolve os payloads "data:" completos.
/// Pedacos podem chegar cortados no meio de um bloco; o resto fica guardado.
class LeitorSse {
  String _resto = '';

  List<String> alimentar(String pedaco) {
    _resto += pedaco.replaceAll('\r\n', '\n');
    final blocos = _resto.split('\n\n');
    _resto = blocos.removeLast();
    final saida = <String>[];
    for (final b in blocos) {
      final linhas = [
        for (final l in b.split('\n'))
          if (l.startsWith('data:')) l.substring(5).trimLeft(),
      ];
      if (linhas.isNotEmpty) saida.add(linhas.join('\n'));
    }
    return saida;
  }
}

/// Estado acumulado da geracao.
class ProgressoGeracao {
  const ProgressoGeracao({
    this.agentes = agentesIniciais,
    this.log = const [],
    this.resultado,
    this.erro,
    this.bloqueio,
  });

  final List<AgenteEstado> agentes;
  final List<String> log;

  /// LawProjectResult (pipeline_complete).
  final Map<String, dynamic>? resultado;
  final String? erro;

  /// Analise do Motor quando ele bloqueia a geracao (motor_bloqueio).
  final Map<String, dynamic>? bloqueio;

  bool get concluido => resultado != null;

  ProgressoGeracao copiaCom({
    List<AgenteEstado>? agentes,
    List<String>? log,
    Map<String, dynamic>? resultado,
    String? erro,
    Map<String, dynamic>? bloqueio,
  }) => ProgressoGeracao(
    agentes: agentes ?? this.agentes,
    log: log ?? this.log,
    resultado: resultado ?? this.resultado,
    erro: erro ?? this.erro,
    bloqueio: bloqueio ?? this.bloqueio,
  );
}

String _hora(DateTime d) {
  String d2(int n) => n.toString().padLeft(2, '0');
  return '${d2(d.hour)}:${d2(d.minute)}:${d2(d.second)}';
}

List<AgenteEstado> _atualizar(
  List<AgenteEstado> l,
  AgenteId id,
  StatusAgente s,
  String? msg,
) => [for (final a in l) a.id == id ? a.copiaCom(s, msg) : a];

/// Aplica um evento ao progresso (mesmas regras do handleEvent da web).
ProgressoGeracao aplicarEvento(ProgressoGeracao p, EventoGeracao e) {
  var log = p.log;
  if (e.mensagem != null) {
    final h = e.instante == null ? '' : '[${_hora(e.instante!.toLocal())}] ';
    log = [...log, '$h${e.mensagem}'];
  }
  final ag = e.agente;
  switch (e.tipo) {
    case 'motor_start':
    case 'agent_start':
      if (ag == null) return p.copiaCom(log: log);
      return p.copiaCom(
        log: log,
        agentes: _atualizar(p.agentes, ag, StatusAgente.executando, e.mensagem),
      );
    case 'motor_complete':
    case 'agent_complete':
      if (ag == null) return p.copiaCom(log: log);
      return p.copiaCom(
        log: log,
        agentes: _atualizar(p.agentes, ag, StatusAgente.concluido, e.mensagem),
      );
    case 'agent_error':
      if (ag == null) return p.copiaCom(log: log);
      return p.copiaCom(
        log: log,
        agentes: _atualizar(p.agentes, ag, StatusAgente.erro, e.mensagem),
      );
    case 'motor_bloqueio':
      return p.copiaCom(
        log: log,
        agentes: _atualizar(
          p.agentes,
          AgenteId.motor,
          StatusAgente.erro,
          e.mensagem,
        ),
        bloqueio: mapa(e.dados),
      );
    case 'pipeline_complete':
      return p.copiaCom(log: log, resultado: mapa(e.dados));
    case 'pipeline_error':
      return p.copiaCom(log: log, erro: e.mensagem ?? 'Erro no pipeline');
    default:
      // pipeline_start, agent_thinking, agent_progress: so entram no log.
      return p.copiaCom(log: log);
  }
}
