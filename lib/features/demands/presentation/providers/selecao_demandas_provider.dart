import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Estado do modo de seleção da Mesa.
class SelecaoDemandas {
  const SelecaoDemandas({this.ativo = false, this.ids = const {}});
  final bool ativo;
  final Set<int> ids;

  int get total => ids.length;
  bool contem(int id) => ids.contains(id);
}

class SelecaoDemandasNotifier extends StateNotifier<SelecaoDemandas> {
  SelecaoDemandasNotifier() : super(const SelecaoDemandas());

  /// Long press: entra no modo e já marca a demanda.
  void iniciar(int id) => state = SelecaoDemandas(ativo: true, ids: {id});

  void alternar(int id) {
    final novo = {...state.ids};
    if (!novo.add(id)) novo.remove(id);
    state = SelecaoDemandas(ativo: true, ids: novo);
  }

  void selecionarTodas(Iterable<int> ids) =>
      state = SelecaoDemandas(ativo: true, ids: ids.toSet());

  void cancelar() => state = const SelecaoDemandas();
}

final selecaoDemandasProvider =
    StateNotifierProvider<SelecaoDemandasNotifier, SelecaoDemandas>(
      (ref) => SelecaoDemandasNotifier(),
    );
