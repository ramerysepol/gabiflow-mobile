/// Filtros ativos da lista de munícipes (equivalem à filter-bar da web).
library;

import '../../domain/envio_em_massa.dart';
import '../../domain/filtro_avancado.dart';

/// Modo do filtro de aniversário por data (dia/mês).
enum ModoAniversario { nenhum, dia, intervalo }

const _manter = Object();

/// Campos pelos quais a lista pode ser ordenada (mesmos da web).
const camposOrdenacao = <({String campo, String rotulo})>[
  (campo: 'name', rotulo: 'Nome'),
  (campo: 'age', rotulo: 'Idade'),
  (campo: 'birthDate', rotulo: 'Data de nascimento'),
  (campo: 'gender', rotulo: 'Gênero'),
  (campo: 'email', rotulo: 'E-mail'),
  (campo: 'phone', rotulo: 'Telefone'),
  (campo: 'street', rotulo: 'Endereço'),
  (campo: 'number', rotulo: 'Número'),
  (campo: 'complement', rotulo: 'Complemento'),
  (campo: 'neighborhood', rotulo: 'Bairro'),
  (campo: 'city', rotulo: 'Cidade'),
  (campo: 'state', rotulo: 'Estado'),
  (campo: 'zipCode', rotulo: 'CEP'),
  (campo: 'occupation', rotulo: 'Profissão'),
  (campo: 'education', rotulo: 'Escolaridade'),
  (campo: 'supportLevel', rotulo: 'Nível de apoio'),
  (campo: 'isVolunteer', rotulo: 'Voluntário'),
  (campo: 'representative', rotulo: 'Representante'),
  (campo: 'createdAt', rotulo: 'Data de cadastro'),
  (campo: 'updatedAt', rotulo: 'Última atualização'),
  (campo: 'notes', rotulo: 'Observações'),
];

String rotuloCampoOrdenacao(String campo) => camposOrdenacao
    .firstWhere(
      (c) => c.campo == campo,
      orElse: () => (campo: campo, rotulo: campo),
    )
    .rotulo;

class ConstituentFilters {
  final String? cidade; // texto, "contém" sem acento
  final String? estado; // UF
  final String? bairro;
  final String? nivelApoio; // vocabulário da web (high|medium|...)
  final bool voluntarios;
  final bool apenasCelularValido;
  final int? representanteId;
  final String? representanteNome;
  final List<String> tags; // várias, regra OU
  final ModoAniversario modoAniversario;
  final String? aniversarioDia; // DD/MM
  final String? aniversarioDe; // DD/MM
  final String? aniversarioAte; // DD/MM
  final String? aniversariantes; // atalho: 'hoje' | 'mes'
  final bool? whatsappBloqueado;
  final String? ordenarPor; // nulo = mais recentes
  final bool ordemDescendente;

  /// Condições do construtor de filtros avançados (E/OU).
  final List<FiltroAvancado> avancados;

  /// Sorteio: devolve só o munícipe da linha N do resultado filtrado.
  final int? linhaSorteio;

  const ConstituentFilters({
    this.cidade,
    this.estado,
    this.bairro,
    this.nivelApoio,
    this.voluntarios = false,
    this.apenasCelularValido = false,
    this.representanteId,
    this.representanteNome,
    this.tags = const [],
    this.modoAniversario = ModoAniversario.nenhum,
    this.aniversarioDia,
    this.aniversarioDe,
    this.aniversarioAte,
    this.aniversariantes,
    this.whatsappBloqueado,
    this.ordenarPor,
    this.ordemDescendente = false,
    this.avancados = const [],
    this.linhaSorteio,
  });

  static const vazios = ConstituentFilters();

  /// Primeira etiqueta (compatibilidade com o envio em massa legado).
  String? get tag => tags.isEmpty ? null : tags.first;

  bool get temAniversarioPorData =>
      (modoAniversario == ModoAniversario.dia && aniversarioDia != null) ||
      (modoAniversario == ModoAniversario.intervalo &&
          aniversarioDe != null &&
          aniversarioAte != null);

