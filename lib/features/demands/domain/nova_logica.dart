// Textos de apoio da tela "Nova demanda" (lógica pura).

import 'package:intl/intl.dart';

import '../data/models/demanda_model.dart';
import '../data/models/demanda_vocab.dart';

/// Resumo de uma linha dos padrões que ficam recolhidos em "Mais detalhes":
/// "Prioridade média · Presencial · Sem órgão · Prazo padrão".
String resumoMaisDetalhes({
  required String prioridade,
  required String canal,
  DemandaOrgao? orgao,
  DemandaPessoa? responsavel,
  DateTime? prazoManual,
  bool saude = false,
  String? tipoPedido,
  String? urgencia,
}) {
  return [
    if (saude && tipoPedido != null && urgencia != null)
      'Saúde: ${DemandaVocab.tipoPedido(tipoPedido)}, '
          '${DemandaVocab.urgencia(urgencia).toLowerCase()}',
    'Prioridade ${DemandaVocab.prioridade(prioridade).toLowerCase()}',
    DemandaVocab.canal(canal),
    orgao?.nome ?? 'Sem órgão',
    if (responsavel != null) responsavel.nome.split(' ').first,
    prazoManual == null
        ? 'Prazo padrão'
        : 'Prazo ${DateFormat('dd/MM').format(prazoManual)}',
  ].join(' · ');
}
