import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/auditoria_datasource.dart';
import '../../data/colaboradores_datasource.dart';
import '../../data/usuarios_equipe_datasource.dart';
import '../../domain/auditoria_modelo.dart';
import '../../domain/colaborador_filtros.dart';
import '../../domain/colaborador_modelo.dart';
import '../../domain/usuario_modelo.dart';

final usuariosEquipeDsProvider = Provider<UsuariosEquipeDataSource>(
  (ref) => UsuariosEquipeDataSource(ref.watch(apiClientProvider)),
);
final colaboradoresDsProvider = Provider<ColaboradoresDataSource>(
  (ref) => ColaboradoresDataSource(ref.watch(apiClientProvider)),
);
final auditoriaDsProvider = Provider<AuditoriaDataSource>(
  (ref) => AuditoriaDataSource(ref.watch(apiClientProvider)),
);

// ---- Usuarios ----
final usuariosListaProvider = FutureProvider.autoDispose<List<UsuarioEquipe>>(
  (ref) => ref.watch(usuariosEquipeDsProvider).listar(),
);
final usuariosPapelProvider = StateProvider.autoDispose<String?>((_) => null);
final usuariosBuscaProvider = StateProvider.autoDispose<String>((_) => '');

// ---- Colaboradores ----
final colaboradoresFiltrosProvider =
    StateProvider.autoDispose<FiltrosColaborador>(
      (_) => const FiltrosColaborador(),
    );
final colaboradoresListaProvider =
    FutureProvider.autoDispose<List<Colaborador>>((ref) {
      final f = ref.watch(colaboradoresFiltrosProvider);
      return ref.watch(colaboradoresDsProvider).listar(f.toQuery());
    });
final colaboradoresOpcoesProvider =
    FutureProvider.autoDispose<OpcoesColaboradores>(
      (ref) => ref.watch(colaboradoresDsProvider).opcoes(),
    );

// ---- Auditoria ----
final auditoriaFiltroProvider = StateProvider.autoDispose<FiltroAuditoria>(
  (_) => const FiltroAuditoria(),
);

class AuditoriaEstado {
  final List<LogAuditoria> itens;
  final int total;
  final bool carregando;
  final bool carregandoMais;
  final Object? erro;
  const AuditoriaEstado({
    this.itens = const [],
    this.total = 0,
    this.carregando = true,
    this.carregandoMais = false,
    this.erro,
  });
  bool get temMais => itens.length < total;
}

class AuditoriaNotifier extends StateNotifier<AuditoriaEstado> {
  AuditoriaNotifier(this._ds, this._filtro) : super(const AuditoriaEstado()) {
    recarregar();
  }
  final AuditoriaDataSource _ds;
  final FiltroAuditoria _filtro;
  static const _porPagina = 15;
  int _geracao = 0;

  Future<void> recarregar() async {
    final g = ++_geracao;
    state = AuditoriaEstado(itens: state.itens, total: state.total);
    try {
      final p = await _ds.listar(_filtro, limite: _porPagina);
      if (g != _geracao || !mounted) return;
      state = AuditoriaEstado(
        itens: p.itens,
        total: p.total,
        carregando: false,
      );
    } catch (e) {
      if (g != _geracao || !mounted) return;
      state = AuditoriaEstado(carregando: false, erro: e);
    }
  }

  Future<void> carregarMais() async {
    if (state.carregando || state.carregandoMais || !state.temMais) return;
    final g = _geracao;
    state = AuditoriaEstado(
      itens: state.itens,
      total: state.total,
      carregando: false,
      carregandoMais: true,
    );
    try {
      final p = await _ds.listar(
        _filtro,
        limite: _porPagina,
        deslocamento: state.itens.length,
      );
      if (g != _geracao || !mounted) return;
      state = AuditoriaEstado(
        itens: [...state.itens, ...p.itens],
        total: p.total,
        carregando: false,
      );
    } catch (e) {
      if (g != _geracao || !mounted) return;
      state = AuditoriaEstado(
        itens: state.itens,
        total: state.total,
        carregando: false,
        erro: e,
      );
    }
  }
}

final auditoriaProvider =
    StateNotifierProvider.autoDispose<AuditoriaNotifier, AuditoriaEstado>(
      (ref) => AuditoriaNotifier(
        ref.watch(auditoriaDsProvider),
        ref.watch(auditoriaFiltroProvider),
      ),
    );
