import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../data/models/candidato_model.dart';
import '../../data/models/comparacao_model.dart';
import '../providers/pdf_providers.dart';
import '../../domain/pdf_query.dart';
import '../providers/eleitoral_providers.dart';
import '../widgets/pdf_acao_button.dart';
import '../widgets/busca_candidato_sheet.dart';
import '../widgets/comparar_candidato_widgets.dart';
import '../widgets/comparar_municipios_lista.dart';
import '../widgets/comparar_placar_widgets.dart';
import '../widgets/comparativo_proporcao_widgets.dart';
import '../widgets/eleicao_contexto_chip.dart';
import '../widgets/erro_inline.dart';
import '../widgets/mini_mapa_candidato.dart';

class CompararPage extends ConsumerStatefulWidget {
  const CompararPage({super.key});

  @override
  ConsumerState<CompararPage> createState() => _CompararPageState();
}

class _CompararPageState extends ConsumerState<CompararPage> {
  /// Slots de comparação (2 fixos, expansível até 4 — paridade desktop)
  final List<CandidatoModel?> _slots = [null, null];

  static const _slotLabels = ['A', 'B', 'C', 'D'];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Comparar Candidatos'),
        actions: [
          Consumer(
            builder: (ctx, ref, _) {
              final seqs = _slots
                  .whereType<CandidatoModel>()
                  .map((c) => c.sequencial)
                  .toList();
              return PdfAcaoButton(
                tooltip: 'PDF do comparativo',
                habilitado: seqs.length >= 2,
                nomeArquivo: 'comparativo-municipios.pdf',
                gerar: () {
                  final f = ref.read(filtrosSelecionadosProvider);
                  return ref
                      .read(pdfDatasourceProvider)
                      .comparativo(
                        queryPdfComparativo(
                          tipo: 'municipios',
                          ano: f.ano,
                          estado: f.estado,
                          sequenciais: seqs,
                        ),
                      );
                },
              );
            },
          ),
          const Padding(
            padding: EdgeInsets.only(right: 12),
            child: Center(child: EleicaoContextoChip()),
          ),
        ],
      ),
      body: Column(
        children: [
          // Seleção de candidatos (grid 2 colunas, até 4 slots)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Column(
              children: [
                for (var row = 0; row * 2 < _slots.length; row++)
                  Padding(
                    padding: EdgeInsets.only(top: row > 0 ? 10 : 0),
                    child: Row(
                      children: [
                        for (var col = 0; col < 2; col++)
                          if (row * 2 + col < _slots.length) ...[
                            if (col > 0) const SizedBox(width: 10),
                            Expanded(
                              child: CandidatoSelector(
                                label:
                                    'Candidato ${_slotLabels[row * 2 + col]}',
                                candidato: _slots[row * 2 + col],
                                onTap: () =>
                                    _selecionarCandidato(row * 2 + col),
                                onClear: () => _limparSlot(row * 2 + col),
                              ),
                            ),
                          ] else ...[
                            const SizedBox(width: 10),
                            const Expanded(child: SizedBox.shrink()),
                          ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (_slots.length < 4)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: TextButton.icon(
                  onPressed: () => setState(() => _slots.add(null)),
                  icon: const Icon(Icons.add, size: 16),
                  label: Text(
                    'Adicionar candidato',
                    style: TextStyle(fontSize: 12, color: cs.primary),
                  ),
                ),
              ),
            ),
          // Resultado
          Expanded(child: _buildComparacao()),
        ],
      ),
    );
  }

  void _limparSlot(int index) {
    setState(() {
      if (index >= 2) {
        _slots.removeAt(index);
      } else {
        _slots[index] = null;
      }
    });
  }

  Widget _buildComparacao() {
    final selecionados = _slots.whereType<CandidatoModel>().toList();
    if (selecionados.length < 2) {
      return const AppEmptyState(
        title: 'Selecione ao menos dois candidatos',
        subtitle: 'Toque nos cards acima para escolher de 2 a 4 candidatos',
      );
    }

    final seqsCsv = selecionados.map((c) => c.sequencial).join(',');
    return Consumer(
      builder: (ctx, ref, _) {
        final asyncData = ref.watch(comparacaoProvider(seqsCsv));
        return asyncData.when(
          loading: () => ListView.builder(
            itemCount: 5,
            itemBuilder: (_, __) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ShimmerSkeleton.card(height: 60),
            ),
          ),
          error: (e, _) => ErroInline(
            mensagem: 'Não foi possível carregar a comparação',
            onRetry: () => ref.invalidate(comparacaoProvider(seqsCsv)),
          ),
          data: (comp) => _ComparacaoResult(
            comparacao: comp,
            candidatos: selecionados,
            cores: coresDosCandidatos(4, Theme.of(context).colorScheme),
            labels: _slotLabels,
          ),
        );
      },
    );
  }

  Future<void> _selecionarCandidato(int index) async {
    final selected = await showModalBottomSheet<CandidatoModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const BuscaCandidatoSheet(),
    );
    if (selected != null) {
      setState(() => _slots[index] = selected);
    }
  }
}

