import '../../../../core/arquivos/arquivo_remoto.dart';
import '../../../../core/network/api_client.dart';
import '../models/prestacao_models.dart';
import 'financeiro_http.dart';

/// Prestacao de contas: lista, fechar mes, reabrir, PDF e CSV.
class PrestacoesDataSource {
  PrestacoesDataSource(this._api) : _h = FinanceiroHttp(_api);

  final ApiClient _api;
  final FinanceiroHttp _h;

  /// GET prestacoes?verba=&ano=
  Future<List<Prestacao>> listar({
    required int verba,
    required int ano,
  }) async => [
    for (final p in await _h.lista(
      _h.get('/prestacoes', query: {'verba': verba, 'ano': ano}),
    ))
      Prestacao.fromJson(p),
  ];

  /// POST prestacoes/fechar (gera o PDF: pode levar ate 120 s). 409 MES_FECHADO
  /// se o mes ja estiver fechado.
  Future<Prestacao> fechar({
    required int verbaId,
    required String competencia,
    String? observacoes,
  }) async => Prestacao.fromJson(
    await _h.obj(
      _h.post(
        '/prestacoes/fechar',
        corpo: {
          'verbaId': verbaId,
          'competencia': competencia,
          if (observacoes != null && observacoes.trim().isNotEmpty)
            'observacoes': observacoes.trim(),
        },
        espera: const Duration(seconds: 130),
      ),
    ),
  );

  /// POST prestacoes/:id/reabrir (motivo obrigatorio)
  Future<Prestacao> reabrir(int id, String motivo) async => Prestacao.fromJson(
    await _h.obj(
      _h.post('/prestacoes/$id/reabrir', corpo: {'motivo': motivo.trim()}),
    ),
  );

  /// GET prestacoes/:id/pdf (binario). 404 PDF_INDISPONIVEL vira mensagem.
  Future<ArquivoBaixado> baixarPdf(int id, String competencia) =>
      ArquivoRemoto(_api).baixar(
        '$baseFinanceiro/prestacoes/$id/pdf',
        nomeSugerido: 'prestacao-$competencia.pdf',
      );

  /// GET prestacoes/:id/csv (binario; exige finances:export).
  Future<ArquivoBaixado> baixarCsv(int id, String competencia) =>
      ArquivoRemoto(_api).baixar(
        '$baseFinanceiro/prestacoes/$id/csv',
        nomeSugerido: 'prestacao-$competencia.csv',
      );
}
