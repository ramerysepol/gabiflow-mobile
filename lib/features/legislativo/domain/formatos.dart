// Formatacao de datas do Legislativo (logica pura, testavel).

import '../../../core/formatacao/data_hora.dart';

/// Data legivel de um instante da API. Instante UTC exatamente a meia-noite
/// e' tratado como "so data" (coluna DATE), para nao andar um dia no fuso.
String dataLegivel(DateTime? d) {
  if (d == null) return '—';
  if (d.isUtc && d.hour == 0 && d.minute == 0 && d.second == 0) {
    return formatarData(DateTime(d.year, d.month, d.day));
  }
  if (!d.isUtc && d.hour == 0 && d.minute == 0) return formatarData(d);
  return formatarDataHora(d);
}

/// "agora", "ha 5 min", "ha 3 h", "ontem", "ha 4 dias", ou a data.
String tempoRelativo(DateTime? d, {DateTime? agora}) {
  if (d == null) return '—';
  final ref = agora ?? DateTime.now();
  final diff = ref.difference(d);
  if (diff.isNegative) return dataLegivel(d);
  if (diff.inMinutes < 1) return 'agora';
  if (diff.inMinutes < 60) return 'há ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'há ${diff.inHours} h';
  if (diff.inDays == 1) return 'ontem';
  if (diff.inDays < 30) return 'há ${diff.inDays} dias';
  return dataLegivel(d);
}

/// Texto curto: espacos colapsados e reticencias; vazio vira "—".
String resumirTexto(String? texto, [int max = 160]) {
  final t = (texto ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (t.isEmpty) return '—';
  return t.length > max ? '${t.substring(0, max - 1).trimRight()}…' : t;
}

/// "yyyy-MM-dd" (parametro de data da API).
String paraDataApi(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Plural simples: `plural(1,'item','itens')` -> "1 item".
String plural(int n, String singular, String pluralTxt) =>
    '$n ${n == 1 ? singular : pluralTxt}';

/// R$ 1,5 mi · R$ 320 mil · R$ 950,00 (emendas de terceiros).
String reaisCurto(num v) {
  String n1(double x) => x.toStringAsFixed(1).replaceAll('.', ',');
  if (v >= 1000000) return 'R\$ ${n1(v / 1000000).replaceAll(',0', '')} mi';
  if (v >= 1000) return 'R\$ ${(v / 1000).round()} mil';
  return 'R\$ ${v.toStringAsFixed(2).replaceAll('.', ',')}';
}

/// Nomes do Portal da Transparencia vem em caixa alta: "ALICE DA SILVA" -> "Alice da Silva".
String nomeProprio(String? nome) {
  final n = (nome ?? '').trim();
  if (n.isEmpty) return '—';
  const minusculas = {'da', 'de', 'do', 'das', 'dos', 'e'};
  return n
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .map(
        (p) => minusculas.contains(p)
            ? p
            : (p.isEmpty ? p : p[0].toUpperCase() + p.substring(1)),
      )
      .join(' ');
}
