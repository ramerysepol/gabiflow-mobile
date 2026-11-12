import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/formatacao/moeda.dart';
import '../../domain/formatos.dart';

/// Campo que abre um seletor ao tocar (aparencia de campo de formulario).
class CampoToque extends StatelessWidget {
  const CampoToque({
    super.key,
    required this.rotulo,
    required this.valor,
    required this.onTap,
    this.vazio = 'Selecionar',
    this.icone = Icons.arrow_drop_down_rounded,
    this.onLimpar,
  });

  final String rotulo;
  final String? valor;
  final VoidCallback? onTap;
  final String vazio;
  final IconData icone;
  final VoidCallback? onLimpar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tem = valor != null && valor!.isNotEmpty;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: rotulo,
          suffixIcon: tem && onLimpar != null
              ? IconButton(
                  tooltip: 'Limpar',
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: onLimpar,
                )
              : Icon(icone),
        ),
        child: Text(
          tem ? valor! : vazio,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: tem ? null : cs.onSurfaceVariant),
        ),
      ),
    );
  }
}

/// Mascara de moeda: digita numeros e o texto vira "R$ 1.234,56".
class MascaraMoeda extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue antigo,
    TextEditingValue novo,
  ) {
    final v = valorDeTexto(novo.text);
    if (v == null) return const TextEditingValue();
    final t = formatarMoeda(v);
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}
