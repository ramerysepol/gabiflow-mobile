import 'package:flutter/material.dart';

import '../../data/models/sessao_model.dart';
import '../../domain/sessoes_logica.dart';
import '../../domain/vocabulario.dart';
import 'chips_legislativo.dart';

/// Um item do briefing: resumo, bandeiras, impacto, posicao + justificativa
/// (editaveis com `legislativo:briefing`) e riscos.
class ItemBriefingTile extends StatefulWidget {
  const ItemBriefingTile({
    super.key,
    required this.item,
    required this.podeEditar,
    required this.salvando,
    required this.onSalvar,
  });
  final ItemBriefing item;
  final bool podeEditar;
  final bool salvando;

  /// Recebe o corpo do PATCH; devolve true se salvou.
  final Future<bool> Function(Map<String, dynamic> corpo) onSalvar;

  @override
  State<ItemBriefingTile> createState() => _ItemBriefingTileState();
}

class _ItemBriefingTileState extends State<ItemBriefingTile> {
  bool _editando = false;
  late String _posicao = widget.item.posicao;
  late final _justificativa = TextEditingController(
    text: widget.item.justificativa,
  );

  @override
  void dispose() {
    _justificativa.dispose();
    super.dispose();
  }

  void _abrir() => setState(() {
    _posicao = widget.item.posicao;
    _justificativa.text = widget.item.justificativa;
    _editando = true;
  });

  Future<void> _salvar() async {
    final corpo = diffEdicaoItem(
      widget.item,
      posicao: _posicao,
      justificativa: _justificativa.text,
    );
    if (corpo == null) {
      setState(() => _editando = false);
      return;
    }
    if (await widget.onSalvar(corpo) && mounted) {
      setState(() => _editando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.item;
    final cs = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;
    final cor = corDoTom(context, tomPosicaoBriefing(i.posicao));
    Widget linha(String r, String v) => Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$r: ',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(text: v),
          ],
        ),
        style: tema.bodySmall,
      ),
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: cor, width: 4)),
        color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: const BorderRadius.horizontal(right: Radius.circular(10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                i.identificacao,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              ChipPosicaoBriefing(i.posicao),
              if (i.editado) Text('editado', style: tema.labelSmall),
            ],
          ),
          const SizedBox(height: 4),
          Text(i.resumo),
          if (i.relacaoBandeiras.isNotEmpty)
            linha('Bandeiras', i.relacaoBandeiras),
          if (i.impactoBase.isNotEmpty) linha('Impacto na base', i.impactoBase),
          if (_editando) ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _posicao,
              decoration: const InputDecoration(labelText: 'Posição'),
              items: [
                for (final p in posicoesBriefing)
                  DropdownMenuItem(
                    value: p,
                    child: Text(rotuloPosicaoBriefing(p)),
                  ),
              ],
              onChanged: (v) => setState(() => _posicao = v ?? _posicao),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _justificativa,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Justificativa',
                hintText: 'Justificativa para usar em plenário',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: widget.salvando
                      ? null
                      : () => setState(() => _editando = false),
                  child: const Text('Cancelar'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: widget.salvando ? null : _salvar,
                  child: Text(widget.salvando ? 'Salvando…' : 'Salvar'),
                ),
              ],
            ),
          ] else ...[
            if (i.justificativa.isNotEmpty)
              linha('Justificativa', i.justificativa),
            if (widget.podeEditar)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _abrir,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Ajustar posição'),
                ),
              ),
          ],
          if (i.riscos.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              'Riscos:',
              style: tema.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            for (final r in i.riscos) Text('• $r', style: tema.bodySmall),
          ],
        ],
      ),
    );
  }
}
