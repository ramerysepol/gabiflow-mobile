// Auditoria (GET /api/audit). Resposta CRUA: {data:[...], pagination:{...}}.
import 'dart:convert';

class LogAuditoria {
  final int id;
  final int? usuarioId;
  final String usuarioNome;
  final String usuarioEmail;
  final String acao;
  final String entidade;
  final int? entidadeId;
  final Object? detalhes;
  final String? ip;
  final String? userAgent;
  final DateTime? criadoEm;

  const LogAuditoria({
    required this.id,
    this.usuarioId,
    this.usuarioNome = '',
    this.usuarioEmail = '',
    this.acao = '',
    this.entidade = '',
    this.entidadeId,
    this.detalhes,
    this.ip,
    this.userAgent,
    this.criadoEm,
  });

  factory LogAuditoria.fromJson(Map<dynamic, dynamic> j) => LogAuditoria(
    id: int.tryParse('${j['id']}') ?? 0,
    usuarioId: int.tryParse('${j['user_id'] ?? ''}'),
    usuarioNome: '${j['user_name'] ?? ''}',
    usuarioEmail: '${j['user_email'] ?? ''}',
    acao: '${j['acao'] ?? ''}',
    entidade: '${j['entidade_tipo'] ?? ''}',
    entidadeId: int.tryParse('${j['entidade_id'] ?? ''}'),
    detalhes: j['detalhes'],
    ip: _naoVazio(j['ip_address']),
    userAgent: _naoVazio(j['user_agent']),
    criadoEm: DateTime.tryParse('${j['created_at'] ?? ''}'),
  );
}

String? _naoVazio(Object? v) {
  final s = v?.toString().trim() ?? '';
  return s.isEmpty ? null : s;
}

class PaginaAuditoria {
  final List<LogAuditoria> itens;
  final int total;
  final int limite;
  final int deslocamento;

  const PaginaAuditoria({
    this.itens = const [],
    this.total = 0,
    this.limite = 15,
    this.deslocamento = 0,
  });

  factory PaginaAuditoria.fromJson(Map<dynamic, dynamic> j) {
    final d = j['data'];
    final p = j['pagination'] is Map
        ? j['pagination'] as Map
        : <String, dynamic>{};
    return PaginaAuditoria(
      itens: [
        if (d is List)
          for (final e in d)
            if (e is Map) LogAuditoria.fromJson(e),
      ],
      total: int.tryParse('${p['total'] ?? 0}') ?? 0,
      limite: int.tryParse('${p['limit'] ?? 15}') ?? 15,
      deslocamento: int.tryParse('${p['offset'] ?? 0}') ?? 0,
    );
  }

  bool get temMais => deslocamento + itens.length < total;
}

const periodosAuditoria = <String, String>{
  'all': 'Todo o período',
  'today': 'Hoje',
  'yesterday': 'Ontem',
  'last7days': 'Últimos 7 dias',
  'last30days': 'Últimos 30 dias',
};

const _acoes = {
  'login': 'Login',
  'logout': 'Logout',
  'create': 'Criação',
  'update': 'Atualização',
  'delete': 'Exclusão',
  'view': 'Visualização',
};

const _entidades = {
  'auth': 'Autenticação',
  'user': 'Usuário',
  'constituent': 'Munícipe',
  'demand': 'Demanda',
  'document': 'Documento',
  'event': 'Evento',
  'idea': 'Ideia',
  'project': 'Projeto',
  'finance': 'Finanças',
};

String rotuloAcao(String a) => _acoes[a] ?? a;
String rotuloEntidade(String e) => _entidades[e] ?? e;

/// Categoria visual da acao: criacao, edicao, exclusao, acesso, leitura, outra.
String categoriaAcao(String a) {
  switch (a) {
    case 'create' || 'novo' || 'criação':
      return 'criacao';
    case 'update' || 'editar' || 'atualizar':
      return 'edicao';
    case 'delete' || 'excluir' || 'remover':
      return 'exclusao';
    case 'login' || 'logout':
      return 'acesso';
    case 'view' || 'visualizar':
      return 'leitura';
  }
  return 'outra';
}

class FiltroAuditoria {
  final String acao;
  final String entidade;
  final String usuario;
  final String periodo;

  const FiltroAuditoria({
    this.acao = '',
    this.entidade = '',
    this.usuario = '',
    this.periodo = 'all',
  });

  FiltroAuditoria copyWith({
    String? acao,
    String? entidade,
    String? usuario,
    String? periodo,
  }) => FiltroAuditoria(
    acao: acao ?? this.acao,
    entidade: entidade ?? this.entidade,
    usuario: usuario ?? this.usuario,
    periodo: periodo ?? this.periodo,
  );

  int get ativos => [
    acao.isNotEmpty,
    entidade.isNotEmpty,
    usuario.trim().isNotEmpty,
    periodo != 'all',
  ].where((e) => e).length;

  /// [agora] injetavel para teste. Mesmas janelas da web.
  Map<String, String> toQuery({DateTime? agora}) {
    final hoje = agora ?? DateTime.now();
    DateTime? inicio;
    switch (periodo) {
      case 'today':
        inicio = DateTime(hoje.year, hoje.month, hoje.day);
      case 'yesterday':
        inicio = DateTime(hoje.year, hoje.month, hoje.day - 1);
      case 'last7days':
        inicio = hoje.subtract(const Duration(days: 7));
      case 'last30days':
        inicio = hoje.subtract(const Duration(days: 30));
    }
    return {
      if (acao.isNotEmpty) 'action': acao,
      if (entidade.isNotEmpty) 'entityType': entidade,
      if (usuario.trim().isNotEmpty) 'userId': usuario.trim(),
      if (inicio != null) 'startDate': inicio.toUtc().toIso8601String(),
    };
  }

  @override
  bool operator ==(Object other) =>
      other is FiltroAuditoria &&
      other.acao == acao &&
      other.entidade == entidade &&
      other.usuario == usuario &&
      other.periodo == periodo;

  @override
  int get hashCode => Object.hash(acao, entidade, usuario, periodo);
}

final _reSensivel = RegExp(
  r'(senha|password|passwd|token|secret|authorization|api[_-]?key)',
  caseSensitive: false,
);

/// Texto legivel de `detalhes` (JSON identado), mascarando chaves sensiveis.
String detalhesLegiveis(Object? detalhes) {
  if (detalhes == null) return '';
  Object? valor = detalhes;
  if (valor is String) {
    final s = valor.trim();
    if (s.isEmpty) return '';
    try {
      valor = jsonDecode(s);
    } catch (_) {
      return s;
    }
  }
  return const JsonEncoder.withIndent('  ').convert(_mascarar(valor));
}

Object? _mascarar(Object? v) {
  if (v is Map) {
    return {
      for (final e in v.entries)
        '${e.key}': _reSensivel.hasMatch('${e.key}')
            ? '***'
            : _mascarar(e.value),
    };
  }
  if (v is List) return [for (final e in v) _mascarar(e)];
  return v;
}
