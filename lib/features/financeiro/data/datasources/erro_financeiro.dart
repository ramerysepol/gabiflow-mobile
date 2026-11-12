import 'package:dio/dio.dart';

import '../../../../core/network/friendly_error.dart';
import '../../domain/previa_teto.dart';
import '../../domain/recusa_arquivo.dart';
import '../models/json_util.dart';

/// Erro de API do modulo Finanças: status, codigo do backend e `details`
/// (no mobile os dados extras vem em `details`, nao em `dados`).
class ErroFinanceiro implements Exception {
  const ErroFinanceiro(
    this.mensagem, {
    this.status,
    this.codigo,
    this.details = const {},
  });

  final String mensagem;
  final int? status;
  final String? codigo;
  final Map<String, dynamic> details;

  bool get ehTetoExcedido => codigo == 'TETO_EXCEDIDO';
  bool get ehMesFechado => codigo == 'MES_FECHADO';
  bool get ehComprovanteObrigatorio => codigo == 'COMPROVANTE_OBRIGATORIO';

  DadosTeto? get dadosTeto => ehTetoExcedido && details.isNotEmpty
      ? DadosTeto.fromDetails(details)
      : null;

  /// Competencia do 409 MES_FECHADO ("2026-10-01" ou "2026-10").
  String? get competenciaFechada => details['competencia']?.toString();

  @override
  String toString() => mensagem;

  /// Converte qualquer erro em [ErroFinanceiro] com mensagem amigavel.
  static ErroFinanceiro de(Object e) {
    if (e is ErroFinanceiro) return e;
    if (e is DioException) {
      final corpo = mapaDe(e.response?.data);
      if (corpo != null) return deCorpo(corpo, e.response?.statusCode);
    }
    return ErroFinanceiro(mensagemAmigavel(e));
  }

  static ErroFinanceiro deCorpo(Map<String, dynamic> corpo, int? status) {
    final codigo = corpo['code']?.toString();
    final details = mapa(corpo['details']);
    return ErroFinanceiro(
      mensagemRecusaArquivo(codigo, details, status: status) ??
          corpo['error']?.toString() ??
          'Erro ($status)',
      status: status,
      codigo: codigo,
      details: details,
    );
  }

  static Map<String, dynamic>? mapaDe(Object? v) =>
      v is Map && v['success'] == false ? Map<String, dynamic>.from(v) : null;
}

/// Texto para SnackBar/tela de erro.
String mensagemErro(Object e) => ErroFinanceiro.de(e).mensagem;
