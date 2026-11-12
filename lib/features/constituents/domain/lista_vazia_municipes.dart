/// Textos e ações da lista de munícipes quando não há resultado. A mensagem
/// depende do que está ativo (aniversário, outros filtros, busca ou base
/// realmente vazia). Lógica pura, coberta por teste.
library;

import '../data/models/constituent_filters.dart';
import 'aniversario_filtro.dart';

class ListaVaziaMunicipes {
  const ListaVaziaMunicipes({
    required this.titulo,
    required this.subtitulo,
    this.mostrarCadastrar = false,
    this.mostrarEscolherData = false,
    this.mostrarAjustar = false,
    this.rotuloLimpar,
  });

  final String titulo;
  final String subtitulo;
  final bool mostrarCadastrar;
  final bool mostrarEscolherData;
  final bool mostrarAjustar;

  /// Nulo = não há o que limpar (base vazia).
  final String? rotuloLimpar;
}

ListaVaziaMunicipes montarListaVazia({
  required ConstituentFilters filtros,
  required String busca,
  required bool podeCriar,
}) {
  final temBusca = busca.trim().isNotEmpty;
  final semFiltro = filtros.vazio;

  if (temFiltroAniversario(filtros)) {
    final outros = semAniversario(filtros).vazio == false || temBusca;
    return ListaVaziaMunicipes(
      titulo: tituloSemAniversariantes(filtros),
      subtitulo: outros
          ? 'Tente outra data ou limpe os demais filtros e a busca.'
          : 'Ninguém do seu cadastro faz aniversário nesse período. '
                'Escolha outra data para ver mais.',
      mostrarEscolherData: true,
      rotuloLimpar: 'Limpar filtros',
    );
  }
  if (!semFiltro) {
    return const ListaVaziaMunicipes(
      titulo: 'Nenhum munícipe corresponde aos filtros',
      subtitulo: 'Ajuste ou limpe os filtros para ver mais munícipes.',
      mostrarAjustar: true,
      rotuloLimpar: 'Limpar filtros',
    );
  }
  if (temBusca) {
    return const ListaVaziaMunicipes(
      titulo: 'Nenhum munícipe encontrado',
      subtitulo: 'Tente buscar por outro nome ou telefone.',
      rotuloLimpar: 'Limpar busca',
    );
  }
  return ListaVaziaMunicipes(
    titulo: 'Nenhum munícipe cadastrado',
    subtitulo: podeCriar
        ? 'Cadastre o primeiro munícipe tocando no botão +'
        : 'Os munícipes cadastrados aparecerão aqui.',
    mostrarCadastrar: podeCriar,
  );
}
