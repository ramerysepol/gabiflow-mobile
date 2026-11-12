import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/municipio_comparado_model.dart';
import '../../domain/comparativo_logica.dart';
import '../../domain/comparativo_municipios_logica.dart';
import '../comparativo_args.dart';
import '../ordenacao_tabela.dart';
import 'comparativo_proporcao_widgets.dart';

/// Lista "Diferença por município" com todos os candidatos (2 a 4):
/// votos de cada um, selo do vencedor/empate, ordenação e toque -> bairros.
class ListaMunicipiosComparados extends StatefulWidget {
  const ListaMunicipiosComparados({
    super.key,
    required this.municipios,
    required this.sequenciais,
    required this.nomes,
    required this.cores,
  });

  final List<MunicipioComparadoModel> municipios;
  final List<String> sequenciais;
  final List<String> nomes;
  final List<Color> cores;

  @override
  State<ListaMunicipiosComparados> createState() =>
      _ListaMunicipiosComparadosState();
}

class _ListaMunicipiosComparadosState extends State<ListaMunicipiosComparados> {
  OrdenacaoTabela _ord = const OrdenacaoTabela();

  int get _qtd => widget.sequenciais.length;

  String? _seq(int i) => i < _qtd ? widget.sequenciais[i] : null;
  String? _nome(int i) => i < _qtd ? widget.nomes[i] : null;

  void _abrir(MunicipioComparadoModel m) {
    context.push(
      '/home/eleitoral/comparar/bairros',
      extra: ComparativoArgs(
        municipio: m.idMunicipio,
        nomeMunicipio: m.nome,
        candA: _seq(0)!,
        candB: _seq(1)!,
        nomeA: _nome(0)!,
        nomeB: _nome(1)!,
        candC: _seq(2),
        nomeC: _nome(2),
        candD: _seq(3),
        nomeD: _nome(3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final itens = _ord.aplicar(
      widget.municipios,
      (m, col) => chaveMunicipioComparado(m, col, _qtd),
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'DIFERENÇA POR MUNICÍPIO',
                style: tt.labelSmall?.copyWith(
                  letterSpacing: 0.8,
                  color: cs.onSurfaceVariant,
                ),
              ),
              Text(
                '${widget.municipios.length} municípios',
                style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
        ChipsOrdenacao(
          rotulos: [
            'Município',
            for (var i = 0; i < _qtd; i++) rotuloCandidato(i),
            'Diferença',
          ],
          ordenacao: _ord,
          onOrdenar: (i) =>
              setState(() => _ord = _ord.alternar(i, ascInicial: i == 0)),
        ),
        const SizedBox(height: 6),
        for (final m in itens)
          _ItemMunicipio(m: m, cores: widget.cores, onTap: () => _abrir(m)),
      ],
    );
  }
}

class _ItemMunicipio extends StatelessWidget {
  const _ItemMunicipio({
    required this.m,
    required this.cores,
    required this.onTap,
  });

  final MunicipioComparadoModel m;
  final List<Color> cores;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      m.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SeloVencedor(votos: m.votos, cores: cores),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: cs.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              VotosPorCandidato(votos: m.votos, cores: cores),
              const SizedBox(height: 6),
              BarraProporcao(votos: m.votos, cores: cores),
            ],
          ),
        ),
      ),
    );
  }
}
