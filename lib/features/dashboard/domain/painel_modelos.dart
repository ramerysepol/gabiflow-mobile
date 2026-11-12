/// Modelos manuais de `data.panel` (GET /api/mobile/dashboard?period=...).
/// Blocos nulos seguem a regra de bloco_painel.dart.
library;

int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
double _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
String _s(dynamic v) => v?.toString() ?? '';
String? _sn(dynamic v) => v?.toString();
DateTime? _dt(dynamic v) =>
    v == null ? null : DateTime.tryParse('$v')?.toLocal();
Map<String, dynamic>? _m(dynamic v) =>
    v is Map<dynamic, dynamic> ? Map<String, dynamic>.from(v) : null;
List<T>? _lista<T>(dynamic v, T Function(Map<String, dynamic>) f) => v is List
    ? v
          .whereType<Map<dynamic, dynamic>>()
          .map((e) => f(Map<String, dynamic>.from(e)))
          .toList()
    : null;

class PainelWidgets {
  const PainelWidgets({
    this.stats = false,
    this.finances = false,
    this.recentActivities = false,
    this.demands = false,
    this.events = false,
    this.categories = false,
    this.geographic = false,
  });

  final bool stats,
      finances,
      recentActivities,
      demands,
      events,
      categories,
      geographic;

  factory PainelWidgets.fromJson(Map<String, dynamic>? j) => PainelWidgets(
    stats: j?['stats'] == true,
    finances: j?['finances'] == true,
    recentActivities: j?['recentActivities'] == true,
    demands: j?['demands'] == true,
    events: j?['events'] == true,
    categories: j?['categories'] == true,
    geographic: j?['geographic'] == true,
  );
}

class PainelStats {
  const PainelStats(
    this.municipesAtivos,
    this.demandasAbertas,
    this.eventosSemana,
  );
  final int municipesAtivos, demandasAbertas, eventosSemana;

  factory PainelStats.fromJson(Map<String, dynamic> j) => PainelStats(
    _i(j['activeConstituents']),
    _i(j['openDemands']),
    _i(j['weekEvents']),
  );
}

class PainelVerba {
  const PainelVerba({
    required this.titulo,
    required this.valor,
    required this.negativo,
    this.variacao,
  });
  final String titulo, valor;
  final bool negativo;
  final String? variacao;

  factory PainelVerba.fromJson(Map<String, dynamic> j) => PainelVerba(
    titulo: _s(j['title']).isEmpty ? 'Saldo da verba' : _s(j['title']),
    valor: _s(j['value']),
    negativo: j['negativo'] == true || _d(j['saldo']) < 0,
    variacao: _sn(j['change']),
  );
}

class PainelDemanda {
  const PainelDemanda({
    required this.id,
    required this.titulo,
    this.protocolo,
    this.municipe,
    this.prioridade,
    this.status,
    this.data,
  });
  final int id;
  final String titulo;
  final String? protocolo, municipe, prioridade, status;
  final DateTime? data;

  factory PainelDemanda.fromJson(Map<String, dynamic> j) => PainelDemanda(
    id: _i(j['id']),
    titulo: _s(j['title']),
    protocolo: _sn(j['protocol']),
    municipe: _sn(j['constituent']),
    prioridade: _sn(j['priority']),
    status: _sn(j['status']),
    data: _dt(j['date']),
  );
}

class PainelEvento {
  const PainelEvento({
    required this.id,
    required this.titulo,
    this.inicio,
    this.local,
    this.diaInteiro = false,
  });
  final String id, titulo;
  final DateTime? inicio;
  final String? local;
  final bool diaInteiro;

  factory PainelEvento.fromJson(Map<String, dynamic> j) => PainelEvento(
    id: _s(j['id']),
    titulo: _s(j['title']),
    inicio: _dt(j['date']),
    local: _sn(j['location']),
    diaInteiro: j['allDay'] == true,
  );
}

class PainelBarra {
  const PainelBarra(this.rotulo, this.quantidade);
  final String rotulo;
  final int quantidade;
}

class PainelCategoria {
  const PainelCategoria(this.nome, this.quantidade, this.percentual);
  final String nome;
  final int quantidade;
  final double percentual;
}

class PainelCidade {
  const PainelCidade(this.cidade, this.quantidade, this.percentual);
  final String cidade;
  final int quantidade;
  final double percentual;
}

class PainelPaginacao {
  const PainelPaginacao({this.pagina = 1, this.totalPaginas = 1});
  final int pagina, totalPaginas;
  bool get temAnterior => pagina > 1;
  bool get temProxima => pagina < totalPaginas;
}

class PainelAtividade {
  const PainelAtividade({
    required this.tipo,
    required this.autor,
    required this.titulo,
    this.demandaId,
    this.data,
  });
  final String tipo, autor, titulo;
  final int? demandaId;
  final DateTime? data;

  factory PainelAtividade.fromJson(Map<String, dynamic> j) => PainelAtividade(
    tipo: _s(j['type']),
    autor: _s(j['author']).isEmpty ? 'Alguém' : _s(j['author']),
    titulo: _s(j['relatedTitle']),
    demandaId: j['relatedId'] == null ? null : _i(j['relatedId']),
    data: _dt(j['date']),
  );
}

class PainelDashboard {
  const PainelDashboard({
    required this.widgets,
    this.stats,
    this.verba,
    this.demandasRecentes,
    this.eventos,
    this.graficoAtividades,
    this.categorias,
    this.cidades,
    this.paginacaoCidades = const PainelPaginacao(),
    this.atividades,
  });

  final PainelWidgets widgets;
  final PainelStats? stats;
  final PainelVerba? verba;
  final List<PainelDemanda>? demandasRecentes;
  final List<PainelEvento>? eventos;
  final List<PainelBarra>? graficoAtividades;
  final List<PainelCategoria>? categorias;
  final List<PainelCidade>? cidades;
  final PainelPaginacao paginacaoCidades;
  final List<PainelAtividade>? atividades;

  factory PainelDashboard.fromJson(Map<String, dynamic> j) {
    final pag = _m(j['geographicPagination']);
    final stats = _m(j['stats']);
    final budget = _m(j['budget']);
    return PainelDashboard(
      widgets: PainelWidgets.fromJson(_m(j['widgets'])),
      stats: stats == null ? null : PainelStats.fromJson(stats),
      verba: budget == null ? null : PainelVerba.fromJson(budget),
      demandasRecentes: _lista(j['recentDemands'], PainelDemanda.fromJson),
      eventos: _lista(j['upcomingEvents'], PainelEvento.fromJson),
      graficoAtividades: _lista(
        j['activityChart'],
        (e) => PainelBarra(_s(e['category']), _i(e['quantidade'])),
      ),
      categorias: _lista(
        j['categories'],
        (e) =>
            PainelCategoria(_s(e['name']), _i(e['count']), _d(e['percentage'])),
      ),
      cidades: _lista(
        j['geographicDistribution'],
        (e) => PainelCidade(_s(e['city']), _i(e['count']), _d(e['percentage'])),
      ),
      paginacaoCidades: pag == null
          ? const PainelPaginacao()
          : PainelPaginacao(
              pagina: _i(pag['page']).clamp(1, 1 << 20),
              totalPaginas: _i(pag['totalPages']).clamp(1, 1 << 20),
            ),
      atividades: _lista(j['recentActivities'], PainelAtividade.fromJson),
    );
  }
}
