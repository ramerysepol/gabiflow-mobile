/// Catalogo dos atalhos do Inicio, na ordem e com os nomes do menu lateral
/// da web (app/dashboard/dashboard-shell.tsx). Dart puro: a regra de
/// visibilidade e' testavel sem Flutter.
library;

import '../../../core/auth/modulos.dart';
import '../../../core/auth/permissoes.dart';

class AtalhoModulo {
  const AtalhoModulo({
    required this.id,
    required this.titulo,
    required this.rota,
    required this.permissoes,
    this.modulo,
    this.aba = false,
  });

  final String id;
  final String titulo;
  final String rota;

  /// Basta UMA destas permissoes (o menu web usa "ou" no item WhatsApp).
  final List<String> permissoes;

  /// Chave de modulo do tenant (flag), quando o menu web a exige.
  final String? modulo;

  /// Rota de aba do app: navega com `go` em vez de `push`.
  final bool aba;
}

class SecaoAtalhos {
  const SecaoAtalhos(this.titulo, this.itens);
  final String titulo;
  final List<AtalhoModulo> itens;
}

const catalogoAtalhos = <SecaoAtalhos>[
  SecaoAtalhos('PRINCIPAL', [
    AtalhoModulo(
      id: 'municipes',
      titulo: 'Munícipes',
      rota: '/home/constituents',
      permissoes: [Permissoes.eleitoresListar],
      aba: true,
    ),
    AtalhoModulo(
      id: 'colaboradores',
      titulo: 'Colaboradores',
      rota: '/home/colaboradores',
      permissoes: [Permissoes.colaboradoresListar],
    ),
    AtalhoModulo(
      id: 'demandas',
      titulo: 'Demandas',
      rota: '/home/demands',
      permissoes: [Permissoes.demandasListar],
      aba: true,
    ),
    AtalhoModulo(
      id: 'documentos',
      titulo: 'Documentos',
      rota: '/home/documentos',
      permissoes: [Permissoes.documentosListar],
      modulo: Modulos.documentos,
    ),
    AtalhoModulo(
      id: 'agenda',
      titulo: 'Agenda',
      rota: '/home/agenda',
      permissoes: [Permissoes.agendaVer],
      modulo: Modulos.eventos,
      aba: true,
    ),
  ]),
  SecaoAtalhos('COMUNICAÇÃO', [
    AtalhoModulo(
      id: 'atendimento',
      titulo: 'Atendimento',
      rota: '/home/atendimento',
      permissoes: [Permissoes.whatsappCentral],
      modulo: Modulos.whatsapp,
      aba: true,
    ),
    AtalhoModulo(
      id: 'whatsapp_gestao',
      titulo: 'Gestão do WhatsApp',
      rota: '/home/whatsapp-gestao',
      permissoes: [Permissoes.whatsappCentral, Permissoes.whatsappConfig],
      modulo: Modulos.whatsapp,
    ),
    AtalhoModulo(
      id: 'supervisor',
      titulo: 'Supervisor',
      rota: '/home/whatsapp-supervisor',
      permissoes: [Permissoes.whatsappSupervisor],
      modulo: Modulos.whatsapp,
    ),
    AtalhoModulo(
      id: 'acao_social',
      titulo: 'Ação Social',
      rota: '/home/acao-social',
      permissoes: [Permissoes.acaoSocialVer],
    ),
  ]),
  SecaoAtalhos('ANÁLISE', [
    AtalhoModulo(
      id: 'ideias',
      titulo: 'Ideias',
      rota: '/home/ideias',
      permissoes: [Permissoes.ideiasListar],
    ),
    AtalhoModulo(
      id: 'proposicoes',
      titulo: 'Proposições',
      rota: '/home/proposicoes',
      permissoes: [Permissoes.ideiasListar],
    ),
    AtalhoModulo(
      id: 'projetos_lei',
      titulo: 'Projetos de Lei',
      rota: '/home/projetos-lei',
      permissoes: [Permissoes.projetosListar],
    ),
    AtalhoModulo(
      id: 'legislativo',
      titulo: 'Legislativo',
      rota: '/home/legislativo',
      permissoes: [Permissoes.legislativoVer],
      modulo: Modulos.legislativo,
    ),
    AtalhoModulo(
      id: 'emendas',
      titulo: 'Emendas',
      rota: '/home/emendas',
      permissoes: [Permissoes.emendasListar],
      modulo: Modulos.emendas,
    ),
    AtalhoModulo(
      id: 'financas',
      titulo: 'Finanças',
      rota: '/home/financeiro',
      permissoes: [Permissoes.financasVer],
      modulo: Modulos.financeiro,
    ),
    AtalhoModulo(
      id: 'eleitoral',
      titulo: 'Dados Eleitorais',
      rota: '/home/eleitoral',
      permissoes: [Permissoes.eleitoralVer],
      aba: true,
    ),
  ]),
  SecaoAtalhos('ADMINISTRAÇÃO', [
    AtalhoModulo(
      id: 'usuarios',
      titulo: 'Usuários',
      rota: '/home/usuarios',
      permissoes: [Permissoes.usuariosListar],
    ),
    AtalhoModulo(
      id: 'auditoria',
      titulo: 'Auditoria',
      rota: '/home/auditoria',
      permissoes: [Permissoes.auditoriaVer],
    ),
    AtalhoModulo(
      id: 'configuracoes',
      titulo: 'Configurações',
      rota: '/home/perfil',
      permissoes: [Permissoes.configuracoesVer],
    ),
  ]),
];

/// True quando [a] pode ver o atalho: tem ao menos uma das permissoes E o
/// modulo (se houver) esta habilitado. `*` libera todas as permissoes.
bool atalhoVisivel(
  AtalhoModulo a, {
  required List<String> permissoesDoUsuario,
  required Map<String, bool>? features,
}) {
  final todas = permissoesDoUsuario.contains('*');
  final temPermissao = todas || a.permissoes.any(permissoesDoUsuario.contains);
  if (!temPermissao) return false;
  return a.modulo == null || moduloHabilitado(features, a.modulo!);
}

/// Secoes com apenas os itens visiveis; secoes vazias somem.
List<SecaoAtalhos> secoesVisiveis({
  required List<String> permissoesDoUsuario,
  required Map<String, bool>? features,
  List<SecaoAtalhos> catalogo = catalogoAtalhos,
}) {
  final resultado = <SecaoAtalhos>[];
  for (final s in catalogo) {
    final itens = s.itens
        .where(
          (a) => atalhoVisivel(
            a,
            permissoesDoUsuario: permissoesDoUsuario,
            features: features,
          ),
        )
        .toList();
    if (itens.isNotEmpty) resultado.add(SecaoAtalhos(s.titulo, itens));
  }
  return resultado;
}
