import '../../../../core/formatacao/moeda.dart';
import 'json_util.dart';

class RubricaCadastro {
  const RubricaCadastro({
    required this.id,
    required this.verbaId,
    required this.nome,
    required this.tipo,
    required this.ativo,
    required this.ordem,
    this.codigo,
    this.tetoValor,
    this.tetoPercentual,
    this.exigeComprovante = false,
    this.exigeFornecedor = false,
  });

  final int id;
  final int verbaId;
  final String nome;
  final String tipo;
  final bool ativo;
  final int ordem;
  final String? codigo;

  /// Teto em R$ e em % da verba (vale o menor dos dois); nulos = sem teto.
  final double? tetoValor;
  final double? tetoPercentual;
  final bool exigeComprovante;
  final bool exigeFornecedor;

  factory RubricaCadastro.fromJson(Map<String, dynamic> j) => RubricaCadastro(
    id: inteiroOuNulo(j['id']) ?? 0,
    verbaId: inteiroOuNulo(j['verbaId']) ?? 0,
    nome: textoOuNulo(j['nome']) ?? '',
    tipo: textoOuNulo(j['tipo']) ?? 'despesa',
    ativo: j['ativo'] != false,
    ordem: inteiroOuNulo(j['ordem']) ?? 0,
    codigo: textoOuNulo(j['codigo']),
    tetoValor: numeroOuNulo(j['tetoValor']),
    tetoPercentual: numeroOuNulo(j['tetoPercentual']),
    exigeComprovante: j['exigeComprovante'] == true,
    exigeFornecedor: j['exigeFornecedor'] == true,
  );
}

class VerbaCadastro {
  const VerbaCadastro({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.rubricas,
    this.periodicidade = 'mensal',
    this.valor = 0,
    this.valorMensal = 0,
    this.ativo = true,
  });

  final int id;
  final String nome;
  final String tipo;
  final List<RubricaCadastro> rubricas;
  final String periodicidade; // mensal | anual
  final double valor;
  final double valorMensal;
  final bool ativo;

  factory VerbaCadastro.fromJson(Map<String, dynamic> j) => VerbaCadastro(
    id: inteiroOuNulo(j['id']) ?? 0,
    nome: textoOuNulo(j['nome']) ?? '',
    tipo: textoOuNulo(j['tipo']) ?? 'outra',
    periodicidade: textoOuNulo(j['periodicidade']) ?? 'mensal',
    valor: numeroDe(j['valor']),
    valorMensal: numeroDe(j['valorMensal']),
    ativo: j['ativo'] != false,
    rubricas: [
      for (final r in listaMapas(j['rubricas'])) RubricaCadastro.fromJson(r),
    ],
  );
}

class ContaFinanceira {
  const ContaFinanceira({
    required this.id,
    required this.nome,
    required this.ativo,
    this.tipo = 'corrente',
    this.banco,
  });

  final int id;
  final String nome;
  final bool ativo;
  final String tipo; // corrente | cartao | caixa | outra
  final String? banco;

  factory ContaFinanceira.fromJson(Map<String, dynamic> j) => ContaFinanceira(
    id: inteiroOuNulo(j['id']) ?? 0,
    nome: textoOuNulo(j['nome']) ?? '',
    ativo: j['ativo'] != false,
    tipo: textoOuNulo(j['tipo']) ?? 'corrente',
    banco: textoOuNulo(j['banco']),
  );
}

class FornecedorResumo {
  const FornecedorResumo({
    required this.id,
    required this.nome,
    this.documento,
  });

  final int id;
  final String nome;
  final String? documento;

  factory FornecedorResumo.fromJson(Map<String, dynamic> j) => FornecedorResumo(
    id: inteiroOuNulo(j['id']) ?? 0,
    nome: textoOuNulo(j['nome']) ?? '',
    documento: textoOuNulo(j['documento']),
  );
}

/// Resposta de `fornecedores/cnpj/:cnpj`: dados publicos e/ou cadastro existente.
class ConsultaCnpj {
  const ConsultaCnpj({
    this.nome,
    this.cidade,
    this.uf,
    this.email,
    this.telefone,
    this.existente,
  });

  final String? nome;
  final String? cidade;
  final String? uf;
  final String? email;
  final String? telefone;
  final FornecedorResumo? existente;

  factory ConsultaCnpj.fromJson(Map<String, dynamic> j) {
    final d = j['dados'] is Map ? mapa(j['dados']) : null;
    return ConsultaCnpj(
      nome: textoOuNulo(d?['nome']),
      cidade: textoOuNulo(d?['cidade']),
      uf: textoOuNulo(d?['uf']),
      email: textoOuNulo(d?['email']),
      telefone: textoOuNulo(d?['telefone']),
      existente: j['existente'] is Map
          ? FornecedorResumo.fromJson(mapa(j['existente']))
          : null,
    );
  }
}
