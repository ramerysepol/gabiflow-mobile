import '../../domain/leitura_json.dart';

class UltimaMensagem {
  const UltimaMensagem({this.texto, this.direcao, this.tipo});
  final String? texto;
  final String? direcao;
  final String? tipo;

  /// Texto de uma linha para a lista ("[imagem]" quando nao ha texto).
  String get previa {
    final t = texto?.trim();
    if (t != null && t.isNotEmpty) return t;
    return switch (tipo) {
      'image' => '[imagem]',
      'audio' => '[áudio]',
      'video' => '[vídeo]',
      'document' => '[documento]',
      null || '' => '',
      _ => '[$tipo]',
    };
  }
}

class ConversaSupervisor {
  const ConversaSupervisor({
    required this.id,
    this.contato,
    required this.telefone,
    required this.status,
    this.prioridade = 1,
    this.departamento,
    this.atendenteId,
    this.atendenteNome,
    this.naoLidas = 0,
    this.totalMensagens = 0,
    this.sentimento,
    this.botEstado,
    this.protocolo,
    this.slaCumprido,
    this.slaPrazo,
    this.atualizadaEm,
    this.encerradaEm,
    this.motivoEncerramento,
    this.nota,
    this.resumoIa,
    this.categoriaIa,
    this.canal,
    this.tempoRespostaSeg,
    this.ultima,
  });

  final int id;
  final String? contato;
  final String telefone;
  final String status;
  final int prioridade;
  final String? departamento;
  final int? atendenteId;
  final String? atendenteNome;
  final int naoLidas;
  final int totalMensagens;
  final String? sentimento;
  final String? botEstado;
  final String? protocolo;
  final bool? slaCumprido;
  final DateTime? slaPrazo;
  final DateTime? atualizadaEm;
  final DateTime? encerradaEm;
  final String? motivoEncerramento;
  final int? nota;
  final String? resumoIa;
  final String? categoriaIa;
  final String? canal;
  final int? tempoRespostaSeg;
  final UltimaMensagem? ultima;

  String get titulo => contato ?? telefone;
  bool get encerrada => status == 'closed' || status == 'archived';

  /// SLA de 1a resposta vencido e ainda sem cumprir (mesmo criterio da web).
  bool get slaViolado =>
      slaCumprido == false &&
      slaPrazo != null &&
      slaPrazo!.isBefore(DateTime.now());

  factory ConversaSupervisor.fromJson(Map<String, dynamic> j) {
    final ult = j['ultima_mensagem'];
    return ConversaSupervisor(
      id: inteiro(j['id']),
      contato: textoOuNulo(j['contact_name']),
      telefone: textoOuNulo(j['whatsapp_phone']) ?? '',
      status: textoOuNulo(j['status']) ?? '',
      prioridade: inteiro(j['priority'], 1),
      departamento: textoOuNulo(j['department']),
      atendenteId: inteiroOuNulo(j['assigned_to']),
      atendenteNome: textoOuNulo(j['atendente_nome']),
      naoLidas: inteiro(j['unread_count']),
      totalMensagens: inteiro(j['total_messages']),
      sentimento: textoOuNulo(j['current_sentiment']),
      botEstado: textoOuNulo(j['bot_state']),
      protocolo: textoOuNulo(j['protocol_number']),
      slaCumprido: booleanoOuNulo(j['sla_first_response_met']),
      slaPrazo: dataUtc(j['sla_first_response_target']),
      atualizadaEm: dataUtc(j['updated_at']),
      encerradaEm: dataUtc(j['closed_at']),
      motivoEncerramento: textoOuNulo(j['close_reason']),
      nota: inteiroOuNulo(j['rating']),
      resumoIa: textoOuNulo(j['ai_summary']),
      categoriaIa: textoOuNulo(j['ai_category']),
      canal: textoOuNulo(j['channel']),
      tempoRespostaSeg: inteiroOuNulo(j['response_time_seconds']),
      ultima: ult is Map
          ? UltimaMensagem(
              texto: textoOuNulo(ult['text']),
              direcao: textoOuNulo(ult['direction']),
              tipo: textoOuNulo(ult['content_type']),
            )
          : null,
    );
  }
}

class AtendenteOpcao {
  const AtendenteOpcao(this.id, this.nome, [this.contagem]);
  final int id;
  final String nome;
  final int? contagem;
}

class PaginaConversas {
  const PaginaConversas({
    this.conversas = const [],
    this.atendentes = const [],
    this.contagemPorAtendente = const {},
    this.semAtendente = 0,
    this.total = 0,
  });
  final List<ConversaSupervisor> conversas;
  final List<AtendenteOpcao> atendentes;
  final Map<int, int> contagemPorAtendente;
  final int semAtendente;
  final int total;

  factory PaginaConversas.fromJson(Map<String, dynamic> j) {
    final pag = j['pagination'];
    final conversas = listaDeMapas(
      j['conversations'],
    ).map(ConversaSupervisor.fromJson).toList();
    return PaginaConversas(
      conversas: conversas,
      atendentes: [
        for (final a in listaDeMapas(j['atendentes']))
          AtendenteOpcao(
            inteiro(a['id']),
            textoOuNulo(a['nome']) ?? 'Sem nome',
          ),
      ],
      contagemPorAtendente: {
        for (final a in listaDeMapas(j['agentCounts']))
          inteiro(a['id']): inteiro(a['count']),
      },
      semAtendente: inteiro(j['unassignedCount']),
      total: pag is Map
          ? inteiro(pag['total'], conversas.length)
          : conversas.length,
    );
  }
}
