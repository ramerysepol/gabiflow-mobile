/// Quais abas aparecem no dock da Home. Lógica pura, com teste.
library;

/// Ids das abas, na ordem do dock. "inicio" sempre existe: assim quem tem
/// poucas permissões nunca fica sem navegação nem cai num erro 403.
List<String> abasDoDock({
  required bool central,
  required bool municipes,
  required bool demandas,
  required bool agenda,
  required bool eleitoral,
}) => [
  'inicio',
  if (central) 'atendimento',
  if (municipes) 'municipes',
  if (demandas) 'demandas',
  if (agenda) 'agenda',
  if (eleitoral) 'eleitoral',
];
