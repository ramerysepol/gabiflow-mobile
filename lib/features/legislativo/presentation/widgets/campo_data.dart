import 'package:flutter/material.dart';

import '../../../../core/formatacao/data_hora.dart';
import '../../domain/formatos.dart';

/// Campo de data (AAAA-MM-DD) com seletor e botao de limpar.
class CampoData extends StatelessWidget {
  const CampoData({
    super.key,
    required this.rotulo,
    required this.valor,
    required this.onChanged,
    this.destaque = false,
    this.habilitado = true,
  });

  final String rotulo;
  final String? valor;
  final ValueChanged<String?> onChanged;

  /// Borda de aviso (ex.: tramitacao sem data).
  final bool destaque;
  final bool habilitado;

  Future<void> _escolher(BuildContext context) async {
    final atual = DateTime.tryParse(valor ?? '') ?? DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: atual,
      firstDate: DateTime(1900),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (d != null) onChanged(paraDataApi(d));
  }

  @override
  Widget build(BuildContext context) {
    final d = DateTime.tryParse(valor ?? '');
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: habilitado ? () => _escolher(context) : null,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: rotulo,
          enabledBorder: destaque
              ? OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: cs.tertiary),
                )
              : null,
          suffixIcon: (valor != null && habilitado)
              ? IconButton(
                  tooltip: 'Limpar data',
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () => onChanged(null),
                )
              : const Icon(Icons.event_rounded, size: 18),
        ),
        child: Text(d == null ? 'Toque para escolher' : formatarData(d)),
      ),
    );
  }
}
