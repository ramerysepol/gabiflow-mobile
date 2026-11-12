import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/config_recorrencia.dart';
import '../../domain/regra_recorrencia.dart';

/// Seletor de recorrencia — mesmas opcoes do RecurrencePicker do painel.
class RecorrenciaEditor extends StatelessWidget {
  const RecorrenciaEditor({
    super.key,
    required this.config,
    required this.aoMudar,
  });

  final ConfigRecorrencia config;
  final ValueChanged<ConfigRecorrencia> aoMudar;

  Future<void> _escolherData(BuildContext context) async {
    final d = await showDatePicker(
      context: context,
      initialDate: config.ate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (d != null) aoMudar(config.copyWith(ate: d));
  }

  Widget _somenteLeitura(BuildContext context, ColorScheme cs) {
    final resumo =
        RegraRecorrencia.tentarLer(config.regraOriginal)?.resumo() ??
        'Repetição personalizada';
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(resumo, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 4),
          Text(
            'Esta repetição foi criada fora do app e não pode ser editada '
            'aqui; ela será mantida como está.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: () => aoMudar(const ConfigRecorrencia()),
            child: const Text('Substituir por…'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (config.somenteLeitura) return _somenteLeitura(context, cs);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<PresetRecorrencia>(
            initialValue: config.preset,
            decoration: const InputDecoration(labelText: 'Repetição'),
            items: [
              for (final p in PresetRecorrencia.values)
                DropdownMenuItem(value: p, child: Text(p.rotulo)),
            ],
            onChanged: (p) {
              if (p == null) return;
              aoMudar(
                config.copyWith(
                  preset: p,
                  // Fora de semanal/personalizado nao ha dias (igual ao painel).
                  dias:
                      p == PresetRecorrencia.semanal ||
                          p == PresetRecorrencia.personalizada
                      ? config.dias
                      : <int>{},
                ),
              );
            },
          ),
          if (config.repete) ...[
            if (config.preset == PresetRecorrencia.personalizada) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  const Text('Repetir a cada'),
                  IconButton(
                    onPressed: config.intervalo > 1
                        ? () => aoMudar(
                            config.copyWith(intervalo: config.intervalo - 1),
                          )
                        : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                  ),
                  Text(
                    '${config.intervalo}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  IconButton(
                    onPressed: config.intervalo < 365
                        ? () => aoMudar(
                            config.copyWith(intervalo: config.intervalo + 1),
                          )
                        : null,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                  const Text('semana(s)'),
                ],
              ),
            ],
            if (config.mostraDias) ...[
              const SizedBox(height: AppSpacing.sm),
              Text('Nos dias', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (var d = 1; d <= 7; d++)
                    FilterChip(
                      label: Text(rotulosDiaSemanaCurtos[d - 1]),
                      selected: config.dias.contains(d),
                      onSelected: (on) {
                        final novos = {...config.dias};
                        on ? novos.add(d) : novos.remove(d);
                        aoMudar(config.copyWith(dias: novos));
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<FimRecorrencia>(
              initialValue: config.fim,
              decoration: const InputDecoration(labelText: 'Termina'),
              items: [
                for (final f in FimRecorrencia.values)
                  DropdownMenuItem(value: f, child: Text(f.rotulo)),
              ],
              onChanged: (f) {
                if (f != null) aoMudar(config.copyWith(fim: f));
              },
            ),
            if (config.fim == FimRecorrencia.data) ...[
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: () => _escolherData(context),
                icon: const Icon(Icons.event_rounded),
                label: Text(
                  config.ate == null
                      ? 'Escolher a data final'
                      : DateFormat('dd/MM/yyyy').format(config.ate!),
                ),
              ),
            ],
            if (config.fim == FimRecorrencia.quantidade) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  IconButton(
                    onPressed: config.quantidade > 1
                        ? () => aoMudar(
                            config.copyWith(quantidade: config.quantidade - 1),
                          )
                        : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                  ),
                  Text(
                    '${config.quantidade}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  IconButton(
                    onPressed: config.quantidade < 999
                        ? () => aoMudar(
                            config.copyWith(quantidade: config.quantidade + 1),
                          )
                        : null,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                  const Text('ocorrências'),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
