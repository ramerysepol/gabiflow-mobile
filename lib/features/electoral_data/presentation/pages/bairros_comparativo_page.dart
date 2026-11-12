import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../data/models/comparativo_bairro_model.dart';
import '../../data/models/comparativo_zonas_model.dart';
import '../../domain/comparativo_logica.dart';
import '../comparativo_args.dart';
import '../ordenacao_tabela.dart';
import '../providers/pdf_providers.dart';
import '../../domain/pdf_query.dart';
import '../providers/comparativo_bairro_providers.dart';
import '../providers/eleitoral_providers.dart';
import '../widgets/pdf_acao_button.dart';
import '../widgets/comparativo_linhas_widgets.dart';
import '../widgets/comparativo_proporcao_widgets.dart';
import '../widgets/erro_inline.dart';

enum _Visao { bairros, zonas }

class BairrosComparativoPage extends ConsumerStatefulWidget {
  const BairrosComparativoPage({super.key, required this.args});

  final ComparativoArgs args;

  @override
  ConsumerState<BairrosComparativoPage> createState() =>
      _BairrosComparativoPageState();
}

class _BairrosComparativoPageState
    extends ConsumerState<BairrosComparativoPage> {
  _Visao _visao = _Visao.bairros;
  OrdenacaoTabela _ord = const OrdenacaoTabela();

  ComparativoParams get _params => ComparativoParams(
    municipio: widget.args.municipio,
    candidatos: widget.args.sequenciais,
  );

  int get _qtd => widget.args.sequenciais.length;

  /// Colunas: 0 = bairro, 1..n = votos de cada candidato, n+1 = diferença.
  Comparable<dynamic> _chave(BairroComparativoItem b, int col) {
    if (col == 0) return b.bairro.toLowerCase();
    if (col <= _qtd) return b.votos[col - 1];
    return analisarVotos(b.votos).diferenca.abs();
  }

  void _abrirSecoes(BairroComparativoItem b, {String? zona}) {
    if (b.bairro.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Seções sem bairro não podem ser detalhadas'),
        ),
      );
      return;
    }
    context.push(
      '/home/eleitoral/comparar/bairros/secoes',
      extra: widget.args.comBairro(b.bairro, zona: zona),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bairros = ref.watch(bairrosComparativoProvider(_params));
    final zonas = ref.watch(zonasComparativoProvider(_params));
    final async = _visao == _Visao.bairros ? bairros : zonas;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.args.nomeMunicipio),
        actions: [
          PdfAcaoButton(
            tooltip: 'PDF do comparativo',
            nomeArquivo: 'comparativo-${_visao.name}.pdf',
            gerar: () {
              final f = ref.read(filtrosSelecionadosProvider);
              return ref
                  .read(pdfDatasourceProvider)
                  .comparativo(
                    queryPdfComparativo(
                      tipo: _visao.name,
                      ano: f.ano,
                      estado: f.estado,
                      sequenciais: widget.args.sequenciais,
                      municipio: widget.args.municipio,
                    ),
                  );
            },
          ),
        ],
      ),
      body: async.when(
        loading: () => ListView.builder(
          itemCount: 6,
          itemBuilder: (_, __) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: ShimmerSkeleton.card(height: 88),
          ),
        ),
        error: (e, _) => ErroInline(
          mensagem: _visao == _Visao.bairros
              ? 'Não foi possível carregar os bairros'
              : 'Não foi possível carregar as zonas',
          onRetry: () {
            ref.invalidate(bairrosComparativoProvider(_params));
            ref.invalidate(zonasComparativoProvider(_params));
          },
        ),
        data: (_) => _corpo(bairros.valueOrNull, zonas.valueOrNull),
      ),
    );
  }

  Widget _corpo(BairrosComparativoModel? b, ZonasComparativoModel? z) {
    final cs = Theme.of(context).colorScheme;
    final candidatos = (b?.candidatos ?? z!.candidatos);
    final cores = coresDosCandidatos(candidatos.length, cs);
    final totais = b?.totalVotos ?? z!.totalVotos;
    final nBairros = b?.totalBairros ?? z!.totalBairros;
    final nSecoes = b?.totalSecoes ?? z!.totalSecoes;
    final nZonas = z?.totalZonas;
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: ResumoCandidatos(
            candidatos: candidatos,
            totais: totais,
            cores: cores,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: BarraProporcao(votos: totais, cores: cores, altura: 10),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Text(
            '$nBairros bairros · '
            '${nZonas != null ? '$nZonas zonas · ' : ''}$nSecoes seções',
            style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<_Visao>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: _Visao.bairros,
                icon: Icon(Icons.holiday_village_outlined, size: 18),
                label: Text('Bairros'),
              ),
              ButtonSegment(
                value: _Visao.zonas,
                icon: Icon(Icons.account_tree_outlined, size: 18),
                label: Text('Zonas'),
              ),
            ],
            selected: {_visao},
            onSelectionChanged: (s) => setState(() => _visao = s.first),
          ),
        ),
        const SizedBox(height: 10),
        if (_visao == _Visao.bairros && b != null)
          ..._listaBairros(b, cores)
        else if (z != null)
          for (final zona in z.zonas)
            ZonaExpansivelCard(
              zona: zona,
              cores: cores,
              onTapBairro: (bairro) => _abrirSecoes(bairro, zona: zona.zona),
            ),
        const SizedBox(height: 24),
      ],
    );
  }

  List<Widget> _listaBairros(BairrosComparativoModel m, List<Color> cores) {
    final itens = _ord.aplicar(m.bairros, _chave);
    return [
      ChipsOrdenacao(
        rotulos: [
          'Bairro',
          for (var i = 0; i < _qtd; i++) rotuloCandidato(i),
          'Diferença',
        ],
        ordenacao: _ord,
        onOrdenar: (i) =>
            setState(() => _ord = _ord.alternar(i, ascInicial: i == 0)),
      ),
      const SizedBox(height: 6),
      for (final b in itens)
        LinhaComparativoCard(
          titulo: b.bairro.isEmpty ? '(sem bairro)' : b.bairro,
          votos: b.votos,
          cores: cores,
          secoes: b.secoes,
          // Paridade com a web: bairro vazio não tem detalhe (a API devolveria
          // o formato agregado de bairros em vez das seções).
          onTap: b.bairro.isEmpty ? null : () => _abrirSecoes(b),
          trailing: b.bairro.isEmpty
              ? Tooltip(
                  message: 'Seções sem bairro não podem ser detalhadas',
                  triggerMode: TooltipTriggerMode.tap,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.info_outline,
                      size: 18,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              : null,
        ),
    ];
  }
}
