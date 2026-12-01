/// Condição do construtor de filtros avançados (mesmo JSON da web e dos
/// filtros salvos). Lógica pura, coberta por teste.
library;

/// `diaMes`: aniversário sem o ano — "DD/MM" (igual) ou "DD/MM|DD/MM"
/// (intervalo, inclusivo; início depois do fim vira o ano).
enum TipoCampoFiltro { texto, data, selecao, booleano, diaMes }

/// Campo "Aniversário (dia/mês)" e o separador de/até do intervalo.
const campoAniversario = 'birthday';
const separadorIntervalo = '|';

const _opsTexto = [
  'equals',
  'not_equals',
  'contains',
  'not_contains',
  'starts_with',
  'ends_with',
  'is_empty',
  'is_not_empty',
];
const _opsData = [
  'equals',
  'not_equals',
  'greater_than',
  'less_than',
  'greater_or_equal',
  'less_or_equal',
  'is_empty',
  'is_not_empty',
];
const _opsSelecao = ['equals', 'not_equals', 'is_empty', 'is_not_empty'];
const _opsAniversario = ['equals', 'between', 'is_empty', 'is_not_empty'];
const _opsTags = [
  'equals',
  'not_equals',
  'contains',
  'not_contains',
  'is_empty',
  'is_not_empty',
];
const _opsRepresentante = [
  'equals',
  'contains',
  'starts_with',
  'ends_with',
  'is_empty',
  'is_not_empty',
];

typedef OpcaoFiltro = ({String valor, String rotulo});

class CampoFiltro {
  const CampoFiltro(
    this.campo,
    this.rotulo,
    this.tipo,
    this.operadores, {
    this.opcoes = const [],
  });

  final String campo;
  final String rotulo;
  final TipoCampoFiltro tipo;
  final List<String> operadores;
  final List<OpcaoFiltro> opcoes;
}

CampoFiltro _texto(String c, String r) =>
    CampoFiltro(c, r, TipoCampoFiltro.texto, _opsTexto);

/// Campos e operadores aceitos pelo servidor (iguais aos da web).
final camposFiltroAvancado = <CampoFiltro>[
  _texto('name', 'Nome'),
  _texto('email', 'E-mail'),
  _texto('phone', 'Telefone'),
  _texto('zipCode', 'CEP'),
  _texto('street', 'Endereço'),
  _texto('number', 'Número'),
  _texto('complement', 'Complemento'),
  _texto('neighborhood', 'Bairro'),
  _texto('city', 'Cidade'),
  _texto('state', 'Estado'),
  const CampoFiltro(
    'birthDate',
    'Data de nascimento',
    TipoCampoFiltro.data,
    _opsData,
  ),
  const CampoFiltro(
    campoAniversario,
    'Aniversário (dia/mês)',
    TipoCampoFiltro.diaMes,
    _opsAniversario,
  ),
  const CampoFiltro(
    'gender',
    'Gênero',
    TipoCampoFiltro.selecao,
    _opsSelecao,
    opcoes: [
      (valor: 'male', rotulo: 'Masculino'),
      (valor: 'female', rotulo: 'Feminino'),
      (valor: 'other', rotulo: 'Outro'),
      (valor: 'prefer_not_to_say', rotulo: 'Prefiro não dizer'),
    ],
  ),
  _texto('occupation', 'Profissão'),
  const CampoFiltro('tags', 'Etiquetas', TipoCampoFiltro.texto, _opsTags),
  const CampoFiltro(
    'supportLevel',
    'Nível de apoio',
    TipoCampoFiltro.selecao,
    _opsSelecao,
    opcoes: [
      (valor: 'high', rotulo: 'Alto'),
      (valor: 'medium', rotulo: 'Médio'),
      (valor: 'low', rotulo: 'Baixo'),
      (valor: 'undecided', rotulo: 'Indeciso'),
      (valor: 'opposed', rotulo: 'Contrário'),
    ],
  ),
  const CampoFiltro(
    'isVolunteer',
    'É voluntário',
    TipoCampoFiltro.booleano,
    ['equals'],
    opcoes: [(valor: 'true', rotulo: 'Sim'), (valor: 'false', rotulo: 'Não')],
  ),
  const CampoFiltro(
    'representante',
    'Representante',
    TipoCampoFiltro.texto,
    _opsRepresentante,
  ),
  const CampoFiltro(
    'createdAt',
    'Data de cadastro',
    TipoCampoFiltro.data,
    _opsData,
  ),
];

const rotulosOperador = <String, String>{
  'equals': 'É igual a',
  'not_equals': 'É diferente de',
  'contains': 'Contém',
  'not_contains': 'Não contém',
  'starts_with': 'Começa com',
  'ends_with': 'Termina com',
  'is_empty': 'Está vazio',
  'is_not_empty': 'Não está vazio',
  'greater_than': 'Maior que',
  'less_than': 'Menor que',
  'greater_or_equal': 'Maior ou igual a',
  'less_or_equal': 'Menor ou igual a',
  'between': 'Intervalo',
};

/// "20/12|10/01" → ("20/12", "10/01"); faltando a segunda parte, vem vazia.
(String, String) separarIntervalo(String valor) {
  final p = valor.split(separadorIntervalo);
  return (p[0].trim(), p.length > 1 ? p[1].trim() : '');
}

