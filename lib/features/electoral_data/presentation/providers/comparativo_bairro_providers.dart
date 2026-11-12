import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/comparativo_bairro_model.dart';
import '../../data/models/comparativo_zonas_model.dart';
import 'eleitoral_providers.dart';

/// Parâmetros do comparativo. `bairro == null` => nível de bairros/zonas.
class ComparativoParams {
  final String municipio; // IBGE 7
  final List<String> candidatos; // 2 a 4 sequenciais (A, B, C, D)
  final String? bairro;
  final String? zona;

  const ComparativoParams({
    required this.municipio,
    required this.candidatos,
    this.bairro,
    this.zona,
  });

  @override
  bool operator ==(Object other) =>
      other is ComparativoParams &&
      municipio == other.municipio &&
      candidatos.join(',') == other.candidatos.join(',') &&
      bairro == other.bairro &&
      zona == other.zona;

  @override
  int get hashCode =>
      Object.hash(municipio, candidatos.join(','), bairro, zona);
}

final bairrosComparativoProvider = FutureProvider.autoDispose
    .family<BairrosComparativoModel, ComparativoParams>((ref, p) {
      final filtros = ref.watch(filtrosSelecionadosProvider);
      return ref
          .watch(eleitoralDatasourceProvider)
          .getBairrosComparativo(
            ano: filtros.ano,
            estado: filtros.estado,
            municipio: p.municipio,
            candidatos: p.candidatos,
          );
    });

final zonasComparativoProvider = FutureProvider.autoDispose
    .family<ZonasComparativoModel, ComparativoParams>((ref, p) {
      final filtros = ref.watch(filtrosSelecionadosProvider);
      return ref
          .watch(eleitoralDatasourceProvider)
          .getZonasComparativo(
            ano: filtros.ano,
            estado: filtros.estado,
            municipio: p.municipio,
            candidatos: p.candidatos,
          );
    });

final secoesComparativoProvider = FutureProvider.autoDispose
    .family<SecoesComparativoModel, ComparativoParams>((ref, p) {
      final filtros = ref.watch(filtrosSelecionadosProvider);
      return ref
          .watch(eleitoralDatasourceProvider)
          .getSecoesComparativo(
            ano: filtros.ano,
            estado: filtros.estado,
            municipio: p.municipio,
            candA: p.candidatos[0],
            candB: p.candidatos[1],
            bairro: p.bairro ?? '',
            zona: p.zona,
          );
    });

/// Bairro do município (seletor da entrada direta).
class BairroOpcao {
  final String nome;
  final int totalSecoes;
  const BairroOpcao(this.nome, this.totalSecoes);
}

/// Bairros do município (IBGE 7) na eleição selecionada.
final bairrosDoMunicipioProvider = FutureProvider.autoDispose
    .family<List<BairroOpcao>, String>((ref, municipio) async {
      final filtros = ref.watch(filtrosSelecionadosProvider);
      final lista = await ref
          .watch(eleitoralDatasourceProvider)
          .getBairros(
            ano: filtros.ano,
            estado: filtros.estado,
            municipio: municipio,
          );
      return lista
          .map(
            (m) => BairroOpcao(
              m['nome']?.toString() ?? '',
              (m['total_secoes'] as num?)?.toInt() ?? 0,
            ),
          )
          .where((b) => b.nome.isNotEmpty)
          .toList();
    });

/// Busca de candidatos (A/B) para a entrada direta; chave = texto buscado.
final candidatosBuscaComparativoProvider = FutureProvider.autoDispose
    .family<List<CandidatoBusca>, String>((ref, texto) async {
      if (texto.trim().length < 2) return const [];
      final filtros = ref.watch(filtrosSelecionadosProvider);
      final page = await ref
          .watch(eleitoralDatasourceProvider)
          .getCandidatos(
            ano: filtros.ano,
            estado: filtros.estado,
            cargo: filtros.cargo,
            search: texto.trim(),
            limit: 20,
          );
      return page.items
          .map(
            (c) => CandidatoBusca(
              c.sequencial,
              c.nomeUrna,
              c.siglaPartido,
              c.votosTotal,
            ),
          )
          .toList();
    });

class CandidatoBusca {
  final String sequencial;
  final String nomeUrna;
  final String partido;
  final int votosTotal;
  const CandidatoBusca(
    this.sequencial,
    this.nomeUrna,
    this.partido,
    this.votosTotal,
  );
}
