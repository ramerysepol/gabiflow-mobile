import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/modulos.dart';
import '../../../../core/auth/permissoes.dart';
import '../../../../core/network/friendly_error.dart';
import '../../domain/supervisor_logica.dart';
import '../providers/lista_conversas_provider.dart';
import '../providers/supervisor_providers.dart';
import '../widgets/conversa_item.dart';
import '../widgets/conversas_cabecalho.dart';
import '../widgets/encerrar_dialog.dart';
import '../widgets/filtros_sheet.dart';
import '../widgets/massa_barra.dart';
import '../widgets/reatribuir_dialog.dart';
import '../widgets/transferir_dialog.dart';

/// Lista de conversas do supervisor, com filtros, ordenacao do servidor
/// (aguardando > ativas > encerradas, prioridade, mais recentes) e selecao
/// multipla para acoes em massa.
class SupervisorConversasPage extends ConsumerStatefulWidget {
  const SupervisorConversasPage({super.key});
  @override
  ConsumerState<SupervisorConversasPage> createState() => _State();
}

class _State extends ConsumerState<SupervisorConversasPage> {
  final _rolagem = ScrollController();

  @override
  void initState() {
    super.initState();
    _rolagem.addListener(() {
      if (_rolagem.position.extentAfter < 300) {
        ref.read(listaConversasProvider.notifier).carregarMais();
      }
    });
  }

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  Future<void> _filtros() async {
    final atual = ref.read(filtrosConversasProvider);
    final deps =
        ref
            .read(metricasV2Provider)
            .valueOrNull
            ?.departamentos
            .map((d) => d.nome)
            .toList() ??
        const <String>[];
    final novo = await mostrarFiltros(context, atual, deps);
    if (novo != null) ref.read(filtrosConversasProvider.notifier).state = novo;
  }

  Future<void> _depois(Future<bool> acao) async {
    if (await acao) {
      ref.read(selecaoConversasProvider.notifier).cancelar();
      ref.read(listaConversasProvider.notifier).recarregar();
      atualizarPainel(ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    final liberado =
        ref.watch(moduloHabilitadoProvider(Modulos.whatsapp)) &&
        ref.watch(temPermissaoProvider(permissaoSupervisor));
    if (!liberado) return const SemPermissao(titulo: 'Conversas');

    final lista = ref.watch(listaConversasProvider);
    final sel = ref.watch(selecaoConversasProvider);
    final selN = ref.read(selecaoConversasProvider.notifier);

    return PopScope(
      canPop: !sel.ativo,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && sel.ativo) selN.cancelar();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: sel.ativo
              ? IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: selN.cancelar,
                )
              : null,
          title: Text(
            sel.ativo
                ? plural(sel.total, 'selecionada', 'selecionadas')
                : 'Conversas${lista.carregando ? '' : ' (${lista.total})'}',
          ),
          actions: [
            if (sel.ativo)
              IconButton(
                tooltip: 'Selecionar as carregadas',
                icon: const Icon(Icons.select_all),
                onPressed: () => selN.selecionar(lista.itens.map((c) => c.id)),
              )
            else
              IconButton(
                tooltip: 'Reatribuir fila',
                icon: const Icon(Icons.shuffle_rounded),
                onPressed: () => mostrarReatribuir(context, ref),
              ),
          ],
        ),
        bottomNavigationBar: sel.ativo
            ? MassaBarra(
                total: sel.total,
                aoTransferir: () =>
                    _depois(mostrarTransferir(context, ref, sel.ids.toList())),
                aoEncerrar: () =>
                    _depois(mostrarEncerrar(context, ref, sel.ids.toList())),
              )
            : null,
        body: Column(
          children: [
            ConversasCabecalho(aoAbrirFiltros: _filtros),
            Expanded(child: _corpo(lista, sel, selN)),
          ],
        ),
      ),
    );
  }

  Widget _corpo(
    ListaConversasState lista,
    SelecaoConversas sel,
    SelecaoConversasNotifier selN,
  ) {
    if (lista.carregando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (lista.erro != null && lista.itens.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(mensagemAmigavel(lista.erro!)),
            TextButton(
              onPressed: () =>
                  ref.read(listaConversasProvider.notifier).recarregar(),
              child: const Text('Tentar de novo'),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref
          .read(listaConversasProvider.notifier)
          .recarregar(silencioso: true),
      child: lista.itens.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 120),
                Center(child: Text('Nenhuma conversa com esses filtros.')),
              ],
            )
          : ListView.separated(
              controller: _rolagem,
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: lista.itens.length + 1,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                if (i == lista.itens.length) {
                  return lista.carregandoMais
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      : const SizedBox(height: 24);
                }
                final c = lista.itens[i];
                return ConversaItem(
                  c: c,
                  selecionando: sel.ativo,
                  selecionada: sel.ids.contains(c.id),
                  aoSegurar: () =>
                      sel.ativo ? selN.alternar(c.id) : selN.iniciar(c.id),
                  aoTocar: () => sel.ativo
                      ? selN.alternar(c.id)
                      : context.push(
                          '/home/whatsapp-supervisor/conversas/${c.id}',
                        ),
                );
              },
            ),
    );
  }
}
