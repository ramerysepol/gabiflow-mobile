/// Modelos dos cadastros editáveis dos seletores (especialidade e órgão):
/// catálogo, resposta de cadastro/edição e duplicidade (409).
library;

import '../datasources/erro_api.dart';

String? _txt(dynamic v) {
  final s = v?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

/// Especialidade do catálogo do gabinete (id uuid).
class EspecialidadeCatalogo {
  final String id;
  final String nome;
  const EspecialidadeCatalogo(this.id, this.nome);

  /// Itens sem id ou sem nome são ignorados (leitura tolerante).
  static EspecialidadeCatalogo? tentar(dynamic v) {
    if (v is! Map) return null;
    final id = _txt(v['id']);
    final nome = _txt(v['nome']);
    return (id == null || nome == null)
        ? null
        : EspecialidadeCatalogo(id, nome);
  }
}

/// Resposta do POST de especialidade. Servidor antigo devolve só o nome
/// (sem id e sem `nova`); o novo devolve `{id, nome, nova}`.
class EspecialidadeCadastrada {
  final String? id;
  final String nome;
  final bool? nova;
  const EspecialidadeCadastrada({this.id, required this.nome, this.nova});

  factory EspecialidadeCadastrada.ler(dynamic data, String nomeEnviado) {
    if (data is Map) {
      return EspecialidadeCadastrada(
        id: _txt(data['id']),
        nome: _txt(data['nome']) ?? nomeEnviado,
        nova: data['nova'] is bool ? data['nova'] as bool : null,
      );
    }
    return EspecialidadeCadastrada(nome: _txt(data) ?? nomeEnviado);
  }
}

/// Resposta dos PATCH de especialidade/órgão.
class OpcaoEditada {
  final String id;
  final String nome;
  final String? sigla;
  final bool ativo;
  final String nomeAnterior;
  final bool ativoAnterior;
  final int demandasAtualizadas;
  const OpcaoEditada({
    required this.id,
    required this.nome,
    this.sigla,
    required this.ativo,
    required this.nomeAnterior,
    required this.ativoAnterior,
    this.demandasAtualizadas = 0,
  });

  factory OpcaoEditada.fromJson(Map<String, dynamic> j) {
    final nome = _txt(j['nome']) ?? '';
    final n = j['demandasAtualizadas'];
    return OpcaoEditada(
      id: _txt(j['id']) ?? '',
      nome: nome,
      sigla: _txt(j['sigla']),
      ativo: j['ativo'] is bool ? j['ativo'] as bool : true,
      nomeAnterior: _txt(j['nomeAnterior']) ?? nome,
      ativoAnterior: j['ativoAnterior'] is bool
          ? j['ativoAnterior'] as bool
          : true,
      demandasAtualizadas: n is num ? n.toInt() : int.tryParse('$n') ?? 0,
    );
  }
}

/// Cadastro que já existe, informado pelo 409 (`details.existente`).
/// [id] nulo = texto livre legado (não dá para reativar).
class CadastroExistente {
  final String? id;
  final String nome;
  final bool ativo;
  const CadastroExistente({this.id, required this.nome, required this.ativo});

  /// Lê o existente de um erro 409; qualquer outro erro devolve null.
  static CadastroExistente? doErro(Object erro) {
    if (erro is! ErroApi) return null;
    if (erro.status != 409 && erro.codigo != 'CONFLICT') return null;
    final d = erro.detalhes;
    final x = d is Map ? d['existente'] : null;
    if (x is! Map) return null;
    final nome = _txt(x['nome']);
    if (nome == null) return null;
    return CadastroExistente(
      id: _txt(x['id']),
      nome: nome,
      ativo: x['ativo'] is bool ? x['ativo'] as bool : true,
    );
  }
}
