// Modelos do pedido de emenda (shapes de lib/emendas: OpcoesEmendas e
// DestinacaoResumo). Parsing tolerante: campo ausente não derruba a tela.

String _s(dynamic v) => v?.toString() ?? '';
String? _sn(dynamic v) {
  final t = v?.toString().trim();
  return (t == null || t.isEmpty) ? null : t;
}

double _d(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;
List<Map<String, dynamic>> _lista(dynamic v) => v is List
    ? [
        for (final e in v)
          if (e is Map) Map<String, dynamic>.from(e),
      ]
    : const [];

class EmendaAberta {
  final int id;
  final int ano;
  final String titulo;
  final String tipo;
  final double saldo;
  const EmendaAberta({
    required this.id,
    required this.ano,
    required this.titulo,
    required this.tipo,
    required this.saldo,
  });

  factory EmendaAberta.fromJson(Map<String, dynamic> j) => EmendaAberta(
    id: _i(j['id']),
    ano: _i(j['ano']),
    titulo: _s(j['titulo']),
    tipo: _s(j['tipo']),
    saldo: _d(j['saldo']),
  );
}

class MunicipioRecente {
  final String ibge;
  final String nome;
  final String? uf;
  const MunicipioRecente({required this.ibge, required this.nome, this.uf});

  factory MunicipioRecente.fromJson(Map<String, dynamic> j) => MunicipioRecente(
    ibge: _s(j['ibge']),
    nome: _s(j['nome']),
    uf: _sn(j['uf']),
  );
}

class EmendaOpcoes {
  final List<String> areas;
  final List<String> beneficiarioTipos;
  final List<String> origens;
  final List<EmendaAberta> emendasAbertas;
  final List<MunicipioRecente> municipiosRecentes;

  const EmendaOpcoes({
    this.areas = const [],
    this.beneficiarioTipos = const [],
    this.origens = const [],
    this.emendasAbertas = const [],
    this.municipiosRecentes = const [],
  });

  factory EmendaOpcoes.fromJson(Map<String, dynamic> j) {
    List<String> strs(dynamic v) =>
        v is List ? [for (final e in v) e.toString()] : const [];
    return EmendaOpcoes(
      areas: strs(j['areas']),
      beneficiarioTipos: strs(j['beneficiarioTipos']),
      origens: strs(j['origens']),
      emendasAbertas: _lista(
        j['emendasAbertas'],
      ).map(EmendaAberta.fromJson).toList(),
      municipiosRecentes: _lista(
        j['municipiosRecentes'],
      ).map(MunicipioRecente.fromJson).where((m) => m.ibge.isNotEmpty).toList(),
    );
  }
}

/// Destinação (pedido) vinculada à demanda.
class EmendaDestinacao {
  final int id;
  final String area;
  final double valor;
  final String status;
  final String objeto;
  final String beneficiario;
  final String? emendaTitulo;
  final int? emendaAno;

  const EmendaDestinacao({
    required this.id,
    required this.area,
    required this.valor,
    required this.status,
    required this.objeto,
    required this.beneficiario,
    this.emendaTitulo,
    this.emendaAno,
  });

  factory EmendaDestinacao.fromJson(Map<String, dynamic> j) {
    final b = j['beneficiario'];
    final e = j['emenda'];
    return EmendaDestinacao(
      id: _i(j['id']),
      area: _s(j['area']),
      valor: _d(j['valor']),
      status: _s(j['status']),
      objeto: _s(j['objeto']),
      beneficiario: b is Map ? _s(b['nome']) : '',
      emendaTitulo: e is Map ? _sn(e['titulo']) : null,
      emendaAno: e is Map ? _i(e['ano']) : null,
    );
  }
}

/// Município da lista do IBGE (código de 7 dígitos).
class MunicipioIbge {
  final String ibge;
  final String nome;
  final String uf;
  const MunicipioIbge({
    required this.ibge,
    required this.nome,
    required this.uf,
  });
}

/// 409 SALDO_INSUFICIENTE: o chamador pode confirmar e reenviar com `forcar`.
class SaldoInsuficienteException implements Exception {
  final String mensagem;
  const SaldoInsuficienteException(this.mensagem);
  @override
  String toString() => mensagem;
}
