import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/mover_serie.dart';
import '../../domain/ocorrencias.dart';
import '../providers/event_provider.dart';

/// "Mover para…": escolhe nova data e hora e regrava o evento pela mesma
/// edicao do formulario (PUT /api/mobile/events/:id). Mantem a duracao.
///
/// Em evento recorrente a mudanca vale para a serie inteira (o inicio da
/// serie anda a mesma distancia), pois a API edita o evento-base.
Future<bool> moverEvento(
  BuildContext context,
  WidgetRef ref,
  Ocorrencia ocorrencia,
) async {
  final evento = ocorrencia.evento;
  final inicioBase = DateTime.tryParse(evento.startDate)?.toLocal();
  if (inicioBase == null) return false;

  final dia = await showDatePicker(
    context: context,
    initialDate: ocorrencia.inicio,
    firstDate: DateTime(2020),
    lastDate: DateTime(2035),
    helpText: ocorrencia.recorrente
        ? 'Mover a série inteira para…'
        : 'Mover para…',
    cancelText: 'Cancelar',
    confirmText: 'Continuar',
  );
  if (dia == null || !context.mounted) return false;

  var hora = TimeOfDay.fromDateTime(ocorrencia.inicio);
  if (!ocorrencia.diaTodo) {
    final h = await showTimePicker(
      context: context,
      initialTime: hora,
      helpText: 'Novo horário de início',
    );
    if (h == null || !context.mounted) return false;
    hora = h;
  }

  final novoInicioOcorrencia = DateTime(
    dia.year,
    dia.month,
    dia.day,
    hora.hour,
    hora.minute,
  );
  final deslocamento = novoInicioOcorrencia.difference(ocorrencia.inicio);
  if (deslocamento == Duration.zero) return false;

  final plano = planejarMoverSerie(evento.recurrenceRule, novoInicioOcorrencia);
  if (!plano.permitido) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(plano.bloqueio!)));
    return false;
  }

  final novoInicio = inicioBase.add(deslocamento);
  final fimBase = evento.endDate != null
      ? DateTime.tryParse(evento.endDate!)?.toLocal()
      : null;

  final messenger = ScaffoldMessenger.of(context);
  try {
    await ref.read(eventDataSourceProvider).updateEvent(evento.id, {
      'start_date': novoInicio.toUtc().toIso8601String(),
      if (fimBase != null)
        'end_date': fimBase.add(deslocamento).toUtc().toIso8601String(),
      if (plano.novaRegra != null) 'recurrence_rule': plano.novaRegra,
    });
    ref.invalidate(eventDetailProvider(evento.id));
    await ref.read(eventListProvider.notifier).refresh();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Movido para ${DateFormat("dd/MM 'às' HH:mm").format(novoInicioOcorrencia)}.',
        ),
      ),
    );
    return true;
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Não foi possível mover o compromisso. Tente novamente.'),
      ),
    );
    return false;
  }
}
