// Leitura do envelope {success,data} da API mobile de Emendas. O ApiClient
// aceita 4xx como resposta normal (validateStatus < 500), então o erro vem no
// corpo e é convertido em [ErroApi] aqui.

import 'package:dio/dio.dart';

import '../domain/erro_detalhes.dart';

dynamic dadosDaResposta(Response<Map<String, dynamic>> r) {
  final corpo = r.data;
  final status = r.statusCode ?? 0;
  if (corpo == null) throw Exception('Resposta vazia do servidor');
  if (corpo['success'] == false || status >= 400) {
    throw ErroApiDetalhes.deCorpo(corpo, status);
  }
  return corpo['data'];
}

Map<String, dynamic> objetoDaResposta(Response<Map<String, dynamic>> r) {
  final d = dadosDaResposta(r);
  if (d is! Map) throw Exception('Resposta inesperada do servidor');
  return Map<String, dynamic>.from(d);
}
