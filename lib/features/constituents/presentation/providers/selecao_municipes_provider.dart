import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Modo de seleção da lista de munícipes: o modo pode estar ligado sem
/// nenhum item marcado (quem entra pelo chip "WhatsApp" começa assim).
class SelecaoMunicipes {
  const SelecaoMunicipes({this.ligado = false, this.ids = const {}});

  final bool ligado;
  final Set<String> ids;
}

class SelecaoMunicipesNotifier extends StateNotifier<SelecaoMunicipes> {
  SelecaoMunicipesNotifier() : super(const SelecaoMunicipes());

  void ligar() => state = SelecaoMunicipes(ligado: true, ids: state.ids);

  void sair() => state = const SelecaoMunicipes();

  /// Marca/desmarca; o toque longo liga o modo se ainda não estiver ligado.
  void alternar(String id) {
    final novo = {...state.ids};
    if (!novo.remove(id)) novo.add(id);
    state = SelecaoMunicipes(ligado: true, ids: novo);
  }

  void selecionar(Iterable<String> ids) =>
      state = SelecaoMunicipes(ligado: true, ids: {...state.ids, ...ids});

  /// Desmarca tudo, mas continua no modo de seleção.
  void limpar() => state = const SelecaoMunicipes(ligado: true);
}

final selecaoMunicipesProvider =
    StateNotifierProvider.autoDispose<
      SelecaoMunicipesNotifier,
      SelecaoMunicipes
    >((ref) => SelecaoMunicipesNotifier());
