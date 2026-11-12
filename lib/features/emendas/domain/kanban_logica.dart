// Carga do Kanban por coluna. Antes uma página única de 200 itens ordenada
// por status cortava as últimas colunas (os contadores mostravam o total, a
// coluna ficava vazia). Agora cada coluna pede os seus próprios itens, com
// paginação por coluna.

import 'emendas_vocabulario.dart';
import 'filtros_destinacao.dart';

/// Itens por página em cada coluna.
const limiteColunaKanban = 30;

/// Colunas a consultar: todas, ou só as que o filtro de status mantém.
List<String> colunasConsultadas(List<String> statusFiltrados) {
  if (statusFiltrados.isEmpty) return statusKanban;
  final cols = statusKanban.where(statusFiltrados.contains).toList();
  return cols.isEmpty ? statusKanban : cols;
}

/// Filtros da requisição de uma coluna (status único, página própria).
FiltrosDestinacao filtrosDaColuna(
  FiltrosDestinacao base,
  String status,
  int pagina,
) =>
    base.copyWith(status: [status], limite: limiteColunaKanban, pagina: pagina);

/// Próxima página de uma coluna, a partir de quantos itens ela já tem.
int proximaPaginaColuna(int carregados) =>
    (carregados / limiteColunaKanban).ceil() + 1;

/// A coluna tem mais itens no servidor do que na tela?
bool colunaTemMais(int carregados, int total) => carregados < total;
