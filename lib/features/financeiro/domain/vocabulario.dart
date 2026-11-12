// Vocabulario do modulo Finanças (mesmos rotulos e valores de lib/financeiro/tipos.ts).

const statusLancamento = ['previsto', 'pago', 'recebido', 'cancelado'];
const labelStatus = {
  'previsto': 'Previsto',
  'pago': 'Pago',
  'recebido': 'Recebido',
  'cancelado': 'Cancelado',
};

const labelTipoLancamento = {
  'despesa': 'Despesa',
  'receita': 'Receita',
  'estorno': 'Estorno',
};

const labelMetodo = {
  'pix': 'PIX',
  'transferencia': 'Transferência',
  'boleto': 'Boleto',
  'cartao': 'Cartão',
  'dinheiro': 'Dinheiro',
  'debito_automatico': 'Débito automático',
  'reembolso': 'Reembolso',
  'outro': 'Outro',
};

const labelOrigem = {
  'manual': 'Manual',
  'importacao_ceap': 'Importação CEAP',
  'recorrencia': 'Recorrência',
  'sistema': 'Sistema',
};

const labelTipoDocumento = {
  'nota_fiscal': 'Nota fiscal',
  'recibo': 'Recibo',
  'comprovante_pagamento': 'Comprovante de pagamento',
  'contrato': 'Contrato',
  'outro': 'Outro',
};

const labelTipoVerba = {
  'cota_parlamentar': 'Cota parlamentar (CEAP)',
  'verba_gabinete': 'Verba de gabinete',
  'verba_indenizatoria': 'Verba indenizatória',
  'outra': 'Outra',
};

const labelTipoFornecedor = {
  'pj': 'Pessoa jurídica',
  'pf': 'Pessoa física',
  'orgao': 'Órgão',
};

const labelNivelAlerta = {
  'ok': 'Dentro do teto',
  'atencao': 'Atenção',
  'estouro': 'Estouro',
};

const labelPrestacao = {
  'aberta': 'Aberta',
  'fechada': 'Fechada',
  'enviada': 'Enviada',
};

const labelOrdem = {
  '-competencia': 'Competência (recentes)',
  'vencimento': 'Vencimento',
  '-valor': 'Maior valor',
  'descricao': 'Descrição',
};

/// Recorrencia simples <-> RRULE (mesmo formato da web).
const labelRecorrencia = {
  'nenhuma': 'Não repete',
  'mensal': 'Todo mês',
  'semanal': 'Toda semana',
  'anual': 'Todo ano',
};

String? gerarRrule(String tipo) => switch (tipo) {
  'mensal' => 'FREQ=MONTHLY;INTERVAL=1',
  'semanal' => 'FREQ=WEEKLY;INTERVAL=1',
  'anual' => 'FREQ=YEARLY;INTERVAL=1',
  _ => null,
};

String tipoDeRrule(String? rrule) {
  final t = (rrule ?? '').toUpperCase();
  if (t.contains('FREQ=MONTHLY')) return 'mensal';
  if (t.contains('FREQ=WEEKLY')) return 'semanal';
  if (t.contains('FREQ=YEARLY')) return 'anual';
  return 'nenhuma';
}