  /// Quantidade de filtros ligados (ordenação não conta).
  int get quantidadeAtivos =>
      (cidade != null ? 1 : 0) +
      (estado != null ? 1 : 0) +
      (bairro != null ? 1 : 0) +
      (nivelApoio != null ? 1 : 0) +
      (voluntarios ? 1 : 0) +
      (apenasCelularValido ? 1 : 0) +
      (representanteId != null ? 1 : 0) +
      (tags.isNotEmpty ? 1 : 0) +
      (temAniversarioPorData ? 1 : 0) +
      (aniversariantes != null ? 1 : 0) +
      (whatsappBloqueado != null ? 1 : 0) +
      avancados.where((f) => f.valido).length +
      (linhaSorteio != null ? 1 : 0);

  bool get vazio => quantidadeAtivos == 0;

  /// O envio em massa legado só entende etiqueta única e aniversariantes
  /// (hoje/mês). Nível de apoio NÃO entra: o legado usa outro vocabulário e
  /// ignora o valor em silêncio (dispararia para todos). Ver
  /// `filtroEntendidoPeloEnvioLegado` (lista branca, inclui a busca).
  bool get compativelComEnvioEmMassa => filtroEntendidoPeloEnvioLegado(this);

  ConstituentFilters copyWith({
    Object? cidade = _manter,
    Object? estado = _manter,
    Object? bairro = _manter,
    Object? nivelApoio = _manter,
    bool? voluntarios,
    bool? apenasCelularValido,
    Object? representanteId = _manter,
    Object? representanteNome = _manter,
    List<String>? tags,
    ModoAniversario? modoAniversario,
    Object? aniversarioDia = _manter,
    Object? aniversarioDe = _manter,
    Object? aniversarioAte = _manter,
    Object? aniversariantes = _manter,
    Object? whatsappBloqueado = _manter,
    Object? ordenarPor = _manter,
    bool? ordemDescendente,
    List<FiltroAvancado>? avancados,
    Object? linhaSorteio = _manter,
  }) => ConstituentFilters(
    cidade: identical(cidade, _manter) ? this.cidade : cidade as String?,
    estado: identical(estado, _manter) ? this.estado : estado as String?,
    bairro: identical(bairro, _manter) ? this.bairro : bairro as String?,
    nivelApoio: identical(nivelApoio, _manter)
        ? this.nivelApoio
        : nivelApoio as String?,
    voluntarios: voluntarios ?? this.voluntarios,
    apenasCelularValido: apenasCelularValido ?? this.apenasCelularValido,
    representanteId: identical(representanteId, _manter)
        ? this.representanteId
        : representanteId as int?,
    representanteNome: identical(representanteNome, _manter)
        ? this.representanteNome
        : representanteNome as String?,
    tags: tags ?? this.tags,
    modoAniversario: modoAniversario ?? this.modoAniversario,
    aniversarioDia: identical(aniversarioDia, _manter)
        ? this.aniversarioDia
        : aniversarioDia as String?,
    aniversarioDe: identical(aniversarioDe, _manter)
        ? this.aniversarioDe
        : aniversarioDe as String?,
    aniversarioAte: identical(aniversarioAte, _manter)
        ? this.aniversarioAte
        : aniversarioAte as String?,
    aniversariantes: identical(aniversariantes, _manter)
        ? this.aniversariantes
        : aniversariantes as String?,
    whatsappBloqueado: identical(whatsappBloqueado, _manter)
        ? this.whatsappBloqueado
        : whatsappBloqueado as bool?,
    ordenarPor: identical(ordenarPor, _manter)
        ? this.ordenarPor
        : ordenarPor as String?,
    ordemDescendente: ordemDescendente ?? this.ordemDescendente,
    avancados: avancados ?? this.avancados,
    linhaSorteio: identical(linhaSorteio, _manter)
        ? this.linhaSorteio
        : linhaSorteio as int?,
  );
}
