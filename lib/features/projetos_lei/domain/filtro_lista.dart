import '../data/projeto_lei_models.dart';
import 'tipo_proposicao.dart';

String _sem(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[áàâãä]'), 'a')
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[íìîï]'), 'i')
    .replaceAll(RegExp('[óòôõö]'), 'o')
    .replaceAll(RegExp('[úùûü]'), 'u')
    .replaceAll('ç', 'c');

/// Busca (tema, ementa, numero) sem acento + filtro de tipo, ambos no cliente
/// (a API so filtra por status).
List<ProjetoLeiResumo> filtrarProjetos(
  List<ProjetoLeiResumo> todos, {
  String busca = '',
  FiltroTipoProjeto tipo = FiltroTipoProjeto.todos,
}) {
  final q = _sem(busca.trim());
  return [
    for (final p in todos)
      if (passaFiltroTipo(tipo, p.tipoProposicao) &&
          (q.isEmpty ||
              _sem('${p.tema} ${p.ementa} ${p.numero ?? ''}').contains(q)))
        p,
  ];
}
