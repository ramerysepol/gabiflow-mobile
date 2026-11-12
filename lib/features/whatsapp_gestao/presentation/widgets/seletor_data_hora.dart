import 'package:flutter/material.dart';

/// Escolhe data e hora (a partir de 1 minuto no futuro). Null se cancelar.
Future<DateTime?> escolherDataHora(
  BuildContext context, {
  DateTime? inicial,
}) async {
  final agora = DateTime.now();
  final base = inicial ?? agora.add(const Duration(hours: 1));
  final data = await showDatePicker(
    context: context,
    initialDate: base.isBefore(agora) ? agora : base,
    firstDate: DateTime(agora.year, agora.month, agora.day),
    lastDate: agora.add(const Duration(days: 365)),
    helpText: 'Data do disparo',
  );
  if (data == null || !context.mounted) return null;
  final hora = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(base),
    helpText: 'Hora do disparo',
  );
  if (hora == null) return null;
  return DateTime(data.year, data.month, data.day, hora.hour, hora.minute);
}
