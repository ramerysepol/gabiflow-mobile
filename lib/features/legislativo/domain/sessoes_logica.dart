// Regras puras de sessoes, pauta e briefing (sem Flutter).

import '../data/models/sessao_model.dart';
import 'formatos.dart';

class GrupoSessoes {
  const GrupoSessoes({required this.proximas, required this.passadas});
  final List<SessaoResumo> proximas;
  final List<SessaoResumo> passadas;
}

/// Proximas (data >= hoje, mais proxima primeiro) e passadas (mais recente
/// primeiro). [hoje] em "AAAA-MM-DD".
GrupoSessoes agruparSessoes(List<SessaoResumo> sessoes, String hoje) {
  final ordenadas = [...sessoes]
    ..sort((a, b) {
      final c = a.data.compareTo(b.data);
      return c != 0 ? c : (a.hora ?? '').compareTo(b.hora ?? '');
    });
  return GrupoSessoes(
    proximas: ordenadas.where((s) => s.data.compareTo(hoje) >= 0).toList(),
    passadas: ordenadas
        .where((s) => s.data.compareTo(hoje) < 0)
        .toList()
        .reversed
        .toList(),
  );
}

typedef PeriodoSessoes = ({String rotulo, String de, String ate});

/// Atalhos de periodo da web: proximos 30 dias, este mes, ultimos 30 dias.
List<PeriodoSessoes> atalhosPeriodo(DateTime hoje) {
  DateTime somar(int dias) => DateTime(hoje.year, hoje.month, hoje.day + dias);
  return [
    (
      rotulo: 'Próximos 30 dias',
      de: paraDataApi(somar(-7)),
      ate: paraDataApi(somar(30)),
    ),
    (
      rotulo: 'Este mês',
      de: paraDataApi(DateTime(hoje.year, hoje.month, 1)),
      ate: paraDataApi(DateTime(hoje.year, hoje.month + 1, 0)),
    ),
    (
      rotulo: 'Últimos 30 dias',
      de: paraDataApi(somar(-30)),
      ate: paraDataApi(hoje),
    ),
  ];
}

const _semana = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];

/// "ter, 11/11/2026 às 14:00" a partir de "2026-11-11" e "14:00".
String dataSessaoLegivel(String data, String? hora) {
  final d = DateTime.tryParse(data);
  if (d == null) return data;
  final dia = _semana[d.weekday - 1];
  final dd =
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  return '$dia, $dd${hora != null && hora.isNotEmpty ? ' às $hora' : ''}';
}

enum FiltroPauta { todos, parlamentar, monitorados }

List<ItemPauta> filtrarPauta(List<ItemPauta> itens, FiltroPauta f) =>
    switch (f) {
      FiltroPauta.parlamentar => itens.where((i) => i.doParlamentar).toList(),
      FiltroPauta.monitorados => itens.where((i) => i.deMonitorado).toList(),
      FiltroPauta.todos => itens,
    };

/// pautaItemId -> posicao do briefing (so quando pronto).
Map<int, String> posicoesPorItem(Briefing? b) => {
  if (b != null && b.pronto)
    for (final i in b.itens) i.pautaItemId: i.posicao,
};

/// Corpo do PATCH do briefing so com o que mudou; nulo se nada mudou.
Map<String, dynamic>? diffEdicaoItem(
  ItemBriefing item, {
  required String posicao,
  required String justificativa,
}) {
  final corpo = <String, dynamic>{};
  if (posicao != item.posicao) corpo['posicao'] = posicao;
  if (justificativa.trim() != item.justificativa) {
    corpo['justificativa'] = justificativa.trim();
  }
  if (corpo.isEmpty) return null;
  return {'pautaItemId': item.pautaItemId, ...corpo};
}

/// Rotulo do botao principal do briefing.
String rotuloBotaoBriefing(Briefing? b, {required bool gerando}) {
  if (gerando) return 'Gerando com a IA…';
  if (b == null) return 'Gerar briefing';
  if (b.pronto) return 'Gerar novamente';
  if (b.status == 'erro' || b.presoEm()) return 'Tentar de novo';
  return 'Gerar briefing';
}

/// Texto curto do resultado de uma sincronizacao.
String resumoSincronizacao({
  required int novas,
  required int atualizadas,
  required int tramitacoes,
  int votacoes = 0,
  int alertas = 0,
}) {
  final p = <String>[
    plural(novas, 'nova', 'novas'),
    plural(atualizadas, 'atualizada', 'atualizadas'),
    '$tramitacoes ${tramitacoes == 1 ? 'tramitação' : 'tramitações'}',
    if (votacoes > 0) '$votacoes ${votacoes == 1 ? 'votação' : 'votações'}',
    if (alertas > 0) plural(alertas, 'alerta', 'alertas'),
  ];
  return p.join(' · ');
}
