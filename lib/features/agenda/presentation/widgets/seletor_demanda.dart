import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../demands/data/models/demanda_filtros.dart';
import '../../../demands/data/models/demanda_model.dart';
import '../../../demands/presentation/providers/demanda_providers.dart';

/// Busca de demandas (protocolo, título ou munícipe) para vincular ao evento.
/// Devolve a demanda escolhida; fechar sem escolher devolve null.
Future<DemandaResumo?> escolherDemanda(BuildContext context) {
  return showModalBottomSheet<DemandaResumo>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _DemandaSheet(),
  );
}

class _DemandaSheet extends ConsumerStatefulWidget {
  const _DemandaSheet();

  @override
  ConsumerState<_DemandaSheet> createState() => _DemandaSheetState();
}

class _DemandaSheetState extends ConsumerState<_DemandaSheet> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  List<DemandaResumo> _itens = const [];
  bool _carregando = false;
  String? _erro;
  int _geracao = 0;

  @override
  void initState() {
    super.initState();
    _buscar('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _buscar(String termo) async {
    final g = ++_geracao;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final r = await ref
          .read(demandaDataSourceProvider)
          .listar(DemandaFiltros(busca: termo, ordem: '-createdAt'), limit: 20);
      if (!mounted || g != _geracao) return;
      setState(() {
        _itens = r.items;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted || g != _geracao) return;
      setState(() {
        _erro = mensagemAmigavel(e);
        _carregando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _ctrl,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Buscar demanda por título, protocolo ou munícipe',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) {
                  _debounce?.cancel();
                  _debounce = Timer(
                    const Duration(milliseconds: 350),
                    () => _buscar(v),
                  );
                },
              ),
            ),
            if (_carregando) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: _erro != null
                  ? Center(child: Text(_erro!))
                  : _itens.isEmpty && !_carregando
                  ? const Center(child: Text('Nenhuma demanda encontrada'))
                  : ListView.builder(
                      itemCount: _itens.length,
                      itemBuilder: (_, i) {
                        final d = _itens[i];
                        final sub = [
                          d.protocolo,
                          d.municipe?.nome,
                        ].where((e) => e != null && e.isNotEmpty).join(' · ');
                        return ListTile(
                          leading: Icon(
                            Icons.assignment_outlined,
                            color: cs.primary,
                          ),
                          title: Text(
                            d.titulo,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: sub.isEmpty ? null : Text(sub),
                          onTap: () => Navigator.pop(context, d),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