/// ("20/12", "10/01") → "20/12|10/01"; as duas vazias → "" (sem valor).
String juntarIntervalo(String de, String ate) {
  if (de.trim().isEmpty && ate.trim().isEmpty) return '';
  return '${de.trim()}$separadorIntervalo${ate.trim()}';
}

/// Máximo de condições aceito pelo servidor.
const maximoFiltrosAvancados = 30;

CampoFiltro? campoFiltroPorNome(String campo) {
  for (final c in camposFiltroAvancado) {
    if (c.campo == campo) return c;
  }
  return null;
}

bool operadorSemValor(String operador) =>
    operador == 'is_empty' || operador == 'is_not_empty';

class FiltroAvancado {
  const FiltroAvancado({
    required this.id,
    required this.campo,
    required this.operador,
    this.valor = '',
    this.logica = 'AND',
  });

  final String id;
  final String campo;
  final String operador;
  final String valor;

  /// Liga esta condição à PRÓXIMA: só `AND` ou `OR`.
  final String logica;

  bool get semValor => operadorSemValor(operador);

  /// O servidor ignora condição sem valor; a web também não a aplica.
  bool get valido => semValor || valor.trim().isNotEmpty;

  FiltroAvancado copyWith({
    String? campo,
    String? operador,
    String? valor,
    String? logica,
  }) => FiltroAvancado(
    id: id,
    campo: campo ?? this.campo,
    operador: operador ?? this.operador,
    valor: valor ?? this.valor,
    logica: logica ?? this.logica,
  );

  /// Troca o operador. No aniversário, "igual" (DD/MM) e "intervalo"
  /// (DD/MM|DD/MM) têm formatos diferentes: o valor recomeça vazio.
  FiltroAvancado comOperador(String novo) {
    final limpar = campo == campoAniversario && novo != operador;
    return copyWith(operador: novo, valor: limpar ? '' : null);
  }

  /// Ao trocar de campo o operador e o valor antigos deixam de valer.
  FiltroAvancado comCampo(String novoCampo) {
    final cfg = campoFiltroPorNome(novoCampo);
    return FiltroAvancado(
      id: id,
      campo: novoCampo,
      operador: cfg?.operadores.first ?? 'equals',
      valor: cfg?.tipo == TipoCampoFiltro.booleano ? 'true' : '',
      logica: logica,
    );
  }

  factory FiltroAvancado.fromJson(Map<String, dynamic> j) => FiltroAvancado(
    id: j['id']?.toString() ?? '',
    campo: j['field']?.toString() ?? '',
    operador: j['operator']?.toString() ?? 'equals',
    valor: j['value']?.toString() ?? '',
    logica: j['logicOperator'] == 'OR' ? 'OR' : 'AND',
  );

  Map<String, dynamic> toJson({bool ultimo = false}) => {
    'id': id,
    'field': campo,
    'operator': operador,
    'value': semValor ? '' : valor.trim(),
    if (!ultimo) 'logicOperator': logica == 'OR' ? 'OR' : 'AND',
  };

  /// Texto do chip, ex.: Cidade contém "salvador".
  String descricao() {
    final rotulo = campoFiltroPorNome(campo)?.rotulo ?? campo;
    final op = (rotulosOperador[operador] ?? operador).toLowerCase();
    if (semValor) return '$rotulo $op';
    return '$rotulo $op "${_valorLegivel()}"';
  }

  String _valorLegivel() {
    final cfg = campoFiltroPorNome(campo);
    if (cfg != null && cfg.opcoes.isNotEmpty) {
      for (final o in cfg.opcoes) {
        if (o.valor == valor) return o.rotulo;
      }
    }
    if (cfg?.tipo == TipoCampoFiltro.diaMes && operador == 'between') {
      final (de, ate) = separarIntervalo(valor);
      return '$de a $ate';
    }
    if (cfg?.tipo == TipoCampoFiltro.data) {
      final p = valor.split('-');
      if (p.length == 3) return '${p[2]}/${p[1]}/${p[0]}';
    }
    return valor;
  }
}

/// Lista pronta para o servidor: só condições válidas (até 30); a última
/// não leva operador lógico.
List<Map<String, dynamic>> montarFiltrosJson(List<FiltroAvancado> filtros) {
  final validos = filtros
      .where((f) => f.valido)
      .take(maximoFiltrosAvancados)
      .toList();
  return [
    for (var i = 0; i < validos.length; i++)
      validos[i].toJson(ultimo: i == validos.length - 1),
  ];
}

/// Lê o JSON guardado nos filtros salvos (ignora itens malformados).
List<FiltroAvancado> lerFiltrosJson(Object? bruto) {
  if (bruto is! List) return const [];
  final lista = <FiltroAvancado>[];
  for (var i = 0; i < bruto.length; i++) {
    final e = bruto[i];
    if (e is! Map) continue;
    final f = FiltroAvancado.fromJson(e.cast<String, dynamic>());
    if (f.campo.isEmpty) continue;
    lista.add(
      f.id.isEmpty
          ? FiltroAvancado(
              id: 'f$i',
              campo: f.campo,
              operador: f.operador,
              valor: f.valor,
              logica: f.logica,
            )
          : f,
    );
  }
  return lista;
}
