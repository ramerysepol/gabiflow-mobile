/// Validações do formulário de munícipe (retornam a mensagem de erro ou nulo).
library;

import 'municipe_form_valores.dart';

String? validarEmail(String? v) {
  if (v == null || v.trim().isEmpty) return null;
  final ok = RegExp(r'^[\w\.\-+]+@[\w\-]+(\.[\w\-]+)+$').hasMatch(v.trim());
  return ok ? null : 'E-mail inválido';
}

String? validarCpf(String? v) {
  if (v == null || v.trim().isEmpty) return null;
  final d = v.replaceAll(RegExp(r'\D'), '');
  if (d.length != 11) return 'CPF incompleto';
  if (RegExp(r'^(\d)\1{10}$').hasMatch(d)) return 'CPF inválido';
  int calc(int len) {
    var soma = 0;
    for (var i = 0; i < len; i++) {
      soma += int.parse(d[i]) * (len + 1 - i);
    }
    final resto = (soma * 10) % 11;
    return resto == 10 ? 0 : resto;
  }

  if (calc(9) != int.parse(d[9]) || calc(10) != int.parse(d[10])) {
    return 'CPF inválido';
  }
  return null;
}

String? validarTelefone(String? v) {
  if (v == null || v.trim().isEmpty) return null;
  final d = v.replaceAll(RegExp(r'\D'), '');
  return d.length >= 10 ? null : 'Telefone incompleto';
}

String? validarRenda(String? v) {
  if (v == null || v.trim().isEmpty) return null;
  return lerRendaDigitada(v) == null ? 'Valor inválido (ex.: 1500,50)' : null;
}
