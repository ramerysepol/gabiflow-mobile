import 'package:flutter/material.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../domain/filtro_avancado.dart';
import 'campo_aniversario_condicao.dart';

/// Uma condição do construtor: campo, operador, valor e E/OU com a próxima.
class LinhaCondicao extends StatefulWidget {
  const LinhaCondicao({
    super.key,
    required this.filtro,
    required this.temProxima,
    required this.onChanged,
    required this.onRemover,
  });

  final FiltroAvancado filtro;
  final bool temProxima;
  final ValueChanged<FiltroAvancado> onChanged;
  final VoidCallback onRemover;

  @override
  State<LinhaCondicao> createState() => _LinhaCondicaoState();
}

class _LinhaCondicaoState extends State<LinhaCondicao> {
  late final TextEditingController _valor = TextEditingController(
    text: widget.filtro.valor,
  );

  @override
  void didUpdateWidget(covariant LinhaCondicao old) {
    super.didUpdateWidget(old);
    if (_valor.text != widget.filtro.valor) _valor.text = widget.filtro.valor;
  }

  @override
  void dispose() {
    _valor.dispose();
    super.dispose();
  }

  Future<void> _escolherData() async {
    final atual = DateTime.tryParse(widget.filtro.valor);
    final d = await showDatePicker(
      context: context,
      initialDate: atual ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (d == null) return;
    final iso =
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    widget.onChanged(widget.filtro.copyWith(valor: iso));
  }

  Widget _campoValor(CampoFiltro cfg) {
    final f = widget.filtro;
    if (f.semValor) return const SizedBox.shrink();
    if (cfg.opcoes.isNotEmpty) {
      return DropdownButtonFormField<String>(
        key: ValueKey('valor-${f.campo}-${f.valor}'),
        initialValue: cfg.opcoes.any((o) => o.valor == f.valor)
            ? f.valor
            : null,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Valor', isDense: true),
        items: [
          for (final o in cfg.opcoes)
            DropdownMenuItem(value: o.valor, child: Text(o.rotulo)),
        ],
        onChanged: (v) => widget.onChanged(f.copyWith(valor: v ?? '')),
      );
    }
    if (cfg.tipo == TipoCampoFiltro.diaMes) {
      return CampoAniversarioCondicao(
        key: ValueKey('aniv-${f.id}-${f.operador}'),
        filtro: f,
        onChanged: widget.onChanged,
      );
    }
    if (cfg.tipo == TipoCampoFiltro.data) {
      final p = f.valor.split('-');
      final texto = p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : 'Escolher data';
      return OutlinedButton.icon(
        onPressed: _escolherData,
        icon: const Icon(Icons.event_rounded, size: 18),
        label: Text(texto),
      );
    }
    return TextField(
      controller: _valor,
      decoration: const InputDecoration(labelText: 'Valor', isDense: true),
      onChanged: (v) => widget.onChanged(f.copyWith(valor: v)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.filtro;
    final cfg = campoFiltroPorNome(f.campo) ?? camposFiltroAvancado.first;
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            border: Border.all(color: cs.outlineVariant),
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('campo-${f.id}-${cfg.campo}'),
                      initialValue: cfg.campo,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Campo',
                        isDense: true,
                      ),
                      items: [
                        for (final c in camposFiltroAvancado)
                          DropdownMenuItem(
                            value: c.campo,
                            child: Text(c.rotulo),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) widget.onChanged(f.comCampo(v));
                      },
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remover condição',
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: widget.onRemover,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String>(
                key: ValueKey('op-${f.id}-${f.campo}-${f.operador}'),
                initialValue: cfg.operadores.contains(f.operador)
                    ? f.operador
                    : cfg.operadores.first,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Condição',
                  isDense: true,
                ),
                items: [
                  for (final o in cfg.operadores)
                    DropdownMenuItem(
                      value: o,
                      child: Text(rotulosOperador[o] ?? o),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) widget.onChanged(f.comOperador(v));
                },
              ),
              if (!f.semValor) ...[
                const SizedBox(height: AppSpacing.sm),
                Align(alignment: Alignment.centerLeft, child: _campoValor(cfg)),
              ],
            ],
          ),
        ),
        if (widget.temProxima)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'AND', label: Text('E')),
                ButtonSegment(value: 'OR', label: Text('OU')),
              ],
              selected: {f.logica},
              onSelectionChanged: (s) =>
                  widget.onChanged(f.copyWith(logica: s.first)),
            ),
          ),
      ],
    );
  }
}
