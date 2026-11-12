/// Modelos da tela Configurações → Inteligência Artificial.
/// Espelham GET /api/ai/model-config e /api/ai/provedores (web).
/// A chave de API NUNCA entra aqui: o servidor só devolve a versão mascarada,
/// e o app nem a guarda — usa apenas "configurada / não configurada".
class StatusProvedor {
  const StatusProvedor({
    required this.provider,
    required this.rotulo,
    required this.chaveCliente,
    required this.atualizadoEm,
    required this.chaveGabiflow,
    required this.emUso,
  });

  final String provider;
  final String rotulo;
  final bool chaveCliente;
  final String? atualizadoEm;
  final bool chaveGabiflow;

  /// cliente | gabiflow | bloqueado | nenhuma
  final String emUso;

  bool get utilizavel => emUso == 'cliente' || emUso == 'gabiflow';

  factory StatusProvedor.fromJson(Map<String, dynamic> j) => StatusProvedor(
    provider: '${j['provider']}',
    rotulo: '${j['label'] ?? j['provider']}',
    chaveCliente: j['chaveCliente'] == true,
    atualizadoEm: j['atualizadoEm']?.toString(),
    chaveGabiflow: j['chaveGabiflow'] == true,
    emUso: '${j['emUso'] ?? 'nenhuma'}',
  );

  /// Texto + tom (ok/aviso/erro) igual ao da web.
  ({String texto, String tom}) get situacao => switch (emUso) {
    'cliente' => (texto: 'Em uso: chave do gabinete', tom: 'ok'),
    'gabiflow' => (
      texto: 'Em uso: chave do GabiFlow (até você cadastrar a sua)',
      tom: 'aviso',
    ),
    'bloqueado' => (
      texto: 'Bloqueado: cadastre a chave do gabinete para usar este provedor',
      tom: 'erro',
    ),
    _ => (
      texto: 'Indisponível: sem chave do gabinete nem do GabiFlow',
      tom: 'erro',
    ),
  };
}

class ChavesIa {
  const ChavesIa({required this.politica, required this.provedores});
  final String politica; // gabiflow | bloquear
  final List<StatusProvedor> provedores;

  bool provedorUtilizavel(String provider) =>
      provedores.any((p) => p.provider == provider && p.utilizavel);

  factory ChavesIa.fromJson(Map<String, dynamic> j) => ChavesIa(
    politica: '${j['politica'] ?? 'gabiflow'}',
    provedores: [
      for (final p in (j['provedores'] as List? ?? const []))
        if (p is Map) StatusProvedor.fromJson(Map<String, dynamic>.from(p)),
    ],
  );
}

class ModuloIa {
  const ModuloIa(this.id, this.rotulo, this.descricao, this.provedores);
  final String id;
  final String rotulo;
  final String descricao;
  final List<String> provedores;

  factory ModuloIa.fromJson(Map<String, dynamic> j) => ModuloIa(
    '${j['value']}',
    '${j['label'] ?? j['value']}',
    '${j['description'] ?? ''}',
    [for (final p in (j['provedores'] as List? ?? const [])) '$p'],
  );
}

class ModeloIa {
  const ModeloIa(this.id, this.rotulo, this.descricao, this.provider);
  final String id;
  final String rotulo;
  final String descricao;
  final String provider;

  factory ModeloIa.fromJson(Map<String, dynamic> j) => ModeloIa(
    '${j['value']}',
    '${j['label'] ?? j['value']}',
    '${j['description'] ?? ''}',
    '${j['provider']}',
  );
}

class ConfigIa {
  const ConfigIa({
    required this.escolhas,
    required this.padroes,
    required this.modulos,
    required this.modelos,
    required this.nomesProvedor,
    required this.chaves,
  });

  /// módulo -> modelo escolhido.
  final Map<String, String> escolhas;
  final Map<String, String> padroes;
  final List<ModuloIa> modulos;
  final List<ModeloIa> modelos;
  final Map<String, String> nomesProvedor;
  final ChavesIa chaves;

  ConfigIa comEscolhas(Map<String, String> e) => ConfigIa(
    escolhas: e,
    padroes: padroes,
    modulos: modulos,
    modelos: modelos,
    nomesProvedor: nomesProvedor,
    chaves: chaves,
  );

  ConfigIa comChaves(ChavesIa c) => ConfigIa(
    escolhas: escolhas,
    padroes: padroes,
    modulos: modulos,
    modelos: modelos,
    nomesProvedor: nomesProvedor,
    chaves: c,
  );

  /// Modelos de um provedor.
  List<ModeloIa> modelosDe(String provider) =>
      modelos.where((m) => m.provider == provider).toList();

  static Map<String, String> _mapa(dynamic m) => m is Map
      ? {for (final e in m.entries) '${e.key}': '${e.value}'}
      : <String, String>{};

  factory ConfigIa.fromJson(Map<String, dynamic> j) => ConfigIa(
    escolhas: _mapa(j['config']),
    padroes: _mapa(j['defaults']),
    modulos: [
      for (final m in (j['modulos'] as List? ?? const []))
        if (m is Map) ModuloIa.fromJson(Map<String, dynamic>.from(m)),
    ],
    modelos: [
      for (final m in (j['modelos'] as List? ?? const []))
        if (m is Map) ModeloIa.fromJson(Map<String, dynamic>.from(m)),
    ],
    nomesProvedor: _mapa(j['provedores']),
    chaves: ChavesIa.fromJson(
      Map<String, dynamic>.from(j['chaves'] as Map? ?? const {}),
    ),
  );
}

/// A web só habilita o botão com ao menos 20 caracteres.
bool chaveIaPareceValida(String chave) => chave.trim().length >= 20;
