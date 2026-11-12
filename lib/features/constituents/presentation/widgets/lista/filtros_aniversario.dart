import 'package:flutter/material.dart';

import '../../../data/models/constituent_filters.dart';
import 'filtros_widgets.dart';

/// Seção "Aniversário" dos filtros: atalhos (hoje/mês), dia específico e
/// intervalo de datas (dd/MM).
class SecaoAniversarioFiltro extends StatelessWidget {
  const SecaoAniversarioFiltro({
    super.key,
    required this.filtros,
    required this.dia,
    required this.de,
    required this.ate,
    required this.erro,
    required this.onChanged,
    this.contagemHoje,
  });

  final ConstituentFilters filtros;
  final TextEditingController dia, de, ate;
  final String? erro;
  final ValueChanged<ConstituentFilters> onChanged;

  /// Aniversariantes de hoje (mostrado em "Hoje (3)" quando houver).
  final int? contagemHoje;

  @override
  Widget build(BuildContext context) {
    final modo = filtros.modoAniversario;
    Widget opcao(
      String rotulo,
      bool marcada,
      ModoAniversario novoModo,
      String? atalho,
    ) => OpcaoFiltro(
      rotulo: rotulo,
      marcada: marcada,
      onTap: () => onChanged(
        filtros.copyWith(modoAniversario: novoModo, aniversariantes: atalho),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            opcao(
              'Sem filtro',
              modo == ModoAniversario.nenhum && filtros.aniversariantes == null,
              ModoAniversario.nenhum,
              null,
            ),
            opcao(
              contagemHoje != null && contagemHoje! > 0
                  ? 'Hoje ($contagemHoje)'
                  : 'Hoje',
              filtros.aniversariantes == 'hoje',
              ModoAniversario.nenhum,
              'hoje',
            ),
            opcao(
              'Este mês',
              filtros.aniversariantes == 'mes',
              ModoAniversario.nenhum,
              'mes',
            ),
            opcao(
              'Um dia',
              modo == ModoAniversario.dia,
              ModoAniversario.dia,
              null,
            ),
            opcao(
              'Um período',
              modo == ModoAniversario.intervalo,
              ModoAniversario.intervalo,
              null,
            ),
          ],
        ),
        if (modo == ModoAniversario.dia) ...[
          const SizedBox(height: 12),
          CampoDiaMes(controller: dia, rotulo: 'Dia/mês (ex.: 12/11)'),
        ],
        if (modo == ModoAniversario.intervalo) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: CampoDiaMes(controller: de, rotulo: 'De (dd/MM)'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: CampoDiaMes(controller: ate, rotulo: 'Até (dd/MM)'),
              ),
            ],
          ),
        ],
        if (erro != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              erro!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }
}
