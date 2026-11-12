import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../data/models/detalhe_models.dart';
import '../providers/supervisor_providers.dart';
import 'confirmacao.dart';
import 'supervisor_cores.dart';

const _tipos = [
  ('note', 'Nota'),
  ('warning', 'Aviso'),
  ('important', 'Importante'),
];

/// Notas do supervisor: ler e adicionar.
class NotasAba extends ConsumerStatefulWidget {
  const NotasAba({super.key, required this.conversaId, required this.notas});
  final int conversaId;
  final List<NotaSupervisor> notas;
  @override
  ConsumerState<NotasAba> createState() => _State();
}

class _State extends ConsumerState<NotasAba> {
  final _texto = TextEditingController();
  String _tipo = 'note';
  bool _visivel = false;
  bool _salvando = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final t = _texto.text.trim();
    if (t.isEmpty) return;
    setState(() => _salvando = true);
    try {
      await ref
          .read(supervisorDataSourceProvider)
          .adicionarNota(
            widget.conversaId,
            t,
            tipo: _tipo,
            visivelAoAtendente: _visivel,
          );
      _texto.clear();
      ref.invalidate(detalheConversaProvider(widget.conversaId));
    } catch (e) {
      if (mounted) avisarErro(context, e);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        Expanded(
          child: widget.notas.isEmpty
              ? const Center(child: Text('Nenhuma nota nesta conversa.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: widget.notas.length,
                  itemBuilder: (_, i) {
                    final n = widget.notas[i];
                    final cor = n.tipo == 'warning'
                        ? corAviso(context)
                        : n.tipo == 'important'
                        ? corPerigo(context)
                        : cs.primary;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Etiqueta(
                                  _tipos
                                      .firstWhere(
                                        (t) => t.$1 == n.tipo,
                                        orElse: () => _tipos.first,
                                      )
                                      .$2,
                                  cor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${n.autor ?? 'Supervisor'} · ${formatarDataHora(n.criadaEm)}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.labelSmall,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(n.texto),
                            if (n.visivelAoAtendente)
                              Text(
                                'Visível ao atendente',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: cs.primary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        Material(
          elevation: 6,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              12,
              8,
              12,
              8 + MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Column(
              children: [
                TextField(
                  controller: _texto,
                  minLines: 1,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Escreva uma nota para esta conversa...',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                Row(
                  children: [
                    DropdownButton<String>(
                      value: _tipo,
                      underline: const SizedBox.shrink(),
                      items: [
                        for (final (v, r) in _tipos)
                          DropdownMenuItem(value: v, child: Text(r)),
                      ],
                      onChanged: (v) => setState(() => _tipo = v ?? _tipo),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: const Text(
                          'Visível ao atendente',
                          style: TextStyle(fontSize: 12),
                        ),
                        value: _visivel,
                        onChanged: (v) => setState(() => _visivel = v ?? false),
                      ),
                    ),
                    FilledButton(
                      onPressed: _salvando ? null : _salvar,
                      child: Text(_salvando ? 'Salvando...' : 'Salvar'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
