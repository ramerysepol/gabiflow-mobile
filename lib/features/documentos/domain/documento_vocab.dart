// Vocabulário do módulo Documentos (espelha app/dashboard/documents/page.tsx).

/// Tipos oferecidos no formulário de criação da web.
const tiposCriacao = {
  'oficio': 'Ofício',
  'requerimento': 'Requerimento',
  'mocao': 'Moção',
  'indicacao': 'Indicação',
  'parecer': 'Parecer',
};

/// Rótulos de exibição (inclui tipos antigos que a lista ainda pode trazer).
const _rotulosTipo = {
  ...tiposCriacao,
  'projetoLei': 'Projeto de Lei',
  'relatorio': 'Relatório',
  'carta': 'Carta',
  'memorando': 'Memorando',
};

const tonsDocumento = {
  'formal': 'Formal (padrão)',
  'tecnico': 'Técnico',
  'simples': 'Simples e acessível',
  'persuasivo': 'Persuasivo',
  'enfatico': 'Enfático',
};

const statusDocumento = {
  'rascunho': 'Rascunho',
  'pendente': 'Pendente',
  'enviado': 'Enviado',
  'cancelado': 'Cancelado',
  'arquivado': 'Arquivado',
  'criado': 'Criado',
};

const tratamentoPadrao = 'Ilustríssimo(a)';

String rotuloTipo(String t) => _rotulosTipo[t] ?? t;

String rotuloStatus(String? s) =>
    s == null || s.isEmpty ? '' : (statusDocumento[s] ?? s);

/// Permissões da web ausentes de lib/core/auth/permissoes.dart
/// (lib/permissions.ts: DOCUMENTS_EDIT / DOCUMENTS_DELETE).
abstract final class PermissoesDocumento {
  static const editar = 'documents:edit';
  static const excluir = 'documents:delete';
}
