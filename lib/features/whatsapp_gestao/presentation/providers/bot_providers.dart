import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/bot_datasource.dart';
import '../../data/gestao_http.dart';

final botDataSourceProvider = Provider<BotDataSource>(
  (ref) => BotDataSource(GestaoHttp(ref.watch(apiClientProvider))),
);

final botLeituraProvider = FutureProvider.autoDispose<LeituraBot>(
  (ref) => ref.watch(botDataSourceProvider).ler(),
);

final botResumoProvider = FutureProvider.autoDispose<ResumoBot>(
  (ref) => ref.watch(botDataSourceProvider).resumo(),
);
