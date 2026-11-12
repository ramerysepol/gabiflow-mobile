import 'package:flutter/material.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../domain/filtros_conversas.dart';
import '../../domain/supervisor_logica.dart';

/// Filtros avancados (mesmos da web: periodo, departamento, sentimento,
/// prioridade, SLA; mais o "so' bot"). Devolve os filtros novos ou nulo.
Future<FiltrosConversas?> mostrarFiltros(
  BuildContext context,
  FiltrosConversas atual,
  List<String> departamentos,
) => showModalBottomSheet<FiltrosConversas>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _FiltrosSheet(atual: atual, departamentos: departamentos),
);

class _FiltrosSheet extends StatefulWidget {
  const _FiltrosSheet({required this.atual, required this.departamentos});
  final FiltrosConversas atual;
  final List<String> departamentos;
  @override
  State<_FiltrosSheet> createState() => _State();
}

class _State extends State<_FiltrosSheet> {
  late FiltrosConversas _f = widget.atual;

  Future<void> _data(bool inicio) async {
    final agora = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: (inicio ? _f.de : _f.ate) ?? agora,
      firstDate: DateTime(agora.year - 3),
      lastDate: agora,
    );
    if (d != null)
      setState(() => _f = inicio ? _f.copiar(de: d) : _f.copiar(ate: d));
  }

  @override
  Widget build(BuildContext context) {
    final deps = {
      ...widget.departamentos,
      if (_f.departamento != null) _f.departamento!,
    };
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Filtros', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _data(true),
                  child: Text(_f.de == null ? 'De' : formatarData(_f.de)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _data(false),
                  child: Text(_f.ate == null ? 'Até' : formatarData(_f.ate)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _f.departamento,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Departamento',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('Todos')),
              for (final d in deps) DropdownMenuItem(value: d, child: Text(d)),
            ],
            onChanged: (v) => setState(() => _f = _f.copiar(departamento: v)),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _f.sentimento,
            decoration: const InputDecoration(
              labelText: 'Sentimento',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('Todos')),
              for (final s in sentimentosOrdem)
                DropdownMenuItem(value: s, child: Text(rotuloSentimento(s))),
            ],
            onChanged: (v) => setState(() => _f = _f.copiar(sentimento: v)),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int?>(
            initialValue: _f.prioridade,
            decoration: const InputDecoration(
              labelText: 'Prioridade',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('Todas')),
              for (final p in [0, 1, 2, 3])
                DropdownMenuItem(value: p, child: Text(rotuloPrioridade(p))),
            ],
            onChanged: (v) => setState(() => _f = _f.copiar(prioridade: v)),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _f.slaEstado,
            decoration: const InputDecoration(
              labelText: 'SLA',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: null, child: Text('Todos')),
              DropdownMenuItem(value: 'ok', child: Text('Dentro do SLA')),
              DropdownMenuItem(value: 'breached', child: Text('SLA violado')),
            ],
            onChanged: (v) => setState(() => _f = _f.copiar(slaEstado: v)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Somente conversas com o bot'),
            value: _f.apenasBot,
            onChanged: (v) => setState(() => _f = _f.copiar(apenasBot: v)),
          ),
          Row(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(
                  context,
                  FiltrosConversas(
                    status: _f.status,
                    atendente: _f.atendente,
                    busca: _f.busca,
                  ),
                ),
                child: const Text('Limpar'),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.pop(context, _f),
                child: const Text('Aplicar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
