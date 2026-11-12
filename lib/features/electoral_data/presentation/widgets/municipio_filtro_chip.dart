import 'dart:async';

import 'package:flutter/material.dart';

import '../providers/coligacoes_providers.dart';
import 'seletor_municipio_sheet.dart';

/// Abre o seletor de município e devolve a escolha (null se fechar sem escolher).
Future<MunicipioSel?> escolherMunicipio(BuildContext context) {
  final c = Completer<MunicipioSel?>();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => SeletorMunicipioSheet(
      onSelected: (id, nome) {
        if (!c.isCompleted) c.complete(MunicipioSel(id, nome));
      },
    ),
  ).whenComplete(() {
    if (!c.isCompleted) c.complete(null);
  });
  return c.future;
}

/// Chip "Município": toca para escolher; com filtro ativo mostra o nome e o X limpa.
class MunicipioFiltroChip extends StatelessWidget {
  const MunicipioFiltroChip({
    super.key,
    required this.valor,
    required this.onChanged,
    this.rotulo = 'Município',
  });

  final MunicipioSel? valor;
  final ValueChanged<MunicipioSel?> onChanged;
  final String rotulo;

  @override
  Widget build(BuildContext context) {
    final ativo = valor != null;
    return InputChip(
      avatar: const Icon(Icons.location_city_rounded, size: 16),
      label: Text(
        ativo ? valor!.nome : rotulo,
        style: TextStyle(
          fontSize: 12,
          fontWeight: ativo ? FontWeight.w700 : null,
        ),
      ),
      selected: ativo,
      showCheckmark: false,
      onPressed: () async {
        final m = await escolherMunicipio(context);
        if (m != null) onChanged(m);
      },
      onDeleted: ativo ? () => onChanged(null) : null,
      deleteButtonTooltipMessage: 'Limpar município',
    );
  }
}
