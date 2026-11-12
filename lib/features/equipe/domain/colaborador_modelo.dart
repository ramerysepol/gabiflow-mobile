// Colaborador (people no painel). /api/people devolve ARRAY cru; campos em
// camelCase (name, phone, isAssessor, dataNascimento, diasParaAniversario...).

class Colaborador {
  final int id;
  final String nome;
  final String? email;
  final String? telefone;
  final String funcao;
  final String? organizacao;
  final String? cargo;
  final String? observacoes;
  final bool assessor;
  final int? usuarioId;
  final bool ativo;
  final String? regiao;
  final String? abrangencia;
  final String? dataNascimento; // YYYY-MM-DD
  final int? idade;
  final int? diasParaAniversario;
  final String? cep;
  final String? endereco;
  final String? numero;
  final String? complemento;
  final String? bairro;
  final String? cidade;
  final String? estado;
  final String? telefoneAdicional;

  const Colaborador({
    required this.id,
    required this.nome,
    this.email,
    this.telefone,
    this.funcao = '',
    this.organizacao,
    this.cargo,
    this.observacoes,
    this.assessor = false,
    this.usuarioId,
    this.ativo = true,
    this.regiao,
    this.abrangencia,
    this.dataNascimento,
    this.idade,
    this.diasParaAniversario,
    this.cep,
    this.endereco,
    this.numero,
    this.complemento,
    this.bairro,
    this.cidade,
    this.estado,
    this.telefoneAdicional,
  });

  factory Colaborador.fromJson(Map<dynamic, dynamic> j) {
    String? t(String k) {
      final v = j[k];
      if (v == null) return null;
      final s = v.toString().trim();
      return s.isEmpty ? null : s;
    }

    return Colaborador(
      id: int.tryParse('${j['id']}') ?? 0,
      nome: t('name') ?? '',
      email: t('email'),
      telefone: t('phone'),
      funcao: t('role') ?? '',
      organizacao: t('organization'),
      cargo: t('position'),
      observacoes: t('notes'),
      assessor: j['isAssessor'] == true,
      usuarioId: int.tryParse('${j['userId'] ?? ''}'),
      ativo: j['ativo'] != false,
      regiao: t('regiaoPersonalizada'),
      abrangencia: t('abrangenciaAtuacao'),
      dataNascimento: _soData(t('dataNascimento')),
      idade: int.tryParse('${j['idade'] ?? ''}'),
      diasParaAniversario: int.tryParse('${j['diasParaAniversario'] ?? ''}'),
      cep: t('cep'),
      endereco: t('endereco'),
      numero: t('numero'),
      complemento: t('complemento'),
      bairro: t('bairro'),
      cidade: t('cidade'),
      estado: t('estado'),
      telefoneAdicional: t('telefoneAdicional'),
    );
  }

  bool get vinculadoUsuario => usuarioId != null && usuarioId! > 0;
  bool get aniversarioHoje => diasParaAniversario == 0;

  /// "Cidade - UF" / bairro, para a linha de apoio do cartao.
  String get local => [bairro, cidade].whereType<String>().join(', ');
}

/// Mantem so os 10 primeiros caracteres de uma data ISO (evita fuso).
String? _soData(String? v) {
  if (v == null) return null;
  return v.length >= 10 ? v.substring(0, 10) : v;
}

class ItemContagem {
  final String nome;
  final int total;
  final String? cidade;
  const ItemContagem(this.nome, this.total, {this.cidade});
}

/// GET /api/people/filter-options.
class OpcoesColaboradores {
  final List<ItemContagem> cidades;
  final List<ItemContagem> bairros;
  final List<ItemContagem> funcoes;
  final int aniversHoje;
  final int aniversSemana;
  final int aniversMes;
  final int aniversProx30;

  const OpcoesColaboradores({
    this.cidades = const [],
    this.bairros = const [],
    this.funcoes = const [],
    this.aniversHoje = 0,
    this.aniversSemana = 0,
    this.aniversMes = 0,
    this.aniversProx30 = 0,
  });

  factory OpcoesColaboradores.fromJson(Map<dynamic, dynamic> j) {
    List<ItemContagem> lista(Object? v) => v is List
        ? [
            for (final e in v)
              if (e is Map)
                ItemContagem(
                  '${e['nome'] ?? ''}',
                  int.tryParse('${e['total']}') ?? 0,
                  cidade: e['cidade']?.toString(),
                ),
          ]
        : const [];
    final a = j['aniversariantes'] is Map
        ? j['aniversariantes'] as Map
        : <String, dynamic>{};
    int n(String k) => int.tryParse('${a[k] ?? 0}') ?? 0;
    return OpcoesColaboradores(
      cidades: lista(j['cidades']),
      bairros: lista(j['bairros']),
      funcoes: lista(j['roles']),
      aniversHoje: n('hoje'),
      aniversSemana: n('semana'),
      aniversMes: n('mes'),
      aniversProx30: n('proximos30'),
    );
  }
}
