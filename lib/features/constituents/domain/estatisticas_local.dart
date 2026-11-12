/// Estatísticas por localização (GET /api/constituents/statistics).
library;

class ItemEstatistica {
  const ItemEstatistica({required this.rotulo, required this.quantidade});

  /// Nome do estado, cidade ou bairro; "Não informado" quando vier nulo.
  final String rotulo;
  final int quantidade;

  /// Valor original para navegar (nulo = sem nome, não dá para detalhar).
  bool get detalhavel => rotulo != semNome;

  static const semNome = 'Não informado';
}

enum NivelEstatistica { estados, cidades, bairros }

class EstatisticaLocal {
  const EstatisticaLocal({
    required this.nivel,
    required this.itens,
    this.estado,
    this.cidade,
  });

  final NivelEstatistica nivel;
  final List<ItemEstatistica> itens;
  final String? estado;
  final String? cidade;

  int get total => itens.fold(0, (a, i) => a + i.quantidade);

  factory EstatisticaLocal.fromJson(Map<String, dynamic> j) {
    final tipo = j['type']?.toString();
    final nivel = switch (tipo) {
      'cidades' => NivelEstatistica.cidades,
      'bairros' => NivelEstatistica.bairros,
      _ => NivelEstatistica.estados,
    };
    final chave = switch (nivel) {
      NivelEstatistica.estados => 'estados',
      NivelEstatistica.cidades => 'cidades',
      NivelEstatistica.bairros => 'bairros',
    };
    final campo = switch (nivel) {
      NivelEstatistica.estados => 'estado',
      NivelEstatistica.cidades => 'cidade',
      NivelEstatistica.bairros => 'bairro',
    };
    final itens = <ItemEstatistica>[];
    for (final e in (j[chave] as List? ?? const [])) {
      if (e is! Map) continue;
      final nome = e[campo]?.toString().trim();
      itens.add(
        ItemEstatistica(
          rotulo: (nome == null || nome.isEmpty)
              ? ItemEstatistica.semNome
              : nome,
          quantidade: int.tryParse(e['quantidade']?.toString() ?? '') ?? 0,
        ),
      );
    }
    itens.sort((a, b) => b.quantidade.compareTo(a.quantidade));
    return EstatisticaLocal(
      nivel: nivel,
      itens: itens,
      estado: j['estado']?.toString(),
      cidade: j['cidade']?.toString(),
    );
  }
}

/// Quantidade máxima de barras no gráfico; o resto vira "Outros".
List<ItemEstatistica> itensDoGrafico(
  List<ItemEstatistica> itens, {
  int maximo = 8,
}) {
  if (itens.length <= maximo) return itens;
  final topo = itens.take(maximo - 1).toList();
  final resto = itens.skip(maximo - 1).fold<int>(0, (a, i) => a + i.quantidade);
  return [...topo, ItemEstatistica(rotulo: 'Outros', quantidade: resto)];
}
