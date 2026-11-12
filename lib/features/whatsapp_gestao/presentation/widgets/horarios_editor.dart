import 'package:flutter/material.dart';

import '../../domain/departamento_logica.dart';

/// Dias de funcionamento + turnos por dia (como o form da web).
class HorariosEditor extends StatelessWidget {
  const HorariosEditor({
    super.key,
    required this.horarios,
    required this.onMudou,
  });
  final Map<String, List<Turno>> horarios;
  final ValueChanged<Map<String, List<Turno>>> onMudou;

  Map<String, List<Turno>> _copia() => {
    for (final e in horarios.entries) e.key: List.of(e.value),
  };

  Future<String?> _hora(BuildContext c, String atual) async {
    final p = atual.split(':');
    final t = await showTimePicker(
      context: c,
      initialTime: TimeOfDay(
        hour: int.tryParse(p[0]) ?? 8,
        minute: int.tryParse(p.last) ?? 0,
      ),
    );
    if (t == null) return null;
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          children: [
            for (final (d, rotulo) in diasDaSemana)
              FilterChip(
                label: Text(rotulo),
                selected: horarios.containsKey('$d'),
                onSelected: (v) {
                  final m = _copia();
                  if (v) {
                    m['$d'] = [turnoPadrao];
                  } else {
                    m.remove('$d');
                  }
                  onMudou(m);
                },
              ),
          ],
        ),
        for (final (d, rotulo) in diasDaSemana)
          if (horarios.containsKey('$d'))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 38, child: Text(rotulo)),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (var i = 0; i < horarios['$d']!.length; i++)
                          InputChip(
                            label: Text(
                              '${horarios['$d']![i].inicio} - ${horarios['$d']![i].fim}',
                            ),
                            onPressed: () async {
                              final t = horarios['$d']![i];
                              final ini = await _hora(context, t.inicio);
                              if (ini == null || !context.mounted) return;
                              final fim = await _hora(context, t.fim);
                              if (fim == null) return;
                              final m = _copia();
                              m['$d']![i] = Turno(ini, fim);
                              onMudou(m);
                            },
                            onDeleted: horarios['$d']!.length > 1
                                ? () {
                                    final m = _copia();
                                    m['$d']!.removeAt(i);
                                    onMudou(m);
                                  }
                                : null,
                          ),
                        ActionChip(
                          avatar: const Icon(Icons.add, size: 16),
                          label: const Text('Turno'),
                          onPressed: () {
                            final m = _copia();
                            m['$d']!.add(const Turno('14:00', '18:00'));
                            onMudou(m);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
