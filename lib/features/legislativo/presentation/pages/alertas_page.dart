import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/datasources/legislativo_http.dart';
import '../../data/models/alerta_painel_model.dart';
import '../../data/models/filtros.dart';
import '../../domain/rotas_legislativo.dart';
import '../../domain/vocabulario.dart';
import '../providers/sessoes_alertas_providers.dart';
import '../widgets/alerta_tile.dart';
import '../widgets/estados_legislativo.dart';

/// Alertas: filtros lido/nao lido e por tipo, toque marca como lido e navega.
class AlertasPage extends ConsumerStatefulWidget {
  const AlertasPage({super.key, this.filtrosIniciais = const AlertaFiltros()});
  final AlertaFiltros filtrosIniciais;

  @override
  ConsumerState<AlertasPage> createState() => _AlertasPageState();
}

class _AlertasPageState extends ConsumerState<AlertasPage> {
  late final AlertaFiltros _inicial = widget.filtrosIniciais;
  final _rolagem = ScrollController();
  bool _lendoTodos = false;

  ListaAlertasNotifier get _n =>
      ref.read(listaAlertasProvider(_inicial).notifier);

  @override
  void initState() {
    super.initState();
    _rolagem.addListener(() {
      if (_rolagem.position.pixels >= _rolagem.position.maxScrollExtent - 300) {
        _n.carregarMais();
      }
    });
  }

  @override
  void dispose() {
    _rolagem.dispose();
    super.dispose();
  }

  void _aviso(String t) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
    }
  }

  Future<void> _marcar(Alerta a) async {
    try {
      await _n.marcarLido(a, true);
    } catch (e) {
      _aviso(mensagemDeErro(e));
    }
  }

  Future<void> _abrir(Alerta a) async {
    final destino = rotaDoAlerta(
      urlInterna: a.urlInterna,
      proposicaoId: a.proposicaoId,
      sessaoId: a.sessaoId,
    );
    if (!a.lido) _marcar(a);
    if (destino != null && mounted) context.push(destino);
  }

  Future<void> _lerTodos() async {
    setState(() => _lendoTodos = true);
    try {
      final n = await _n.lerTodos();
      _aviso(
        n > 0
            ? '${n == 1 ? '1 alerta marcado' : '$n alertas marcados'} como lido${n == 1 ? '' : 's'}'
            : 'Todos os alertas estão lidos',
      );
    } catch (e) {
      _aviso(mensagemDeErro(e));
    }
    if (mounted) setState(() => _lendoTodos = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.legislativoVer))) {
      return const SemPermissao(titulo: 'Alertas');
    }
    final s = ref.watch(listaAlertasProvider(_inicial));
    final temNaoLido = s.naoLidos > 0 || s.items.any((a) => !a.lido);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alertas'),
        actions: [
          IconButton(
            tooltip: 'Marcar todos como lidos',
            onPressed: (_lendoTodos || !temNaoLido) ? null : _lerTodos,
            icon: _lendoTodos
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.done_all_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          _Filtros(filtros: s.filtros, onMudar: _n.aplicar),
          if (!s.carregando && s.erro == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${s.total} alerta${s.total == 1 ? '' : 's'} · ${s.naoLidos} não lido${s.naoLidos == 1 ? '' : 's'}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            ),
          Expanded(child: _corpo(s)),
        ],
      ),
    );
  }

  Widget _corpo(ListaAlertasState s) {
    if (s.carregando && s.items.isEmpty) {
      return const CarregandoLegislativo(altura: 80);
    }
    if (s.erro != null) {
      return ErroLegislativoView(mensagem: s.erro!, onTentar: _n.recarregar);
    }
    if (s.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _n.recarregar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            VazioLegislativo(
              icone: Icons.notifications_none_rounded,
              titulo: s.filtros.lido == FiltroLido.naoLidos
                  ? 'Nenhum alerta pendente'
                  : 'Nenhum alerta',
              descricao:
                  'Você será avisado quando uma proposição tramitar, entrar em pauta ou for votada.',
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _n.recarregar,
      child: ListView.separated(
        controller: _rolagem,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: s.items.length + 1,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, i) {
          if (i == s.items.length) {
            return s.carregandoMais
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : const SizedBox(height: 24);
          }
          final a = s.items[i];
          return AlertaTile(
            alerta: a,
            onAbrir: () => _abrir(a),
            onMarcar: () => _marcar(a),
          );
        },
      ),
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros({required this.filtros, required this.onMudar});
  final AlertaFiltros filtros;
  final ValueChanged<AlertaFiltros> onMudar;

  @override
  Widget build(BuildContext context) {
    const rotulos = {
      FiltroLido.todos: 'Todos',
      FiltroLido.naoLidos: 'Não lidos',
      FiltroLido.lidos: 'Lidos',
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          for (final e in rotulos.entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(e.value),
                selected: filtros.lido == e.key,
                onSelected: (_) =>
                    onMudar(AlertaFiltros(lido: e.key, tipo: filtros.tipo)),
              ),
            ),
          PopupMenuButton<String?>(
            tooltip: 'Tipo de alerta',
            onSelected: (v) =>
                onMudar(AlertaFiltros(lido: filtros.lido, tipo: v)),
            itemBuilder: (_) => [
              const PopupMenuItem<String?>(
                value: null,
                child: Text('Todos os tipos'),
              ),
              for (final t in tiposAlerta)
                PopupMenuItem<String?>(
                  value: t,
                  child: Text(rotuloTipoAlerta(t)),
                ),
            ],
            child: Chip(
              avatar: const Icon(Icons.filter_list_rounded, size: 16),
              label: Text(
                filtros.tipo == null
                    ? 'Todos os tipos'
                    : rotuloTipoAlerta(filtros.tipo),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
