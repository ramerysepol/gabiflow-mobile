/// Modelo de etiqueta (tabela label_templates; rota /api/label-templates).
class ModeloEtiqueta {
  const ModeloEtiqueta({
    this.id,
    required this.nome,
    this.tipoPapel = 'A4',
    this.larguraPapel = 210,
    this.alturaPapel = 297,
    this.colunas = 2,
    this.linhas = 10,
    this.larguraEtiqueta = 101.6,
    this.alturaEtiqueta = 25.4,
    this.margemTopo = 15.5,
    this.margemEsquerda = 4.7,
    this.tamanhoFonte = 12,
    this.espacoHorizontal = 0,
    this.espacoVertical = 0,
    this.ativo = true,
  });

  final int? id;
  final String nome;
  final String tipoPapel;
  final double larguraPapel;
  final double alturaPapel;
  final int colunas;
  final int linhas;
  final double larguraEtiqueta;
  final double alturaEtiqueta;
  final double margemTopo;
  final double margemEsquerda;
  final double tamanhoFonte;
  final double espacoHorizontal;
  final double espacoVertical;
  final bool ativo;

  ModeloEtiqueta copiarCom({
    String? nome,
    String? tipoPapel,
    double? larguraPapel,
    double? alturaPapel,
    int? colunas,
    int? linhas,
    double? larguraEtiqueta,
    double? alturaEtiqueta,
    double? margemTopo,
    double? margemEsquerda,
    double? tamanhoFonte,
    double? espacoHorizontal,
    double? espacoVertical,
    bool? ativo,
  }) => ModeloEtiqueta(
    id: id,
    nome: nome ?? this.nome,
    tipoPapel: tipoPapel ?? this.tipoPapel,
    larguraPapel: larguraPapel ?? this.larguraPapel,
    alturaPapel: alturaPapel ?? this.alturaPapel,
    colunas: colunas ?? this.colunas,
    linhas: linhas ?? this.linhas,
    larguraEtiqueta: larguraEtiqueta ?? this.larguraEtiqueta,
    alturaEtiqueta: alturaEtiqueta ?? this.alturaEtiqueta,
    margemTopo: margemTopo ?? this.margemTopo,
    margemEsquerda: margemEsquerda ?? this.margemEsquerda,
    tamanhoFonte: tamanhoFonte ?? this.tamanhoFonte,
    espacoHorizontal: espacoHorizontal ?? this.espacoHorizontal,
    espacoVertical: espacoVertical ?? this.espacoVertical,
    ativo: ativo ?? this.ativo,
  );

  static double _d(dynamic v, double padrao) =>
      v is num ? v.toDouble() : double.tryParse('$v') ?? padrao;
  static int _i(dynamic v, int padrao) =>
      v is num ? v.toInt() : int.tryParse('$v') ?? padrao;

  factory ModeloEtiqueta.fromJson(Map<String, dynamic> j) => ModeloEtiqueta(
    id: _i(j['id'], 0) == 0 ? null : _i(j['id'], 0),
    nome: '${j['name'] ?? ''}',
    tipoPapel: '${j['paper_type'] ?? 'A4'}',
    larguraPapel: _d(j['paper_width_mm'], 210),
    alturaPapel: _d(j['paper_height_mm'], 297),
    colunas: _i(j['columns'], 1),
    linhas: _i(j['rows'], 1),
    larguraEtiqueta: _d(j['label_width_mm'], 100),
    alturaEtiqueta: _d(j['label_height_mm'], 25),
    margemTopo: _d(j['margin_top_mm'], 0),
    margemEsquerda: _d(j['margin_left_mm'], 0),
    tamanhoFonte: _d(j['font_size'], 12),
    espacoHorizontal: _d(j['gap_horizontal_mm'], 0),
    espacoVertical: _d(j['gap_vertical_mm'], 0),
    ativo: j['active'] != false,
  );

  /// Corpo completo: o PUT da web regrava todos os campos, então sempre vai
  /// o conjunto inteiro (nunca só o que mudou, ou o servidor zeraria o resto).
  Map<String, dynamic> toJson() => {
    'name': nome.trim(),
    'paper_type': tipoPapel,
    'paper_width_mm': larguraPapel,
    'paper_height_mm': alturaPapel,
    'columns': colunas,
    'rows': linhas,
    'label_width_mm': larguraEtiqueta,
    'label_height_mm': alturaEtiqueta,
    'margin_top_mm': margemTopo,
    'margin_left_mm': margemEsquerda,
    // A coluna font_size é INTEGER: decimal derrubaria o servidor (500).
    'font_size': tamanhoFonte.toInt(),
    'gap_horizontal_mm': espacoHorizontal,
    'gap_vertical_mm': espacoVertical,
    'active': ativo,
  };
}

