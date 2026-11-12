// Modelos de campanhas (GET /api/whatsapp/campaigns e /campaigns/[id]).
import '../../../../core/formatacao/data_hora.dart';
import '../../../../core/formatacao/moeda.dart';

int _int(Object? v) => numeroDe(v).round();

class Campanha {
  const Campanha({
    required this.id,
    required this.nome,
    required this.status,
    this.descricao,
    this.totalDestinatarios = 0,
    this.totalValidos = 0,
    this.totalInvalidos = 0,
    this.totalEnviados = 0,
    this.totalEntregues = 0,
    this.totalLidos = 0,
    this.totalErros = 0,
    this.taxaEntrega = 0,
    this.taxaLeitura = 0,
    this.agendadaPara,
    this.iniciadaEm,
    this.concluidaEm,
    this.criadaEm,
    this.criadoPor,
  });

  final int id;
  final String nome;
  final String status;
  final String? descricao;
  final int totalDestinatarios;
  final int totalValidos;
  final int totalInvalidos;
  final int totalEnviados;
  final int totalEntregues;
  final int totalLidos;
  final int totalErros;
  final double taxaEntrega;
  final double taxaLeitura;
  final DateTime? agendadaPara;
  final DateTime? iniciadaEm;
  final DateTime? concluidaEm;
  final DateTime? criadaEm;
  final String? criadoPor;

  factory Campanha.fromJson(Map<String, dynamic> j) => Campanha(
    id: _int(j['id']),
    nome: j['nome']?.toString() ?? 'Campanha',
    status: j['status']?.toString() ?? '',
    descricao: j['descricao']?.toString(),
    totalDestinatarios: _int(j['total_destinatarios']),
    totalValidos: _int(j['total_validos']),
    totalInvalidos: _int(j['total_invalidos']),
    totalEnviados: _int(j['total_enviados']),
    totalEntregues: _int(j['total_entregues']),
    totalLidos: _int(j['total_lidos']),
    totalErros: _int(j['total_erros']),
    taxaEntrega: numeroDe(j['taxa_entrega']),
    taxaLeitura: numeroDe(j['taxa_leitura']),
    agendadaPara: lerData(j['agendada_para']),
    iniciadaEm: lerData(j['iniciada_em']),
    concluidaEm: lerData(j['concluida_em']),
    criadaEm: lerData(j['created_at']),
    criadoPor: j['criado_por_nome']?.toString(),
  );
}

class PaginaCampanhas {
  const PaginaCampanhas({
    required this.itens,
    required this.total,
    required this.temMais,
  });
  final List<Campanha> itens;
  final int total;
  final bool temMais;

  factory PaginaCampanhas.fromData(Map<String, dynamic> data) {
    final lista = (data['campaigns'] as List? ?? [])
        .whereType<Map<dynamic, dynamic>>()
        .map((e) => Campanha.fromJson(e.cast<String, dynamic>()))
        .toList();
    final pg = data['pagination'];
    final Map<dynamic, dynamic> p = pg is Map ? pg : const {};
    return PaginaCampanhas(
      itens: lista,
      total: _int(p['total']),
      temMais: p['hasMore'] == true,
    );
  }
}

class LogEnvio {
  const LogEnvio({
    required this.id,
    required this.status,
    required this.telefone,
    this.nome,
    this.erro,
    this.enviadoEm,
    this.entregueEm,
    this.lidoEm,
  });
  final int id;
  final String status;
  final String telefone;
  final String? nome;
  final String? erro;
  final DateTime? enviadoEm;
  final DateTime? entregueEm;
  final DateTime? lidoEm;

  factory LogEnvio.fromJson(Map<String, dynamic> j) => LogEnvio(
    id: _int(j['id']),
    status: j['status']?.toString() ?? '',
    telefone: j['destinatario_telefone']?.toString() ?? '',
    nome: j['destinatario_nome']?.toString(),
    erro: j['erro_mensagem']?.toString(),
    enviadoEm: lerData(j['enviado_em']),
    entregueEm: lerData(j['entregue_em']),
    lidoEm: lerData(j['lido_em']),
  );
}

