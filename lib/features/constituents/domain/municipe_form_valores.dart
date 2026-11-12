/// Valores editáveis do formulário de munícipe, em forma neutra (sem widgets).
library;

import '../data/models/constituent_model.dart';
import 'genero_escolaridade.dart';

const ufsBrasil = [
  'AC',
  'AL',
  'AP',
  'AM',
  'BA',
  'CE',
  'DF',
  'ES',
  'GO',
  'MA',
  'MT',
  'MS',
  'MG',
  'PA',
  'PB',
  'PR',
  'PE',
  'PI',
  'RJ',
  'RN',
  'RS',
  'RO',
  'RR',
  'SC',
  'SP',
  'SE',
  'TO',
];

String _soDigitos(String? s) => (s ?? '').replaceAll(RegExp(r'\D'), '');

class MunicipeFormValores {
  const MunicipeFormValores({
    this.nome = '',
    this.cpf = '',
    this.email = '',
    this.telefone = '',
    this.endereco = '',
    this.numero = '',
    this.complemento = '',
    this.bairro = '',
    this.cidade = '',
    this.estado = '',
    this.cep = '',
    this.genero = '',
    this.profissao = '',
    this.educacao = '',
    this.nivelApoio = '',
    this.origem = '',
    this.observacoes = '',
    this.renda = '',
    this.dataNascimento = '',
    this.ultimoContato = '',
    this.voluntario = false,
    this.representanteId,
    this.tags = const [],
    this.interesses = const [],
    this.redesSociais = const {},
    this.latitude,
    this.longitude,
  });

  final String nome, cpf, email, telefone;
  final String endereco, numero, complemento, bairro, cidade, estado, cep;
  final String genero, profissao, educacao, nivelApoio, origem, observacoes;

  /// Renda como o usuário digita ("1500,50"); vazio = sem renda.
  final String renda;

  /// "YYYY-MM-DD" ou vazio.
  final String dataNascimento, ultimoContato;
  final bool voluntario;
  final int? representanteId;
  final List<String> tags, interesses;
  final Map<String, String> redesSociais;

  /// Coordenadas do endereço (sempre as duas juntas ou nenhuma).
  final double? latitude, longitude;

  /// Estado inicial do formulário de edição, derivado do que veio do servidor.
  /// Valores que o formulário não consegue representar (gênero fora da lista,
  /// UF por extenso...) entram vazios aqui e, por isso mesmo, só seriam
  /// enviados se o usuário mexesse no campo.
  factory MunicipeFormValores.deModelo(ConstituentModel m) {
    String t(String? s) => s?.trim() ?? '';
    final uf = m.estado?.trim().toUpperCase();
    final rendaNum = double.tryParse(m.renda ?? '');
    return MunicipeFormValores(
      nome: t(m.nome),
      cpf: _soDigitos(m.cpf),
      email: t(m.email),
      telefone: _soDigitos(m.telefone),
      endereco: t(m.endereco),
      numero: t(m.numero),
      complemento: t(m.complemento),
      bairro: t(m.bairro),
      cidade: t(m.cidade),
      estado: ufsBrasil.contains(uf) ? uf! : '',
      cep: _soDigitos(m.cep),
      genero: normalizarGenero(m.genero) ?? '',
      profissao: t(m.profissao),
      educacao: t(m.educacao),
      nivelApoio: t(m.nivelApoio),
      origem: t(m.origem),
      observacoes: t(m.notes),
      renda: rendaNum == null ? '' : _rendaParaCampo(rendaNum),
      dataNascimento: (m.dataNascimento ?? '').split('T').first.trim(),
      ultimoContato: (m.ultimoContato ?? '').split('T').first.trim(),
      voluntario: m.voluntario,
      representanteId: m.representante?.id,
      tags: List.of(m.tags),
      interesses: List.of(m.interesses),
      redesSociais: Map.of(m.redesSociais),
      latitude: m.latitude,
      longitude: m.longitude,
    );
  }

  MunicipeFormValores copyWith({
    String? nome,
    String? cpf,
    String? email,
    String? telefone,
    String? endereco,
    String? numero,
    String? complemento,
    String? bairro,
    String? cidade,
    String? estado,
    String? cep,
    String? genero,
    String? profissao,
    String? educacao,
    String? nivelApoio,
    String? origem,
    String? observacoes,
    String? renda,
    String? dataNascimento,
    String? ultimoContato,
    bool? voluntario,
    Object? representanteId = _mantem,
    List<String>? tags,
    List<String>? interesses,
    Map<String, String>? redesSociais,
    double? latitude,
    double? longitude,
  }) => MunicipeFormValores(
    nome: nome ?? this.nome,
    cpf: cpf ?? this.cpf,
    email: email ?? this.email,
    telefone: telefone ?? this.telefone,
    endereco: endereco ?? this.endereco,
    numero: numero ?? this.numero,
    complemento: complemento ?? this.complemento,
    bairro: bairro ?? this.bairro,
    cidade: cidade ?? this.cidade,
    estado: estado ?? this.estado,
    cep: cep ?? this.cep,
    genero: genero ?? this.genero,
    profissao: profissao ?? this.profissao,
    educacao: educacao ?? this.educacao,
    nivelApoio: nivelApoio ?? this.nivelApoio,
    origem: origem ?? this.origem,
    observacoes: observacoes ?? this.observacoes,
    renda: renda ?? this.renda,
    dataNascimento: dataNascimento ?? this.dataNascimento,
    ultimoContato: ultimoContato ?? this.ultimoContato,
    voluntario: voluntario ?? this.voluntario,
    representanteId: identical(representanteId, _mantem)
        ? this.representanteId
        : representanteId as int?,
    tags: tags ?? this.tags,
    interesses: interesses ?? this.interesses,
    redesSociais: redesSociais ?? this.redesSociais,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
  );
}

const _mantem = Object();

String _rendaParaCampo(double v) {
  final s = v.toStringAsFixed(2);
  return (s.endsWith('.00') ? s.substring(0, s.length - 3) : s).replaceAll(
    '.',
    ',',
  );
}

/// "1.500,50", "1500,5" ou "1500.50" para número; nulo se inválido/vazio.
double? lerRendaDigitada(String texto) {
  var t = texto.trim().replaceAll(RegExp(r'[R\$\s]'), '');
  if (t.isEmpty) return null;
  if (t.contains(',')) t = t.replaceAll('.', '').replaceAll(',', '.');
  final v = double.tryParse(t);
  return (v == null || v < 0) ? null : v;
}
