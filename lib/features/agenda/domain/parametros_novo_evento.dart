/// Parâmetros de query de `/home/agenda/new`: abrem o formulário já com
/// vínculo, título e local. Lógica pura.
library;

class ParametrosNovoEvento {
  const ParametrosNovoEvento({
    this.id,
    this.eleitorId,
    this.eleitorNome,
    this.demandaId,
    this.demandaTitulo,
    this.titulo,
    this.local,
  });

  /// Edição (`?id=`).
  final String? id;
  final int? eleitorId;
  final String? eleitorNome;
  final int? demandaId;
  final String? demandaTitulo;
  final String? titulo;
  final String? local;

  factory ParametrosNovoEvento.deQuery(Map<String, String> q) {
    String? texto(String chave) {
      final t = q[chave]?.trim();
      return (t == null || t.isEmpty) ? null : t;
    }

    int? numero(String chave) {
      final n = int.tryParse(texto(chave) ?? '');
      return (n == null || n <= 0) ? null : n;
    }

    final eleitorId = numero('eleitorId');
    final demandaId = numero('demandaId');
    return ParametrosNovoEvento(
      id: texto('id'),
      eleitorId: eleitorId,
      // O nome só vale junto do id.
      eleitorNome: eleitorId == null ? null : texto('eleitorNome'),
      demandaId: demandaId,
      demandaTitulo: demandaId == null ? null : texto('demandaTitulo'),
      titulo: texto('titulo'),
      local: texto('local'),
    );
  }
}

/// Monta `/home/agenda/new?...` (codifica os textos).
String rotaNovoEvento({
  int? eleitorId,
  String? eleitorNome,
  int? demandaId,
  String? demandaTitulo,
  String? titulo,
  String? local,
}) {
  final q = <String, String>{
    if (eleitorId != null) 'eleitorId': '$eleitorId',
    if (eleitorId != null && (eleitorNome ?? '').trim().isNotEmpty)
      'eleitorNome': eleitorNome!.trim(),
    if (demandaId != null) 'demandaId': '$demandaId',
    if (demandaId != null && (demandaTitulo ?? '').trim().isNotEmpty)
      'demandaTitulo': demandaTitulo!.trim(),
    if ((titulo ?? '').trim().isNotEmpty) 'titulo': titulo!.trim(),
    if ((local ?? '').trim().isNotEmpty) 'local': local!.trim(),
  };
  return Uri(
    path: '/home/agenda/new',
    queryParameters: q.isEmpty ? null : q,
  ).toString();
}
