import 'json_ler.dart';

/// Uma tramitacao da proposicao vinculada.
class TramitacaoItem {
  const TramitacaoItem({required this.descricao, this.data, this.orgao});
  final String descricao;
  final String? data;
  final String? orgao;
}

/// Situacao e ultimas tramitacoes (GET /api/mobile/legislativo/proposicoes/:id).
class TramitacaoOficial {
  const TramitacaoOficial({
    required this.identificacao,
    required this.situacao,
    required this.situacaoEm,
    required this.orgaoAtual,
    required this.pendenteVinculo,
    required this.ultimas,
  });
  final String? identificacao;
  final String? situacao;
  final String? situacaoEm;
  final String? orgaoAtual;
  final bool pendenteVinculo;
  final List<TramitacaoItem> ultimas;

  factory TramitacaoOficial.fromJson(Map<String, dynamic> j, {int max = 5}) {
    final todas = listaMapas(j['tramitacoes']);
    // Mais recentes primeiro (data ISO compara como texto, como a web).
    todas.sort(
      (a, b) => (texto(b['data']) ?? '').compareTo(texto(a['data']) ?? ''),
    );
    return TramitacaoOficial(
      identificacao: texto(j['identificacao']),
      situacao: texto(j['situacao']),
      situacaoEm: texto(j['situacaoEm']),
      orgaoAtual: texto(j['orgaoAtual']),
      pendenteVinculo: booleano(j['pendenteVinculo']) ?? false,
      ultimas: [
        for (final t in todas.take(max))
          TramitacaoItem(
            descricao:
                texto(t['descricao']) ??
                texto(t['despacho']) ??
                texto(t['situacao']) ??
                '—',
            data: texto(t['data']),
            orgao: texto(t['orgao']),
          ),
      ],
    );
  }
}

/// "2026-11-05T00:00:00Z" -> "05/11/2026"; vazio -> "—".
String dataCurta(String? iso) {
  if (iso == null || iso.length < 10) return '—';
  final p = iso.substring(0, 10).split('-');
  if (p.length != 3) return '—';
  return '${p[2]}/${p[1]}/${p[0]}';
}

/// Resume o texto em ate [max] caracteres.
String resumirTexto(String t, [int max = 160]) {
  final s = t.replaceAll(RegExp(r'\s+'), ' ').trim();
  return s.length <= max ? s : '${s.substring(0, max).trimRight()}…';
}
