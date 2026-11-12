import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../widgets/aba_emendas_terceiros.dart';
import '../widgets/aba_monitorados.dart';

/// Monitorados: "Parlamentares e temas" e "Emendas para a base"
/// (`?aba=emendas` abre a segunda).
class MonitoradosPage extends ConsumerWidget {
  const MonitoradosPage({super.key, this.abaEmendas = false});
  final bool abaEmendas;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(Permissoes.legislativoVer))) {
      return const SemPermissao(titulo: 'Monitorados');
    }
    return DefaultTabController(
      length: 2,
      initialIndex: abaEmendas ? 1 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Monitorados'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Parlamentares e temas'),
              Tab(text: 'Emendas para a base'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [AbaMonitorados(), AbaEmendasTerceiros()],
        ),
      ),
    );
  }
}
