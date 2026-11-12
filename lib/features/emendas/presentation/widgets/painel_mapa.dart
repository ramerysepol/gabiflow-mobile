import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../../electoral_data/data/services/geo_service.dart';
import '../../data/models/painel_modelos.dart';
import '../../domain/mapa_logica.dart';
import '../providers/mapa_malha_provider.dart';
import 'emendas_comuns.dart';
import 'painel_graficos.dart';

/// Mapa coroplético por município + ranking abaixo. Sem malha da UF (ou erro
/// ao carregá-la) mostra só o ranking, como a web.
class PainelMapaMunicipios extends ConsumerStatefulWidget {
  const PainelMapaMunicipios({
    super.key,
    required this.mapa,
    required this.aoAbrirMesa,
  });

  final MapaEmendas mapa;

  /// Recebe o código IBGE do município escolhido.
  final ValueChanged<String> aoAbrirMesa;

  @override
  ConsumerState<PainelMapaMunicipios> createState() => _PainelMapaState();
}

class _PainelMapaState extends ConsumerState<PainelMapaMunicipios> {
  String? _selecionado;

  @override
  Widget build(BuildContext context) {
    final mapa = widget.mapa;
    final ranking = RankingMunicipios(mapa: mapa, aoTocar: widget.aoAbrirMesa);
    if (mapa.municipios.isEmpty) return ranking;
    final uf = ufDominante(mapa.municipios);
    final malha = ref.watch(malhaMunicipiosProvider(uf));
    final features = malha.valueOrNull;
    if (features == null || features.isEmpty) return ranking;
    final municipios = municipiosDaUf(mapa.municipios, uf);
    return Column(
      children: [
        CartaoSecao(
          titulo: 'Mapa por município',
          icone: Icons.map_outlined,
          subtitulo: 'Valor destinado · $uf',
          child: _corpo(context, features, municipios),
        ),
        const SizedBox(height: 12),
        ranking,
      ],
    );
  }

  Widget _corpo(
    BuildContext context,
    List<MunicipioFeature> features,
    List<MunicipioMapa> municipios,
  ) {
    final cs = Theme.of(context).colorScheme;
    final porIbge = {for (final m in municipios) m.ibge: m};
    final maximo = municipios.fold<double>(
      0,
      (a, m) => m.valor > a ? m.valor : a,
    );
    final polygons = <Polygon>[];
    final pontosBorda = <LatLng>[];
    for (final f in features) {
      final m = porIbge[f.id];
      final escolhido = f.id == _selecionado;
      final fill = m == null
          ? cs.outlineVariant.withValues(alpha: 0.25)
          : cs.primary.withValues(alpha: opacidadeValor(m.valor, maximo));
      for (final anel in f.rings) {
        polygons.add(
          Polygon(
            points: anel,
            color: fill,
            borderColor: escolhido ? cs.onSurface : Colors.white54,
            borderStrokeWidth: escolhido ? 1.5 : 0.3,
          ),
        );
      }
      if (f.rings.isNotEmpty) pontosBorda.addAll(f.rings.first);
    }
    if (pontosBorda.isEmpty) return const VazioCartao('Mapa indisponível.');
    final pontos = widget.mapa.pontos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 300,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: FlutterMap(
              options: MapOptions(
                initialCameraFit: CameraFit.bounds(
                  bounds: LatLngBounds.fromPoints(pontosBorda),
                  padding: const EdgeInsets.all(8),
                ),
                backgroundColor: Colors.transparent,
                onTap: (_, ponto) => _tocar(ponto, features),
              ),
              children: [
                PolygonLayer(polygons: polygons),
                if (pontos.isNotEmpty)
                  MarkerLayer(
                    markers: [
                      for (final p in pontos)
                        Marker(
                          point: LatLng(p.latitude, p.longitude),
                          width: 10,
                          height: 10,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: cs.tertiary,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 1),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        _Legenda(maximo: maximo, comPontos: pontos.isNotEmpty),
        if (_selecionado != null) _detalhe(context, porIbge[_selecionado]),
      ],
    );
  }

  void _tocar(LatLng ponto, List<MunicipioFeature> features) {
    for (final f in features) {
      for (final anel in f.rings) {
        if (pontoNoPoligono(ponto, anel)) {
          setState(() => _selecionado = f.id);
          return;
        }
      }
    }
    setState(() => _selecionado = null);
  }

  Widget _detalhe(BuildContext context, MunicipioMapa? m) {
    final tt = Theme.of(context).textTheme;
    final nome = m == null
        ? 'Município sem destinação'
        : (m.nome.isEmpty ? m.ibge : m.nome);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nome,
                  style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  m == null
                      ? 'Nada destinado neste município.'
                      : '${formatarMoeda(m.valor)} · ${m.qtd} destinaç${m.qtd == 1 ? 'ão' : 'ões'}',
                  style: tt.bodySmall,
                ),
              ],
            ),
          ),
          if (m != null)
            TextButton(
              onPressed: () => widget.aoAbrirMesa(m.ibge),
              child: const Text('Ver na Mesa'),
            ),
        ],
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda({required this.maximo, required this.comPontos});

  final double maximo;
  final bool comPontos;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Wrap(
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final f in faixasLegenda(maximo))
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: f.opacidade),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 4),
              Text('até ${formatarMoedaCompacta(f.ate)}', style: tt.labelSmall),
            ],
          ),
        if (comPontos)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: cs.tertiary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text('destinação com local', style: tt.labelSmall),
            ],
          ),
      ],
    );
  }
}
