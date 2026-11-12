import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../domain/filtros_destinacao.dart';
import '../providers/destinacoes_lista_provider.dart';
import '../providers/emendas_atualizado.dart';
import '../providers/emendas_providers.dart';
import '../widgets/emendas_comuns.dart';
import '../widgets/mesa_barra.dart';
import '../widgets/mesa_contadores.dart';
import '../widgets/mesa_filtros_sheet.dart';
import '../widgets/mesa_kanban.dart';
import '../widgets/mesa_lista.dart';
import '../widgets/sheet_mudar_status.dart';
import '../../data/models/destinacao_modelos.dart';
import '../../data/models/painel_modelos.dart';

/// Mesa de destinações: contadores, busca, Kanban | Lista e filtros.
class DestinacoesMesaPage extends ConsumerStatefulWidget {
  const DestinacoesMesaPage({super.key, this.consulta = const {}});

  /// Filtros iniciais vindos da rota (?status=&area=&ano=&municipioIbge=...).
  final Map<String, String> consulta;

  @override
  ConsumerState<DestinacoesMesaPage> createState() => _State();
}

class _State extends ConsumerState<DestinacoesMesaPage> {
  final _busca = TextEditingController();
  final _rolagem = ScrollController();

  @override
  void initState() {
    super.initState();
    final inicial = FiltrosDestinacao.deQuery(widget.consulta);
    _busca.text = inicial.busca;
    // Link vindo de um contador/gráfico filtra a lista; sem filtro abre o Kanban.
    final comFiltro = inicial.ativos > 0;
    Future.microtask(() {
      if (!mounted) return;
      final n = ref.read(destinacoesListaProvider.notifier);
      if (comFiltro) n.definirModoKanbanSemCarregar(false);
      n.iniciar(inicial);
    });
    _rolagem.addListener(() {
      if (_rolagem.hasClients &&
          _rolagem.position.pixels >= _rolagem.position.maxScrollExtent - 240) {
        ref.read(destinacoesListaProvider.notifier).carregarMais();
      }
    });
  }

  @override
  void dispose() {
    _busca.dispose();
    _rolagem.dispose();
    super.dispose();
  }

  Future<void> _filtrar() async {
    final estado = ref.read(destinacoesListaProvider);
    OpcoesEmendas opcoes;
    try {
      opcoes = await ref.read(opcoesEmendasProvider.future);
    } catch (_) {
      opcoes = const OpcoesEmendas();
    }
    if (!mounted) return;
    final novo = await mostrarFiltrosDestinacao(
      context,
      atual: estado.filtros,
      opcoes: opcoes,
    );
    if (novo != null && mounted) {
      ref.read(destinacoesListaProvider.notifier).aplicar(novo);
    }
  }

  Future<void> _mover(DestinacaoResumo d, String? destino) async {
    final r = await mostrarSheetMudarStatus(
      context,
      destinacao: d,
      statusInicial: destino,
    );
    if (r != null && mounted) {
      avisar(context, r.aviso ?? 'Status atualizado');
      emendasAtualizado(ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.emendasListar))) {
      return const SemPermissao(titulo: 'Destinações');
    }
    final s = ref.watch(destinacoesListaProvider);
    final n = ref.read(destinacoesListaProvider.notifier);
    final podeEditar = ref.watch(
      temPermissaoProvider(Permissoes.emendasEditar),
    );
    final podeCriar = ref.watch(temPermissaoProvider(Permissoes.emendasCriar));
    final aoMover = podeEditar ? _mover : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Destinações'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${s.total} ${s.total == 1 ? 'destinação' : 'destinações'}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: podeCriar
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/home/emendas/destinacoes/nova'),
              icon: const Icon(Icons.add),
              label: const Text('Nova destinação'),
            )
          : null,
      body: Column(
        children: [
          const SizedBox(height: 8),
          MesaContadores(
            contadores: s.contadores,
            ativos: s.filtros.status,
            carregando: s.carregando,
            aoAlternar: n.alternarStatus,
          ),
          const SizedBox(height: 8),
          MesaBarra(
            controlador: _busca,
            aoBuscar: (t) {
              setState(() {});
              n.buscar(t);
            },
            kanban: s.kanban,
            aoAlterarModo: n.definirModoKanban,
            ordem: s.filtros.ordem,
            aoOrdenar: (o) => n.aplicar(s.filtros.copyWith(ordem: o)),
            filtrosAtivos: s.filtros.ativos,
            aoFiltrar: _filtrar,
          ),
          Expanded(child: _corpo(s, n, aoMover, podeCriar)),
        ],
      ),
    );
  }

  Widget _corpo(
    DestinacoesState s,
    DestinacoesNotifier n,
    void Function(DestinacaoResumo, String?)? aoMover,
    bool podeCriar,
  ) {
    if (s.carregando && s.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (s.erro != null && s.items.isEmpty) {
      return EstadoErroEmenda(mensagem: s.erro!, aoTentar: n.recarregar);
    }
    if (s.items.isEmpty) {
      final filtrando = s.filtros.ativos > 0 || s.filtros.busca.isNotEmpty;
      return RefreshIndicator(
        onRefresh: () => n.recarregar(silencioso: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(32),
          children: [
            const SizedBox(height: 40),
            Icon(
              Icons.volunteer_activism_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              filtrando
                  ? 'Nenhuma destinação com esses filtros'
                  : 'Nenhuma destinação ainda',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              filtrando
                  ? 'Ajuste a busca ou limpe os filtros.'
                  : 'Uma destinação é cada indicação concreta: beneficiário, objeto e valor.',
              textAlign: TextAlign.center,
            ),
            if (filtrando)
              TextButton(
                onPressed: () {
                  _busca.clear();
                  n.aplicar(s.filtros.limpos());
                },
                child: const Text('Limpar filtros'),
              ),
          ],
        ),
      );
    }
    final conteudo = s.kanban
        ? MesaKanban(
            itens: s.items,
            contadores: s.contadores,
            aoMover: aoMover,
            totaisColuna: s.totaisColuna,
            colunasCarregando: s.colunasCarregando,
            aoCarregarMais: n.carregarMaisColuna,
          )
        : MesaLista(
            itens: s.items,
            total: s.total,
            controlador: _rolagem,
            carregandoMais: s.carregandoMais,
            aoMover: aoMover == null ? null : (d) => aoMover(d, null),
          );
    if (s.kanban) return conteudo;
    return RefreshIndicator(
      onRefresh: () => n.recarregar(silencioso: true),
      child: conteudo,
    );
  }
}
