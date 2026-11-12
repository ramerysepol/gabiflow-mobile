/// Dados do parlamentar (GET/POST /api/settings/parliamentarian) — mesmos
/// campos e regras do formulário web.
class Parlamentar {
  const Parlamentar({
    this.nome = '',
    this.cargo = '',
    this.partido = '',
    this.numero = '',
    this.endereco = '',
    this.telefone = '',
    this.email = '',
    this.logo,
    this.assinatura,
    this.slogan = '',
    this.rodape = '',
    this.mostrarTextoCabecalhoPdf = true,
    this.sequencialTse = '',
    this.anoEleicao,
    this.ufEleicao = '',
    this.municipioIbge = '',
  });

  final String nome;
  final String cargo;
  final String partido;
  final String numero;
  final String endereco;
  final String telefone;
  final String email;
  final String? logo;
  final String? assinatura;
  final String slogan;
  final String rodape;
  final bool mostrarTextoCabecalhoPdf;
  final String sequencialTse;
  final int? anoEleicao;
  final String ufEleicao;
  final String municipioIbge;

  factory Parlamentar.fromJson(Map<String, dynamic> j) {
    String s(String k) => (j[k] ?? '').toString();
    String? opc(String k) {
      final v = j[k];
      return v is String && v.isNotEmpty ? v : null;
    }

    return Parlamentar(
      nome: s('name'),
      cargo: s('position'),
      partido: s('party'),
      numero: s('number'),
      endereco: s('address'),
      telefone: s('phone'),
      email: s('email'),
      logo: opc('logo'),
      assinatura: opc('signature'),
      slogan: s('slogan'),
      rodape: s('footerText'),
      mostrarTextoCabecalhoPdf: j['mostrarTextoCabecalhoPdf'] != false,
      sequencialTse: s('sequencialTse'),
      anoEleicao: j['anoEleicao'] == null
          ? null
          : int.tryParse(j['anoEleicao'].toString()),
      ufEleicao: s('ufEleicao'),
      municipioIbge: s('municipioIbge'),
    );
  }

  /// Corpo do POST — o `footer_text` mantém o nome que a web envia.
  Map<String, dynamic> toJson() => {
    'name': nome,
    'position': cargo,
    'party': partido,
    'number': numero,
    'address': endereco,
    'phone': telefone,
    'email': email,
    'logo': logo,
    'signature': assinatura,
    'slogan': slogan,
    'footer_text': rodape,
    'mostrarTextoCabecalhoPdf': mostrarTextoCabecalhoPdf,
    'sequencialTse': sequencialTse,
    'anoEleicao': anoEleicao,
    'ufEleicao': ufEleicao,
    'municipioIbge': municipioIbge,
  };

  Parlamentar copyWith({
    String? nome,
    String? cargo,
    String? partido,
    String? numero,
    String? endereco,
    String? telefone,
    String? email,
    String? Function()? logo,
    String? Function()? assinatura,
    String? slogan,
    String? rodape,
    bool? mostrarTextoCabecalhoPdf,
    String? sequencialTse,
    int? Function()? anoEleicao,
    String? ufEleicao,
    String? municipioIbge,
  }) => Parlamentar(
    nome: nome ?? this.nome,
    cargo: cargo ?? this.cargo,
    partido: partido ?? this.partido,
    numero: numero ?? this.numero,
    endereco: endereco ?? this.endereco,
    telefone: telefone ?? this.telefone,
    email: email ?? this.email,
    logo: logo != null ? logo() : this.logo,
    assinatura: assinatura != null ? assinatura() : this.assinatura,
    slogan: slogan ?? this.slogan,
    rodape: rodape ?? this.rodape,
    mostrarTextoCabecalhoPdf:
        mostrarTextoCabecalhoPdf ?? this.mostrarTextoCabecalhoPdf,
    sequencialTse: sequencialTse ?? this.sequencialTse,
    anoEleicao: anoEleicao != null ? anoEleicao() : this.anoEleicao,
    ufEleicao: ufEleicao ?? this.ufEleicao,
    municipioIbge: municipioIbge ?? this.municipioIbge,
  );

  /// Nomes dos campos obrigatórios que faltam (mesma lista da web).
  List<String> camposFaltando() => [
    if (nome.trim().isEmpty) 'Nome',
    if (cargo.isEmpty) 'Cargo',
    if (partido.isEmpty) 'Partido',
    if (endereco.trim().isEmpty) 'Endereço',
    if ((logo ?? '').isEmpty) 'Logomarca',
  ];
}

/// Candidato devolvido pela busca no TSE.
class CandidatoTse {
  const CandidatoTse({
    required this.sequencial,
    required this.nome,
    required this.cargo,
    required this.ano,
    required this.uf,
    required this.votos,
    this.nomeUrna,
    this.numero,
    this.partido,
    this.idMunicipio,
  });

  final String sequencial;
  final String nome;
  final String? nomeUrna;
  final String? numero;
  final String? partido;
  final String cargo;
  final int ano;
  final String uf;
  final String? idMunicipio;
  final int votos;

  String get nomeExibicao => (nomeUrna ?? '').isNotEmpty ? nomeUrna! : nome;

  factory CandidatoTse.fromJson(Map<String, dynamic> j) => CandidatoTse(
    sequencial: j['sequencial'].toString(),
    nome: (j['nome'] ?? '').toString(),
    nomeUrna: j['nome_urna']?.toString(),
    numero: j['numero']?.toString(),
    partido: j['sigla_partido']?.toString(),
    cargo: (j['cargo'] ?? '').toString(),
    ano: int.tryParse(j['ano'].toString()) ?? 0,
    uf: (j['uf'] ?? '').toString(),
    idMunicipio: j['id_municipio']?.toString(),
    votos: int.tryParse((j['votos'] ?? 0).toString()) ?? 0,
  );
}
