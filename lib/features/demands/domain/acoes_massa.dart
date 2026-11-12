/// Lógica pura das ações em massa da Mesa (sem Flutter), testável com
/// funções injetadas.
library;

/// Falha de uma demanda específica durante a ação em massa.
class FalhaMassa {
  const FalhaMassa(this.id, this.erro);
  final int id;
  final String erro;
}

/// Resultado final de uma ação em massa.
class ResumoAcaoMassa {
  const ResumoAcaoMassa({required this.total, required this.falhas});

  final int total;
  final List<FalhaMassa> falhas;

  int get sucessos => total - falhas.length;
  bool get temFalhas => falhas.isNotEmpty;

  /// Ex.: "8 concluídas, 2 com erro: #123, #456". [rotulo] converte o id em
  /// protocolo/etiqueta (padrão: "#id").
  String mensagem([String Function(int id)? rotulo]) {
    final r = rotulo ?? (int id) => '#$id';
    final ok = '$sucessos ${sucessos == 1 ? 'concluída' : 'concluídas'}';
    if (!temFalhas) return ok;
    final ids = falhas.map((f) => r(f.id)).join(', ');
    return '$ok, ${falhas.length} com erro: $ids';
  }
}

/// Executa [acao] para cada id, em sequência, tolerando falhas individuais.
/// [aoProgresso] recebe (concluídas até agora, total) após cada item.
/// [erroTexto] converte a exceção em mensagem (padrão: toString).
Future<ResumoAcaoMassa> executarEmMassa({
  required List<int> ids,
  required Future<void> Function(int id) acao,
  void Function(int feitas, int total)? aoProgresso,
  String Function(Object erro)? erroTexto,
}) async {
  final falhas = <FalhaMassa>[];
  final unicos = ids.toSet().toList();
  aoProgresso?.call(0, unicos.length);
  for (var i = 0; i < unicos.length; i++) {
    try {
      await acao(unicos[i]);
    } catch (e) {
      falhas.add(FalhaMassa(unicos[i], erroTexto?.call(e) ?? e.toString()));
    }
    aoProgresso?.call(i + 1, unicos.length);
  }
  return ResumoAcaoMassa(total: unicos.length, falhas: falhas);
}
