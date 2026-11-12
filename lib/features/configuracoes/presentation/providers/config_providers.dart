import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/seguranca_repositorio.dart';
import '../../domain/etiqueta_modelo.dart';
import '../../domain/papeis_carregados.dart';
import '../../domain/qrcode_modelos.dart';
import '../../domain/regimento_modelos.dart';

final papeisProvider = FutureProvider.autoDispose<PapeisCarregados>(
  (ref) => ref.watch(segurancaRepositorioProvider).carregarPapeis(),
);

/// A aba Papéis tem edições não salvas (a página avisa antes de sair).
final papeisPendentesProvider = StateProvider.autoDispose<bool>((_) => false);

final usuariosPermissoesProvider =
    FutureProvider.autoDispose<List<UsuarioPermissoes>>(
      (ref) => ref.watch(segurancaRepositorioProvider).listarUsuarios(),
    );

final regimentosProvider = FutureProvider.autoDispose<List<DocumentoRegimento>>(
  (ref) => ref.watch(regimentosRepositorioProvider).listar(),
);

final modelosEtiquetaProvider =
    FutureProvider.autoDispose<List<ModeloEtiqueta>>(
      (ref) => ref.watch(etiquetasRepositorioProvider).listar(),
    );

final qrcodesProvider = FutureProvider.autoDispose<List<QrcodeEvento>>(
  (ref) => ref.watch(qrcodeRepositorioProvider).listar(),
);

final templatesMetaProvider = FutureProvider.autoDispose<List<TemplateMeta>>(
  (ref) => ref.watch(qrcodeRepositorioProvider).templatesMeta(),
);
