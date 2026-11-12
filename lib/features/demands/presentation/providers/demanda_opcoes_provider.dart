import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/models/demanda_extras.dart';
import '../../data/models/demanda_model.dart';
import '../../domain/opcoes_logica.dart';
import 'demanda_providers.dart';

/// Opções dos seletores (órgãos, especialidades, responsáveis...). Além da
/// carga inicial, aceita atualização local imediata (item recém-cadastrado ou
/// renomeado aparece em todas as telas sem esperar a rede) seguida de uma
/// releitura silenciosa, sem passar por "carregando".
class DemandaOpcoesNotifier extends AsyncNotifier<DemandaOpcoes> {
  @override
  Future<DemandaOpcoes> build() =>
      ref.watch(demandaDataSourceProvider).opcoes();

  void aplicar(DemandaOpcoes Function(DemandaOpcoes atual) mudar) {
    final atual = state.valueOrNull;
    if (atual != null) state = AsyncData(mudar(atual));
    unawaited(_releitura());
  }

  Future<void> _releitura() async {
    try {
      final novo = await ref.read(demandaDataSourceProvider).opcoes();
      state = AsyncData(novo);
    } catch (_) {
      // mantém a lista local já atualizada
    }
  }

  void registrarResponsavel(DemandaPessoa p) =>
      aplicar((o) => comResponsavel(o, p));
}

final demandaOpcoesProvider =
    AsyncNotifierProvider<DemandaOpcoesNotifier, DemandaOpcoes>(
      DemandaOpcoesNotifier.new,
    );

/// Chaves cadastradas nesta sessão, por tipo de seletor ('especialidade',
/// 'orgao', 'responsavel'): aparecem no grupo "Cadastradas agora".
final cadastradasAgoraProvider = StateProvider.family<List<String>, String>(
  (ref, tipo) => const [],
);

final podeEditarCadastrosProvider = Provider<bool>(
  (ref) => podeEditarCadastros(ref.watch(permissoesProvider)),
);
