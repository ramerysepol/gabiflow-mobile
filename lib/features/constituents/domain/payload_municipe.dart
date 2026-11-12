/// Monta o corpo enviado ao salvar um munícipe.
///
/// Regra de ouro (bug do nível de apoio): em edição só vai o que o usuário
/// MUDOU. Campo intocado nunca é enviado, então nunca apaga dado, mesmo que o
/// formulário não saiba representar o valor gravado (ex.: `neutro`).
library;

import 'package:flutter/foundation.dart';

import 'municipe_form_valores.dart';

/// Corpo do PUT: apenas diferenças entre [inicial] e [atual]. Vazio quando
/// nada mudou (a tela deve evitar a chamada; o servidor recusa corpo vazio).
Map<String, dynamic> montarPayloadEdicao(
  MunicipeFormValores inicial,
  MunicipeFormValores atual,
) {
  final p = <String, dynamic>{};

  void texto(String chave, String a, String b) {
    if (a.trim() != b.trim()) p[chave] = b.trim();
  }

  texto('nome', inicial.nome, atual.nome);
  texto('cpf', inicial.cpf, atual.cpf);
  texto('email', inicial.email, atual.email);
  texto('telefone', inicial.telefone, atual.telefone);
  texto('endereco', inicial.endereco, atual.endereco);
  texto('numero', inicial.numero, atual.numero);
  texto('complemento', inicial.complemento, atual.complemento);
  texto('bairro', inicial.bairro, atual.bairro);
  texto('cidade', inicial.cidade, atual.cidade);
  texto('estado', inicial.estado, atual.estado);
  texto('cep', inicial.cep, atual.cep);
  texto('genero', inicial.genero, atual.genero);
  texto('profissao', inicial.profissao, atual.profissao);
  texto('educacao', inicial.educacao, atual.educacao);
  texto('nivel_apoio', inicial.nivelApoio, atual.nivelApoio);
  texto('origem', inicial.origem, atual.origem);
  texto('observacoes', inicial.observacoes, atual.observacoes);

  if (inicial.dataNascimento != atual.dataNascimento) {
    p['data_nascimento'] = atual.dataNascimento.isEmpty
        ? null
        : atual.dataNascimento;
  }
  if (inicial.ultimoContato != atual.ultimoContato) {
    p['ultimo_contato'] = atual.ultimoContato.isEmpty
        ? null
        : atual.ultimoContato;
  }
  if (_rendaMudou(inicial.renda, atual.renda)) {
    // Número já interpretado: o servidor recusa "1.500,50" (INVALID_RENDA).
    final renda = lerRendaDigitada(atual.renda);
    if (renda != null || atual.renda.trim().isEmpty) p['renda'] = renda;
  }
  if (inicial.voluntario != atual.voluntario) {
    p['voluntario'] = atual.voluntario;
  }
  if (inicial.representanteId != atual.representanteId) {
    p['representante_id'] = atual.representanteId;
  }
  if (!listEquals(inicial.tags, atual.tags)) p['tags'] = atual.tags;
  if (!listEquals(inicial.interesses, atual.interesses)) {
    p['interesses'] = atual.interesses;
  }
  if (!mapEquals(inicial.redesSociais, atual.redesSociais)) {
    p['redes_sociais'] = atual.redesSociais.isEmpty ? null : atual.redesSociais;
  }
  final lat = atual.latitude, lng = atual.longitude;
  if (lat != null &&
      lng != null &&
      (lat != inicial.latitude || lng != inicial.longitude)) {
    p['latitude'] = lat;
    p['longitude'] = lng;
  }
  return p;
}

bool _rendaMudou(String a, String b) {
  final x = lerRendaDigitada(a);
  final y = lerRendaDigitada(b);
  return x != y;
}

/// Corpo do POST: só os campos preenchidos.
Map<String, dynamic> montarPayloadCriacao(MunicipeFormValores v) {
  final p = <String, dynamic>{'nome': v.nome.trim()};
  void texto(String chave, String valor) {
    if (valor.trim().isNotEmpty) p[chave] = valor.trim();
  }

  texto('cpf', v.cpf);
  texto('email', v.email);
  texto('telefone', v.telefone);
  texto('endereco', v.endereco);
  texto('numero', v.numero);
  texto('complemento', v.complemento);
  texto('bairro', v.bairro);
  texto('cidade', v.cidade);
  texto('estado', v.estado);
  texto('cep', v.cep);
  texto('genero', v.genero);
  texto('profissao', v.profissao);
  texto('educacao', v.educacao);
  texto('nivel_apoio', v.nivelApoio);
  texto('origem', v.origem);
  texto('observacoes', v.observacoes);
  texto('data_nascimento', v.dataNascimento);
  texto('ultimo_contato', v.ultimoContato);
  final renda = lerRendaDigitada(v.renda);
  if (renda != null) p['renda'] = renda;
  p['voluntario'] = v.voluntario;
  if (v.representanteId != null) p['representante_id'] = v.representanteId;
  if (v.tags.isNotEmpty) p['tags'] = v.tags;
  if (v.interesses.isNotEmpty) p['interesses'] = v.interesses;
  if (v.redesSociais.isNotEmpty) p['redes_sociais'] = v.redesSociais;
  if (v.latitude != null && v.longitude != null) {
    p['latitude'] = v.latitude;
    p['longitude'] = v.longitude;
  }
  return p;
}
