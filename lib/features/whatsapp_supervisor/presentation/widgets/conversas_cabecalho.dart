import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/filtros_conversas.dart';
import '../providers/lista_conversas_provider.dart';

const _status = [
  ('all', 'Todas'),
  ('waiting', 'Aguardando'),
  ('active', 'Ativas'),
  ('closed', 'Encerradas'),
];

/// Busca + chips de status + atendente + botao de filtros avancados.
class ConversasCabecalho extends ConsumerStatefulWidget {
  const ConversasCabecalho({super.key, required this.aoAbrirFiltros});
  final VoidCallback aoAbrirFiltros;
  @override
  ConsumerState<ConversasCabecalho> createState() => _State();
}

class _State extends ConsumerState<ConversasCabecalho> {
  late final _busca = TextEditingController(
    text: ref.read(filtrosConversasProvider).busca,
  );
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _busca.dispose();
    super.dispose();
  }

  void _atualizar(FiltrosConversas Function(FiltrosConversas) f) {
    final n = ref.read(filtrosConversasProvider.notifier);
    n.state = f(n.state);
  }

  @override
  Widget build(BuildContext context) {
    final f = ref.watch(filtrosConversasProvider);
    final lista = ref.watch(listaConversasProvider);
    final nomeAtendente = f.atendente == 'all'
        ? 'Todos os atendentes'
        : f.atendente == 'unassigned'
        ? 'Sem atendente (${lista.semAtendente})'
        : lista.atendentes
                  .where((a) => '${a.id}' == f.atendente)
                  .map((a) => a.nome)
                  .firstOrNull ??
              'Atendente';
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _busca,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Buscar por nome ou telefone',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    border: const OutlineInputBorder(),
                    suffixIcon: _busca.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _busca.clear();
                              _atualizar((x) => x.copiar(busca: ''));
                              setState(() {});
                            },
                          ),
                  ),
                  onChanged: (v) {
                    setState(() {});
                    _debounce?.cancel();
                    _debounce = Timer(
                      const Duration(milliseconds: 450),
                      () => _atualizar((x) => x.copiar(busca: v)),
                    );
                  },
                ),
              ),
              const SizedBox(width: 6),
              Badge(
                isLabelVisible: f.avancadosAtivos > 0,
                label: Text('${f.avancadosAtivos}'),
                child: IconButton.outlined(
                  tooltip: 'Filtros',
                  icon: const Icon(Icons.tune_rounded),
                  onPressed: widget.aoAbrirFiltros,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (v, r) in _status)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(r),
                      selected: f.status == v,
                      onSelected: (_) => _atualizar((x) => x.copiar(status: v)),
                    ),
                  ),
                PopupMenuButton<String>(
                  onSelected: (v) => _atualizar((x) => x.copiar(atendente: v)),
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'all',
                      child: Text('Todos os atendentes'),
                    ),
                    PopupMenuItem(
                      value: 'unassigned',
                      child: Text('Sem atendente (${lista.semAtendente})'),
                    ),
                    for (final a in lista.atendentes)
                      PopupMenuItem(
                        value: '${a.id}',
                        child: Text(
                          lista.contagemPorAtendente[a.id] == null
                              ? a.nome
                              : '${a.nome} (${lista.contagemPorAtendente[a.id]})',
                        ),
                      ),
                  ],
                  child: Chip(
                    avatar: const Icon(Icons.person_outline, size: 18),
                    label: Text(nomeAtendente),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
