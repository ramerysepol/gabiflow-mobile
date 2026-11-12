import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../data/models/comparativo_bairro_model.dart';
import '../../data/services/comparativo_prefs.dart';
import '../../data/services/secoes_xlsx_service.dart';
import '../../domain/comparativo_logica.dart';
import '../comparativo_args.dart';
import '../ordenacao_tabela.dart';
import '../providers/pdf_providers.dart';
import '../../domain/pdf_query.dart';
import '../providers/comparativo_bairro_providers.dart';
import '../widgets/pdf_acao_button.dart';
import '../providers/eleitoral_providers.dart';
import '../widgets/comparativo_widgets.dart';
import '../widgets/erro_inline.dart';
import '../widgets/secoes_widgets.dart';

class SecoesComparativoPage extends ConsumerStatefulWidget {
  const SecoesComparativoPage({super.key, required this.args});

  final ComparativoArgs args;

  @override
  ConsumerState<SecoesComparativoPage> createState() =>
      _SecoesComparativoPageState();
}

class _SecoesComparativoPageState extends ConsumerState<SecoesComparativoPage> {
  OrdenacaoTabela _ord = const OrdenacaoTabela();
  bool _exportando = false;
  String _visao = 'zona';
  String? _zona;

  @override
  void initState() {
    super.initState();
    _zona = widget.args.zona;
    ComparativoPrefs.lerVisaoSecoes().then((v) {
      if (mounted) setState(() => _visao = v);
    });
  }

  ComparativoParams get _params => ComparativoParams(
    municipio: widget.args.municipio,
    candidatos: [widget.args.candA, widget.args.candB],
    bairro: widget.args.bairro,
    zona: _zona,
  );

  String get _nomeBairro {
    final b = widget.args.bairro ?? '';
    return b.isEmpty ? '(sem bairro)' : b;
  }

  Comparable<dynamic> _chave(SecaoComparativoItem s, int col) => switch (col) {
    0 => (int.tryParse(s.zona) ?? 0) * 100000 + (int.tryParse(s.secao) ?? 0),
    1 => s.local.toLowerCase(),
    2 => s.votosA,
    3 => s.votosB,
    _ => s.diferenca,
  };

  void _trocarVisao(String v) {
    setState(() => _visao = v);
    ComparativoPrefs.salvarVisaoSecoes(v);
  }

  Future<void> _exportar(SecoesComparativoModel m) async {
    setState(() => _exportando = true);
    try {
      final f = ref.read(filtrosSelecionadosProvider);
      await SecoesXlsxService.compartilhar(
        m: m,
        municipio: widget.args.nomeMunicipio,
        bairro: _nomeBairro,
        ano: f.ano,
        estado: f.estado,
        zona: _zona,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível gerar o Excel')),
        );
      }
    } finally {
      if (mounted) setState(() => _exportando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final async = ref.watch(secoesComparativoProvider(_params));
    return Scaffold(
      appBar: AppBar(
        title: Text(_nomeBairro),
        actions: [
          PdfAcaoButton(
            tooltip: 'PDF do comparativo',
            nomeArquivo: 'comparativo-secoes.pdf',
            gerar: () {
              final f = ref.read(filtrosSelecionadosProvider);
              return ref
                  .read(pdfDatasourceProvider)
                  .comparativo(
                    queryPdfComparativo(
                      tipo: 'secoes',
                      ano: f.ano,
                      estado: f.estado,
                      sequenciais: [widget.args.candA, widget.args.candB],
                      municipio: widget.args.municipio,
                      bairro: widget.args.bairro,
                      zona: _zona,
                    ),
                  );
            },
          ),
          if (_exportando)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              tooltip: 'Compartilhar Excel',
              icon: const Icon(Icons.ios_share),
              onPressed: async.hasValue ? () => _exportar(async.value!) : null,
            ),
        ],
      ),
      body: async.when(
        loading: () => ListView.builder(
          itemCount: 6,
          itemBuilder: (_, __) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: ShimmerSkeleton.card(height: 64),
          ),
        ),
        error: (e, _) => ErroInline(
          mensagem: 'Não foi possível carregar as seções',
          onRetry: () => ref.invalidate(secoesComparativoProvider(_params)),
        ),
        data: (m) => _corpo(m, cs),
      ),
    );
  }

  Widget _corpo(SecoesComparativoModel m, ColorScheme cs) {
    final corA = corComparativoA(cs);
    final corB = corComparativoB(cs);
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: ComparativoCabecalho(
            a: m.a,
            b: m.b,
            corA: corA,
            corB: corB,
            votosA: m.totalVotosA,
            votosB: m.totalVotosB,
          ),
        ),
        if (_zona != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: InputChip(
                avatar: const Icon(Icons.filter_alt_outlined, size: 16),
                label: Text('Zona $_zona · ver todas'),
                onPressed: () => setState(() => _zona = null),
                onDeleted: () => setState(() => _zona = null),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: ResumoSecoesCard(m: m, zonas: contarZonas(m.secoes)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: 'zona',
                icon: Icon(Icons.account_tree_outlined, size: 18),
                label: Text('Por zona'),
              ),
              ButtonSegment(
                value: 'secao',
                icon: Icon(Icons.format_list_numbered, size: 18),
                label: Text('Por seção'),
              ),
            ],
            selected: {_visao},
            onSelectionChanged: (s) => _trocarVisao(s.first),
          ),
        ),
        if (_visao == 'zona')
          for (final z in agruparPorZona(m.secoes))
            ZonaSecoesCard(zona: z, corA: corA, corB: corB)
        else ...[
          CabecalhoOrdenavel(
            padding: const EdgeInsets.fromLTRB(28, 2, 28, 2),
            ordenacao: _ord,
            onOrdenar: (i) =>
                setState(() => _ord = _ord.alternar(i, ascInicial: i <= 1)),
            colunas: [
              const ColunaOrdenavel('Zona/Seção', flex: 2),
              const ColunaOrdenavel('Local', flex: 2),
              ColunaOrdenavel('A', direita: true, cor: corA),
              ColunaOrdenavel('B', direita: true, cor: corB),
              const ColunaOrdenavel('Dif.', direita: true),
            ],
          ),
          for (final s in _ord.aplicar(m.secoes, _chave))
            SecaoLinha(secao: s, corA: corA, corB: corB),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}
