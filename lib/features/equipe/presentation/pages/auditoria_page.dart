import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/auditoria_modelo.dart';
import '../../domain/permissoes_equipe.dart';
import '../providers/equipe_providers.dart';
import '../widgets/auditoria_detalhe_sheet.dart';
import '../widgets/auditoria_filtros_sheet.dart';
import '../widgets/auditoria_item.dart';
import '../widgets/equipe_comuns.dart';

/// Logs de auditoria (paridade com /dashboard/audit): lista paginada com
/// filtros e detalhe. Mesma regra da web: papel admin/gestor/assessor.
class AuditoriaPage extends ConsumerStatefulWidget {
  const AuditoriaPage({super.key});

  @override
  ConsumerState<AuditoriaPage> createState() => _State();
}

class _State extends ConsumerState<AuditoriaPage> {
  final _rolagem = ScrollController();
  final _usuario = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _rolagem.addListener(() {
      if (_rolagem.position.extentAfter < 300) {
        ref.read(auditoriaProvider.notifier).carregarMais();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _rolagem.dispose();
    _usuario.dispose();
    super.dispose();
  }

  void _mudar(FiltroAuditoria f) =>
      ref.read(auditoriaFiltroProvider.notifier).state = f;

  @override
  Widget build(BuildContext context) {
    final papel = ref.watch(authProvider).user?.role;
    final tem = ref.watch(temPermissaoProvider(PermissoesEquipe.auditoriaVer));
    if (!podeVerAuditoria(papel: papel, temPermissao: tem)) {
      return const SemPermissao(titulo: 'Auditoria');
    }
    final filtro = ref.watch(auditoriaFiltroProvider);
    final est = ref.watch(auditoriaProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Auditoria'),
        actions: [
          IconButton(
            tooltip: 'Filtros',
            icon: Badge(
              isLabelVisible: filtro.ativos > 0,
              label: Text('${filtro.ativos}'),
              child: const Icon(Icons.tune_rounded),
            ),
            onPressed: () async {
              final f = await abrirFiltrosAuditoria(context, filtro, est.itens);
              if (f != null) _mudar(f);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _usuario,
              decoration: InputDecoration(
                hintText: 'Buscar por usuário (nome ou e-mail)',
                prefixIcon: const Icon(Icons.person_search_outlined),
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: filtro.usuario.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _usuario.clear();
                          _mudar(filtro.copyWith(usuario: ''));
                        },
                      ),
              ),
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 500), () {
                  _mudar(
                    ref.read(auditoriaFiltroProvider).copyWith(usuario: v),
                  );
                });
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(auditoriaProvider.notifier).recarregar(),
              child: _corpo(est),
            ),
          ),
        ],
      ),
    );
  }

  Widget _corpo(AuditoriaEstado est) {
    if (est.carregando && est.itens.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (est.erro != null && est.itens.isEmpty) {
      return EstadoErro(
        erro: est.erro!,
        onTentar: () => ref.read(auditoriaProvider.notifier).recarregar(),
      );
    }
    if (est.itens.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 80),
          EstadoVazio(
            icone: Icons.fact_check_outlined,
            texto: 'Nenhum registro de auditoria encontrado.',
          ),
        ],
      );
    }
    return ListView.separated(
      controller: _rolagem,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: est.itens.length + 1,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        if (i == est.itens.length) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: est.carregandoMais
                  ? const CircularProgressIndicator()
                  : est.erro != null
                  ? TextButton(
                      onPressed: () =>
                          ref.read(auditoriaProvider.notifier).carregarMais(),
                      child: Text('${erroEquipe(est.erro!)} Tentar de novo'),
                    )
                  : Text('${est.itens.length} de ${est.total} registros'),
            ),
          );
        }
        final log = est.itens[i];
        return AuditoriaItem(
          log: log,
          onTap: () => abrirAuditoriaDetalhe(context, log),
        );
      },
    );
  }
}
