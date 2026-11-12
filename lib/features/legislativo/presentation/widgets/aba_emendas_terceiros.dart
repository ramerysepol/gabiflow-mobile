import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/legislativo_http.dart';
import '../../domain/formatos.dart';
import '../../domain/monitorados_logica.dart';
import '../providers/monitorados_providers.dart';
import 'emenda_terceiro_tile.dart';
import 'estados_legislativo.dart';
import 'totais_por_autor.dart';

/// Aba "Emendas para a base": filtros (autor, ano, origem), totais por autor
/// e lista com "carregar mais".
class AbaEmendasTerceiros extends ConsumerStatefulWidget {
  const AbaEmendasTerceiros({super.key});

  @override
  ConsumerState<AbaEmendasTerceiros> createState() =>
      _AbaEmendasTerceirosState();
}

class _AbaEmendasTerceirosState extends ConsumerState<AbaEmendasTerceiros> {
  FiltrosEmendas _filtros = const FiltrosEmendas();
  final _busca = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _busca.dispose();
    super.dispose();
  }

  void _autor(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) setState(() => _filtros = _filtros.copyWith(autor: v));
    });
  }

  void _escolherAutor(String nome) {
    _busca.text = nome;
    setState(() => _filtros = _filtros.copyWith(autor: nome));
  }

  void _limpar() {
    _busca.clear();
    setState(() => _filtros = const FiltrosEmendas());
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(emendasProvider(_filtros));
    final anos = opcoesAnoEmendas(
      async.valueOrNull?.anos ?? const [],
      _filtros.ano,
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _busca,
            onChanged: _autor,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Buscar por autor…',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _filtros.ativos == 0
                  ? null
                  : IconButton(
                      tooltip: 'Limpar filtros (${_filtros.ativos})',
                      onPressed: _limpar,
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              SizedBox(
                width: 130,
                child: DropdownButtonFormField<int?>(
                  key: ValueKey('ano-${_filtros.ano}'),
                  initialValue: _filtros.ano,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Ano'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Todos'),
                    ),
                    for (final a in anos)
                      DropdownMenuItem<int?>(value: a, child: Text('$a')),
                  ],
                  onChanged: (v) => setState(
                    () => _filtros = _filtros.copyWith(ano: () => v),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SegmentedButton<OrigemEmenda>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                  selected: {_filtros.origem},
                  onSelectionChanged: (s) => setState(
                    () => _filtros = _filtros.copyWith(origem: s.first),
                  ),
                  segments: const [
                    ButtonSegment(
                      value: OrigemEmenda.todas,
                      label: Text('Todas'),
                    ),
                    ButtonSegment(
                      value: OrigemEmenda.terceiros,
                      label: Text('Terceiros'),
                    ),
                    ButtonSegment(
                      value: OrigemEmenda.parlamentar,
                      label: Text('Minhas'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: async.when(
            loading: () => const CarregandoLegislativo(altura: 90),
            error: (e, _) => ErroLegislativoView(
              mensagem: mensagemDeErro(e),
              onTentar: () => ref.invalidate(emendasProvider(_filtros)),
            ),
            data: (s) =>
                _Lista(estado: s, filtros: _filtros, onAutor: _escolherAutor),
          ),
        ),
      ],
    );
  }
}

class _Lista extends ConsumerWidget {
  const _Lista({
    required this.estado,
    required this.filtros,
    required this.onAutor,
  });
  final EmendasState estado;
  final FiltrosEmendas filtros;
  final ValueChanged<String> onAutor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = estado;
    final n = ref.read(emendasProvider(filtros).notifier);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(emendasProvider(filtros));
        await ref.read(emendasProvider(filtros).future).catchError((_) => s);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(
            '${plural(s.total, 'emenda', 'emendas')} para a base'
            '${s.ultimaSyncEm != null ? ' · última varredura ${tempoRelativo(s.ultimaSyncEm)}' : ''}'
            ' · fonte: Portal da Transparência',
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: 8),
          if (s.items.isEmpty)
            VazioLegislativo(
              icone: Icons.paid_outlined,
              titulo: filtros.ativos > 0
                  ? 'Nenhuma emenda com esses filtros'
                  : 'Nenhuma emenda para a base ainda',
              descricao: s.total == 0 && filtros.ativos == 0
                  ? 'A varredura do Portal da Transparência roda a cada sincronização e exige a chave do Portal (Emendas → Configurações); as emendas aparecem conforme são encontradas.'
                  : null,
            )
          else ...[
            TotaisPorAutorCard(totais: s.totaisPorAutor, onEscolher: onAutor),
            const SizedBox(height: 10),
            for (final e in s.items) EmendaTerceiroTile(emenda: e),
            if (s.temMais)
              Center(
                child: s.carregandoMais
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(),
                      )
                    : TextButton(
                        onPressed: n.carregarMais,
                        child: Text(
                          s.erroMais != null
                              ? '${s.erroMais} Toque para tentar de novo.'
                              : 'Carregar mais',
                        ),
                      ),
              ),
          ],
        ],
      ),
    );
  }
}