/// Papéis oferecidos pela web e suas medidas (mm).
const papeisEtiqueta = <String, ({double largura, double altura})>{
  'A4': (largura: 210, altura: 297),
  'Carta': (largura: 215.9, altura: 279.4),
  'Ofício': (largura: 215.9, altura: 355.6),
};

/// Primeiro erro de validação (nulo = ok). Mesmas faixas do servidor
/// (lib/etiquetas-validacao.ts): fonte inteira 4–72, colunas inteiras 1–20,
/// linhas inteiras 1–100, papel 10–2000 mm, etiqueta 5–2000 mm, margens
/// 0–500 mm e espaços 0–200 mm.
String? validarModeloEtiqueta(ModeloEtiqueta m) {
  if (m.nome.trim().isEmpty) return 'O nome do modelo é obrigatório.';
  if (m.nome.trim().length > 255) {
    return 'O nome do modelo deve ter no máximo 255 caracteres.';
  }
  String? faixa(String rotulo, double v, double min, double max) =>
      (v < min || v > max)
      ? '$rotulo: deve estar entre ${_f(min)} e ${_f(max)}.'
      : null;
  return faixa('Largura do papel', m.larguraPapel, 10, 2000) ??
      faixa('Altura do papel', m.alturaPapel, 10, 2000) ??
      faixa('Colunas', m.colunas.toDouble(), 1, 20) ??
      faixa('Linhas', m.linhas.toDouble(), 1, 100) ??
      faixa('Largura da etiqueta', m.larguraEtiqueta, 5, 2000) ??
      faixa('Altura da etiqueta', m.alturaEtiqueta, 5, 2000) ??
      faixa('Margem superior', m.margemTopo, 0, 500) ??
      faixa('Margem esquerda', m.margemEsquerda, 0, 500) ??
      faixa('Espaço horizontal', m.espacoHorizontal, 0, 200) ??
      faixa('Espaço vertical', m.espacoVertical, 0, 200) ??
      (m.tamanhoFonte != m.tamanhoFonte.truncateToDouble()
          ? 'O tamanho da fonte deve ser um número inteiro.'
          : faixa('Tamanho da fonte', m.tamanhoFonte, 4, 72));
}

String _f(double v) => v.toInt().toString();

/// Área ocupada pela grade, em mm.
({double largura, double altura}) areaDaGrade(ModeloEtiqueta m) => (
  largura:
      m.margemEsquerda +
      m.colunas * m.larguraEtiqueta +
      (m.colunas - 1) * m.espacoHorizontal,
  altura:
      m.margemTopo +
      m.linhas * m.alturaEtiqueta +
      (m.linhas - 1) * m.espacoVertical,
);

/// Aviso (não bloqueia, como na web) quando a grade passa da folha.
String? avisoDeEncaixe(ModeloEtiqueta m) {
  final a = areaDaGrade(m);
  final estoura = <String>[
    if (a.largura > m.larguraPapel + 0.05) 'na largura',
    if (a.altura > m.alturaPapel + 0.05) 'na altura',
  ];
  if (estoura.isEmpty) return null;
  return 'A grade passa da folha ${estoura.join(' e ')} '
      '(${a.largura.toStringAsFixed(1)}×${a.altura.toStringAsFixed(1)} mm '
      'para ${m.larguraPapel}×${m.alturaPapel} mm).';
}

/// Um retângulo da prévia, em mm.
class RetanguloEtiqueta {
  const RetanguloEtiqueta(this.x, this.y, this.largura, this.altura);
  final double x;
  final double y;
  final double largura;
  final double altura;
}

/// Posição (mm) de cada etiqueta na folha — base da prévia desenhada.
List<RetanguloEtiqueta> posicoesDasEtiquetas(ModeloEtiqueta m) => [
  for (var l = 0; l < m.linhas; l++)
    for (var c = 0; c < m.colunas; c++)
      RetanguloEtiqueta(
        m.margemEsquerda + c * (m.larguraEtiqueta + m.espacoHorizontal),
        m.margemTopo + l * (m.alturaEtiqueta + m.espacoVertical),
        m.larguraEtiqueta,
        m.alturaEtiqueta,
      ),
];

/// Escala (pixels por mm) que faz a folha caber em [largura]×[altura] px.
double escalaDaPrevia(ModeloEtiqueta m, double largura, double altura) {
  if (m.larguraPapel <= 0 || m.alturaPapel <= 0) return 0;
  final ew = largura / m.larguraPapel;
  final eh = altura / m.alturaPapel;
  return ew < eh ? ew : eh;
}

/// Converte texto digitado ("101,6" ou "101.6") em número; nulo se inválido.
double? lerNumero(String texto) =>
    double.tryParse(texto.trim().replaceAll(',', '.'));
