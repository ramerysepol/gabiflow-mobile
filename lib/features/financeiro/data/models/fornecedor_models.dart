import '../../../../core/formatacao/moeda.dart';
import 'json_util.dart';

/// Fornecedor completo (`GET fornecedores`), com o total lancado em 12 meses.
class Fornecedor {
  const Fornecedor({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.ativo,
    required this.totalLancado12m,
    this.documento,
    this.email,
    this.telefone,
    this.cidade,
    this.uf,
    this.pixChave,
    this.observacoes,
  });

  final int id;
  final String nome;
  final String tipo; // pj | pf | orgao
  final bool ativo;
  final double totalLancado12m;
  final String? documento;
  final String? email;
  final String? telefone;
  final String? cidade;
  final String? uf;
  final String? pixChave;
  final String? observacoes;

  String get local => [?cidade, ?uf].join('/');

  factory Fornecedor.fromJson(Map<String, dynamic> j) => Fornecedor(
    id: inteiroOuNulo(j['id']) ?? 0,
    nome: textoOuNulo(j['nome']) ?? '',
    tipo: textoOuNulo(j['tipo']) ?? 'pj',
    ativo: j['ativo'] != false,
    totalLancado12m: numeroDe(j['totalLancado12m']),
    documento: textoOuNulo(j['documento']),
    email: textoOuNulo(j['email']),
    telefone: textoOuNulo(j['telefone']),
    cidade: textoOuNulo(j['cidade']),
    uf: textoOuNulo(j['uf']),
    pixChave: textoOuNulo(j['pixChave']),
    observacoes: textoOuNulo(j['observacoes']),
  );
}
