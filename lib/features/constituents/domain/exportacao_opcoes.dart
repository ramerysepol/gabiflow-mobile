/// Opções e corpo da exportação (POST /api/constituents/export). Lógica pura.
library;

import '../data/models/constituent_filters.dart';
import 'filtro_avancado.dart';

enum FormatoExportacao {
  csv('csv', 'CSV', 'Arquivo de texto separado por vírgulas'),
  xlsx('xlsx', 'Excel', 'Planilha editável (.xlsx)'),
  pdf('pdf', 'PDF', 'Documento para impressão');

  const FormatoExportacao(this.valor, this.rotulo, this.descricao);
  final String valor;
  final String rotulo;
  final String descricao;
}

typedef ColunaExportacao = ({String id, String rotulo});

/// Colunas aceitas pelo servidor, na ordem do painel.
const colunasExportacao = <ColunaExportacao>[
  (id: 'name', rotulo: 'Nome'),
  (id: 'firstName', rotulo: 'Primeiro nome'),
  (id: 'lastName', rotulo: 'Sobrenome'),
  (id: 'phone', rotulo: 'Telefone'),
  (id: 'email', rotulo: 'E-mail'),
  (id: 'age', rotulo: 'Idade'),
  (id: 'birthDate', rotulo: 'Data de nascimento'),
  (id: 'birthday', rotulo: 'Aniversário (dia/mês)'),
  (id: 'gender', rotulo: 'Gênero'),
  (id: 'street', rotulo: 'Endereço'),
  (id: 'number', rotulo: 'Número'),
  (id: 'complement', rotulo: 'Complemento'),
  (id: 'neighborhood', rotulo: 'Bairro'),
  (id: 'city', rotulo: 'Cidade'),
  (id: 'state', rotulo: 'Estado'),
  (id: 'zipCode', rotulo: 'CEP'),
  (id: 'occupation', rotulo: 'Profissão'),
  (id: 'education', rotulo: 'Escolaridade'),
  (id: 'supportLevel', rotulo: 'Nível de apoio'),
  (id: 'isVolunteer', rotulo: 'Voluntário'),
  (id: 'tags', rotulo: 'Etiquetas'),
  (id: 'representative', rotulo: 'Representante'),
  (id: 'notes', rotulo: 'Observações'),
  (id: 'createdAt', rotulo: 'Data de cadastro'),
  (id: 'updatedAt', rotulo: 'Última atualização'),
];

const colunasExportacaoPadrao = [
  'name',
  'phone',
  'email',
  'neighborhood',
  'city',
  'supportLevel',
];

const fontesPdf = <({String valor, String rotulo})>[
  (valor: 'helvetica', rotulo: 'Helvetica'),
  (valor: 'times', rotulo: 'Times (serifada)'),
  (valor: 'courier', rotulo: 'Courier (monoespaçada)'),
  (valor: 'babycatherina', rotulo: 'Baby Catherina'),
];

const tamanhosFontePdf = [8, 9, 10, 11, 12, 14, 16];

class OpcoesExportacao {
  const OpcoesExportacao({
    this.formato = FormatoExportacao.csv,
    this.colunas = colunasExportacaoPadrao,
    this.removerTelefonesDuplicados = false,
    this.primeiraLetraMaiuscula = false,
    this.incluirCabecalho = true,
    this.nomeArquivo = '',
    this.paisagem = true,
    this.titulo = '',
    this.fonte = 'helvetica',
    this.tamanhoFonte = 8,
  });

  final FormatoExportacao formato;
  final List<String> colunas;
  final bool removerTelefonesDuplicados;
  final bool primeiraLetraMaiuscula;
  final bool incluirCabecalho;
  final String nomeArquivo;
  final bool paisagem;
  final String titulo;
  final String fonte;
  final int tamanhoFonte;

  OpcoesExportacao copyWith({
    FormatoExportacao? formato,
    List<String>? colunas,
    bool? removerTelefonesDuplicados,
    bool? primeiraLetraMaiuscula,
    bool? incluirCabecalho,
    String? nomeArquivo,
    bool? paisagem,
    String? titulo,
    String? fonte,
    int? tamanhoFonte,
  }) => OpcoesExportacao(
    formato: formato ?? this.formato,
    colunas: colunas ?? this.colunas,
    removerTelefonesDuplicados:
        removerTelefonesDuplicados ?? this.removerTelefonesDuplicados,
    primeiraLetraMaiuscula:
        primeiraLetraMaiuscula ?? this.primeiraLetraMaiuscula,
    incluirCabecalho: incluirCabecalho ?? this.incluirCabecalho,
    nomeArquivo: nomeArquivo ?? this.nomeArquivo,
    paisagem: paisagem ?? this.paisagem,
    titulo: titulo ?? this.titulo,
    fonte: fonte ?? this.fonte,
    tamanhoFonte: tamanhoFonte ?? this.tamanhoFonte,
  );
}

/// Nome do arquivo com a extensão do formato e sem caracteres de caminho.
String nomeArquivoExportacao(
  String digitado,
  FormatoExportacao formato,
  DateTime hoje,
) {
  var base = digitado
      .trim()
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_')
      .replaceAll(RegExp(r'\.(csv|xlsx|pdf)$', caseSensitive: false), '');
  if (base.isEmpty) {
    final d =
        '${hoje.year}-${hoje.month.toString().padLeft(2, '0')}-${hoje.day.toString().padLeft(2, '0')}';
    base = 'municipes_$d';
  }
  return '$base.${formato.valor}';
}

