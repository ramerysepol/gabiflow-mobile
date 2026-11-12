// Modelos de /api/whatsapp/stats (hub), /estatisticas e /usage-report.
// Contagens do Postgres chegam como texto: tudo passa por numeroDe.
import '../../../../core/formatacao/moeda.dart';

int _i(Object? v) => numeroDe(v).round();
List<Map<String, dynamic>> _lista(Object? v) => (v as List? ?? [])
    .whereType<Map<dynamic, dynamic>>()
    .map((e) => e.cast<String, dynamic>())
    .toList();
Map<String, dynamic> _mapa(Object? v) =>
    v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

class ResumoHub {
  const ResumoHub({
    this.ativas = 0,
    this.aguardando = 0,
    this.mensagensHoje = 0,
    this.templatesAprovados,
  });
  final int ativas;
  final int aguardando;
  final int mensagensHoje;

  /// Nulo quando a lista de templates nao pode ser lida.
  final int? templatesAprovados;

  factory ResumoHub.fromStats(Map<String, dynamic> data, int? aprovados) =>
      ResumoHub(
        ativas: _i(_mapa(data['conversations'])['active']),
        aguardando: _i(_mapa(data['conversations'])['waiting']),
        mensagensHoje: _i(_mapa(data['messages'])['total']),
        templatesAprovados: aprovados,
      );
}

class PontoDia {
  const PontoDia(this.data, this.a, [this.b = 0]);
  final String data;
  final int a;
  final int b;
}

class Atendente {
  const Atendente(
    this.nome,
    this.conversas,
    this.fechadas, {
    this.mensagensEnviadas = 0,
    this.tempoRespostaSegundos = 0,
  });
  final String nome;
  final int conversas;
  final int fechadas;
  final int mensagensEnviadas;

  /// Segundos; 0 = sem medição.
  final int tempoRespostaSegundos;

  /// Percentual de conversas fechadas (0 sem conversas), como a web.
  int get taxaResolucao =>
      conversas > 0 ? (fechadas / conversas * 100).round() : 0;
}

/// Uma célula do mapa de calor hora x dia da semana (0 = domingo).
class PontoHora {
  const PontoHora(this.hora, this.diaSemana, this.total);
  final int hora;
  final int diaSemana;
  final int total;
}

class Estatisticas {
  const Estatisticas({
    required this.resumo,
    required this.tipos,
    required this.conversasPorDia,
    required this.mensagensPorDia,
    required this.status,
    required this.atendentes,
    required this.topContatos,
    this.conversasPorHora = const [],
  });
  final Map<String, num> resumo;
  final Map<String, int> tipos;
  final List<PontoDia> conversasPorDia; // a = total, b = fechadas
  final List<PontoDia> mensagensPorDia; // a = recebidas, b = enviadas
  final Map<String, int> status;
  final List<Atendente> atendentes;
  final List<({String nome, String telefone, int mensagens})> topContatos;
  final List<PontoHora> conversasPorHora;

  num r(String k) => resumo[k] ?? 0;

  factory Estatisticas.fromData(Map<String, dynamic> d) {
    final g = _mapa(d['graficos']);
    return Estatisticas(
      resumo: {
        for (final e in _mapa(d['resumo']).entries) e.key: numeroDe(e.value),
      },
      tipos: {
        for (final e in _mapa(d['tipos_mensagem']).entries) e.key: _i(e.value),
      },
      conversasPorDia: [
        for (final m in _lista(g['conversas_por_dia']))
          PontoDia(
            m['data']?.toString() ?? '',
            _i(m['total']),
            _i(m['fechadas']),
          ),
      ],
      mensagensPorDia: [
        for (final m in _lista(g['mensagens_por_dia']))
          PontoDia(
            m['data']?.toString() ?? '',
            _i(m['recebidas']),
            _i(m['enviadas']),
          ),
      ],
      status: {
        for (final m in _lista(g['distribuicao_status']))
          m['status']?.toString() ?? '?': _i(m['total']),
      },
      atendentes: [
        for (final m in _lista(d['atendentes']))
          Atendente(
            m['nome']?.toString() ?? '-',
            _i(m['total_conversas']),
            _i(m['conversas_fechadas']),
            mensagensEnviadas: _i(m['mensagens_enviadas']),
            tempoRespostaSegundos: _i(m['tempo_resposta_medio']),
          ),
      ],
      conversasPorHora: [
        for (final m in _lista(g['conversas_por_hora']))
          if (_i(m['hora']) >= 0 &&
              _i(m['hora']) < 24 &&
              _i(m['dia_semana']) >= 0 &&
              _i(m['dia_semana']) < 7)
            PontoHora(_i(m['hora']), _i(m['dia_semana']), _i(m['total'])),
      ],
      topContatos: [
        for (final m in _lista(d['top_contatos']))
          (
            nome: (m['contact_name'] ?? '').toString(),
            telefone: (m['whatsapp_phone'] ?? '').toString(),
            mensagens: _i(m['total_mensagens']),
          ),
      ],
    );
  }
}

