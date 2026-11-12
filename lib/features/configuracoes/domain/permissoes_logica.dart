import 'permissoes_tipos.dart';

/// Estado de marcação de um grupo.
enum EstadoGrupo { nenhuma, algumas, todas }

/// Resumo de um grupo para a tela (quantas ativas / total).
class ResumoGrupo {
  const ResumoGrupo(this.grupo, this.ativas, this.estado);
  final GrupoPermissoes grupo;
  final int ativas;
  final EstadoGrupo estado;
  int get total => grupo.itens.length;
}

/// Agrupa as permissões ativas por módulo, na ordem do painel web.
List<ResumoGrupo> resumirGrupos(
  List<GrupoPermissoes> grupos,
  Set<String> ativas,
) {
  return [
    for (final g in grupos)
      () {
        final n = g.itens.where((i) => ativas.contains(i.id)).length;
        final estado = n == 0
            ? EstadoGrupo.nenhuma
            : (n == g.itens.length ? EstadoGrupo.todas : EstadoGrupo.algumas);
        return ResumoGrupo(g, n, estado);
      }(),
  ];
}

/// Liga/desliga todas as permissões de um grupo, preservando as que o app
/// não exibe (ex.: chaves novas do servidor fora da lista).
Set<String> alternarGrupo(Set<String> ativas, GrupoPermissoes g, bool ligar) {
  final novo = {...ativas};
  final ids = g.itens.map((i) => i.id);
  ligar ? novo.addAll(ids) : novo.removeAll(ids);
  return novo;
}

/// Diferença entre o que veio do servidor e o que está na tela.
class DiffPermissoes {
  const DiffPermissoes(this.adicionadas, this.removidas);
  final List<String> adicionadas;
  final List<String> removidas;
  bool get vazio => adicionadas.isEmpty && removidas.isEmpty;
  int get total => adicionadas.length + removidas.length;
}

DiffPermissoes diffPermissoes(Set<String> original, Set<String> atual) {
  final add = atual.difference(original).toList()..sort();
  final rem = original.difference(atual).toList()..sort();
  return DiffPermissoes(add, rem);
}

/// Rótulo amigável de uma chave (cai na própria chave se não estiver na lista).
String rotuloDaPermissao(List<GrupoPermissoes> grupos, String id) {
  for (final g in grupos) {
    for (final i in g.itens) {
      if (i.id == id) return i.rotulo;
    }
  }
  return id;
}

/// Chaves que dão acesso a esta tela; perdê-las tranca o usuário para fora.
const chavesDaTelaSeguranca = ['users:edit', 'settings:security'];

/// Devolve a mensagem de bloqueio se salvar tiraria de SI MESMO o acesso à
/// tela de Segurança; nulo se estiver liberado.
///
/// [novas] é a lista que ficaria valendo para o usuário logado (permissões do
/// papel, ou as personalizadas quando houver). [vazioUsaPapel] indica que lista
/// vazia significa "voltar ao papel" (caso de permissões personalizadas).
String? travaAutoBloqueio({
  required Set<String> novas,
  required Set<String> doPapel,
  bool vazioUsaPapel = false,
}) {
  final efetivas = (vazioUsaPapel && novas.isEmpty) ? doPapel : novas;
  if (efetivas.contains('*')) return null;
  for (final c in chavesDaTelaSeguranca) {
    if (!efetivas.contains(c)) {
      final r = c == 'users:edit' ? 'Editar Usuários' : 'Gerenciar Segurança';
      return 'Você ficaria sem a permissão "$r" e perderia o acesso a esta '
          'tela. Mantenha-a marcada.';
    }
  }
  return null;
}

/// Mensagem de bloqueio se algum dos papéis a salvar ficaria SEM nenhuma
/// permissão; nulo se tudo certo.
///
/// O servidor trata lista vazia como "usar o padrão do sistema", então salvar
/// `[]` não revoga nada (o papel voltaria às permissões padrão).
String? papeisSemPermissao(
  Map<String, Set<String>> editado,
  Iterable<String> aSalvar,
) {
  final vazios = [
    for (final papel in aSalvar)
      if ((editado[papel] ?? const <String>{}).isEmpty) rotuloDoPapel(papel),
  ];
  if (vazios.isEmpty) return null;
  return 'O papel ${vazios.join(', ')} ficaria sem nenhuma permissão, e o '
      'servidor trata lista vazia como "usar o padrão do sistema" (nada seria '
      'revogado). Mantenha ao menos uma permissão marcada.';
}

/// O papel administrador não pode perder `users:edit` nem `settings:security`
/// (o servidor responde 409). Nulo = liberado.
String? travaPapelAdmin(Set<String> novas) {
  if (novas.contains('*')) return null;
  final falta = [
    if (!novas.contains('users:edit')) 'Editar Usuários',
    if (!novas.contains('settings:security')) 'Gerenciar Segurança',
  ];
  if (falta.isEmpty) return null;
  return 'O papel Administrador não pode ficar sem ${falta.join(' e ')}. '
      'Mantenha-${falta.length > 1 ? 'as' : 'a'} marcada${falta.length > 1 ? 's' : ''}.';
}
