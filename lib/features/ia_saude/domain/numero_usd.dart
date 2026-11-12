/// Interpreta um valor em dólar digitado: aceita vírgula ou ponto como
/// decimal ("12,5", "12.5", "1.234,56"). Vazio ou inválido = nulo.
double? lerValorUsd(String? texto) {
  var t = (texto ?? '').trim().replaceAll(RegExp(r'\s'), '');
  t = t.replaceFirst(RegExp(r'^(US\$|\$)', caseSensitive: false), '');
  if (t.isEmpty) return null;
  if (t.contains(',')) {
    // Vírgula é o decimal; pontos são milhar.
    t = t.replaceAll('.', '').replaceAll(',', '.');
  } else if (RegExp(r'^\d{1,3}(\.\d{3}){2,}$').hasMatch(t)) {
    // "1.234.567" só pode ser milhar.
    t = t.replaceAll('.', '');
  }
  if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(t)) return null;
  final v = double.tryParse(t);
  return v != null && v.isFinite ? v : null;
}

/// "US$ 1.234,50".
String formatarUsd(double valor) {
  final negativo = valor < 0;
  final fixo = valor.abs().toStringAsFixed(2);
  final partes = fixo.split('.');
  final inteiro = partes[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return '${negativo ? '-' : ''}US\$ $inteiro,${partes[1]}';
}

/// Texto para preencher o campo: "12,5" (sem símbolo).
String valorUsdParaCampo(double? valor) {
  if (valor == null) return '';
  var t = valor.toStringAsFixed(2);
  if (t.endsWith('00')) {
    t = t.substring(0, t.length - 3);
  } else if (t.endsWith('0')) {
    t = t.substring(0, t.length - 1);
  }
  return t.replaceAll('.', ',');
}

const saldoMaximoUsd = 100000.0;

/// Resultado da validação do formulário de saldo.
class FormularioSaldo {
  const FormularioSaldo({this.saldo, this.limite, this.erro});
  final double? saldo;
  final double? limite;
  final String? erro;
  bool get valido => erro == null;
}

/// Valida antes de enviar. Saldo obrigatório (0 a 100.000); limite opcional
/// (vazio = automático) e não pode passar do saldo.
FormularioSaldo validarFormularioSaldo(String saldoTexto, String limiteTexto) {
  if (saldoTexto.trim().isEmpty) {
    return const FormularioSaldo(erro: 'Informe o saldo atual no provedor.');
  }
  final saldo = lerValorUsd(saldoTexto);
  if (saldo == null) {
    return const FormularioSaldo(
      erro: 'Saldo inválido. Use números, ex.: 12,50.',
    );
  }
  if (saldo > saldoMaximoUsd) {
    return const FormularioSaldo(
      erro: 'Saldo acima do máximo de US\$ 100.000.',
    );
  }
  double? limite;
  if (limiteTexto.trim().isNotEmpty) {
    limite = lerValorUsd(limiteTexto);
    if (limite == null) {
      return const FormularioSaldo(
        erro: 'Limite de aviso inválido. Use números, ex.: 2,00.',
      );
    }
    if (limite > saldo) {
      return const FormularioSaldo(
        erro: 'O limite de aviso não pode ser maior que o saldo.',
      );
    }
  }
  return FormularioSaldo(saldo: saldo, limite: limite);
}
