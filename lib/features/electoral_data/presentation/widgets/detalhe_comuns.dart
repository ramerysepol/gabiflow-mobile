import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../data/models/partido_detalhe_model.dart';

final _numFmt = NumberFormat.decimalPattern('pt_BR');

/// Linha de 4 KPIs (votos, candidatos, eleitos, suplentes).
class DetalheKpis extends StatelessWidget {
  const DetalheKpis({
    super.key,
    required this.votos,
    required this.candidatos,
    required this.eleitos,
    required this.suplentes,
  });

  final int votos;
  final int candidatos;
  final int eleitos;
  final int suplentes;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Kpi(label: 'Votos', value: _numFmt.format(votos)),
        _Kpi(label: 'Candidatos', value: _numFmt.format(candidatos)),
        _Kpi(
          label: 'Eleitos',
          value: _numFmt.format(eleitos),
          color: Colors.green.shade700,
        ),
        _Kpi(label: 'Suplentes', value: _numFmt.format(suplentes)),
      ],
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: tt.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: color ?? cs.onSurface,
            ),
          ),
          Text(
            label,
            style: tt.labelSmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontSize: 9.5,
            ),
          ),
        ],
      ),
    );
  }
}

class DetalheRotuloSecao extends StatelessWidget {
  const DetalheRotuloSecao(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(
      context,
    ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
  );
}

/// Barra de gênero (homens x mulheres) — usada em partido e coligação.
class DetalheGeneroBar extends StatelessWidget {
  const DetalheGeneroBar({
    super.key,
    required this.masculino,
    required this.feminino,
  });

  final int masculino;
  final int feminino;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final total = masculino + feminino;
    final pctM = total > 0 ? masculino / total : 0.0;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: SizedBox(
            height: 10,
            child: Row(
              children: [
                Expanded(
                  flex: (pctM * 1000).round().clamp(1, 999),
                  child: ColoredBox(color: Colors.blue.shade600),
                ),
                Expanded(
                  flex: ((1 - pctM) * 1000).round().clamp(1, 999),
                  child: ColoredBox(color: Colors.purple.shade400),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '♂ ${(pctM * 100).toStringAsFixed(0)}% homens',
              style: tt.labelSmall?.copyWith(fontSize: 10),
            ),
            Text(
              '♀ ${((1 - pctM) * 100).toStringAsFixed(0)}% mulheres',
              style: tt.labelSmall?.copyWith(fontSize: 10),
            ),
          ],
        ),
      ],
    );
  }
}

/// Barras horizontais de votos por município.
class DetalheMunicipiosBars extends StatelessWidget {
  const DetalheMunicipiosBars({super.key, required this.municipios});

  final List<PartidoMunicipioItem> municipios;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final maxVotos = municipios
        .map((m) => m.votos)
        .fold<int>(0, (a, b) => a > b ? a : b);
    return Column(
      children: [
        for (final m in municipios)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              children: [
                SizedBox(
                  width: 96,
                  child: Text(
                    m.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.labelSmall?.copyWith(fontSize: 10.5),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: maxVotos > 0 ? m.votos / maxVotos : 0,
                      minHeight: 10,
                      backgroundColor: cs.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation(cs.primary),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _numFmt.format(m.votos),
                  style: tt.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Item de candidato (nome de urna, partido/cargo, status e votos).
class DetalheCandidatoTile extends StatelessWidget {
  const DetalheCandidatoTile({
    super.key,
    required this.candidato,
    this.mostrarPartido = false,
  });

  final PartidoCandidatoItem candidato;
  final bool mostrarPartido;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final c = candidato;
    final cargo = c.cargo.replaceAll('_', ' ');
    final sub = mostrarPartido && c.siglaPartido.isNotEmpty
        ? '${c.siglaPartido} · $cargo'
        : cargo;
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(
        c.nomeUrna.isNotEmpty ? c.nomeUrna : c.nome,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: tt.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        sub,
        style: tt.labelSmall?.copyWith(
          color: cs.onSurfaceVariant,
          fontSize: 9.5,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (c.eleito)
            _Selo('ELEITO', Colors.green.shade700)
          else if (c.suplente)
            _Selo('SUPL.', Colors.orange.shade800),
          Text(
            _numFmt.format(c.votos),
            style: tt.labelSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
      onTap: () {
        Navigator.of(context).pop();
        context.push('/home/eleitoral/candidato/${c.sequencial}');
      },
    );
  }
}

class _Selo extends StatelessWidget {
  const _Selo(this.texto, this.cor);

  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(right: 8),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      texto,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: cor,
        fontWeight: FontWeight.w800,
        fontSize: 8,
      ),
    ),
  );
}

/// Linha simples município + votos (aba Municípios).
class DetalheMunicipioLinha extends StatelessWidget {
  const DetalheMunicipioLinha({super.key, required this.municipio});

  final PartidoMunicipioItem municipio;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.location_city_outlined, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              municipio.nome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tt.labelLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            _numFmt.format(municipio.votos),
            style: tt.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
