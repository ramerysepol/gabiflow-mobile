/// Leitura do envio em massa: descartados (modo ids) e erros 400 do servidor.
/// Lógica pura, com teste.
library;

int _n(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

/// `ids_descartados` de /api/mobile/whatsapp/send-bulk.
class DescartesEnvio {
  const DescartesEnvio({
    this.inexistentes = 0,
    this.excluidos = 0,
    this.semTelefone = 0,
    this.telefoneRepetido = 0,
    this.optout = 0,
    this.total = 0,
  });

  final int inexistentes;
  final int excluidos;
  final int semTelefone;
  final int telefoneRepetido;
  final int optout;
  final int total;

  static const DescartesEnvio nenhum = DescartesEnvio();

  /// Nulo ou não-objeto (fora do modo ids) = nada descartado.
  factory DescartesEnvio.fromJson(dynamic j) {
    if (j is! Map) return nenhum;
    final inex = _n(j['inexistentes']);
    final exc = _n(j['excluidos']);
    final sem = _n(j['sem_telefone']);
    final rep = _n(j['telefone_repetido']);
    final opt = _n(j['optout']);
    final soma = inex + exc + sem + rep + opt;
    final total = j['total'] == null ? soma : _n(j['total']);
    return DescartesEnvio(
      inexistentes: inex,
      excluidos: exc,
      semTelefone: sem,
      telefoneRepetido: rep,
      optout: opt,
      total: total,
    );
  }

  bool get vazio => total <= 0;

  /// Motivos com contagem, ex.: ["2 sem telefone válido", "1 que não quer receber"].
  List<String> get motivos => [
    if (semTelefone > 0) '$semTelefone sem telefone válido',
    if (telefoneRepetido > 0) '$telefoneRepetido com telefone repetido',
    if (optout > 0) '$optout que pediram para não receber (opt-out)',
    if (excluidos > 0) '$excluidos excluídos',
    if (inexistentes > 0) '$inexistentes não encontrados',
  ];

  /// "3 munícipes ficaram de fora: 2 sem telefone válido e 1 ..."; nulo se nenhum.
  String? get resumo {
    if (vazio) return null;
    final m = motivos;
    final lista = m.length <= 1
        ? m.join()
        : '${m.sublist(0, m.length - 1).join(', ')} e ${m.last}';
    final quem = total == 1 ? '1 munícipe ficou' : '$total munícipes ficaram';
    return lista.isEmpty ? '$quem de fora.' : '$quem de fora: $lista.';
  }
}

/// Erro do envio em massa com mensagem pronta para o usuário.
class ErroEnvioEmMassa implements Exception {
  ErroEnvioEmMassa(this.mensagem, {this.codigo, this.descartes});
  final String mensagem;
  final String? codigo;
  final DescartesEnvio? descartes;
  @override
  String toString() => mensagem;
}

/// Converte o corpo `{success:false,error,code,details}` em erro claro.
ErroEnvioEmMassa erroDoEnvio(Map<String, dynamic> corpo) {
  final codigo = corpo['code']?.toString();
  final det = corpo['details'];
  final erro = corpo['error']?.toString();
  if (codigo == 'TOO_MANY_RECIPIENTS') {
    final total = det is Map ? _n(det['total']) : 0;
    final limite = det is Map ? _n(det['limite']) : 0;
    final base = limite > 0
        ? 'Você escolheu ${total > 0 ? '$total destinatários' : 'destinatários demais'}, '
              'mas o limite por envio é $limite.'
        : 'Há destinatários demais para um único envio.';
    return ErroEnvioEmMassa(
      '$base Refine o filtro ou divida em mais de um envio.',
      codigo: codigo,
    );
  }
  if (codigo == 'NO_RECIPIENTS') {
    final d = det is Map
        ? DescartesEnvio.fromJson(det['ids_descartados'])
        : null;
    final resumo = d?.resumo;
    return ErroEnvioEmMassa(
      resumo == null
          ? 'Nenhum munícipe pode receber a mensagem. Confira telefones e bloqueios.'
          : 'Nenhum dos munícipes selecionados pode receber a mensagem. $resumo',
      codigo: codigo,
      descartes: d,
    );
  }
  return ErroEnvioEmMassa(erro ?? 'Erro desconhecido', codigo: codigo);
}

/// Texto do aviso depois do envio; nulo se ninguém foi descartado.
String? avisoPosEnvio(int destinatarios, DescartesEnvio d) {
  final r = d.resumo;
  if (r == null) return null;
  return 'Envio iniciado para $destinatarios. $r';
}
