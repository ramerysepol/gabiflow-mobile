import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/modulos.dart';
import '../../../../core/auth/permissoes.dart';
import '../../../../core/network/friendly_error.dart';
import '../../data/models/detalhe_models.dart';
import '../../domain/supervisor_logica.dart';
import '../providers/lista_conversas_provider.dart';
import '../providers/supervisor_providers.dart';
import '../widgets/confirmacao.dart';
import '../widgets/dados_aba.dart';
import '../widgets/encerrar_dialog.dart';
import '../widgets/mensagem_bolha.dart';
import '../widgets/notas_aba.dart';
import '../widgets/supervisor_cores.dart';
import '../widgets/transferir_dialog.dart';

/// Detalhe da conversa para o supervisor: historico em modo leitura, dados e
/// notas. O atendimento em si continua no chat do app.
class SupervisorConversaPage extends ConsumerWidget {
  const SupervisorConversaPage({super.key, required this.conversaId});
  final int conversaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liberado =
        ref.watch(moduloHabilitadoProvider(Modulos.whatsapp)) &&
        ref.watch(temPermissaoProvider(permissaoSupervisor));
    if (!liberado) return const SemPermissao(titulo: 'Conversa');

    final async = ref.watch(detalheConversaProvider(conversaId));
    return async.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Conversa')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Conversa')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(mensagemAmigavel(e)),
              TextButton(
                onPressed: () =>
                    ref.invalidate(detalheConversaProvider(conversaId)),
                child: const Text('Tentar de novo'),
              ),
            ],
          ),
        ),
      ),
      data: (d) => _Corpo(d: d, id: conversaId),
    );
  }
}

class _Corpo extends ConsumerWidget {
  const _Corpo({required this.d, required this.id});
  final DetalheConversa d;
  final int id;

  Future<void> _depois(WidgetRef ref, Future<bool> acao) async {
    if (await acao) {
      ref.invalidate(detalheConversaProvider(id));
      ref.invalidate(listaConversasProvider);
      atualizarPainel(ref);
    }
  }

  Future<bool> _reabrir(BuildContext context, WidgetRef ref) async {
    final ok = await confirmarAcao(
      context,
      titulo: 'Reabrir conversa?',
      texto:
          'A conversa volta para a fila de espera, sem atendente '
          'responsável.',
      rotuloConfirmar: 'Reabrir',
    );
    if (!ok || !context.mounted) return false;
    try {
      await ref
          .read(supervisorDataSourceProvider)
          .acaoIndividual(id, corpoReabrir());
      if (context.mounted) avisar(context, 'Conversa reaberta.');
      return true;
    } catch (e) {
      if (context.mounted) avisarErro(context, e);
      return false;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = d.conversa;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.titulo, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(
                '${rotuloStatus(c.status)} · ${c.atendenteNome ?? 'Sem atendente'}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Abrir no atendimento',
              icon: const Icon(Icons.open_in_new_rounded),
              onPressed: () => context.push('/home/atendimento/chat/$id'),
            ),
            if (podeReabrir(c.status))
              IconButton(
                tooltip: 'Reabrir conversa',
                icon: const Icon(Icons.restart_alt_rounded),
                onPressed: () => _depois(ref, _reabrir(context, ref)),
              ),
            if (!c.encerrada)
              PopupMenuButton<String>(
                onSelected: (v) => _depois(
                  ref,
                  v == 'transferir'
                      ? mostrarTransferir(context, ref, [id])
                      : mostrarEncerrar(context, ref, [id]),
                ),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'transferir', child: Text('Transferir')),
                  PopupMenuItem(value: 'encerrar', child: Text('Encerrar')),
                ],
              ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'Mensagens (${d.mensagens.length})'),
              const Tab(text: 'Dados'),
              Tab(text: 'Notas (${d.notas.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _Mensagens(d: d),
            DadosAba(d: d),
            NotasAba(conversaId: id, notas: d.notas),
          ],
        ),
      ),
    );
  }
}

class _Mensagens extends StatelessWidget {
  const _Mensagens({required this.d});
  final DetalheConversa d;

  @override
  Widget build(BuildContext context) {
    if (d.mensagens.isEmpty) {
      return const Center(child: Text('Sem mensagens.'));
    }
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          color: corAviso(context).withValues(alpha: 0.12),
          child: const Text(
            'Modo leitura. Para responder, use "Abrir no atendimento".',
            style: TextStyle(fontSize: 12),
          ),
        ),
        Expanded(
          child: ListView.builder(
            reverse: true,
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: d.mensagens.length,
            itemBuilder: (_, i) =>
                MensagemBolha(m: d.mensagens[d.mensagens.length - 1 - i]),
          ),
        ),
      ],
    );
  }
}
