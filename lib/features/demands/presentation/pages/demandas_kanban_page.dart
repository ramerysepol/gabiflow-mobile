import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/network/friendly_error.dart';
import '../../data/models/demanda_model.dart';
import '../../data/models/demanda_vocab.dart';
import '../../domain/kanban_logica.dart';
import '../providers/demanda_painel_providers.dart';
import '../widgets/kanban_aviso_dialog.dart';
import '../widgets/kanban_coluna.dart';

/// Kanban de demandas: uma coluna por status, rolagem horizontal.
class DemandasKanbanPage extends ConsumerWidget {
  const DemandasKanbanPage({super.key});

  Future<void> _mover(
    BuildContext context,
    WidgetRef ref,
    DemandaResumo d,
    String para,
  ) async {
    if (d.status == para) return;
    final msg = ScaffoldMessenger.of(context);
    if (!ref.read(temPermissaoProvider(Permissoes.demandasStatus))) {
      msg.showSnackBar(
        const SnackBar(content: Text('Sem permissão para mudar o status.')),
      );
      return;
    }
    final n = ref.read(kanbanProvider.notifier);
    var avisar = false;
    var mensagem = '';
    var previa = '';
    try {
      previa = await n.previa(d.id, para);
    } catch (_) {
      previa = ''; // sem prévia: move sem oferecer aviso
    }
    if (!context.mounted) return;
    if (deveOferecerAviso(previa: previa, telefone: d.municipe?.telefone)) {
      final r = await mostrarAvisoMunicipe(
        context,
        status: para,
        nomeMunicipe: d.municipe?.nome ?? 'o munícipe',
        previa: previa,
      );
      if (r == null) return;
      avisar = r.avisar;
      mensagem = r.mensagem;
    }
    try {
      await n.mover(d, para, avisar: avisar, mensagem: mensagem);
      msg.showSnackBar(
        SnackBar(content: Text('Movida para ${DemandaVocab.status(para)}.')),
      );
    } catch (e) {
      msg.showSnackBar(SnackBar(content: Text(mensagemAmigavel(e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(kanbanProvider);
    final n = ref.read(kanbanProvider.notifier);
    final largura = MediaQuery.sizeOf(context).width * 0.85;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kanban de demandas'),
        actions: [
          IconButton(
            tooltip: 'Painel',
            icon: const Icon(Icons.insights_rounded),
            onPressed: () => context.push('/home/demands/painel'),
          ),
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: n.carregar,
          ),
        ],
      ),
      body: s.carregando && s.colunas.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : s.erro != null && s.colunas.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(s.erro!),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: n.carregar,
                    child: const Text('Tentar de novo'),
                  ),
                ],
              ),
            )
          : ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(12),
              itemCount: DemandaVocab.statusLista.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final st = DemandaVocab.statusLista[i];
                final itens = s.colunas[st] ?? const <DemandaResumo>[];
                return SizedBox(
                  width: largura,
                  child: KanbanColuna(
                    status: st,
                    itens: itens,
                    total: s.totais[st] ?? itens.length,
                    onAbrir: (d) => context.push('/home/demands/${d.id}'),
                    onMover: (d, para) => _mover(context, ref, d, para),
                    onAtualizar: n.carregar,
                  ),
                );
              },
            ),
    );
  }
}
