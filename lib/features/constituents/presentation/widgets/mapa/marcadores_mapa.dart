import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../domain/mapa_calculo.dart';

/// Marcadores do mapa: ponto colorido por nível de apoio ou bolha com a
/// quantidade quando o grupo reúne vários munícipes.
List<Marker> montarMarcadores(
  List<GrupoMapa> grupos, {
  required ValueChanged<PontoMapa> aoTocarPonto,
  required ValueChanged<GrupoMapa> aoTocarGrupo,
}) {
  return [
    for (final g in grupos)
      if (g.unico)
        Marker(
          point: LatLng(g.latitude, g.longitude),
          width: 28,
          height: 28,
          child: GestureDetector(
            onTap: () => aoTocarPonto(g.pontos.first),
            child: Tooltip(
              message: g.pontos.first.nome,
              child: Container(
                decoration: BoxDecoration(
                  color: Color(corArgbDoNivel(g.pontos.first.nivelApoio)),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const [
                    BoxShadow(blurRadius: 3, color: Colors.black38),
                  ],
                ),
              ),
            ),
          ),
        )
      else
        Marker(
          point: LatLng(g.latitude, g.longitude),
          width: 44,
          height: 44,
          child: GestureDetector(
            onTap: () => aoTocarGrupo(g),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.indigo.withValues(alpha: 0.85),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Text(
                g.pontos.length > 999 ? '999+' : '${g.pontos.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ),
  ];
}

/// Legenda das cores (iguais às do painel).
class LegendaMapa extends StatelessWidget {
  const LegendaMapa({super.key});

  @override
  Widget build(BuildContext context) {
    const itens = [
      ('Alto', 'high'),
      ('Médio', 'medium'),
      ('Baixo', 'low'),
      ('Contrário', 'opposed'),
      ('Outros', 'neutro'),
    ];
    return Wrap(
      spacing: 10,
      runSpacing: 2,
      children: [
        for (final (rotulo, nivel) in itens)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.circle, size: 12, color: Color(corArgbDoNivel(nivel))),
              const SizedBox(width: 3),
              Text(rotulo, style: const TextStyle(fontSize: 11)),
            ],
          ),
      ],
    );
  }
}
