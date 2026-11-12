/// Regras que garantem que o envio de WhatsApp em massa atinja exatamente os
/// munícipes que a lista mostra para o mesmo filtro. Lógica pura, com teste.
library;

import '../data/models/constituent_filters.dart';

/// Limite de destinatários aceito pelo servidor em /whatsapp/send-bulk.
const maximoDestinatariosEnvioEmMassa = 1000;

/// Verdadeiro só quando o endpoint legado (filtros: tag, aniversariantes)
/// entende TODOS os filtros ativos exatamente como a lista os aplica.
///
/// É uma lista branca: conta os filtros que o legado sabe aplicar e exige que
/// seja igual ao total de filtros ativos. Qualquer filtro novo, nível de apoio
/// (o legado usa outro vocabulário e ignora o valor em silêncio) ou busca por
/// texto (o legado não ignora acentos) manda o envio pelo caminho de ids.
bool filtroEntendidoPeloEnvioLegado(ConstituentFilters f, {String? busca}) {
  if (busca != null && busca.trim().isNotEmpty) return false;
  if (f.tags.length > 1) return false;
  if (f.avancados.isNotEmpty) return false;
  if (f.linhaSorteio != null) return false;
  if (f.nivelApoio != null) return false;
  final aniv = f.aniversariantes;
  if (aniv != null && aniv != 'hoje' && aniv != 'mes') return false;
  final entendidos = (f.tags.length == 1 ? 1 : 0) + (aniv != null ? 1 : 0);
  return f.quantidadeAtivos == entendidos;
}

/// Quantos destinatários a lista exibe para o filtro atual: no sorteio é 1
/// (o munícipe da linha sorteada); nos demais casos, o total da lista.
int destinatariosEsperados({required int totalLista, required bool sorteio}) =>
    sorteio ? 1 : totalLista;

/// Mensagem de erro se o envio não puder seguir; nulo se estiver coerente.
String? validarContagemEnvio({
  required int esperado,
  required int resolvido,
  int maximo = maximoDestinatariosEnvioEmMassa,
}) {
  if (esperado <= 0) {
    return 'Aguarde a lista carregar antes de enviar.';
  }
  if (resolvido != esperado) {
    return 'A contagem dos destinatários ($resolvido) é diferente do total '
        'da lista ($esperado). Atualize a lista e tente de novo; nada foi enviado.';
  }
  if (resolvido > maximo) {
    return 'O envio em massa pelo app aceita até $maximo munícipes por '
        'campanha e o filtro tem $resolvido. Refine o filtro.';
  }
  return null;
}

/// Como o servidor vai escolher os destinatários (mesmos nomes de
/// `modo_destinatarios` na resposta de /whatsapp/send-bulk).
enum ModoEnvio {
  ids('ids'),
  filtros('filtros'),
  todos('todos');

  const ModoEnvio(this.valor);
  final String valor;
}

/// Decide o modo do envio, ou nulo se o pedido não é seguro (filtro que o
/// legado não entende e sem ids). "todos" só quando não há nenhum critério.
ModoEnvio? modoDoEnvio({
  List<int>? ids,
  required ConstituentFilters filtros,
  String? busca,
}) {
  if (ids != null && ids.isNotEmpty) return ModoEnvio.ids;
  if (!filtroEntendidoPeloEnvioLegado(filtros, busca: busca)) return null;
  final semCriterio = filtros.tags.isEmpty && filtros.aniversariantes == null;
  return semCriterio ? ModoEnvio.todos : ModoEnvio.filtros;
}

/// Parte do corpo do send-bulk que define os destinatários. Lança erro de
/// programação se não houver modo seguro (nunca devolve `filtros: {}`).
Map<String, dynamic> corpoDestinatarios({
  List<int>? ids,
  required ConstituentFilters filtros,
  String? busca,
}) {
  final modo = modoDoEnvio(ids: ids, filtros: filtros, busca: busca);
  switch (modo) {
    case null:
      throw Exception(
        'Envio em massa bloqueado: o filtro não é suportado sem a lista de destinatários.',
      );
    case ModoEnvio.ids:
      return {'ids': ids};
    case ModoEnvio.todos:
      return {'todos': true};
    case ModoEnvio.filtros:
      return {
        'filtros': {
          if (filtros.tag != null) 'tag': filtros.tag,
          if (filtros.aniversariantes != null)
            'aniversariantes': filtros.aniversariantes,
        },
      };
  }
}
