// Regra única do módulo Emendas para operações longas (radar com IA, ofício,
// publicar, importar do Portal): 502/504/524 ou timeout de recebimento
// significam que o servidor CONTINUA trabalhando; não é falha da operação.

import 'package:dio/dio.dart';

import '../../../core/network/friendly_error.dart';
import '../../demands/data/datasources/erro_api.dart';

const mensagemServidorContinua =
    'O servidor ainda está processando. Vamos atualizar a tela em instantes.';

/// True se [erro] é o proxy/tempo esgotado numa operação demorada.
bool servidorContinuaTrabalhando(Object erro) {
  if (erro is! DioException) return false;
  if (erro.type == DioExceptionType.receiveTimeout) return true;
  if (erro.type != DioExceptionType.badResponse) return false;
  // 5xx com o envelope {success:false} é erro de negócio do próprio servidor
  // (ex.: 502 WHATSAPP_FALHA), não o proxy desistindo.
  if (ErroApi.traduzir(erro) is ErroApi) return false;
  final s = erro.response?.statusCode ?? 0;
  return s == 502 || s == 504 || s == 524;
}

/// Mensagem de erro de qualquer chamada do módulo: o texto do servidor
/// (ErroApi) tem prioridade sobre a frase genérica de rede.
String mensagemErroEmenda(Object erro) {
  final e = ErroApi.traduzir(erro);
  return e is ErroApi ? e.mensagem : mensagemAmigavel(e);
}