class DetalheCampanha {
  const DetalheCampanha({
    required this.campanha,
    required this.logs,
    required this.contagem,
    this.logsTotal,
  });
  final Campanha campanha;
  final List<LogEnvio> logs;

  /// Total de logs no servidor (so' vem de servidor que pagina os logs).
  final int? logsTotal;

  /// Soma dos status de envio (pendente..erro) das estatisticas.
  int get contagemTotal => [
    'pendente',
    'enviando',
    'enviado',
    'entregue',
    'lido',
    'erro',
  ].fold(0, (a, k) => a + (contagem[k] ?? 0));

  /// pendente/enviando/enviado/entregue/lido/erro/whatsapp_valido/invalido.
  final Map<String, int> contagem;

  factory DetalheCampanha.fromData(Map<String, dynamic> data) {
    final camp = data['campaign'];
    final stats = data['stats'];
    final total = data['logs_total'] ?? data['logsTotal'] ?? data['total_logs'];
    return DetalheCampanha(
      logsTotal: total == null ? null : _int(total),
      campanha: Campanha.fromJson(
        camp is Map ? camp.cast<String, dynamic>() : <String, dynamic>{},
      ),
      logs: (data['logs'] as List? ?? [])
          .whereType<Map<dynamic, dynamic>>()
          .map((e) => LogEnvio.fromJson(e.cast<String, dynamic>()))
          .toList(),
      contagem: stats is Map
          ? {for (final e in stats.entries) e.key.toString(): _int(e.value)}
          : const {},
    );
  }
}

/// Template Meta aprovado, no formato de GET /api/whatsapp/templates?source=meta.
class TemplateCampanha {
  const TemplateCampanha({
    required this.chave,
    required this.nome,
    required this.nomeMeta,
    required this.idioma,
    required this.categoria,
    required this.componentes,
    required this.texto,
    this.id,
  });
  final int? id;

  /// Valor usado pela web para identificar a escolha (nome Meta, senao id).
  final String chave;
  final String nome;
  final String nomeMeta;
  final String idioma;
  final String categoria;
  final List<dynamic> componentes;
  final String texto;

  factory TemplateCampanha.fromJson(
    Map<String, dynamic> j,
    List<dynamic> comps,
  ) {
    final nomeMeta = j['meta_template_name']?.toString() ?? '';
    final id = j['id'] is num ? (j['id'] as num).toInt() : null;
    return TemplateCampanha(
      id: id,
      chave: nomeMeta.isNotEmpty ? nomeMeta : '${id ?? ''}',
      nome: (j['nome'] ?? j['titulo'] ?? nomeMeta).toString(),
      nomeMeta: nomeMeta,
      idioma:
          j['meta_language']?.toString() ??
          j['language']?.toString() ??
          'pt_BR',
      categoria: (j['meta_category'] ?? j['categoria'] ?? 'UTILITY').toString(),
      componentes: comps,
      texto: j['texto_template']?.toString() ?? '',
    );
  }
}

class ResultadoProcessamento {
  const ResultadoProcessamento({
    required this.campanhaId,
    required this.validos,
    required this.invalidos,
    required this.optout,
    required this.minutos,
  });
  final int campanhaId;
  final int validos;
  final int invalidos;
  final int optout;
  final int minutos;

  factory ResultadoProcessamento.fromData(Map<String, dynamic> d) =>
      ResultadoProcessamento(
        campanhaId: _int(d['campaignId']),
        validos: _int(d['validRecipients']),
        invalidos: _int(d['invalidRecipients']),
        optout: _int(d['optoutRecipients']),
        minutos: _int(d['estimatedMinutes']),
      );
}
