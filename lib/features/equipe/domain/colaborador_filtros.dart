// Filtros da lista de colaboradores (mesmos parametros de GET /api/people).

const funcoesPadrao = [
  'Assessor',
  'Secretário',
  'Liderança',
  'Colaborador',
  'Parceiro',
  'Outro',
];

const tiposColaborador = <String, String>{
  'all': 'Todos os tipos',
  'assessor': 'Assessores',
  'user': 'Usuários',
  'both': 'Assessor e usuário',
  'none': 'Outros colaboradores',
};

const statusColaborador = <String, String>{
  'all': 'Ativos e inativos',
  'ativo': 'Somente ativos',
  'inativo': 'Somente inativos',
};

const _meses = [
  'Janeiro',
  'Fevereiro',
  'Março',
  'Abril',
  'Maio',
  'Junho',
  'Julho',
  'Agosto',
  'Setembro',
  'Outubro',
  'Novembro',
  'Dezembro',
];

final aniversarioOpcoes = <String, String>{
  'all': 'Aniversariantes: todos',
  'hoje': 'Aniversário hoje',
  'semana': 'Próximos 7 dias',
  'proximos30': 'Próximos 30 dias',
  'mes': 'Este mês',
  for (var i = 0; i < 12; i++) 'mes-${i + 1}': 'Mês: ${_meses[i]}',
};

const ordenacaoColaborador = <String, String>{
  'nome': 'Nome (A-Z)',
  'aniversario': 'Próximo aniversário',
  'recentes': 'Mais recentes',
};

class FiltrosColaborador {
  final String busca;
  final String funcao;
  final String tipo;
  final String status;
  final String cidade;
  final String bairro;
  final String aniversario;
  final String ordem;

  const FiltrosColaborador({
    this.busca = '',
    this.funcao = 'all',
    this.tipo = 'all',
    this.status = 'all',
    this.cidade = '',
    this.bairro = '',
    this.aniversario = 'all',
    this.ordem = 'nome',
  });

  FiltrosColaborador copyWith({
    String? busca,
    String? funcao,
    String? tipo,
    String? status,
    String? cidade,
    String? bairro,
    String? aniversario,
    String? ordem,
  }) {
    final trocouCidade = cidade != null && cidade != this.cidade;
    var ord = ordem ?? this.ordem;
    // Como na web: escolher aniversariantes ordena por aniversario.
    if (aniversario != null && aniversario != 'all' && ord == 'nome') {
      ord = 'aniversario';
    }
    if (aniversario == 'all' && ord == 'aniversario' && ordem == null) {
      ord = 'nome';
    }
    return FiltrosColaborador(
      busca: busca ?? this.busca,
      funcao: funcao ?? this.funcao,
      tipo: tipo ?? this.tipo,
      status: status ?? this.status,
      cidade: cidade ?? this.cidade,
      bairro: trocouCidade ? '' : (bairro ?? this.bairro),
      aniversario: aniversario ?? this.aniversario,
      ordem: ord,
    );
  }

  /// Quantidade de filtros ativos (sem contar a busca).
  int get ativos => [
    funcao != 'all',
    tipo != 'all',
    status != 'all',
    cidade.isNotEmpty,
    bairro.isNotEmpty,
    aniversario != 'all',
    ordem != 'nome' && aniversario == 'all',
  ].where((e) => e).length;

  Map<String, String> toQuery() => {
    if (busca.trim().isNotEmpty) 'search': busca.trim(),
    if (funcao != 'all') 'role': funcao,
    if (tipo != 'all') 'type': tipo,
    if (status != 'all') 'status': status,
    if (cidade.isNotEmpty) 'cidade': cidade,
    if (bairro.isNotEmpty) 'bairro': bairro,
    if (aniversario != 'all') 'aniversario': aniversario,
    if (ordem != 'nome') 'sort': ordem,
  };

  @override
  bool operator ==(Object other) =>
      other is FiltrosColaborador &&
      other.busca == busca &&
      other.funcao == funcao &&
      other.tipo == tipo &&
      other.status == status &&
      other.cidade == cidade &&
      other.bairro == bairro &&
      other.aniversario == aniversario &&
      other.ordem == ordem;

  @override
  int get hashCode => Object.hash(
    busca,
    funcao,
    tipo,
    status,
    cidade,
    bairro,
    aniversario,
    ordem,
  );
}
