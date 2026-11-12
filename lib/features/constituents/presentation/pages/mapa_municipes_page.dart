import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/mapa_calculo.dart';
import '../providers/constituent_provider.dart';
import '../providers/ferramentas_provider.dart';
import '../widgets/mapa/marcadores_mapa.dart';

/// Mapa dos munícipes: carrega por área visível, respeitando os filtros
/// ativos da lista.
class MapaMunicipesPage extends ConsumerStatefulWidget {
  const MapaMunicipesPage({super.key});

  @override
  ConsumerState<MapaMunicipesPage> createState() => _MapaMunicipesPageState();
}

class _MapaMunicipesPageState extends ConsumerState<MapaMunicipesPage> {
  final _controlador = MapController();
  Timer? _atraso;
  int _requisicao = 0;
  RespostaMapa? _resposta;
  String? _erro;
  bool _carregando = false;
  bool _ajustou = false;
  double _zoom = 4;

  @override
  void dispose() {
    _atraso?.cancel();
    super.dispose();
  }

  void _agendar(MapCamera camera) {
    _zoom = camera.zoom;
    _atraso?.cancel();
    _atraso = Timer(const Duration(milliseconds: 600), () => _carregar(camera));
  }

  Future<void> _carregar(MapCamera camera) async {
    final id = ++_requisicao;
    final b = camera.visibleBounds;
    final estado = ref.read(constituentListProvider);
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final r = await ref
          .read(municipeFerramentasProvider)
          .carregarMapa(
            filtros: estado.filters,
            busca: estado.searchQuery.isEmpty ? null : estado.searchQuery,
            bbox: formatarBbox(b.south, b.west, b.north, b.east),
          );
      if (!mounted || id != _requisicao) return;
      setState(() => _resposta = r);
      if (!_ajustou && r.pontos.isNotEmpty) {
        // Primeira carga com o Brasil inteiro: enquadra onde há munícipes.
        _enquadrar(r.pontos);
      }
      _ajustou = true;
    } catch (e) {
      if (mounted && id == _requisicao) {
        setState(() => _erro = mensagemAmigavelMunicipe(e));
      }
    } finally {
      if (mounted && id == _requisicao) setState(() => _carregando = false);
    }
  }

  void _enquadrar(List<PontoMapa> pontos) {
    if (pontos.length < 2) return;
    final bounds = LatLngBounds.fromPoints([
      for (final p in pontos) LatLng(p.latitude, p.longitude),
    ]);
    _controlador.fitCamera(
      CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(40)),
    );
  }

  void _abrirGrupo(GrupoMapa g) {
    final bounds = LatLngBounds.fromPoints([
      for (final p in g.pontos) LatLng(p.latitude, p.longitude),
    ]);
    _controlador.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(60),
        maxZoom: 18,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtros = ref.watch(constituentListProvider).filters;
    final r = _resposta;
    final grupos = r == null
        ? const <GrupoMapa>[]
        : agruparPontos(r.pontos, zoom: _zoom);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa de munícipes'),
        actions: [
          if (_carregando)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _controlador,
            options: MapOptions(
              initialCenter: const LatLng(-14.2, -51.9),
              initialZoom: 4,
              minZoom: 3,
              onMapReady: () => _agendar(_controlador.camera),
              onPositionChanged: (camera, _) => _agendar(camera),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'br.com.gabiflow.gabiflow_mobile',
              ),
              MarkerLayer(
                markers: montarMarcadores(
                  grupos,
                  aoTocarPonto: (p) =>
                      context.push('/home/constituents/${p.id}'),
                  aoTocarGrupo: _abrirGrupo,
                ),
              ),
            ],
          ),
          Positioned(
            left: AppSpacing.sm,
            right: AppSpacing.sm,
            top: AppSpacing.sm,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      r == null
                          ? 'Carregando...'
                          : '${r.pontos.length} no mapa · ${r.total} com localização na área',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    if (!filtros.vazio)
                      Text(
                        'Respeitando ${filtros.quantidadeAtivos} filtro(s) da lista',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    if (r != null && r.truncado)
                      Text(
                        'Há mais munícipes nesta área do que o mapa mostra. Aproxime o zoom ou aplique filtros.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    if (_erro != null)
                      Text(
                        _erro!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    const SizedBox(height: 4),
                    const LegendaMapa(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
