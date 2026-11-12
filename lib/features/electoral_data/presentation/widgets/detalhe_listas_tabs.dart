import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/detalhe_listas.dart';
import '../../domain/busca_lista_logica.dart';
import 'detalhe_comuns.dart';
import 'erro_inline.dart';

/// Corpo comum das abas Candidatos e Municípios: carrega [async], mostra
/// busca local e o cabeçalho "N de total".
class _ListaComBusca<T> extends StatefulWidget {
  const _ListaComBusca({
    required this.itens,
    required this.total,
    required this.rotuloItem,
    required this.textos,
    required this.itemBuilder,
  });

  final List<T> itens;
  final int total;
  final String rotuloItem;
  final Iterable<String> Function(T) textos;
  final Widget Function(T) itemBuilder;

  @override
  State<_ListaComBusca<T>> createState() => _ListaComBuscaState<T>();
}

class _ListaComBuscaState<T> extends State<_ListaComBusca<T>> {
  String _busca = '';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final filtrados = filtrarPorNome(widget.itens, _busca, widget.textos);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Buscar por nome...',
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onChanged: (v) => setState(() => _busca = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${rotuloContagem(filtrados.length, widget.total)} ${widget.rotuloItem}',
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ),
        Expanded(
          child: filtrados.isEmpty
              ? const Center(child: Text('Nenhum resultado'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: filtrados.length,
                  itemBuilder: (_, i) => widget.itemBuilder(filtrados[i]),
                ),
        ),
      ],
    );
  }
}

class _Carregando<T> extends StatelessWidget {
  const _Carregando({
    required this.async,
    required this.onRetry,
    required this.builder,
  });

  final AsyncValue<T> async;
  final VoidCallback onRetry;
  final Widget Function(T) builder;

  @override
  Widget build(BuildContext context) => async.when(
    loading: () => const Center(child: CircularProgressIndicator()),
    error: (_, __) => ErroInline(
      mensagem: 'Não foi possível carregar a lista',
      onRetry: onRetry,
    ),
    data: builder,
  );
}

class DetalheCandidatosTab extends StatelessWidget {
  const DetalheCandidatosTab({
    super.key,
    required this.async,
    required this.onRetry,
    this.mostrarPartido = false,
  });

  final AsyncValue<DetalheListas> async;
  final VoidCallback onRetry;
  final bool mostrarPartido;

  @override
  Widget build(BuildContext context) => _Carregando<DetalheListas>(
    async: async,
    onRetry: onRetry,
    builder: (l) => _ListaComBusca(
      itens: l.candidatos,
      total: l.totalCandidatos,
      rotuloItem: 'candidatos',
      textos: (c) => [c.nomeUrna, c.nome, c.siglaPartido],
      itemBuilder: (c) =>
          DetalheCandidatoTile(candidato: c, mostrarPartido: mostrarPartido),
    ),
  );
}

class DetalheMunicipiosTab extends StatelessWidget {
  const DetalheMunicipiosTab({
    super.key,
    required this.async,
    required this.onRetry,
  });

  final AsyncValue<DetalheListas> async;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => _Carregando<DetalheListas>(
    async: async,
    onRetry: onRetry,
    builder: (l) => _ListaComBusca(
      itens: l.municipios,
      total: l.totalMunicipios,
      rotuloItem: 'municípios',
      textos: (m) => [m.nome],
      itemBuilder: (m) => DetalheMunicipioLinha(municipio: m),
    ),
  );
}
