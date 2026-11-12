/// Vínculo opcional do evento com um munícipe e com uma demanda.
///
/// Regra da API (POST/PUT /api/mobile/events): chave ausente = não mexe;
/// `null` = desvincula; número = vincula.
library;

const chaveEleitorEvento = 'eleitor_id';
const chaveDemandaEvento = 'demanda_id';

/// Itens do corpo para os dois vínculos.
///
/// Criação: só entra o que tem valor. Edição: só entra o que mudou em relação
/// ao gravado ([eleitorIdOriginal]/[demandaIdOriginal]); virou vazio → `null`.
Map<String, int?> corpoVinculosEvento({
  required bool edicao,
  int? eleitorId,
  int? demandaId,
  int? eleitorIdOriginal,
  int? demandaIdOriginal,
}) {
  final corpo = <String, int?>{};
  void campo(String chave, int? atual, int? original) {
    if (!edicao) {
      if (atual != null) corpo[chave] = atual;
    } else if (atual != original) {
      corpo[chave] = atual;
    }
  }

  campo(chaveEleitorEvento, eleitorId, eleitorIdOriginal);
  campo(chaveDemandaEvento, demandaId, demandaIdOriginal);
  return corpo;
}

/// Filtros da lista de eventos (`?eleitor_id=` / `?demanda_id=`).
Map<String, dynamic> consultaVinculosEvento({int? eleitorId, int? demandaId}) =>
    {
      if (eleitorId != null) 'eleitor_id': eleitorId,
      if (demandaId != null) 'demanda_id': demandaId,
    };

/// Munícipe ou demanda escolhidos no formulário (id + texto para exibir).
typedef VinculoEvento = ({int id, String nome});
