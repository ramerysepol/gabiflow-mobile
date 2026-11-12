import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/acesso_rapido_selecao.dart';
import '../../domain/atalhos_modulos.dart';

/// Escolha salva. `ids == null` = nunca configurou (vale o padrao).
class EscolhaAcessoRapido {
  const EscolhaAcessoRapido({this.carregado = false, this.ids});
  final bool carregado;
  final List<String>? ids;
}

/// Chave por gabinete + usuario; nula sem sessao. Por ser por usuario, nao
/// precisa ser apagada no logout nem aparece para outra pessoa no aparelho.
final chaveAcessoRapidoProvider = Provider<String?>((ref) {
  final u = ref.watch(authProvider.select((s) => s.user));
  if (u == null) return null;
  return chaveAcessoRapido(gabinete: u.tenant ?? u.tenantId, usuarioId: u.id);
});

/// Guardada so no aparelho: o servidor (/api/settings/appearance) filtra
/// campos desconhecidos de `appearance`, entao nao ha sincronizacao.
class AcessoRapidoNotifier extends StateNotifier<EscolhaAcessoRapido> {
  AcessoRapidoNotifier(this._chave)
    : super(EscolhaAcessoRapido(carregado: _chave == null)) {
    if (_chave != null) unawaited(_carregar());
  }

  final String? _chave;

  Future<void> _carregar() async {
    List<String>? ids;
    try {
      final p = await SharedPreferences.getInstance();
      ids = lerIdsSalvos(p.getString(_chave!));
    } catch (_) {}
    if (mounted) state = EscolhaAcessoRapido(carregado: true, ids: ids);
  }

  /// Grava [ids] (`null` = restaurar padrao).
  Future<void> salvar(List<String>? ids) async {
    state = EscolhaAcessoRapido(carregado: true, ids: ids);
    final chave = _chave;
    if (chave == null) return;
    try {
      final p = await SharedPreferences.getInstance();
      if (ids == null) {
        await p.remove(chave);
      } else {
        await p.setString(chave, codificarIds(ids));
      }
    } catch (_) {}
  }
}

final acessoRapidoProvider =
    StateNotifierProvider<AcessoRapidoNotifier, EscolhaAcessoRapido>(
      (ref) => AcessoRapidoNotifier(ref.watch(chaveAcessoRapidoProvider)),
    );

/// Catalogo (acoes + modulos) que o usuario pode abrir.
final secoesAcessoRapidoProvider = Provider<List<SecaoAtalhos>>((ref) {
  final permissoes = ref.watch(permissoesProvider);
  final features = ref.watch(authProvider.select((s) => s.user?.features));
  return secoesAcessoRapido(
    permissoesDoUsuario: permissoes,
    features: features,
  );
});

/// Modulos (menu do Inicio) que o usuario pode abrir.
final secoesModulosProvider = Provider<List<SecaoAtalhos>>((ref) {
  final permissoes = ref.watch(permissoesProvider);
  final features = ref.watch(authProvider.select((s) => s.user?.features));
  return secoesVisiveis(permissoesDoUsuario: permissoes, features: features);
});
