// Validacao e corpo do cadastro/edicao de colaborador (POST/PUT /api/people).

final _reEmail = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
final _reDataBr = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$');

/// Erros por campo (nome, email, funcao, nascimento). Vazio = valido.
Map<String, String> validarColaborador({
  required String nome,
  required String email,
  required String funcao,
  required String nascimento,
}) {
  final e = <String, String>{};
  if (nome.trim().length < 2) {
    e['nome'] = 'O nome deve ter pelo menos 2 caracteres';
  }
  if (email.trim().isNotEmpty && !_reEmail.hasMatch(email.trim())) {
    e['email'] = 'E-mail inválido';
  }
  if (funcao.trim().isEmpty) e['funcao'] = 'Escolha a função';
  if (nascimento.trim().isNotEmpty && dataBrParaIso(nascimento) == null) {
    e['nascimento'] = 'Use o formato dd/mm/aaaa';
  }
  return e;
}

/// "05/11/1990" -> "1990-11-05"; null quando invalida (inclui dia 31/02).
String? dataBrParaIso(String v) {
  final m = _reDataBr.firstMatch(v.trim());
  if (m == null) return null;
  final d = int.parse(m[1]!), mes = int.parse(m[2]!), a = int.parse(m[3]!);
  final dt = DateTime(a, mes, d);
  if (dt.year != a || dt.month != mes || dt.day != d || a < 1900) return null;
  return '${m[3]}-${m[2]}-${m[1]}';
}

/// "1990-11-05" -> "05/11/1990".
String isoParaDataBr(String? iso) {
  if (iso == null || iso.length < 10) return '';
  return '${iso.substring(8, 10)}/${iso.substring(5, 7)}/${iso.substring(0, 4)}';
}

/// Corpo camelCase do painel. Em edicao NAO envia isUser/userId: o vinculo com
/// usuario fica como esta (o app nao gerencia vinculo).
Map<String, dynamic> montarCorpoColaborador({
  required String nome,
  required String email,
  required String telefone,
  required String funcao,
  required String organizacao,
  required String cargo,
  required String observacoes,
  required bool assessor,
  required bool ativo,
  required String regiao,
  required String abrangencia,
  required String nascimento,
  required String cep,
  required String endereco,
  required String numero,
  required String complemento,
  required String bairro,
  required String cidade,
  required String estado,
  required String telefoneAdicional,
}) => {
  'name': nome.trim(),
  'email': email.trim(),
  'phone': telefone.trim(),
  'role': funcao.trim(),
  'organization': organizacao.trim(),
  'position': cargo.trim(),
  'notes': observacoes.trim(),
  'isAssessor': assessor,
  'ativo': ativo,
  'regiaoPersonalizada': regiao.trim(),
  'abrangenciaAtuacao': abrangencia.trim(),
  'dataNascimento': dataBrParaIso(nascimento) ?? '',
  'cep': cep.trim(),
  'endereco': endereco.trim(),
  'numero': numero.trim(),
  'complemento': complemento.trim(),
  'bairro': bairro.trim(),
  'cidade': cidade.trim(),
  'estado': estado.trim(),
  'telefoneAdicional': telefoneAdicional.trim(),
};

/// So digitos de um telefone; prefixa 55 quando parece nacional (10-11 digitos).
String telefoneParaWhatsapp(String tel) {
  final d = tel.replaceAll(RegExp(r'\D'), '');
  if (d.isEmpty) return '';
  return (d.length == 10 || d.length == 11) ? '55$d' : d;
}

/// "Hoje", "Amanhã" ou "em N dias".
String textoAniversario(int? dias) {
  if (dias == null) return '';
  if (dias == 0) return 'Hoje';
  if (dias == 1) return 'Amanhã';
  return 'em $dias dias';
}
