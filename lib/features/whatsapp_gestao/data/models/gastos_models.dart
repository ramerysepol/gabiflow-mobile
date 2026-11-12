// Modelo de GET /api/whatsapp/meta-costs.
import '../../../../core/formatacao/moeda.dart';

int _i(Object? v) => numeroDe(v).round();
List<Map<String, dynamic>> _lista(Object? v) => (v as List? ?? [])
    .whereType<Map<dynamic, dynamic>>()
    .map((e) => e.cast<String, dynamic>())
    .toList();

class CategoriaGasto {
  const CategoriaGasto({
    required this.nome,
    required this.rotulo,
    required this.quantidade,
    required this.custoUsd,
    required this.custoBrl,
    required this.precoBrl,
  });
  final String nome, rotulo;
  final int quantidade;
  final double custoUsd, custoBrl, precoBrl;
}

class DiaGasto {
  const DiaGasto(this.data, this.custoBrl, this.quantidade);
  final String data;
  final double custoBrl;
  final int quantidade;
}

class CategoriaLocal {
  const CategoriaLocal(this.rotulo, this.entregues, this.custoBrl);
  final String rotulo;
  final int entregues;
  final double custoBrl;
}

class GastosMeta {
  const GastosMeta({
    required this.temCredenciais,
    required this.analyticsAtivo,
    required this.cotacao,
    required this.totalUsd,
    required this.totalBrl,
    required this.conversas,
    required this.mediaBrl,
    required this.categorias,
    required this.dias,
    required this.nota,
    this.local,
    this.erro,
    this.precisaHabilitar = false,
  });
  final bool temCredenciais;
  final bool analyticsAtivo;
  final double cotacao;
  final double totalUsd, totalBrl, mediaBrl;
  final int conversas;
  final List<CategoriaGasto> categorias;
  final List<DiaGasto> dias;
  final String? nota;
  final GastosLocais? local;

  /// Mensagem da rota quando success=false (ex.: sem credenciais Meta).
  final String? erro;

  /// A rota devolve `needsEnabling: true` (primeiro nivel) quando a analise de
  /// templates nao esta habilitada na Meta: so' ai oferece /meta-analytics/enable.
  final bool precisaHabilitar;

  bool get podeTentarHabilitar => precisaHabilitar;

  factory GastosMeta.fromEnvelope(Map<String, dynamic> body) {
    final d = body['data'] is Map
        ? (body['data'] as Map).cast<String, dynamic>()
        : <String, dynamic>{};
    final s = d['summary'] is Map
        ? (d['summary'] as Map).cast<String, dynamic>()
        : <String, dynamic>{};
    final Map<dynamic, dynamic> pr = d['pricing'] is Map
        ? d['pricing'] as Map
        : const {};
    final lc = d['localCampaigns'];
    return GastosMeta(
      temCredenciais: d['hasMetaCredentials'] == true,
      analyticsAtivo: d['analyticsEnabled'] == true,
      cotacao: numeroDe(d['dollarRate']),
      totalUsd: numeroDe(s['totalCostUSD']),
      totalBrl: numeroDe(s['totalCostBRL']),
      mediaBrl: numeroDe(s['averageCostPerConversationBRL']),
      conversas: _i(s['totalConversations']),
      categorias: [
        for (final c in _lista(d['categories']))
          CategoriaGasto(
            nome: c['name']?.toString() ?? '',
            rotulo: c['label']?.toString() ?? c['name']?.toString() ?? '',
            quantidade: _i(c['conversations'] ?? c['messages']),
            custoUsd: numeroDe(c['costUSD']),
            custoBrl: numeroDe(c['costBRL']),
            precoBrl: numeroDe(c['pricePerConversationBRL']),
          ),
      ],
      dias: _agruparDias(_lista(d['daily'])),
      nota: pr['note']?.toString(),
      local: lc is Map
          ? GastosLocais.fromJson(lc.cast<String, dynamic>())
          : null,
      erro: body['success'] == true ? null : body['error']?.toString(),
      precisaHabilitar: body['needsEnabling'] == true,
    );
  }

  /// A rota devolve uma linha por dia E categoria: soma por dia.
  static List<DiaGasto> _agruparDias(List<Map<String, dynamic>> linhas) {
    final porDia = <String, (double, int)>{};
    for (final l in linhas) {
      final k = l['date']?.toString() ?? '';
      final atual = porDia[k] ?? (0.0, 0);
      porDia[k] = (
        atual.$1 + numeroDe(l['costBRL']),
        atual.$2 + _i(l['conversations'] ?? l['sent']),
      );
    }
    final chaves = porDia.keys.toList()..sort();
    return [for (final k in chaves) DiaGasto(k, porDia[k]!.$1, porDia[k]!.$2)];
  }
}

class GastosLocais {
  const GastosLocais({
    required this.campanhas,
    required this.enviados,
    required this.entregues,
    required this.totalBrl,
    required this.categorias,
  });
  final int campanhas, enviados, entregues;
  final double totalBrl;
  final List<CategoriaLocal> categorias;

  factory GastosLocais.fromJson(Map<String, dynamic> j) => GastosLocais(
    campanhas: _i(j['totalCampanhas']),
    enviados: _i(j['totalEnviados']),
    entregues: _i(j['totalEntregues']),
    totalBrl: numeroDe(j['totalCostBRL']),
    categorias: [
      for (final c in _lista(j['categories']))
        CategoriaLocal(
          c['label']?.toString() ?? c['name']?.toString() ?? '',
          _i(c['entregues']),
          numeroDe(c['costBRL']),
        ),
    ],
  );
}
