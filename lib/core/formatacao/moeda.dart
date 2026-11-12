/// Converte o que a API devolver para valor (Postgres manda DECIMAL como
/// texto: "1234.50"). Nulo/invalido vira 0.
double numeroDe(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim().replaceAll(',', '.')) ?? 0;
  return 0;
}

String _milhares(String inteiro) {
  final b = StringBuffer();
  for (var i = 0; i < inteiro.length; i++) {
    if (i > 0 && (inteiro.length - i) % 3 == 0) b.write('.');
    b.write(inteiro[i]);
  }
  return b.toString();
}

/// "R$ 1.234,56" (negativo: "-R$ 1.234,56"). Nao depende de locale.
String formatarMoeda(num? valor) {
  final v = (valor ?? 0).toDouble();
  final neg = v < 0 && v.abs() >= 0.005;
  final cents = (v.abs() * 100).round();
  final inteiro = _milhares((cents ~/ 100).toString());
  final dec = (cents % 100).toString().padLeft(2, '0');
  return '${neg ? '-' : ''}R\$ $inteiro,$dec';
}

/// Moeda compacta: "R$ 950", "R$ 1,2 mil", "R$ 1,2 mi", "R$ 3 bi".
/// Uma casa decimal, omitida quando for zero.
String formatarMoedaCompacta(num? valor) {
  final v = (valor ?? 0).toDouble();
  final a = v.abs();
  final (div, sufixo) = a >= 1e9
      ? (1e9, ' bi')
      : a >= 1e6
      ? (1e6, ' mi')
      : a >= 1e3
      ? (1e3, ' mil')
      : (1.0, '');
  var s = (a / div).toStringAsFixed(sufixo.isEmpty ? 0 : 1);
  if (s.endsWith(',0') || s.endsWith('.0')) s = s.substring(0, s.length - 2);
  s = s.replaceAll('.', ',');
  final zero = double.parse(s.replaceAll(',', '.')) == 0;
  return '${v < 0 && !zero ? '-' : ''}R\$ $s$sufixo';
}
