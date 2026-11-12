import 'papeis_carregados.dart';

/// Uma permissão da lista do painel (chave `modulo:acao` + rótulo em português).
class ItemPermissao {
  const ItemPermissao(this.id, this.rotulo);
  final String id;
  final String rotulo;
}

/// Grupo de permissões exibido junto (mesmos nomes do painel web).
class GrupoPermissoes {
  const GrupoPermissoes(this.nome, this.itens);
  final String nome;
  final List<ItemPermissao> itens;
}

/// Papel do sistema (mesmas chaves, rótulos e descrições da web).
class PapelSistema {
  const PapelSistema(this.id, this.rotulo, this.descricao);
  final String id;
  final String rotulo;
  final String descricao;
}

const List<PapelSistema> papeisSistema = [
  PapelSistema(
    'admin',
    'Administrador',
    'Acesso completo a todas as funcionalidades do sistema',
  ),
  PapelSistema(
    'gestor',
    'Gestor/Parlamentar',
    'Parlamentar ou gestor principal com acesso a maioria das funcionalidades',
  ),
  PapelSistema(
    'assessor',
    'Assessor',
    'Assessor parlamentar com acesso a constituintes, demandas e agenda',
  ),
  PapelSistema(
    'secretaria',
    'Secretária',
    'Secretária do gabinete com acesso limitado a documentos e agenda',
  ),
  PapelSistema(
    'visitante',
    'Visitante',
    'Acesso de leitura limitado para visitantes',
  ),
  PapelSistema(
    'user',
    'Usuário',
    'Usuário comum com acesso básico ao sistema (papel não usado atualmente)',
  ),
];

String rotuloDoPapel(String id) {
  final real = aliasesConhecidos[id.toLowerCase()] ?? id;
  for (final p in papeisSistema) {
    if (p.id == real) return p.rotulo;
  }
  return id;
}
