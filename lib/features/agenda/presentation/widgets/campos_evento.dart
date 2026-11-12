import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/models/agenda_status.dart';
import '../../data/models/agenda_tipos.dart';

class CampoTipoEvento extends StatelessWidget {
  const CampoTipoEvento({
    super.key,
    required this.valor,
    required this.aoMudar,
  });

  final String valor;
  final ValueChanged<String> aoMudar;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    initialValue: valor,
    decoration: const InputDecoration(labelText: 'Tipo'),
    items: agendaTipos
        .map(
          (t) => DropdownMenuItem(
            value: t.valor,
            child: _ItemComBolinha(cor: t.cor, texto: t.rotulo),
          ),
        )
        .toList(),
    onChanged: (v) => aoMudar(v ?? 'outro'),
  );
}

class CampoStatusEvento extends StatelessWidget {
  const CampoStatusEvento({
    super.key,
    required this.valor,
    required this.aoMudar,
  });

  final String valor;
  final ValueChanged<String> aoMudar;

  @override
  Widget build(BuildContext context) {
    final opcoes = [...agendaStatus];
    // Valor antigo (ex.: "agendado") continua selecionavel, sem trocar em silencio.
    if (!opcoes.any((s) => s.valor == valor)) {
      opcoes.add(agendaStatusDe(valor)!);
    }
    return DropdownButtonFormField<String>(
      initialValue: valor,
      decoration: const InputDecoration(labelText: 'Status'),
      items: [
        for (final s in opcoes)
          DropdownMenuItem(
            value: s.valor,
            child: _ItemComBolinha(cor: s.cor, texto: s.rotulo),
          ),
      ],
      onChanged: (v) => aoMudar(v ?? agendaStatusPadrao),
    );
  }
}

/// Item de dropdown: min + sem flex, pois o menu mede os itens com largura
/// infinita e qualquer flex derruba o layout.
class _ItemComBolinha extends StatelessWidget {
  const _ItemComBolinha({required this.cor, required this.texto});

  final Color cor;
  final String texto;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
      ),
      const SizedBox(width: 8),
      Text(texto, overflow: TextOverflow.ellipsis),
    ],
  );
}

/// Campo que abre os seletores de data e hora.
class CampoDataHora extends StatelessWidget {
  const CampoDataHora({
    super.key,
    required this.rotulo,
    required this.texto,
    required this.vazio,
    required this.aoTocar,
    this.aoLimpar,
  });

  final String rotulo;
  final String texto;
  final bool vazio;
  final VoidCallback aoTocar;
  final VoidCallback? aoLimpar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: aoTocar,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: rotulo,
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (aoLimpar != null)
                IconButton(
                  icon: const Icon(Icons.clear_rounded),
                  onPressed: aoLimpar,
                ),
              const Icon(Icons.event_rounded),
            ],
          ),
        ),
        child: Text(
          texto,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: vazio ? cs.onSurfaceVariant : null,
          ),
        ),
      ),
    );
  }
}
