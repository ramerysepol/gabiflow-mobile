// Logica pura da tela de Fornecedores (espelha ModalFornecedor.tsx).
import '../data/models/fornecedor_models.dart';
import 'formatos.dart';

/// Rascunho do formulario de fornecedor (todos os campos como texto).
class RascunhoFornecedor {
  const RascunhoFornecedor({
    this.nome = '',
    this.tipo = 'pj',
    this.documento = '',
    this.email = '',
    this.telefone = '',
    this.cidade = '',
    this.uf = '',
    this.pixChave = '',
    this.observacoes = '',
    this.ativo = true,
  });

  factory RascunhoFornecedor.de(Fornecedor f) => RascunhoFornecedor(
    nome: f.nome,
    tipo: f.tipo,
    documento: soDigitos(f.documento ?? ''),
    email: f.email ?? '',
    telefone: f.telefone ?? '',
    cidade: f.cidade ?? '',
    uf: f.uf ?? '',
    pixChave: f.pixChave ?? '',
    observacoes: f.observacoes ?? '',
    ativo: f.ativo,
  );

  final String nome;
  final String tipo;
  final String documento; // so digitos
  final String email;
  final String telefone;
  final String cidade;
  final String uf;
  final String pixChave;
  final String observacoes;
  final bool ativo;

  RascunhoFornecedor copiar({
    String? nome,
    String? tipo,
    String? documento,
    String? email,
    String? telefone,
    String? cidade,
    String? uf,
    String? pixChave,
    String? observacoes,
    bool? ativo,
  }) => RascunhoFornecedor(
    nome: nome ?? this.nome,
    tipo: tipo ?? this.tipo,
    documento: documento ?? this.documento,
    email: email ?? this.email,
    telefone: telefone ?? this.telefone,
    cidade: cidade ?? this.cidade,
    uf: uf ?? this.uf,
    pixChave: pixChave ?? this.pixChave,
    observacoes: observacoes ?? this.observacoes,
    ativo: ativo ?? this.ativo,
  );
}

String? _ouNulo(String s) => s.trim().isEmpty ? null : s.trim();

/// Erro de validacao do formulario (nulo = ok).
String? validarFornecedor(RascunhoFornecedor r) {
  if (r.nome.trim().length < 2) return 'Informe o nome (mínimo 2 letras).';
  final d = r.documento;
  if (d.isNotEmpty && d.length != 11 && d.length != 14) {
    return 'CNPJ tem 14 dígitos e CPF tem 11.';
  }
  final e = r.email.trim();
  if (e.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) {
    return 'E-mail inválido.';
  }
  if (r.uf.trim().isNotEmpty && r.uf.trim().length != 2) {
    return 'UF deve ter 2 letras.';
  }
  return null;
}

/// Corpo do POST/PATCH. `ativo` so vai na edicao.
Map<String, dynamic> payloadFornecedor(
  RascunhoFornecedor r, {
  bool edicao = false,
}) => {
  'nome': r.nome.trim(),
  'tipo': r.tipo,
  'documento': r.documento.isEmpty ? null : r.documento,
  'email': _ouNulo(r.email),
  'telefone': _ouNulo(r.telefone),
  'cidade': _ouNulo(r.cidade),
  'uf': _ouNulo(r.uf)?.toUpperCase(),
  'pixChave': _ouNulo(r.pixChave),
  'observacoes': _ouNulo(r.observacoes),
  if (edicao) 'ativo': r.ativo,
};

/// Ordenacao da lista: maior total em 12 meses primeiro (padrao da web) ou nome.
List<Fornecedor> ordenarFornecedores(
  List<Fornecedor> lista, {
  bool porTotal = true,
}) {
  final r = [...lista];
  r.sort((a, b) {
    if (porTotal) {
      final c = b.totalLancado12m.compareTo(a.totalLancado12m);
      if (c != 0) return c;
    }
    return a.nome.toLowerCase().compareTo(b.nome.toLowerCase());
  });
  return r;
}

/// Preenche so os campos ainda vazios com os dados do CNPJ (como a web).
RascunhoFornecedor mesclarDadosCnpj(
  RascunhoFornecedor r, {
  String? nome,
  String? cidade,
  String? uf,
  String? email,
  String? telefone,
}) => r.copiar(
  nome: r.nome.trim().isEmpty ? (nome ?? '') : r.nome,
  cidade: r.cidade.trim().isEmpty ? (cidade ?? '') : r.cidade,
  uf: r.uf.trim().isEmpty ? (uf ?? '') : r.uf,
  email: r.email.trim().isEmpty ? (email ?? '') : r.email,
  telefone: r.telefone.trim().isEmpty ? (telefone ?? '') : r.telefone,
  tipo: 'pj',
);

/// Mensagem apos excluir.
String mensagemExclusao({required bool desativado}) => desativado
    ? 'Fornecedor com lançamentos: foi desativado em vez de excluído.'
    : 'Fornecedor excluído.';
