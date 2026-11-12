import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/ideias_datasource.dart';
import '../../data/models/analise_motor.dart';
import '../../data/models/ideia.dart';
import '../../domain/ideia_vocabulario.dart';
import '../providers/ideias_providers.dart';
import 'ideias_comuns.dart';

/// "Indicação / Requerimento / Moção / Discurso" a partir da ideia (equivale ao
/// GerarProposicaoModal da web). Devolve a proposição gerada, ou null.
Future<ProposicaoLeveGerada?> mostrarGerarLeve(
  BuildContext context, {
  required Ideia ideia,
  AnaliseMotor? analise,
}) {
  return showModalBottomSheet<ProposicaoLeveGerada>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    showDragHandle: true,
    builder: (_) => _Folha(ideia: ideia, analise: analise),
  );
}

class _Folha extends ConsumerStatefulWidget {
  const _Folha({required this.ideia, this.analise});
  final Ideia ideia;
  final AnaliseMotor? analise;

  @override
  ConsumerState<_Folha> createState() => _State();
}

class _State extends ConsumerState<_Folha> {
  late String _tipo = tipoLevePadrao(
    widget.analise?.tipoRecomendado ?? widget.ideia.tipoProposicao,
  );
  bool _gerando = false;
  String? _erro;
  ProposicaoLeveGerada? _gerada;

  Future<void> _gerar() async {
    setState(() {
      _gerando = true;
      _erro = null;
    });
    try {
      final r = await ref
          .read(ideiasDataSourceProvider)
          .gerarLeve(ideia: widget.ideia, tipo: _tipo, analise: widget.analise);
      invalidarIdeias(ref, id: widget.ideia.id);
      if (mounted) setState(() => _gerada = r);
    } catch (e) {
      if (mounted) setState(() => _erro = textoDoErro(e));
    } finally {
      if (mounted) setState(() => _gerando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final g = _gerada;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: g != null ? _resultado(g, tt) : _escolha(tt),
        ),
      ),
    );
  }

  Widget _resultado(ProposicaoLeveGerada g, TextTheme tt) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Proposição gerada', style: tt.titleMedium),
      const SizedBox(height: 8),
      Text(g.titulo, style: tt.titleSmall),
      if (g.ementa.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(g.ementa, style: tt.bodySmall),
      ],
      if (g.avisoSimilar != null) ...[
        const SizedBox(height: 10),
        Text('Atenção: ${g.avisoSimilar}', style: tt.bodySmall),
      ],
      const SizedBox(height: 16),
      Row(
        children: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
          const Spacer(),
          if (g.projetoId != null)
            FilledButton(
              onPressed: () => Navigator.pop(context, g),
              child: const Text('Abrir proposição'),
            ),
        ],
      ),
    ],
  );

  Widget _escolha(TextTheme tt) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Gerar proposição', style: tt.titleMedium),
      const SizedBox(height: 4),
      Text(
        'Escolha o instrumento. A IA redige a partir da ideia.',
        style: tt.bodySmall,
      ),
      const SizedBox(height: 8),
      Flexible(
        child: SingleChildScrollView(
          child: RadioGroup<String>(
            groupValue: _tipo,
            onChanged: (v) => setState(() => _tipo = v ?? _tipo),
            child: Column(
              children: [
                for (final t in tiposLeves)
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    enabled: !_gerando,
                    value: t.valor,
                    title: Text(t.rotulo),
                    subtitle: Text(t.detalhe ?? ''),
                  ),
              ],
            ),
          ),
        ),
      ),
      if (_erro != null) ...[
        const SizedBox(height: 8),
        Text(
          _erro!,
          style: tt.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.error,
          ),
        ),
      ],
      const SizedBox(height: 8),
      if (_gerando) const EsperaIa('Gerando a proposição...'),
      if (!_gerando)
        Row(
          children: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: _gerar,
              icon: const Icon(Icons.bolt),
              label: const Text('Gerar'),
            ),
          ],
        ),
    ],
  );
}
