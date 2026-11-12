import '../../domain/leitura_json.dart';

class AcaoAuditada {
  const AcaoAuditada({
    required this.id,
    this.conversaId,
    this.supervisor,
    required this.acao,
    this.detalhes,
    this.criadaEm,
    this.contato,
    this.telefone,
  });
  final int id;
  final int? conversaId;
  final String? supervisor;
  final String acao;
  final Object? detalhes;
  final DateTime? criadaEm;
  final String? contato;
  final String? telefone;

  factory AcaoAuditada.fromJson(Map<String, dynamic> j) => AcaoAuditada(
    id: inteiro(j['id']),
    conversaId: inteiroOuNulo(j['conversation_id']),
    supervisor: textoOuNulo(j['supervisor_user_name']),
    acao: textoOuNulo(j['action']) ?? '',
    detalhes: j['details'],
    criadaEm: dataUtc(j['created_at']),
    contato: textoOuNulo(j['contact_name']),
    telefone: textoOuNulo(j['whatsapp_phone']),
  );
}

class PaginaAuditoria {
  const PaginaAuditoria({this.acoes = const [], this.total = 0});
  final List<AcaoAuditada> acoes;
  final int total;

  factory PaginaAuditoria.fromJson(Map<String, dynamic> j) {
    final pag = j['pagination'];
    final acoes = listaDeMapas(
      j['actions'],
    ).map(AcaoAuditada.fromJson).toList();
    return PaginaAuditoria(
      acoes: acoes,
      total: pag is Map ? inteiro(pag['total'], acoes.length) : acoes.length,
    );
  }
}

/// Resultado de acoes em massa (contagens que o servidor devolve).
class ResultadoMassa {
  const ResultadoMassa({this.afetadas = 0, this.falhas = 0, this.mensagem});
  final int afetadas;
  final int falhas;
  final String? mensagem;
}
