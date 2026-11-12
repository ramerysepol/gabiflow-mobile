import 'package:flutter/services.dart';

import '../../domain/pedido_emenda_logica.dart';

/// Máscara de moeda: digita números e o texto vira "R$ 1.234,56".
class ValorMoedaFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue antigo,
    TextEditingValue novo,
  ) {
    final v = valorDeTexto(novo.text);
    if (v == null) return const TextEditingValue();
    final t = formatarReais(v);
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}