class _ComparacaoResult extends StatefulWidget {
  const _ComparacaoResult({
    required this.comparacao,
    required this.candidatos,
    required this.cores,
    required this.labels,
  });

  final ComparacaoModel comparacao;
  final List<CandidatoModel> candidatos;
  final List<Color> cores;
  final List<String> labels;

  @override
  State<_ComparacaoResult> createState() => _ComparacaoResultState();
}

class _ComparacaoResultState extends State<_ComparacaoResult> {
  bool _mapas = false;

  @override
  Widget build(BuildContext context) {
    final comp = widget.comparacao;
    final statsCards = comp.candidatos;
    final qtd = widget.candidatos.length;
    final cores = widget.cores.take(qtd).toList();
    final nomes = [for (final c in widget.candidatos) c.nomeUrna];

    return Column(
      children: [
        Expanded(
          child: ListView(
            children: [
              if (statsCards.length >= 2) ..._topo(statsCards, cores, qtd),
              _alternador(),
              if (_mapas)
                GradeMiniMapas(
                  municipios: comp.municipios,
                  nomes: nomes,
                  cores: cores,
                  totais: comp.totais,
                )
              else
                ListaMunicipiosComparados(
                  municipios: comp.municipios,
                  sequenciais: [
                    for (final c in widget.candidatos) c.sequencial,
                  ],
                  nomes: nomes,
                  cores: cores,
                ),
              const SizedBox(height: 16),
            ],
          ),
        ),
        if (comp.municipios.isNotEmpty)
          RodapeComparativo(
            totais: comp.totais,
            placar: comp.placar,
            empates: comp.empates,
            cores: cores,
            qtdMunicipios: comp.municipios.length,
          ),
      ],
    );
  }

  List<Widget> _topo(
    List<ComparacaoCandidatoModel> statsCards,
    List<Color> cores,
    int qtd,
  ) {
    final comp = widget.comparacao;
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          children: [
            for (var row = 0; row * 2 < statsCards.length; row++)
              Padding(
                padding: EdgeInsets.only(top: row > 0 ? 10 : 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var col = 0; col < 2; col++)
                      if (row * 2 + col < statsCards.length) ...[
                        if (col > 0) const SizedBox(width: 10),
                        StatsCardComparativo(
                          candidato: statsCards[row * 2 + col],
                          color: widget.cores[row * 2 + col],
                          label: widget.labels[row * 2 + col],
                        ),
                      ] else ...[
                        const SizedBox(width: 10),
                        const Expanded(child: SizedBox.shrink()),
                      ],
                  ],
                ),
              ),
          ],
        ),
      ),
      if (qtd == 2)
        BarraComparativa(
          votosA: statsCards[0].stats.votosTotal,
          votosB: statsCards[1].stats.votosTotal,
          nomeA: widget.candidatos[0].nomeUrna,
          nomeB: widget.candidatos[1].nomeUrna,
          corA: cores[0],
          corB: cores[1],
        )
      else
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: BarraProporcao(
            votos: [for (final c in statsCards) c.stats.votosTotal],
            cores: cores,
            altura: 10,
          ),
        ),
      if (comp.municipios.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: KpisPlacar(
            placar: comp.placar,
            empates: comp.empates,
            cores: cores,
          ),
        ),
    ];
  }

  Widget _alternador() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
    child: SegmentedButton<bool>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(
          value: false,
          icon: Icon(Icons.view_list_outlined, size: 18),
          label: Text('Lista'),
        ),
        ButtonSegment(
          value: true,
          icon: Icon(Icons.map_outlined, size: 18),
          label: Text('Mapas lado a lado'),
        ),
      ],
      selected: {_mapas},
      onSelectionChanged: (s) => setState(() => _mapas = s.first),
    ),
  );
}
