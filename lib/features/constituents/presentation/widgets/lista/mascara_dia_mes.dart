import 'package:flutter/services.dart';

/// Máscara dd/MM: aceita só dígitos (até 4) e insere a barra sozinha.
class MascaraDiaMes extends TextInputFormatter {
  const MascaraDiaMes();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue antigo,
    TextEditingValue novo,
  ) {
    var d = novo.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.length > 4) d = d.substring(0, 4);
    final texto = d.length > 2 ? '${d.substring(0, 2)}/${d.substring(2)}' : d;
    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }
}
