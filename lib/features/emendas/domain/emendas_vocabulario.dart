// Vocabulário de Emendas (espelha lib/emendas/tipos.ts e lib/emendas-ui/
// vocabulario.ts da web). Rótulos de área, origem, beneficiário e status
// vêm de demands/domain/pedido_emenda_logica.dart (fonte única no app).

export '../../demands/domain/pedido_emenda_logica.dart'
    show
        rotulo,
        rotuloArea,
        rotuloBeneficiario,
        rotuloOrigem,
        rotuloStatusDestinacao;

/// Ordem das colunas do Kanban (cancelada por último).
const statusKanban = <String>[
  'solicitada',
  'indicada',
  'empenhada',
  'liquidada',
  'paga',
  'executada',
  'prestacao_contas',
  'cancelada',
];

/// Ciclo de vida (sem cancelada).
const ordemStatus = <String>[
  'solicitada',
  'indicada',
  'empenhada',
  'liquidada',
  'paga',
  'executada',
  'prestacao_contas',
];

const statusFinais = <String>['executada', 'prestacao_contas'];

/// Status que têm aviso por WhatsApp por padrão.
const statusComAviso = <String>['indicada', 'empenhada', 'paga', 'executada'];

/// Status em que se informa o valor do fato.
const statusComValor = <String>['empenhada', 'liquidada', 'paga'];

const rotuloEsfera = {
  'municipal': 'Municipal',
  'estadual': 'Estadual',
  'federal': 'Federal',
};

const esferas = <String>['municipal', 'estadual', 'federal'];

const rotuloTipoEmenda = {
  'individual': 'Individual',
  'bancada': 'Bancada',
  'comissao': 'Comissão',
  'transferencia_especial': 'Transferência especial (PIX)',
  'impositiva': 'Impositiva',
};

const rotuloTipoDocumentoEmenda = {
  'oficio_indicacao': 'Ofício de indicação',
  'plano_trabalho': 'Plano de trabalho',
  'nota_empenho': 'Nota de empenho',
  'ordem_pagamento': 'Ordem de pagamento',
  'termo_entrega': 'Termo de entrega',
  'foto': 'Foto',
  'outro': 'Outro',
};

const rotuloTipoPrazo = {
  'ldo': 'LDO',
  'indicacao': 'Indicação',
  'impositiva': 'Impositiva',
  'plano_trabalho': 'Plano de trabalho',
  'prestacao_contas': 'Prestação de contas',
  'outro': 'Outro',
};

const rotuloAlertaRadar = {
  'deserto_entrega': 'Deserto de entrega',
  'demanda_sem_recurso': 'Demanda sem recurso',
  'concentracao': 'Concentração',
  'oportunidade': 'Oportunidade',
};

/// Ordenações da Mesa (valor enviado à API → rótulo).
const ordensDestinacao = {
  '-updatedAt': 'Mais recentes',
  '-createdAt': 'Criação (recente)',
  '-valor': 'Maior valor',
  'valor': 'Menor valor',
  'status': 'Status',
  'beneficiario': 'Beneficiário (A–Z)',
};

/// Cores (ARGB) iguais às da web.
const corStatusEmenda = <String, int>{
  'solicitada': 0xFF94A3B8,
  'indicada': 0xFF0EA5E9,
  'empenhada': 0xFF8B5CF6,
  'liquidada': 0xFF3B82F6,
  'paga': 0xFFF59E0B,
  'executada': 0xFF10B981,
  'prestacao_contas': 0xFF14B8A6,
  'cancelada': 0xFFF43F5E,
};

const corAreaEmenda = <String, int>{
  'saude': 0xFFEF4444,
  'educacao': 0xFF3B82F6,
  'infraestrutura': 0xFFF97316,
  'assistencia_social': 0xFFA855F7,
  'cultura': 0xFFEC4899,
  'esporte': 0xFF22C55E,
  'seguranca': 0xFF64748B,
  'agricultura': 0xFF84CC16,
  'meio_ambiente': 0xFF14B8A6,
  'outra': 0xFF94A3B8,
};

int corDoStatus(String s) => corStatusEmenda[s] ?? 0xFF94A3B8;
int corDaArea(String a) => corAreaEmenda[a] ?? 0xFF94A3B8;
