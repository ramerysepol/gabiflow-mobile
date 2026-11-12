// Edição da destinação: valida e monta só os campos que mudaram
// (PATCH /destinacoes/:id, schemaAtualizarDestinacao).

class EdicaoDestinacao {
  final String objeto;
  final double? valor;
  final String bairro;
  final String observacoes;
  final String convenio;
  final int? beneficiariosEstimados;
  const EdicaoDestinacao({
    required this.objeto,
    required this.valor,
    this.bairro = '',
    this.observacoes = '',
    this.convenio = '',
    this.beneficiariosEstimados,
  });
}

/// Mensagem de erro por campo; vazio = válido.
Map<String, String> validarEdicao(EdicaoDestinacao e) {
  final erros = <String, String>{};
  final obj = e.objeto.trim();
  if (obj.length < 3) erros['objeto'] = 'Descreva o objeto';
  if (obj.length > 5000) erros['objeto'] = 'Máximo de 5000 caracteres';
  if (e.valor == null || e.valor! <= 0) {
    erros['valor'] = 'Valor deve ser maior que zero';
  }
  if (e.bairro.trim().length > 120) {
    erros['bairro'] = 'Máximo de 120 caracteres';
  }
  if (e.convenio.trim().length > 40) {
    erros['convenio'] = 'Máximo de 40 caracteres';
  }
  return erros;
}

/// Só o que mudou em relação ao [original]; vazio vira null (limpa o campo).
Map<String, dynamic> corpoDaEdicao(
  EdicaoDestinacao original,
  EdicaoDestinacao novo,
) {
  String? n(String s) => s.trim().isEmpty ? null : s.trim();
  final c = <String, dynamic>{};
  if (novo.objeto.trim() != original.objeto.trim()) {
    c['objeto'] = novo.objeto.trim();
  }
  if (novo.valor != null &&
      (original.valor == null ||
          (novo.valor! - original.valor!).abs() > 0.004)) {
    c['valor'] = novo.valor;
  }
  if (n(novo.bairro) != n(original.bairro)) c['bairro'] = n(novo.bairro);
  if (n(novo.observacoes) != n(original.observacoes)) {
    c['observacoes'] = n(novo.observacoes);
  }
  if (n(novo.convenio) != n(original.convenio)) {
    c['convenioNumero'] = n(novo.convenio);
  }
  if (novo.beneficiariosEstimados != original.beneficiariosEstimados) {
    c['beneficiariosEstimados'] = novo.beneficiariosEstimados;
  }
  return c;
}
