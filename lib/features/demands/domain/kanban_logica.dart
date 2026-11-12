// Lógica pura do Kanban (sem Flutter): agrupamento, movimento otimista e
// decisão do aviso ao munícipe.

import '../data/models/demanda_model.dart';
import '../data/models/demanda_vocab.dart';

/// Agrupa por status, na ordem de [DemandaVocab.statusLista]. Mantém a ordem
/// recebida dentro de cada coluna.
Map<String, List<DemandaResumo>> agruparPorStatus(
  Iterable<DemandaResumo> itens,
) {
  final m = {for (final s in DemandaVocab.statusLista) s: <DemandaResumo>[]};
  for (final d in itens) {
    (m[d.status] ??= []).add(d);
  }
  return m;
}

/// Cópia do resumo com outro status (DemandaResumo não tem copyWith).
DemandaResumo resumoComStatus(DemandaResumo d, String status) => DemandaResumo(
  id: d.id,
  protocolo: d.protocolo,
  titulo: d.titulo,
  area: d.area,
  status: status,
  prioridade: d.prioridade,
  canal: d.canal,
  prazo: d.prazo,
  diasRestantes: d.diasRestantes,
  atrasada: d.atrasada && status != 'concluida' && status != 'cancelada',
  municipe: d.municipe,
  responsavel: d.responsavel,
  orgao: d.orgao,
  saude: d.saude,
  ultimoEvento: d.ultimoEvento,
  tags: d.tags,
  createdAt: d.createdAt,
  updatedAt: d.updatedAt,
);

/// Move [id] para a coluna [para] (no topo). Devolve novas listas; se o id
/// não existir ou já estiver na coluna, devolve o mapa igual.
Map<String, List<DemandaResumo>> moverNaColuna(
  Map<String, List<DemandaResumo>> colunas,
  int id,
  String para,
) {
  DemandaResumo? alvo;
  for (final l in colunas.values) {
    for (final d in l) {
      if (d.id == id) alvo = d;
    }
  }
  if (alvo == null || alvo.status == para) return colunas;
  final novo = <String, List<DemandaResumo>>{};
  for (final e in colunas.entries) {
    novo[e.key] = e.value.where((d) => d.id != id).toList();
  }
  (novo[para] ??= []).insert(0, resumoComStatus(alvo, para));
  return novo;
}

/// Ajusta contadores ao mover de [de] para [para].
Map<String, int> moverContador(Map<String, int> c, String de, String para) {
  if (de == para) return c;
  final n = Map<String, int>.from(c);
  n[de] = ((n[de] ?? 0) - 1).clamp(0, 1 << 30);
  n[para] = (n[para] ?? 0) + 1;
  return n;
}

/// Só oferece o aviso quando há template (prévia não vazia) e o munícipe
/// tem telefone para receber.
bool deveOferecerAviso({required String previa, required String? telefone}) =>
    previa.trim().isNotEmpty && (telefone ?? '').trim().isNotEmpty;

/// Quantas demandas da coluna ainda não foram carregadas.
int restantesNaColuna(int totalColuna, int carregadas) =>
    totalColuna > carregadas ? totalColuna - carregadas : 0;
