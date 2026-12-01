import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../data/models/municipio_comparado_model.dart';
import '../../data/services/geo_service.dart';
import '../../domain/comparativo_logica.dart';
import '../providers/eleitoral_providers.dart';
import 'numero_formatado.dart';

/// Mini-mapa coroplético estático (sem gestos) com os votos de um candidato.
/// Não reutiliza MapaBaWidget (sem modo compacto): usa o mesmo geoFeaturesProvider
/// e a mesma escala de opacidade, com a cor do slot do candidato.
class MiniMapaCandidato extends ConsumerWidget {
  const MiniMapaCandidato({
    super.key,
    required this.indice,
    required this.nome,
    required this.cor,
    required this.votosPorMunicipio,
    required this.total,
  });

  final int indice;
  final String nome;
  final Color cor;
  final Map<String, int> votosPorMunicipio;
  final int total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final geo = ref.watch(geoFeaturesProvider);
    final maximo = votosPorMunicipio.values.fold<int>(
      0,
      (a, b) => a > b ? a : b,
    );
    return Container(
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cor.withValues(alpha: 0.3)),
      ),
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${rotuloCandidato(indice)} ',
                  style: TextStyle(color: cor, fontWeight: FontWeight.w900),
                ),
                TextSpan(text: nome),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 150,
            child: geo.when(
              loading: () => const Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              error: (_, __) => Center(
                child: Text(
                  'Mapa indisponível',
                  style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                ),
              ),
              data: (features) => features.isEmpty
                  ? Center(
                      child: Text(
                        'Mapa indisponível',
                        style: TextStyle(
                          fontSize: 11,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    )
                  : IgnorePointer(child: _mapa(features, maximo, cs)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${formatarNumero(total)} votos',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: cor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _mapa(List<MunicipioFeature> features, int maximo, ColorScheme cs) {
    final polygons = <Polygon>[];
    final pontos = <LatLng>[];
    for (final f in features) {
      final votos = votosPorMunicipio[f.id] ?? 0;
      final fill = votos > 0
          ? cor.withValues(alpha: GeoService.calcOpacity(votos, maximo))
          : cs.outlineVariant.withValues(alpha: 0.25);
      for (final ring in f.rings) {
        polygons.add(
          Polygon(
            points: ring,
            color: fill,
            borderColor: Colors.white54,
            borderStrokeWidth: 0.3,
          ),
        );
      }
      if (f.rings.isNotEmpty) pontos.addAll(f.rings.first);
    }
    if (pontos.isEmpty) return const SizedBox.shrink();
    return FlutterMap(
      options: MapOptions(
        initialCameraFit: CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(pontos),
          padding: const EdgeInsets.all(4),
        ),
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.none,
        ),
        backgroundColor: Colors.transparent,
      ),
      children: [PolygonLayer(polygons: polygons)],
    );
  }
}

/// Grade de 2 colunas com os mini-mapas de cada candidato.
class GradeMiniMapas extends StatelessWidget {
  const GradeMiniMapas({
    super.key,
    required this.municipios,
    required this.nomes,
    required this.cores,
    required this.totais,
  });

  final List<MunicipioComparadoModel> municipios;
  final List<String> nomes;
  final List<Color> cores;
  final List<int> totais;

  @override
  Widget build(BuildContext context) {
    final mapas = <Widget>[
      for (var i = 0; i < nomes.length; i++)
        MiniMapaCandidato(
          indice: i,
          nome: nomes[i],
          cor: cores[i],
          total: i < totais.length ? totais[i] : 0,
          votosPorMunicipio: {
            for (final m in municipios)
              if (i < m.votos.length && m.votos[i] > 0)
                m.idMunicipio: m.votos[i],
          },
        ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          for (var r = 0; r < mapas.length; r += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: mapas[r]),
                  const SizedBox(width: 10),
                  Expanded(
                    child: r + 1 < mapas.length
                        ? mapas[r + 1]
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
