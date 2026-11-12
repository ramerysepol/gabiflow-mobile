/// Filtros da Mesa de Demandas: montagem de query e serialização dos
/// filtros salvos (mesmas chaves de `FiltrosDemandas` da web).
library;

class DemandaFiltros {
  final String? status;
  final List<String> prioridades;
  final String? area;

  /// 'me' | 'nenhum' | id do usuário (texto).
  final String? responsavel;
  final String? responsavelNome;
  final int? orgaoId;
  final String? orgaoNome;
  final String? bairro;
  final String? canal;
  final String? tag;
  final bool atrasadas;
  final bool venceHoje;
  final int? aguardandoHa;
  final String busca;
  final String ordem;

  const DemandaFiltros({
    this.status,
    this.prioridades = const [],
    this.area,
    this.responsavel,
    this.responsavelNome,
    this.orgaoId,
    this.orgaoNome,
    this.bairro,
    this.canal,
    this.tag,
    this.atrasadas = false,
    this.venceHoje = false,
    this.aguardandoHa,
    this.busca = '',
    this.ordem = ordemPadrao,
  });

  static const ordemPadrao = 'prazo';

  /// Ordenações aceitas pela API e seus rótulos.
  static const ordens = <String, String>{
    'prazo': 'Prazo mais próximo',
    '-prazo': 'Prazo mais distante',
    '-createdAt': 'Mais recentes',
    '-updatedAt': 'Atualizadas recentemente',
    'prioridade': 'Prioridade',
  };

  bool get minhas => responsavel == 'me';

  /// Compatibilidade: prioridade única (atalhos da faixa "Hoje").
  String? get prioridade => prioridades.length == 1 ? prioridades.first : null;

  /// Quantos filtros além de status/busca/ordem estão ativos (badge).
  int get ativos =>
      (prioridades.isNotEmpty ? 1 : 0) +
      (area != null ? 1 : 0) +
      (responsavel != null ? 1 : 0) +
      (orgaoId != null ? 1 : 0) +
      ((bairro ?? '').isNotEmpty ? 1 : 0) +
      (canal != null ? 1 : 0) +
      ((tag ?? '').isNotEmpty ? 1 : 0) +
      (atrasadas ? 1 : 0) +
      (venceHoje ? 1 : 0) +
      (aguardandoHa != null ? 1 : 0);

  DemandaFiltros copyWith({
    String? Function()? status,
    String? Function()? prioridade,
    List<String>? prioridades,
    String? Function()? area,
    bool? minhas,
    String? Function()? responsavel,
    String? Function()? responsavelNome,
    int? Function()? orgaoId,
    String? Function()? orgaoNome,
    String? Function()? bairro,
    String? Function()? canal,
    String? Function()? tag,
    bool? atrasadas,
    bool? venceHoje,
    int? Function()? aguardandoHa,
    String? busca,
    String? ordem,
  }) {
    var resp = responsavel != null ? responsavel() : this.responsavel;
    var respNome = responsavelNome != null
        ? responsavelNome()
        : this.responsavelNome;
    if (minhas != null && responsavel == null) {
      if (minhas) {
        resp = 'me';
        respNome = null;
      } else if (resp == 'me') {
        resp = null;
      }
    }
    return DemandaFiltros(
      status: status != null ? status() : this.status,
      prioridades:
          prioridades ??
          (prioridade != null
              ? [if (prioridade() != null) prioridade()!]
              : this.prioridades),
      area: area != null ? area() : this.area,
      responsavel: resp,
      responsavelNome: resp == null ? null : respNome,
      orgaoId: orgaoId != null ? orgaoId() : this.orgaoId,
      orgaoNome: orgaoNome != null ? orgaoNome() : this.orgaoNome,
      bairro: bairro != null ? bairro() : this.bairro,
      canal: canal != null ? canal() : this.canal,
      tag: tag != null ? tag() : this.tag,
      atrasadas: atrasadas ?? this.atrasadas,
      venceHoje: venceHoje ?? this.venceHoje,
      aguardandoHa: aguardandoHa != null ? aguardandoHa() : this.aguardandoHa,
      busca: busca ?? this.busca,
      ordem: ordem ?? this.ordem,
    );
  }

  /// Limpa tudo menos a aba (status), a busca e a ordenação.
  DemandaFiltros semRapidos() =>
      DemandaFiltros(status: status, busca: busca, ordem: ordem);

