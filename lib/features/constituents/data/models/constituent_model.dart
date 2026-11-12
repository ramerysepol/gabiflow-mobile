import '../../domain/redes_sociais.dart';

/// Representante (liderança) vinculado ao munícipe.
class RepresentanteResumo {
  final int id;
  final String nome;
  final String? organizacao;
  final String? cargo;

  const RepresentanteResumo({
    required this.id,
    required this.nome,
    this.organizacao,
    this.cargo,
  });

  /// Aceita o formato da ficha (`nome/organizacao/cargo`) e o de /api/people
  /// (`name/organization/position`).
  factory RepresentanteResumo.fromJson(Map<String, dynamic> j) =>
      RepresentanteResumo(
        id: (j['id'] as num?)?.toInt() ?? int.tryParse('${j['id']}') ?? 0,
        nome: (j['nome'] ?? j['name'] ?? '').toString(),
        organizacao: _texto(j['organizacao'] ?? j['organization']),
        cargo: _texto(j['cargo'] ?? j['position']),
      );

  String get descricao => [organizacao, cargo].whereType<String>().join(' - ');
}

String? _texto(Object? v) {
  final s = v?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

/// Model de munícipe (constituent) — sem geração de código.
/// Campos alinhados ao endpoint mobile (/api/mobile/constituents):
/// a lista devolve o shape enxuto; o detalhe devolve todos os campos.
class ConstituentModel {
  final String id;
  final String nome;
  final String? cpf;
  final String? email;
  final String? telefone;
  final String? whatsapp;
  final String? endereco;
  final String? numero;
  final String? complemento;
  final String? bairro;
  final String? cidade;
  final String? estado;
  final String? cep;
  final String? dataNascimento; // YYYY-MM-DD
  final String? genero;
  final String? profissao;
  final String? nivelApoio;
  final bool voluntario;
  final List<String> tags;
  final String? notes;
  final String? createdAt;
  final String? updatedAt;

  // Campos que só a ficha (detalhe) devolve.
  final String? educacao;
  final String? origem;
  final String? renda; // decimal com ponto, em texto
  final Map<String, String> redesSociais;
  final List<String> interesses;
  final String? ultimoContato; // ISO
  final bool contribuinte;
  final double totalContribuicao;
  final RepresentanteResumo? representante;
  final double? latitude;
  final double? longitude;

  const ConstituentModel({
    required this.id,
    required this.nome,
    this.cpf,
    this.email,
    this.telefone,
    this.whatsapp,
    this.endereco,
    this.numero,
    this.complemento,
    this.bairro,
    this.cidade,
    this.estado,
    this.cep,
    this.dataNascimento,
    this.genero,
    this.profissao,
    this.nivelApoio,
    this.voluntario = false,
    this.tags = const [],
    this.notes,
    this.createdAt,
    this.updatedAt,
    this.educacao,
    this.origem,
    this.renda,
    this.redesSociais = const {},
    this.interesses = const [],
    this.ultimoContato,
    this.contribuinte = false,
    this.totalContribuicao = 0,
    this.representante,
    this.latitude,
    this.longitude,
  });

  factory ConstituentModel.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    List<String> parsedTags = [];
    if (rawTags is List) {
      parsedTags = rawTags.map((e) => e.toString()).toList();
    }
    return ConstituentModel(
      id: json['id']?.toString() ?? '',
      nome: json['nome']?.toString() ?? json['name']?.toString() ?? '',
      cpf: json['cpf']?.toString(),
      email: json['email']?.toString(),
      telefone: json['telefone']?.toString() ?? json['phone']?.toString(),
      whatsapp: json['whatsapp']?.toString(),
      endereco: json['endereco']?.toString(),
      numero: json['numero']?.toString(),
      complemento: json['complemento']?.toString(),
      bairro: json['bairro']?.toString(),
      cidade: json['cidade']?.toString(),
      estado: json['estado']?.toString(),
      cep: json['cep']?.toString(),
      dataNascimento: json['data_nascimento']?.toString(),
      genero: json['genero']?.toString(),
      profissao: json['profissao']?.toString(),
      nivelApoio: json['nivel_apoio']?.toString(),
      voluntario: json['voluntario'] == true,
      tags: parsedTags,
      notes: json['observacoes']?.toString() ?? json['notes']?.toString(),
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
      educacao: _texto(json['educacao']),
      origem: _texto(json['origem']),
      renda: _texto(json['renda']),
      redesSociais: lerRedesSociais(json['redes_sociais']),
      interesses: json['interesses'] is List
          ? (json['interesses'] as List)
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList()
          : const [],
      ultimoContato: _texto(json['ultimo_contato']),
      contribuinte: json['contribuinte'] == true,
      totalContribuicao: (json['total_contribuicao'] is num)
          ? (json['total_contribuicao'] as num).toDouble()
          : double.tryParse('${json['total_contribuicao']}') ?? 0,
      latitude: _coordenada(json['latitude']),
      longitude: _coordenada(json['longitude']),
      representante: json['representante'] is Map
          ? RepresentanteResumo.fromJson(
              (json['representante'] as Map).cast<String, dynamic>(),
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nome': nome,
    if (cpf != null) 'cpf': cpf,
    if (email != null) 'email': email,
    if (telefone != null) 'telefone': telefone,
    if (whatsapp != null) 'whatsapp': whatsapp,
    if (endereco != null) 'endereco': endereco,
    if (numero != null) 'numero': numero,
    if (complemento != null) 'complemento': complemento,
    if (bairro != null) 'bairro': bairro,
    if (cidade != null) 'cidade': cidade,
    if (estado != null) 'estado': estado,
    if (cep != null) 'cep': cep,
    if (dataNascimento != null) 'data_nascimento': dataNascimento,
    if (genero != null) 'genero': genero,
    if (profissao != null) 'profissao': profissao,
    if (nivelApoio != null) 'nivel_apoio': nivelApoio,
    'voluntario': voluntario,
    'tags': tags,
    if (notes != null) 'observacoes': notes,
    if (createdAt != null) 'created_at': createdAt,
    if (updatedAt != null) 'updated_at': updatedAt,
  };
}

/// Resultado do sorteio: linha sorteada e total do resultado filtrado.
class SorteioInfo {
  const SorteioInfo({required this.linha, required this.total});

  final int linha;
  final int total;

  factory SorteioInfo.fromJson(Map<String, dynamic> j) => SorteioInfo(
    linha: _parseInt(j['selectedLine']),
    total: _parseInt(j['totalFiltered']),
  );
}

class ConstituentListResponse {
  final List<ConstituentModel> items;
  final int total;
  final int page;
  final int limit;
  final bool hasMore;

  /// Presente quando a lista foi pedida com `lotteryLine`.
  final SorteioInfo? sorteio;

  const ConstituentListResponse({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
    required this.hasMore,
    this.sorteio,
  });

  factory ConstituentListResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
              .map((e) => ConstituentModel.fromJson(e as Map<String, dynamic>))
              .toList()
        : <ConstituentModel>[];
    return ConstituentListResponse(
      items: items,
      total: _parseInt(json['total']),
      page: _parseInt(json['page']),
      limit: _parseInt(json['limit']),
      hasMore: json['hasMore'] as bool? ?? false,
      sorteio: json['lottery'] is Map<String, dynamic>
          ? SorteioInfo.fromJson(json['lottery'] as Map<String, dynamic>)
          : null,
    );
  }
}

int _parseInt(dynamic v) {
  if (v is int) return v;
  if (v is String) return int.tryParse(v) ?? 0;
  return 0;
}

double? _coordenada(Object? v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.replaceAll(',', '.'));
  return null;
}
