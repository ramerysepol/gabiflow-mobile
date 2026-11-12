import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/arquivos/arquivo_remoto.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/filtros_lancamentos.dart';
import '../../domain/tipos_anexo.dart';
import '../models/lancamento_models.dart';
import 'financeiro_http.dart';

/// Lancamentos: lista, detalhe, escrita, status, estorno, documentos, exportar.
class LancamentosDataSource {
  LancamentosDataSource(this._api) : _h = FinanceiroHttp(_api);

  final ApiClient _api;
  final FinanceiroHttp _h;

  /// GET lancamentos (filtros, paginacao, totais)
  Future<ResultadoLancamentos> listar(FiltrosLancamentos f) async =>
      ResultadoLancamentos.fromJson(
        await _h.obj(_h.get('/lancamentos', query: f.toQuery())),
      );

  /// GET lancamentos/:id
  Future<LancamentoDetalhe> obter(int id) async =>
      LancamentoDetalhe.fromJson(await _h.obj(_h.get('/lancamentos/$id')));

  /// POST lancamentos. Com [arquivo], vai em multipart: `dados` (JSON) +
  /// `arquivo` + `tipo` (tipo do documento) e o comprovante ja e' anexado.
  Future<LancamentoDetalhe> criar(
    Map<String, dynamic> payload, {
    String? arquivo,
    String tipoDocumento = 'nota_fiscal',
  }) async {
    if (arquivo == null) {
      return LancamentoDetalhe.fromJson(
        await _h.obj(_h.post('/lancamentos', corpo: payload)),
      );
    }
    final form = await _formArquivo(arquivo, tipoDocumento, dados: payload);
    return LancamentoDetalhe.fromJson(
      await _h.obj(_h.post('/lancamentos', corpo: form)),
    );
  }

  /// PATCH lancamentos/:id
  Future<LancamentoDetalhe> atualizar(
    int id,
    Map<String, dynamic> payload,
  ) async => LancamentoDetalhe.fromJson(
    await _h.obj(_h.patch('/lancamentos/$id', corpo: payload)),
  );

  /// POST lancamentos/:id/status
  Future<LancamentoDetalhe> mudarStatus(
    int id, {
    required String status,
    String? pagamento,
    String? metodo,
    int? contaId,
    String? motivo,
  }) async => LancamentoDetalhe.fromJson(
    await _h.obj(
      _h.post(
        '/lancamentos/$id/status',
        corpo: {
          'status': status,
          if (pagamento != null) 'pagamento': pagamento,
          if (metodo != null) 'metodo': metodo,
          if (contaId != null) 'contaId': contaId,
          if (motivo != null && motivo.trim().isNotEmpty)
            'motivo': motivo.trim(),
        },
      ),
    ),
  );

  /// POST lancamentos/:id/estornar (devolve o novo lancamento de estorno)
  Future<LancamentoDetalhe> estornar(
    int id, {
    double? valor,
    required String motivo,
  }) async => LancamentoDetalhe.fromJson(
    await _h.obj(
      _h.post(
        '/lancamentos/$id/estornar',
        corpo: {if (valor != null) 'valor': valor, 'motivo': motivo.trim()},
      ),
    ),
  );

  /// DELETE lancamentos/:id (exclusao logica)
  Future<void> excluir(int id) async {
    await _h.delete('/lancamentos/$id');
  }

  /// POST lancamentos/:id/documentos (multipart: arquivo + tipo)
  Future<DocumentoFinanceiro> anexar(
    int id,
    String caminho,
    String tipoDocumento,
  ) async {
    final form = await _formArquivo(caminho, tipoDocumento);
    return DocumentoFinanceiro.fromJson(
      await _h.obj(_h.post('/lancamentos/$id/documentos', corpo: form)),
    );
  }

  /// DELETE lancamentos/:id/documentos/:docId
  Future<void> removerDocumento(int id, int docId) async {
    await _h.delete('/lancamentos/$id/documentos/$docId');
  }

  /// GET lancamentos/:id/documentos/:docId (binario) para a pasta temporaria.
  Future<ArquivoBaixado> baixarDocumento(int id, DocumentoFinanceiro doc) =>
      ArquivoRemoto(_api).baixar(
        '$baseFinanceiro/lancamentos/$id/documentos/${doc.id}',
        nomeSugerido: doc.nome,
      );

  /// GET exportar?formato=csv|xlsx + filtros (permissao finances:export).
  Future<ArquivoBaixado> exportar(FiltrosLancamentos f, String formato) =>
      ArquivoRemoto(_api).baixar(
        '$baseFinanceiro/exportar',
        query: {...f.toQuery(paginar: false), 'formato': formato},
        nomeSugerido: 'lancamentos.$formato',
      );

  Future<FormData> _formArquivo(
    String caminho,
    String tipoDocumento, {
    Map<String, dynamic>? dados,
  }) async {
    final nome = caminho.split(RegExp(r'[\\/]')).last;
    return FormData.fromMap({
      if (dados != null) 'dados': jsonEncode(dados),
      'tipo': tipoDocumento,
      'arquivo': await MultipartFile.fromFile(
        caminho,
        filename: nome,
        contentType: mimeDe(nome),
      ),
    });
  }
}

/// Tipo do arquivo pela extensao, só os que o servidor aceita (ver
/// tipos_anexo.dart). Fora deles (ex.: xml, csv) vai octet-stream, que o
/// servidor recusa: o seletor de arquivos já não oferece esses tipos.
DioMediaType mimeDe(String nome) {
  final partes = (mimeAnexoDe(nome) ?? 'application/octet-stream').split('/');
  return DioMediaType(partes[0], partes[1]);
}
