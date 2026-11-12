// Campos de formulario do bot. Todos leem de [valores] e avisam [onMudou];
// em modo leitura ([editando] false) ficam desabilitados.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/bot_logica.dart';

typedef AoMudarCampo = void Function(String id, dynamic valor);

class CampoTextoBot extends StatefulWidget {
  const CampoTextoBot({
    super.key,
    required this.id,
    required this.valores,
    required this.editando,
    required this.onMudou,
    this.linhas = 1,
    this.dica,
  });
  final String id;
  final Map<String, dynamic> valores;
  final bool editando;
  final AoMudarCampo onMudou;
  final int linhas;
  final String? dica;

  @override
  State<CampoTextoBot> createState() => _TextoState();
}

class _TextoState extends State<CampoTextoBot> {
  late final _c = TextEditingController(text: _inicial());

  CampoBot get _campo => campoBotPorId(widget.id)!;

  String _inicial() {
    final v = widget.valores[widget.id];
    return v == null ? '' : '$v';
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _mudou(String t) {
    switch (_campo.tipo) {
      case TipoCampoBot.numero:
        final n = int.tryParse(t.trim());
        widget.onMudou(
          widget.id,
          t.trim().isEmpty && _campo.anulavel ? null : n,
        );
      case TipoCampoBot.decimal:
        widget.onMudou(
          widget.id,
          double.tryParse(t.trim().replaceAll(',', '.')),
        );
      default:
        widget.onMudou(widget.id, t);
    }
  }

  @override
  Widget build(BuildContext context) {
    final numerico =
        _campo.tipo == TipoCampoBot.numero ||
        _campo.tipo == TipoCampoBot.decimal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: _c,
        enabled: widget.editando,
        minLines: widget.linhas,
        maxLines: widget.linhas == 1 ? 1 : widget.linhas + 6,
        keyboardType: numerico
            ? const TextInputType.numberWithOptions(decimal: true)
            : (widget.linhas > 1
                  ? TextInputType.multiline
                  : TextInputType.text),
        inputFormatters: numerico
            ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))]
            : null,
        decoration: InputDecoration(
          labelText: _campo.rotulo,
          helperText: widget.dica,
          helperMaxLines: 3,
          border: const OutlineInputBorder(),
        ),
        onChanged: _mudou,
      ),
    );
  }
}

class SwitchBot extends StatelessWidget {
  const SwitchBot({
    super.key,
    required this.id,
    required this.valores,
    required this.editando,
    required this.onMudou,
  });
  final String id;
  final Map<String, dynamic> valores;
  final bool editando;
  final AoMudarCampo onMudou;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(campoBotPorId(id)!.rotulo),
    value: valores[id] == true,
    onChanged: editando ? (v) => onMudou(id, v) : null,
  );
}

class HoraBot extends StatelessWidget {
  const HoraBot({
    super.key,
    required this.id,
    required this.valores,
    required this.editando,
    required this.onMudou,
  });
  final String id;
  final Map<String, dynamic> valores;
  final bool editando;
  final AoMudarCampo onMudou;

  Future<void> _escolher(BuildContext c) async {
    final p = '${valores[id] ?? '08:00'}'.split(':');
    final t = await showTimePicker(
      context: c,
      initialTime: TimeOfDay(
        hour: int.tryParse(p[0]) ?? 8,
        minute: int.tryParse(p.length > 1 ? p[1] : '0') ?? 0,
      ),
    );
    if (t == null) return;
    onMudou(
      id,
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
    );
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: editando ? () => _escolher(context) : null,
    icon: const Icon(Icons.schedule_rounded, size: 18),
    label: Text('${campoBotPorId(id)!.rotulo}: ${valores[id] ?? '—'}'),
  );
}

class DiasBot extends StatelessWidget {
  const DiasBot({
    super.key,
    required this.valores,
    required this.editando,
    required this.onMudou,
  });
  final Map<String, dynamic> valores;
  final bool editando;
  final AoMudarCampo onMudou;

  @override
  Widget build(BuildContext context) {
    final atual = ((valores['dias_semana'] as List?) ?? const <int>[])
        .cast<int>();
    return Wrap(
      spacing: 6,
      children: [
        for (var d = 0; d < 7; d++)
          FilterChip(
            label: Text(rotuloDiaCurto(d)),
            selected: atual.contains(d),
            onSelected: editando
                ? (s) {
                    final novo = [...atual];
                    s ? novo.add(d) : novo.remove(d);
                    novo.sort();
                    onMudou('dias_semana', novo);
                  }
                : null,
          ),
      ],
    );
  }
}

/// Palavras-chave que transferem para humano.
class PalavrasBot extends StatefulWidget {
  const PalavrasBot({
    super.key,
    required this.valores,
    required this.editando,
    required this.onMudou,
  });
  final Map<String, dynamic> valores;
  final bool editando;
  final AoMudarCampo onMudou;

  @override
  State<PalavrasBot> createState() => _PalavrasState();
}

class _PalavrasState extends State<PalavrasBot> {
  final _c = TextEditingController();

  List<String> get _lista =>
      ((widget.valores['transfer_keywords'] as List?) ?? const <String>[])
          .cast<String>();

  void _add() {
    final t = _c.text.trim();
    if (t.isEmpty || _lista.contains(t)) return;
    widget.onMudou('transfer_keywords', [..._lista, t]);
    _c.clear();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final k in _lista)
            InputChip(
              label: Text(k),
              onDeleted: widget.editando
                  ? () => widget.onMudou('transfer_keywords', [
                      for (final x in _lista)
                        if (x != k) x,
                    ])
                  : null,
            ),
          if (_lista.isEmpty) const Text('Nenhuma palavra definida.'),
        ],
      ),
      if (widget.editando)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _c,
                  onSubmitted: (_) => _add(),
                  decoration: const InputDecoration(
                    hintText: 'Ex.: atendente, humano',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              IconButton(onPressed: _add, icon: const Icon(Icons.add_rounded)),
            ],
          ),
        ),
    ],
  );
}
