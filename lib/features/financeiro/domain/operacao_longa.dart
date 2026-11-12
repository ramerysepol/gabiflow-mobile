// Regra única do módulo Finanças para operações longas (fechar mês, PDF da
// prestação, importação CEAP, leitura de nota por IA): 502/504/524 ou
// timeout de recebimento significam que o servidor CONTINUA trabalhando; não
// é falha da operação e a tela deve recarregar o estado depois.

import 'package:dio/dio.dart';

import '../../../core/arquivos/arquivo_remoto.dart';
import '../data/datasources/erro_financeiro.dart';

const mensagemServidorContinua =
    'O servidor ainda está processando. Vamos atualizar a tela em instantes.';

/// True se [erro] é o proxy/tempo esgotado numa operação demorada.
bool servidorContinuaTrabalhando(Object erro) {
  if (erro is ErroFinanceiro) return false;
  if (erro is! DioException) return false;
  if (erro.type == DioExceptionType.receiveTimeout) return true;
  if (erro.type != DioExceptionType.badResponse) return false;
  // 5xx com o envelope {success:false} é erro de negócio do servidor (ex.:
  // 502 IA_FALHOU), não o proxy desistindo.
  if (ErroFinanceiro.mapaDe(erro.response?.data) != null) return false;
  final s = erro.response?.statusCode ?? 0;
  return s == 502 || s == 504 || s == 524;
}

/// Download (PDF da prestação): o ArquivoRemoto devolve só a mensagem
/// amigável, sem o DioException. Reconhece pelo texto os casos em que o
/// servidor demorou/o proxy desistiu e o PDF pode estar pronto em instantes.
bool downloadPodeEstarEmAndamento(Object erro) {
  if (servidorContinuaTrabalhando(erro)) return true;
  if (erro is! ArquivoRemotoException) return false;
  final m = erro.mensagem;
  return m.contains('demorou demais') || m.contains('indisponível');
}
