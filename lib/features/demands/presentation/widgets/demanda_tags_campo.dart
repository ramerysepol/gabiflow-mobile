import 'package:flutter/material.dart';

/// Tags editáveis: chips removíveis + campo para adicionar (máx. 20 de 40 car.).
class DemandaTagsCampo extends StatefulWidget {
  const DemandaTagsCampo({
    super.key,
    required this.tags,
    required this.aoAlterar,
    this.badge,
  });

  final List<String> tags;
  final ValueChanged<List<String>> aoAlterar;
  final Widget? badge;

  @override
  State<DemandaTagsCampo> createState() => _DemandaTagsCampoState();
}

class _DemandaTagsCampoState extends State<DemandaTagsCampo> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _adicionar() {
    final t = _ctrl.text.trim();
    _ctrl.clear();
    if (t.isEmpty) return;
    if (widget.tags.length >= 20) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Máximo de 20 tags por demanda')),
      );
      return;
    }
    final existe = widget.tags.any((x) => x.toLowerCase() == t.toLowerCase());
    if (!existe) widget.aoAlterar([...widget.tags, t]);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _ctrl,
          maxLength: 40,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _adicionar(),
          decoration: InputDecoration(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Tags'),
                if (widget.badge != null) widget.badge!,
              ],
            ),
            hintText: 'Digite e toque em adicionar',
            border: const OutlineInputBorder(),
            counterText: '',
            suffixIcon: IconButton(
              tooltip: 'Adicionar tag',
              icon: const Icon(Icons.add_rounded),
              onPressed: _adicionar,
            ),
          ),
        ),
        if (widget.tags.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final t in widget.tags)
                InputChip(
                  label: Text(t),
                  onDeleted: () => widget.aoAlterar(
                    widget.tags.where((x) => x != t).toList(),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
