/// Busca de endereço por CEP e geocodificação (lógica pura).
library;

class EnderecoCep {
  const EnderecoCep({this.logradouro, this.bairro, this.cidade, this.uf});

  final String? logradouro, bairro, cidade, uf;

  /// Lê a resposta do opencep.com (`logradouro`, `bairro`, `localidade`, `uf`).
  static EnderecoCep? deJson(Object? bruto) {
    if (bruto is! Map) return null;
    String? campo(String k) {
      final t = bruto[k]?.toString().trim();
      return (t == null || t.isEmpty) ? null : t;
    }

    final e = EnderecoCep(
      logradouro: campo('logradouro'),
      bairro: campo('bairro'),
      cidade: campo('localidade'),
      uf: campo('uf')?.toUpperCase(),
    );
    final vazio =
        e.logradouro == null &&
        e.bairro == null &&
        e.cidade == null &&
        e.uf == null;
    return vazio ? null : e;
  }
}

/// Textos de busca do mais preciso ao mais genérico, como a web: rua e
/// número, rua, CEP e por fim cidade. Exige cidade e UF.
List<String> consultasGeocodificacao({
  required String rua,
  required String numero,
  required String cidade,
  required String uf,
  required String cep,
}) {
  final c = cidade.trim(), u = uf.trim();
  if (c.isEmpty || u.isEmpty) return const [];
  final r = rua.trim(), n = numero.trim();
  final semNumero = n.isEmpty || n.toUpperCase() == 'S/N';
  final cepLimpo = cep.replaceAll(RegExp(r'\D'), '');
  return [
    if (r.isNotEmpty && !semNumero) '$r, $n, $c, $u, Brasil',
    if (r.isNotEmpty) '$r, $c, $u, Brasil',
    if (cepLimpo.length == 8) '$cepLimpo, $c, $u, Brasil',
    '$c, $u, Brasil',
  ];
}

/// Primeira coordenada válida da resposta do Nominatim (lista de objetos
/// com `lat`/`lon` em texto).
({double lat, double lng})? lerCoordenadaNominatim(Object? bruto) {
  if (bruto is! List || bruto.isEmpty) return null;
  final p = bruto.first;
  if (p is! Map) return null;
  final lat = double.tryParse('${p['lat']}');
  final lng = double.tryParse('${p['lon']}');
  if (lat == null || lng == null) return null;
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
  return (lat: lat, lng: lng);
}
