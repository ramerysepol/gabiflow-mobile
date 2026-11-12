import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/texto.dart';
import '../providers/comparativo_bairro_providers.dart';
import 'erro_inline.dart';
import 'numero_formatado.dart';

Widget _moldura(BuildContext context, String titulo, List<Widget> filhos) {
  final cs = Theme.of(context).colorScheme;
  return Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.7,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              titulo,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
          ),
          ...filhos,
        ],
      ),
    ),
  );
}

InputDecoration _busca(String hint) => InputDecoration(
  hintText: hint,
  prefixIcon: const Icon(Icons.search, size: 20),
  isDense: true,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
);

/// Seletor de bairro do município (lista completa com busca local).
Future<String?> escolherBairro(BuildContext context, String municipio) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _BairroSheet(municipio: municipio),
    );

class _BairroSheet extends ConsumerStatefulWidget {
  const _BairroSheet({required this.municipio});
  final String municipio;

  @override
  ConsumerState<_BairroSheet> createState() => _BairroSheetState();
}

class _BairroSheetState extends ConsumerState<_BairroSheet> {
  String _filtro = '';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(bairrosDoMunicipioProvider(widget.municipio));
    return _moldura(context, 'Escolher bairro', [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: TextField(
          decoration: _busca('Nome do bairro...'),
          onChanged: (v) => setState(() => _filtro = semAcento(v)),
        ),
      ),
      Expanded(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => ErroInline(
            mensagem: 'Não foi possível carregar os bairros',
            onRetry: () =>
                ref.invalidate(bairrosDoMunicipioProvider(widget.municipio)),
          ),
          data: (lista) {
            final itens = lista
                .where((b) => semAcento(b.nome).contains(_filtro))
                .toList();
            if (itens.isEmpty) {
              return const Center(child: Text('Nenhum bairro encontrado'));
            }
            return ListView.separated(
              itemCount: itens.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) => ListTile(
                dense: true,
                title: Text(itens[i].nome),
                subtitle: Text('${itens[i].totalSecoes} seções'),
                onTap: () => Navigator.of(ctx).pop(itens[i].nome),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

/// Seletor de candidato com busca por nome/partido (eleição selecionada).
Future<CandidatoBusca?> escolherCandidato(
  BuildContext context, {
  required String titulo,
}) => showModalBottomSheet<CandidatoBusca>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _CandidatoSheet(titulo: titulo),
);

class _CandidatoSheet extends ConsumerStatefulWidget {
  const _CandidatoSheet({required this.titulo});
  final String titulo;

  @override
  ConsumerState<_CandidatoSheet> createState() => _CandidatoSheetState();
}

class _CandidatoSheetState extends ConsumerState<_CandidatoSheet> {
  String _texto = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _texto = v.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(candidatosBuscaComparativoProvider(_texto));
    return _moldura(context, widget.titulo, [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: TextField(
          autofocus: true,
          decoration: _busca('Nome ou partido...'),
          onChanged: _onChanged,
        ),
      ),
      Expanded(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => ErroInline(
            mensagem: 'Não foi possível buscar candidatos',
            onRetry: () =>
                ref.invalidate(candidatosBuscaComparativoProvider(_texto)),
          ),
          data: (lista) {
            if (_texto.length < 2) {
              return const Center(child: Text('Digite ao menos 2 letras'));
            }
            if (lista.isEmpty) {
              return const Center(child: Text('Nenhum candidato encontrado'));
            }
            return ListView.separated(
              itemCount: lista.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) => ListTile(
                title: Text(lista[i].nomeUrna),
                subtitle: Text(
                  '${lista[i].partido} · ${formatarVotos(lista[i].votosTotal)} votos',
                ),
                onTap: () => Navigator.of(ctx).pop(lista[i]),
              ),
            );
          },
        ),
      ),
    ]);
  }
}
