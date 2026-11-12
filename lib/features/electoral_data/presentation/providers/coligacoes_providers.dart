import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/coligacoes_remote_datasource.dart';
import '../../data/models/coligacao_detalhe_model.dart';
import '../../data/models/coligacoes_hierarquia_model.dart';
import '../../data/models/detalhe_listas.dart';
import '../../data/models/partido_detalhe_model.dart';
import 'eleitoral_providers.dart';

const limiteListaCompleta = 500;

/// Município escolhido como filtro (código IBGE/TSE + nome para exibição).
class MunicipioSel {
  final String id;
  final String nome;

  const MunicipioSel(this.id, this.nome);

  @override
  bool operator ==(Object other) =>
      other is MunicipioSel && id == other.id && nome == other.nome;

  @override
  int get hashCode => Object.hash(id, nome);
}

/// Município filtrado na tela de Rankings (3 abas).
final rankingMunicipioProvider = StateProvider<MunicipioSel?>((ref) => null);

// ─── Árvore de coligações ────────────────────────────────────────────────────

final coligacoesDatasourceProvider = Provider<ColigacoesRemoteDatasource>(
  (ref) => ColigacoesRemoteDatasource(ref.watch(apiClientProvider)),
);

class ColigacoesParams {
  final int ano;
  final String estado;
  final String cargo;
  final String municipio;

  const ColigacoesParams({
    required this.ano,
    required this.estado,
    required this.cargo,
    this.municipio = '',
  });

  @override
  bool operator ==(Object other) =>
      other is ColigacoesParams &&
      ano == other.ano &&
      estado == other.estado &&
      cargo == other.cargo &&
      municipio == other.municipio;

  @override
  int get hashCode => Object.hash(ano, estado, cargo, municipio);
}

final hierarquiaColigacoesProvider = FutureProvider.autoDispose
    .family<HierarquiaColigacoesModel, ColigacoesParams>((ref, p) {
      return ref
          .watch(coligacoesDatasourceProvider)
          .getHierarquia(
            ano: p.ano,
            estado: p.estado,
            cargo: p.cargo,
            municipio: p.municipio,
          );
    });

// ─── Detalhe de partido / coligação (com município e listas completas) ──────

class DetalheKey {
  /// Sigla do partido ou nome da coligação.
  final String id;

  /// Código do município ('' = todos).
  final String municipio;

  const DetalheKey(this.id, [this.municipio = '']);

  @override
  bool operator ==(Object other) =>
      other is DetalheKey && id == other.id && municipio == other.municipio;

  @override
  int get hashCode => Object.hash(id, municipio);
}

final partidoDetalheProvider = FutureProvider.autoDispose
    .family<PartidoDetalheModel, DetalheKey>((ref, k) {
      final f = ref.watch(filtrosSelecionadosProvider);
      return ref
          .watch(eleitoralDatasourceProvider)
          .getPartidoDetalhe(
            sigla: k.id,
            ano: f.ano,
            estado: f.estado,
            cargo: f.cargo,
            municipio: k.municipio,
          );
    });

final partidoListasProvider = FutureProvider.autoDispose
    .family<DetalheListas, DetalheKey>((ref, k) async {
      final f = ref.watch(filtrosSelecionadosProvider);
      final p = await ref
          .watch(eleitoralDatasourceProvider)
          .getPartidoDetalhe(
            sigla: k.id,
            ano: f.ano,
            estado: f.estado,
            cargo: f.cargo,
            municipio: k.municipio,
            candidatosLimit: limiteListaCompleta,
            municipiosLimit: limiteListaCompleta,
          );
      return DetalheListas.doPartido(p);
    });

final coligacaoDetalheProvider = FutureProvider.autoDispose
    .family<ColigacaoDetalheModel, DetalheKey>((ref, k) {
      final f = ref.watch(filtrosSelecionadosProvider);
      return ref
          .watch(eleitoralDatasourceProvider)
          .getColigacaoDetalhe(
            nome: k.id,
            ano: f.ano,
            estado: f.estado,
            cargo: f.cargo,
            municipio: k.municipio,
          );
    });

final coligacaoListasProvider = FutureProvider.autoDispose
    .family<DetalheListas, DetalheKey>((ref, k) async {
      final f = ref.watch(filtrosSelecionadosProvider);
      final c = await ref
          .watch(eleitoralDatasourceProvider)
          .getColigacaoDetalhe(
            nome: k.id,
            ano: f.ano,
            estado: f.estado,
            cargo: f.cargo,
            municipio: k.municipio,
            candidatosLimit: limiteListaCompleta,
            municipiosLimit: limiteListaCompleta,
          );
      return DetalheListas.daColigacao(c);
    });