  /// Parâmetros da query de `GET /api/mobile/demandas` (sem page/limit).
  Map<String, dynamic> toQuery() => {
    if (status != null) ...{
      'status': status,
      'status[]': [status],
    },
    if (prioridades.isNotEmpty) 'prioridade': prioridades,
    if (area != null) 'area': area,
    if (responsavel != null) 'responsavel': responsavel,
    if (orgaoId != null) 'orgao': orgaoId,
    if ((bairro ?? '').isNotEmpty) 'bairro': bairro,
    if (canal != null) 'canal': canal,
    if ((tag ?? '').isNotEmpty) 'tag': tag,
    if (atrasadas) 'atrasadas': 1,
    if (venceHoje) 'venceHoje': 1,
    if (aguardandoHa != null) 'aguardandoHa': aguardandoHa,
    if (busca.trim().isNotEmpty) 'q': busca.trim(),
    'ordem': ordem,
  };

  /// Corpo `filtros` de um filtro salvo (chaves iguais às da web). A busca
  /// textual e a aba não são salvas; os nomes (`orgaoNome`, `responsavelNome`)
  /// servem só para exibir o rótulo no app.
  Map<String, dynamic> toSalvo() => {
    if (status != null) 'status': [status],
    if (prioridades.isNotEmpty) 'prioridade': prioridades,
    if (area != null) 'area': area,
    if (responsavel != null) 'responsavel': responsavel,
    if (responsavelNome != null) 'responsavelNome': responsavelNome,
    if (orgaoId != null) 'orgao': '$orgaoId',
    if (orgaoNome != null) 'orgaoNome': orgaoNome,
    if ((bairro ?? '').isNotEmpty) 'bairro': bairro,
    if (canal != null) 'canal': canal,
    if ((tag ?? '').isNotEmpty) 'tag': tag,
    if (atrasadas) 'atrasadas': true,
    if (venceHoje) 'venceHoje': true,
    if (aguardandoHa != null) 'aguardandoHa': aguardandoHa,
    'ordem': ordem,
  };

  /// Lê um filtro salvo (do app ou da web), tolerando tipos soltos.
  factory DemandaFiltros.deSalvo(Map<String, dynamic> j, {String busca = ''}) {
    String? s(dynamic v) {
      final t = v?.toString().trim();
      return (t == null || t.isEmpty) ? null : t;
    }

    List<String> lista(dynamic v) => v is List
        ? v.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : (s(v) == null ? <String>[] : s(v)!.split(','));
    bool b(dynamic v) => v == true || v == 1 || v == '1' || v == 'true';

    final st = lista(j['status']);
    final ordem = s(j['ordem']);
    return DemandaFiltros(
      status: st.isEmpty ? null : st.first,
      prioridades: lista(j['prioridade']),
      area: s(j['area']),
      responsavel: s(j['responsavel']),
      responsavelNome: s(j['responsavelNome']),
      orgaoId: int.tryParse(s(j['orgao']) ?? ''),
      orgaoNome: s(j['orgaoNome']),
      bairro: s(j['bairro']),
      canal: s(j['canal']),
      tag: s(j['tag']),
      atrasadas: b(j['atrasadas']),
      venceHoje: b(j['venceHoje']),
      aguardandoHa: int.tryParse(s(j['aguardandoHa']) ?? ''),
      busca: busca,
      ordem: DemandaFiltros.ordens.containsKey(ordem) ? ordem! : ordemPadrao,
    );
  }
}

/// Filtro salvo do usuário (`demanda_filtros_salvos`).
class FiltroSalvo {
  final int id;
  final String nome;
  final DemandaFiltros filtros;
  final bool padrao;

  const FiltroSalvo({
    required this.id,
    required this.nome,
    required this.filtros,
    this.padrao = false,
  });

  factory FiltroSalvo.fromJson(Map<String, dynamic> j) {
    final f = j['filtros'];
    return FiltroSalvo(
      id: int.tryParse('${j['id']}') ?? 0,
      nome: j['nome']?.toString() ?? 'Filtro',
      filtros: DemandaFiltros.deSalvo(
        f is Map ? Map<String, dynamic>.from(f) : const {},
      ),
      padrao: j['padrao'] == true,
    );
  }
}
