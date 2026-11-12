// Logica pura dos monitorados e das emendas de terceiros.

import '../data/models/monitorado_model.dart';

/// Filtro de origem da aba "Emendas para a base".
enum OrigemEmenda { todas, terceiros, parlamentar }

/// Valor de `do_parlamentar` da API (nulo = todas).
String? queryDoParlamentar(OrigemEmenda o) => switch (o) {
  OrigemEmenda.todas => null,
  OrigemEmenda.terceiros => '0',
  OrigemEmenda.parlamentar => '1',
};

class FiltrosEmendas {
  const FiltrosEmendas({
    this.autor = '',
    this.ano,
    this.origem = OrigemEmenda.todas,
  });

  final String autor;
  final int? ano;
  final OrigemEmenda origem;

  int get ativos =>
      (autor.trim().isNotEmpty ? 1 : 0) +
      (ano != null ? 1 : 0) +
      (origem != OrigemEmenda.todas ? 1 : 0);

  FiltrosEmendas copyWith({
    String? autor,
    int? Function()? ano,
    OrigemEmenda? origem,
  }) => FiltrosEmendas(
    autor: autor ?? this.autor,
    ano: ano != null ? ano() : this.ano,
    origem: origem ?? this.origem,
  );

  Map<String, dynamic> toQuery({int pagina = 1, int limite = 25}) => {
    if (autor.trim().isNotEmpty) 'autor': autor.trim(),
    'ano': ?ano,
    'do_parlamentar': ?queryDoParlamentar(origem),
    'pagina': pagina,
    'limite': limite,
  };

  @override
  bool operator ==(Object other) =>
      other is FiltrosEmendas &&
      other.autor == autor &&
      other.ano == ano &&
      other.origem == origem;

  @override
  int get hashCode => Object.hash(autor, ano, origem);
}

/// Anos do filtro: os do servidor (+ o escolhido), do mais novo ao mais velho;
/// sem dados do servidor, os 3 ultimos anos.
List<int> opcoesAnoEmendas(List<int> doServidor, int? escolhido, {int? hoje}) {
  final base = doServidor.isNotEmpty
      ? doServidor
      : List.generate(3, (i) => (hoje ?? DateTime.now().year) - i);
  return {...base, ?escolhido}.toList()..sort((a, b) => b.compareTo(a));
}

/// Adiciona um termo (>= 2 letras, sem repetir ignorando caixa).
List<String> adicionarTermo(List<String> termos, String novo) {
  final t = novo.trim();
  if (t.length < 2) return termos;
  if (termos.any((x) => x.toLowerCase() == t.toLowerCase())) return termos;
  return [...termos, t];
}

/// Erro do formulario de monitorado, ou nulo.
String? validarMonitorado({
  required String tipo,
  required String nome,
  required List<String> termos,
}) {
  if (nome.trim().length < 2) return 'Informe o nome';
  if (tipo == 'tema' && termos.isEmpty) {
    return 'Informe pelo menos um termo para o tema';
  }
  return null;
}

String? _ou(String v) => v.trim().isEmpty ? null : v.trim();

/// Corpo do POST /monitorados.
Map<String, dynamic> corpoNovoMonitorado({
  required String tipo,
  required String nome,
  String idExterno = '',
  String partido = '',
  List<String> termos = const [],
  String motivo = '',
}) => {
  'tipo': tipo,
  'nome': nome.trim(),
  'idExterno': tipo == 'parlamentar' ? _ou(idExterno) : null,
  'partido': _ou(partido),
  'termos': tipo == 'tema' ? termos : <String>[],
  'motivo': _ou(motivo),
};

/// Corpo do PUT /monitorados/:id (o tipo nao muda).
Map<String, dynamic> corpoEdicaoMonitorado({
  required String tipo,
  required String nome,
  String idExterno = '',
  String partido = '',
  List<String> termos = const [],
  String motivo = '',
}) {
  final c = corpoNovoMonitorado(
    tipo: tipo,
    nome: nome,
    idExterno: idExterno,
    partido: partido,
    termos: termos,
    motivo: motivo,
  )..remove('tipo');
  return c;
}

/// Separa a lista em parlamentares e temas (ativos), mantendo a ordem.
({List<Monitorado> parlamentares, List<Monitorado> temas}) separarMonitorados(
  List<Monitorado> todos,
) {
  final ativos = todos.where((m) => m.ativo);
  return (
    parlamentares: ativos.where((m) => !m.ehTema).toList(),
    temas: ativos.where((m) => m.ehTema).toList(),
  );
}

/// Barra proporcional ao maior total (minimo de 3% para aparecer).
double proporcaoAutor(double valor, double maior) {
  if (maior <= 0) return 0.03;
  final p = valor / maior;
  return p < 0.03 ? 0.03 : (p > 1 ? 1 : p);
}