/// /usage-report — contrato REAL da rota (a pagina web le campos diferentes
/// dos que a rota devolve; o app segue a rota).
class RelatorioUso {
  const RelatorioUso({
    required this.dias,
    required this.totalMensagens,
    required this.recebidas,
    required this.enviadas,
    required this.conversasUnicas,
    required this.contatosUnicos,
    required this.tempoRespostaMin,
    required this.diario,
    required this.status,
    required this.horasPico,
    required this.sentimento,
    required this.atendentes,
  });
  final int dias;
  final int totalMensagens, recebidas, enviadas;
  final int conversasUnicas, contatosUnicos, tempoRespostaMin;
  final List<PontoDia> diario; // a = recebidas, b = enviadas
  final Map<String, int> status;
  final List<int> horasPico; // 24 posicoes
  final Map<String, int> sentimento;
  final List<({String nome, int conversas, int mensagens})> atendentes;

  /// Le o formato da pagina web (campos no topo de `data`: total_mensagens,
  /// volume_diario, pico_por_hora, top_atendentes, sentimentos) e, na falta
  /// deles (servidor antigo), o formato aninhado (resumo, diario, ...).
  factory RelatorioUso.fromData(Map<String, dynamic> d) {
    final r = _mapa(d['resumo']);
    Object? pick(String novo, String antigo) => d[novo] ?? r[antigo];

    final horas = List<int>.filled(24, 0);
    final pico = d['pico_por_hora'];
    if (pico is List && pico.length == 24) {
      for (var h = 0; h < 24; h++) {
        horas[h] = _i(pico[h]);
      }
    } else {
      for (final m in _lista(d['horarios_pico'])) {
        final h = _i(m['hora']);
        if (h >= 0 && h < 24) horas[h] = _i(m['total']);
      }
    }

    final novoDiario = _lista(d['volume_diario']);
    final diario = novoDiario.isNotEmpty
        ? [
            for (final m in novoDiario)
              PontoDia(
                m['data']?.toString() ?? '',
                _i(m['recebidas']),
                _i(m['enviadas']),
              ),
          ]
        : [
            for (final m in _lista(d['diario']))
              PontoDia(
                m['dia']?.toString() ?? '',
                _i(m['recebidas']),
                _i(m['enviadas']),
              ),
          ];

    final sent = d['sentimentos'];
    final sentimento = sent is Map
        ? {for (final e in sent.entries) e.key.toString(): _i(e.value)}
        : {
            for (final m in _lista(d['sentimento']))
              m['sentimento']?.toString() ?? 'neutro': _i(m['total']),
          };

    final novosAt = _lista(d['top_atendentes']);
    final atendentes = novosAt.isNotEmpty
        ? [
            for (final m in novosAt)
              (
                nome: m['nome']?.toString() ?? '-',
                conversas: _i(m['total_conversas']),
                mensagens: _i(m['total_mensagens']),
              ),
          ]
        : [
            for (final m in _lista(d['atendentes']))
              (
                nome: m['atendente']?.toString() ?? '-',
                conversas: _i(m['conversas']),
                mensagens: _i(m['mensagens_enviadas']),
              ),
          ];

    return RelatorioUso(
      dias: _i(d['periodo']),
      totalMensagens: _i(pick('total_mensagens', 'total_mensagens')),
      recebidas: _i(pick('mensagens_recebidas', 'recebidas')),
      enviadas: _i(pick('mensagens_enviadas', 'enviadas')),
      conversasUnicas: _i(pick('conversas_unicas', 'conversas_unicas')),
      contatosUnicos: _i(pick('contatos_unicos', 'contatos_unicos')),
      tempoRespostaMin: _i(
        pick('tempo_resposta_medio_min', 'tempo_resposta_min'),
      ),
      diario: diario,
      status: {
        for (final m in _lista(d['status_conversas']))
          m['status']?.toString() ?? '?': _i(m['total']),
      },
      horasPico: horas,
      sentimento: sentimento,
      atendentes: atendentes,
    );
  }
}