/// Filtros ativos da lista no formato que a rota web entende.
class ConsultaWeb {
  const ConsultaWeb({
    required this.simpleFilters,
    required this.filters,
    this.sortConfig,
    this.avisos = const [],
  });

  final Map<String, dynamic> simpleFilters;

  /// `{column, direction}` (direction só asc|desc) ou nulo.
  final Map<String, String>? sortConfig;
  final List<Map<String, dynamic>> filters;

  /// Filtros da lista que a exportação não consegue aplicar.
  final List<String> avisos;
}

String _doisDigitos(int n) => n.toString().padLeft(2, '0');

/// Converte [f] (+ busca) para `simpleFilters` + `filters` da exportação.
/// Bairro exato, aniversariantes hoje/mês e bloqueio de WhatsApp não existem
/// nos filtros simples da web: os dois primeiros viram condição avançada /
/// intervalo; o último é avisado.
ConsultaWeb converterFiltrosParaWeb(
  ConstituentFilters f, {
  String? busca,
  DateTime? hoje,
}) {
  final agora = hoje ?? DateTime.now();
  final simples = <String, dynamic>{
    if (busca != null && busca.trim().isNotEmpty) 'search': busca.trim(),
    if (f.cidade != null) 'city': f.cidade,
    if (f.estado != null) 'state': f.estado,
    if (f.nivelApoio != null) 'supportLevel': f.nivelApoio,
    if (f.voluntarios) 'isVolunteer': true,
    if (f.apenasCelularValido) 'onlyValidMobile': true,
    if (f.representanteId != null) 'representanteId': f.representanteId,
    if (f.tags.isNotEmpty) 'tags': f.tags,
  };
  final avisos = <String>[];

  // Aniversário: por data tem prioridade; senão o atalho hoje/mês.
  if (f.modoAniversario == ModoAniversario.dia && f.aniversarioDia != null) {
    simples['birthdayFilter'] = {
      'type': 'single',
      'singleDate': f.aniversarioDia,
    };
  } else if (f.modoAniversario == ModoAniversario.intervalo &&
      f.aniversarioDe != null &&
      f.aniversarioAte != null) {
    simples['birthdayFilter'] = {
      'type': 'range',
      'startDate': f.aniversarioDe,
      'endDate': f.aniversarioAte,
    };
  } else if (f.aniversariantes == 'hoje') {
    simples['birthdayFilter'] = {
      'type': 'single',
      'singleDate': '${_doisDigitos(agora.day)}/${_doisDigitos(agora.month)}',
    };
  } else if (f.aniversariantes == 'mes') {
    final ultimo = DateTime(agora.year, agora.month + 1, 0).day;
    final m = _doisDigitos(agora.month);
    simples['birthdayFilter'] = {
      'type': 'range',
      'startDate': '01/$m',
      'endDate': '${_doisDigitos(ultimo)}/$m',
    };
  }

  final condicoes = <FiltroAvancado>[...f.avancados.where((x) => x.valido)];
  if (f.bairro != null) {
    // Entra no começo, ligada por E às condições do usuário.
    condicoes.insert(
      0,
      FiltroAvancado(
        id: 'bairro',
        campo: 'neighborhood',
        operador: 'equals',
        valor: f.bairro!,
      ),
    );
  }
  if (f.whatsappBloqueado != null) {
    avisos.add(
      'O filtro de bloqueio de WhatsApp não é aplicado na exportação.',
    );
  }
  if (f.linhaSorteio != null) {
    avisos.add('O sorteio não é aplicado na exportação.');
  }
  return ConsultaWeb(
    simpleFilters: simples,
    filters: montarFiltrosJson(condicoes),
    sortConfig: f.ordenarPor == null
        ? null
        : {
            'column': f.ordenarPor!,
            'direction': f.ordemDescendente ? 'desc' : 'asc',
          },
    avisos: avisos,
  );
}

/// Corpo do POST de exportação.
Map<String, dynamic> montarCorpoExportacao({
  required OpcoesExportacao opcoes,
  required ConsultaWeb consulta,
  required String nomeArquivo,
}) {
  return {
    'format': opcoes.formato.valor,
    'filters': consulta.filters,
    'simpleFilters': consulta.simpleFilters,
    if (consulta.sortConfig != null) 'sortConfig': consulta.sortConfig,
    'visibleColumns': opcoes.colunas,
    'dedupePhone': opcoes.removerTelefonesDuplicados,
    'titleCase': opcoes.primeiraLetraMaiuscula,
    'includeHeaders': opcoes.incluirCabecalho,
    'fileName': nomeArquivo,
    if (opcoes.formato != FormatoExportacao.csv)
      'pdfOptions': {
        'orientation': opcoes.paisagem ? 'landscape' : 'portrait',
        'title': opcoes.titulo.trim(),
        'font': opcoes.fonte,
        'fontSize': opcoes.tamanhoFonte.clamp(8, 16),
      },
  };
}
