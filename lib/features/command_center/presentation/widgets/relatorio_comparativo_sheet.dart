import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../electoral_data/presentation/providers/pdf_providers.dart';
import '../../../electoral_data/domain/pdf_query.dart';
import '../../../electoral_data/presentation/providers/eleitoral_providers.dart';
import '../../../electoral_data/presentation/widgets/pdf_acao_button.dart';
import '../../../electoral_data/presentation/widgets/seletor_municipio_sheet.dart';
import '../../data/models/ia_contexto_model.dart';

/// Abre a sheet do relatório PDF comparativo entre eleições do candidato.
Future<void> mostrarRelatorioComparativoSheet(
  BuildContext context,
  IaContexto contexto,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => RelatorioComparativoSheet(contexto: contexto),
  );
}

class RelatorioComparativoSheet extends ConsumerStatefulWidget {
  const RelatorioComparativoSheet({super.key, required this.contexto});

  final IaContexto contexto;

  @override
  ConsumerState<RelatorioComparativoSheet> createState() =>
      _RelatorioComparativoSheetState();
}

class _RelatorioComparativoSheetState
    extends ConsumerState<RelatorioComparativoSheet> {
  CandidaturasResultado? _dados;
  Object? _erro;
  bool _carregando = true;
  int? _anoAnterior;
  String _escopo = 'geral';
  String? _municipioId;
  String? _municipioNome;

  int get _ano => ref.read(filtrosSelecionadosProvider).ano;
  String get _uf => ref.read(filtrosSelecionadosProvider).estado;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _carregar());
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final r = await ref
          .read(pdfDatasourceProvider)
          .candidaturas(
            queryCandidaturas(
              sequencial: widget.contexto.sequencial,
              ano: _ano,
            ),
          );
      if (!mounted) return;
      setState(() {
        _dados = r;
        _anoAnterior = r.anterior?.ano;
        _carregando = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _erro = e;
          _carregando = false;
        });
      }
    }
  }

  void _escolherMunicipio() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SeletorMunicipioSheet(
        onSelected: (id, nome) => setState(() {
          _municipioId = id;
          _municipioNome = nome;
        }),
      ),
    );
  }

  Future<Uint8List> _gerar() => ref
      .read(pdfDatasourceProvider)
      .relatorioComparativo(
        queryPdfRelatorioComparativo(
          sequencial: widget.contexto.sequencial,
          ano: _ano,
          estado: _uf,
          escopo: _escopo,
          municipio: _municipioId,
          anoAnterior: _anoAnterior,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Comparativo entre eleições',
              style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(widget.contexto.nomeCandidato, style: tt.bodySmall),
            const SizedBox(height: 16),
            if (_carregando)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_erro != null)
              Column(
                children: [
                  Text(
                    'Não foi possível consultar as candidaturas: '
                    '${mensagemAmigavel(_erro!)}',
                  ),
                  TextButton(
                    onPressed: _carregar,
                    child: const Text('Tentar de novo'),
                  ),
                ],
              )
            else
              ..._conteudo(),
          ],
        ),
      ),
    );
  }

  List<Widget> _conteudo() {
    final opcoes = _dados?.opcoesAnteriores ?? const <CandidaturaPdf>[];
    if (_dados?.anterior == null || opcoes.isEmpty) {
      return [
        const Text(
          'Este candidato não tem eleição anterior na base, então '
          'não há o que comparar. O relatório compara a mesma pessoa em '
          'duas eleições (ex.: 2026 × 2022).',
        ),
      ];
    }
    return [
      if (opcoes.length > 1) ...[
        DropdownButtonFormField<int>(
          initialValue: _anoAnterior,
          decoration: const InputDecoration(
            labelText: 'Eleição anterior',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final c in opcoes)
              DropdownMenuItem(value: c.ano, child: Text(c.rotulo)),
          ],
          onChanged: (v) => setState(() => _anoAnterior = v),
        ),
        const SizedBox(height: 12),
      ] else
        Text('Comparando com ${opcoes.first.rotulo}'),
      const SizedBox(height: 8),
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'geral', label: Text('Geral')),
          ButtonSegment(value: 'municipio', label: Text('Município')),
        ],
        selected: {_escopo},
        onSelectionChanged: (s) => setState(() => _escopo = s.first),
      ),
      if (_escopo == 'municipio') ...[
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _escolherMunicipio,
          icon: const Icon(Icons.location_city_outlined, size: 18),
          label: Text(_municipioNome ?? 'Escolher município'),
        ),
      ],
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        child: PdfAcaoButton(
          rotulo: 'Gerar PDF',
          nomeArquivo: 'comparativo-eleicoes-${widget.contexto.sequencial}.pdf',
          habilitado: _escopo == 'geral' || _municipioId != null,
          gerar: _gerar,
        ),
      ),
    ];
  }
}
