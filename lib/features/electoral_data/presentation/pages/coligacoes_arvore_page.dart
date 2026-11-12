import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../data/models/coligacoes_hierarquia_model.dart';
import '../../domain/coligacoes_arvore_logica.dart';
import '../providers/coligacoes_providers.dart';
import '../providers/eleitoral_providers.dart';
import '../widgets/coligacao_majoritaria_tile.dart';
import '../widgets/coligacoes_pdf.dart';
import '../widgets/coligacoes_resumo_cards.dart';
import '../widgets/eleicao_contexto_chip.dart';
import '../widgets/erro_inline.dart';
import '../widgets/municipio_filtro_chip.dart';

/// Árvore de coligações: majoritária -> federação/partido -> candidatos.
class ColigacoesArvorePage extends ConsumerStatefulWidget {
  const ColigacoesArvorePage({super.key});

  @override
  ConsumerState<ColigacoesArvorePage> createState() =>
      _ColigacoesArvorePageState();
}

class _ColigacoesArvorePageState extends ConsumerState<ColigacoesArvorePage> {
  String? _cargo;
  MunicipioSel? _municipio;

  ColigacoesParams _params(int ano, String estado, String cargo) =>
      ColigacoesParams(
        ano: ano,
        estado: estado,
        cargo: cargo,
        municipio: cargoMunicipal(cargo) ? (_municipio?.id ?? '') : '',
      );

  @override
  Widget build(BuildContext context) {
    final f = ref.watch(filtrosSelecionadosProvider);
    final cargos = cargosParaArvore(
      ref.watch(filtrosOpcoesProvider).valueOrNull?.cargos ?? const [],
      f.ano,
    );
    final cargo = (_cargo != null && cargos.contains(_cargo))
        ? _cargo!
        : cargoInicialArvore(f.cargo, cargos);
    final params = _params(f.ano, f.estado, cargo);
    final precisaMunicipio = cargoMunicipal(cargo) && params.municipio.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Coligações'),
        actions: [
          IconButton(
            tooltip: 'PDF da árvore',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: precisaMunicipio
                ? null
                : () => abrirPdfColigacoes(context, ref, params: params),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 12),
            child: Center(child: EleicaoContextoChip()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          _SeletorCargo(
            cargos: cargos,
            atual: cargo,
            onChanged: (c) => setState(() => _cargo = c),
          ),
          if (cargoMunicipal(cargo)) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: MunicipioFiltroChip(
                valor: _municipio,
                onChanged: (m) => setState(() => _municipio = m),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (precisaMunicipio)
            const _Aviso('Selecione um município para ver as coligações.')
          else
            _Conteudo(params: params),
        ],
      ),
    );
  }
}

class _SeletorCargo extends StatelessWidget {
  const _SeletorCargo({
    required this.cargos,
    required this.atual,
    required this.onChanged,
  });

  final List<String> cargos;
  final String atual;
  final ValueChanged<String> onChanged;

  static String _rotulo(String c) => switch (c) {
    'prefeito' => 'Prefeito',
    'vereador' => 'Vereador',
    'deputado_federal' => 'Dep. Federal',
    'deputado_estadual' => 'Dep. Estadual',
    _ => c,
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<String>(
        showSelectedIcon: false,
        segments: [
          for (final c in cargos)
            ButtonSegment(value: c, label: Text(_rotulo(c))),
        ],
        selected: {atual},
        onSelectionChanged: (s) => onChanged(s.first),
      ),
    );
  }
}

class _Conteudo extends ConsumerWidget {
  const _Conteudo({required this.params});

  final ColigacoesParams params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(hierarquiaColigacoesProvider(params));
    return async.when(
      loading: () => Column(
        children: [
          for (var i = 0; i < 5; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ShimmerSkeleton.card(height: 64),
            ),
        ],
      ),
      error: (e, _) => ErroInline(
        mensagem:
            'Não foi possível carregar as coligações: ${mensagemAmigavel(e)}',
        onRetry: () => ref.invalidate(hierarquiaColigacoesProvider(params)),
      ),
      data: (h) => _Arvore(h: h, params: params),
    );
  }
}

class _Arvore extends ConsumerWidget {
  const _Arvore({required this.h, required this.params});

  final HierarquiaColigacoesModel h;
  final ColigacoesParams params;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coligacoes = ordenarColigacoes(h.coligacoes);
    if (coligacoes.isEmpty) {
      return const _Aviso('Nenhuma coligação encontrada para este filtro.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ColigacoesResumoCards(resumo: h.resumo),
        const SizedBox(height: 16),
        for (var i = 0; i < coligacoes.length; i++)
          ColigacaoMajoritariaTile(
            coligacao: coligacoes[i],
            iniciaAberta: coligacoes.length == 1,
            onPdfBloco: (s) => abrirPdfColigacoes(
              context,
              ref,
              params: params,
              subcoligacao: s.sequencial,
              rotuloBloco: s.nome,
            ),
          ),
      ],
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48),
    child: Center(child: Text(texto, textAlign: TextAlign.center)),
  );
}
