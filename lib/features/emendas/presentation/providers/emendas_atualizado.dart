import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../demands/presentation/providers/emenda_demanda_providers.dart';
import 'destinacao_detalhe_provider.dart';
import 'destinacoes_lista_provider.dart';
import 'emendas_providers.dart';
import 'envelopes_providers.dart';

/// Recarrega tudo que depende de destinações/emendas depois de uma escrita:
/// Mesa (Kanban/lista), detalhes, lista e detalhe de envelopes, KPIs, mapa,
/// radar, opções e as destinações exibidas na demanda. Um único ponto para
/// todas as telas que gravam (antes cada uma invalidava só o seu pedaço).
void emendasAtualizado(WidgetRef ref) => _atualizar(
  ref.invalidate,
  ref.exists(destinacoesListaProvider)
      ? ref.read(destinacoesListaProvider.notifier)
      : null,
);

/// Igual a [emendasAtualizado], para quando só há o container (depois de a
/// tela ter sido fechada).
void emendasAtualizadoNoContainer(ProviderContainer c) => _atualizar(
  c.invalidate,
  c.exists(destinacoesListaProvider)
      ? c.read(destinacoesListaProvider.notifier)
      : null,
);

/// Nova atualização depois de alguns segundos: usada quando o servidor
/// continua trabalhando numa operação longa (502/504/524). Sobrevive ao
/// fechamento da tela que a pediu.
void emendasAtualizadoDepois(
  BuildContext context, {
  Duration atraso = const Duration(seconds: 8),
}) {
  final container = ProviderScope.containerOf(context, listen: false);
  Timer(atraso, () => emendasAtualizadoNoContainer(container));
}

void _atualizar(
  void Function(ProviderOrFamily) invalidar,
  DestinacoesNotifier? mesa,
) {
  // A Mesa tem estado próprio (filtros, modo): recarrega no lugar, em vez de
  // invalidar, para não perder os filtros nem deixar o notifier sem iniciar.
  mesa?.recarregar(silencioso: true);
  invalidar(destinacaoDetalheProvider);
  invalidar(listaEmendasProvider);
  invalidar(emendaDetalheProvider);
  invalidar(kpisEmendasProvider);
  invalidar(mapaEmendasProvider);
  invalidar(radarEmendasProvider);
  invalidar(opcoesEmendasProvider);
  invalidar(destinacoesDaDemandaProvider);
}
