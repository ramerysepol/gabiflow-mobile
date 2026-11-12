// Filtros e contadores das listas de Ideias e Proposições (feitos no cliente,
// como na web: o servidor só filtra por status na tela de Ideias).
import '../data/models/ideia.dart';

class FiltrosIdeia {
  final String busca;
  final String status; // 'todos' ou um status
  final String esfera; // 'todos' ou uma esfera
  const FiltrosIdeia({
    this.busca = '',
    this.status = 'todos',
    this.esfera = 'todos',
  });

  FiltrosIdeia copyWith({String? busca, String? status, String? esfera}) =>
      FiltrosIdeia(
        busca: busca ?? this.busca,
        status: status ?? this.status,
        esfera: esfera ?? this.esfera,
      );

  int get ativos => (status != 'todos' ? 1 : 0) + (esfera != 'todos' ? 1 : 0);
}

List<Ideia> filtrarIdeias(List<Ideia> lista, FiltrosIdeia f) {
  final termo = f.busca.trim().toLowerCase();
  return lista.where((i) {
    if (f.status != 'todos' && i.status != f.status) return false;
    if (f.esfera != 'todos' && i.esfera != f.esfera) return false;
    if (termo.isNotEmpty && !i.titulo.toLowerCase().contains(termo)) {
      return false;
    }
    return true;
  }).toList();
}

class ResumoPipeline {
  final int total;
  final int analisadas;
  final int geradas;
  final int verdes;
  const ResumoPipeline(this.total, this.analisadas, this.geradas, this.verdes);
}

const _analisadasOuALem = [
  'analisada',
  'aprovada',
  'em_geracao',
  'projeto_gerado',
];

/// Mesmos quatro números do topo da página de Proposições da web.
ResumoPipeline resumirPipeline(List<Ideia> lista) => ResumoPipeline(
  lista.length,
  lista.where((i) => _analisadasOuALem.contains(i.status)).length,
  lista.where((i) => i.status == 'projeto_gerado').length,
  lista.where((i) => i.seloRisco == 'verde').length,
);
