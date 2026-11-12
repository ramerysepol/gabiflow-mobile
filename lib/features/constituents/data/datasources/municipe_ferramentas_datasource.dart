/// Mapa, estatísticas, filtros salvos, exportação e etiquetas de munícipes.
library;

import '../../../../core/arquivos/arquivo_remoto.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/estatisticas_local.dart';
import '../../domain/etiquetas_modelo.dart';
import '../../domain/filtro_avancado.dart';
import '../../domain/mapa_calculo.dart';
import '../models/constituent_filters.dart';
import 'download_bytes.dart';
import 'resposta_municipe.dart';

class FiltroSalvo {
  const FiltroSalvo({
    required this.id,
    required this.nome,
    required this.filtros,
    this.descricao,
  });

  final String id;
  final String nome;
  final String? descricao;
  final List<FiltroAvancado> filtros;
}

/// Corpo do POST/PUT de filtro salvo. Reenvia a descrição existente (a edição
/// pelo app não a mostra; sem isto o PUT a gravaria como nula).
Map<String, dynamic> corpoSalvarFiltro(
  String nome,
  List<FiltroAvancado> filtros,
  String? descricao,
) => {
  'name': nome.trim(),
  'filters': montarFiltrosJson(filtros),
  if (descricao != null && descricao.isNotEmpty) 'description': descricao,
};

class MunicipeFerramentasDataSource {
  MunicipeFerramentasDataSource(this._api);

  final ApiClient _api;

  // ── Mapa ────────────────────────────────────────────────────────────────
  Future<RespostaMapa> carregarMapa({
    required ConstituentFilters filtros,
    String? busca,
    String? bbox,
    int limit = limiteMapaPadrao,
  }) async {
    final r = await _api.get<dynamic>(
      '/api/mobile/constituents/mapa',
      queryParameters: parametrosDoMapa(
        filtros: filtros,
        busca: busca,
        bbox: bbox,
        limit: limit,
      ),
      options: await opcoesAutenticadas(),
    );
    return RespostaMapa.fromJson(desembrulharMapa(r));
  }

  // ── Estatísticas ────────────────────────────────────────────────────────
  Future<EstatisticaLocal> estatisticas({
    String? estado,
    String? cidade,
  }) async {
    final r = await _api.get<dynamic>(
      '/api/constituents/statistics',
      queryParameters: {
        if (estado != null) 'estado': estado,
        if (cidade != null) 'cidade': cidade,
      },
      options: await opcoesAutenticadas(),
    );
    return EstatisticaLocal.fromJson(desembrulharMapa(r));
  }

  // ── Filtros salvos ──────────────────────────────────────────────────────
  static const _rotaFiltros = '/api/constituents/filters';

  Future<List<FiltroSalvo>> listarFiltrosSalvos() async {
    final r = await _api.get<dynamic>(
      _rotaFiltros,
      options: await opcoesAutenticadas(),
    );
    final d = desembrulhar(r);
    if (d is! List) return const [];
    return d.whereType<Map<String, dynamic>>().map((m) {
      Object? f = m['filters'];
      return FiltroSalvo(
        id: m['id'].toString(),
        nome: m['name']?.toString() ?? 'Filtro',
        descricao: m['description']?.toString(),
        filtros: lerFiltrosJson(f),
      );
    }).toList();
  }

  Future<void> salvarFiltro({
    required String nome,
    required List<FiltroAvancado> filtros,
    String? id,
    String? descricao,
  }) async {
    final corpo = corpoSalvarFiltro(nome, filtros, descricao);
    final opts = await opcoesAutenticadas();
    final r = id == null
        ? await _api.post<dynamic>(_rotaFiltros, data: corpo, options: opts)
        : await _api.put<dynamic>(
            _rotaFiltros,
            queryParameters: {'id': id},
            data: corpo,
            options: opts,
          );
    desembrulhar(r);
  }

  Future<void> excluirFiltro(String id) async {
    final r = await _api.delete<dynamic>(
      _rotaFiltros,
      queryParameters: {'id': id},
      options: await opcoesAutenticadas(),
    );
    desembrulhar(r);
  }

  // ── Exportação ──────────────────────────────────────────────────────────
  Future<ArquivoBaixado> exportar(
    Map<String, dynamic> corpo,
    String nomeArquivo,
  ) => postarEBaixar(
    _api,
    '/api/constituents/export',
    corpo,
    nomeSugerido: nomeArquivo,
  );

  // ── Etiquetas ───────────────────────────────────────────────────────────
  Future<List<ModeloEtiqueta>> modelosEtiqueta() async {
    final r = await _api.get<dynamic>(
      '/api/label-templates',
      options: await opcoesAutenticadas(),
    );
    final d = desembrulhar(r);
    return modelosAtivos(d is Map ? d['labelTemplates'] : d);
  }

  Future<ArquivoBaixado> gerarEtiquetas(List<int> ids, String modeloId) =>
      postarEBaixar(
        _api,
        '/api/constituents/labels/pdf',
        corpoEtiquetas(ids, modeloId),
        nomeSugerido: 'etiquetas.pdf',
      );
}
