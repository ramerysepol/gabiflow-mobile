// Formatacao e periodos das telas de gestao (logica pura, testavel).
import '../../../core/formatacao/moeda.dart';

String doisDigitos(int n) => n.toString().padLeft(2, '0');

/// "2026-11-09" — formato aceito por /meta-costs (start/end).
String dataIso(DateTime d) =>
    '${d.year}-${doisDigitos(d.month)}-${doisDigitos(d.day)}';

/// "09/11" a partir de "2026-11-09" ou de um ISO completo.
String diaMes(String? iso) {
  if (iso == null || iso.length < 10) return '';
  return '${iso.substring(8, 10)}/${iso.substring(5, 7)}';
}

/// Igual a formatTempoResposta da web (segundos -> s/min/h; zero vira "-").
String tempoRespostaSegundos(num? segundos) {
  final s = (segundos ?? 0).toDouble();
  if (s <= 0) return '-';
  if (s < 60) return '${s.round()}s';
  if (s < 3600) return '${(s / 60).round()}min';
  return '${(s / 3600).round()}h';
}

String tempoRespostaMinutos(num? minutos) {
  final m = (minutos ?? 0).toDouble();
  if (m <= 0) return '-';
  if (m < 60) return '${m.round()} min';
  return '${(m / 60).toStringAsFixed(1).replaceAll('.', ',')} h';
}

/// "1.234" — inteiro com separador de milhar, sem depender de locale.
String inteiroPtBr(num? v) {
  final n = (v ?? 0).round();
  final neg = n < 0;
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return neg ? '-$b' : b.toString();
}

/// "US$ 1,23"
String moedaUsd(num? valor) {
  final v = (valor ?? 0).toDouble();
  return 'US\$ ${v.toStringAsFixed(2).replaceAll('.', ',')}';
}

String moedaBrl(num? valor) => formatarMoeda(valor);

/// Percentual com no maximo 1 casa: 12,5%.
String percentual(num? v) {
  final x = (v ?? 0).toDouble();
  final t = x == x.roundToDouble()
      ? x.toStringAsFixed(0)
      : x.toStringAsFixed(1);
  return '${t.replaceAll('.', ',')}%';
}

/// Periodos de /estatisticas (parametro `periodo`).
enum PeriodoEstatisticas {
  hoje('hoje', 'Hoje'),
  semana('semana', 'Última semana'),
  mes('mes', 'Último mês'),
  trimestre('trimestre', 'Último trimestre');

  const PeriodoEstatisticas(this.chave, this.rotulo);
  final String chave;
  final String rotulo;
}

/// Periodos (dias) de /usage-report — mesmos botoes da web.
const periodosUsoDias = <int>[7, 15, 30, 60];

/// Intervalo de /meta-costs.
typedef IntervaloGastos = ({DateTime inicio, DateTime fim});

IntervaloGastos intervaloGastosPadrao(DateTime hoje) => (
  inicio: DateTime(
    hoje.year,
    hoje.month,
    hoje.day,
  ).subtract(const Duration(days: 30)),
  fim: DateTime(hoje.year, hoje.month, hoje.day),
);

/// Nome da categoria Meta em portugues (CATEGORY_LABELS da rota).
String rotuloCategoriaMeta(String chave) => switch (chave.toUpperCase()) {
  'MARKETING' => 'Marketing',
  'UTILITY' => 'Utilidade',
  'AUTHENTICATION' => 'Autenticação',
  'SERVICE' => 'Atendimento',
  'REFERRAL_CONVERSION' => 'Conversão',
  'FREE_TIER' => 'Gratuito',
  'FREE_ENTRY_POINT' => 'Click to WhatsApp',
  _ => chave,
};

String rotuloStatusConversa(String s) => switch (s) {
  'active' => 'Ativas',
  'waiting' => 'Aguardando',
  'closed' => 'Fechadas',
  'archived' => 'Arquivadas',
  _ => s,
};

String rotuloSentimento(String s) => switch (s) {
  'positivo' => 'Positivo',
  'negativo' => 'Negativo',
  'neutro' => 'Neutro',
  _ => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}',
};
