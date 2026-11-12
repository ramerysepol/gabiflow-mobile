import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../constituents/data/models/constituent_model.dart';
import '../../../constituents/presentation/providers/constituent_provider.dart';
import '../../domain/opcoes_logica.dart';

/// Abre a busca de munícipes (reaproveita o datasource de constituents).
Future<ConstituentModel?> escolherMunicipe(BuildContext context) {
  return showModalBottomSheet<ConstituentModel>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _MunicipeSheet(),
  );
}

class _MunicipeSheet extends ConsumerStatefulWidget {
  const _MunicipeSheet();

  @override
  ConsumerState<_MunicipeSheet> createState() => _MunicipeSheetState();
}

class _MunicipeSheetState extends ConsumerState<_MunicipeSheet> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  List<ConstituentModel> _itens = const [];
  bool _carregando = false;
  String? _erro;
  int _geracao = 0;
  int _pagina = 1;
  bool _temMais = false;
  bool _carregandoMais = false;
  final _rolagem = ScrollController();

  @override
  void initState() {
    super.initState();
    _rolagem.addListener(_aoRolar);
    _buscar('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _rolagem.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  /// Sem busca a API devolve só a primeira página: o resto vem ao rolar.
  void _aoRolar() {
    if (_rolagem.position.extentAfter < 300) _carregarMais();
  }

  Future<void> _carregarMais() async {
    if (_carregando || _carregandoMais || !_temMais) return;
    final g = _geracao;
    setState(() => _carregandoMais = true);
    try {
      final r = await ref
          .read(constituentDataSourceProvider)
          .getConstituents(
            search: _ctrl.text.trim(),
            limit: 20,
            page: _pagina + 1,
          );
      if (!mounted || g != _geracao) return;
      setState(() {
        _itens = mesclarPagina(_itens, r.items, (m) => m.id);
        _pagina = _pagina + 1;
        _temMais = r.hasMore;
        _carregandoMais = false;
      });
    } catch (_) {
      if (mounted && g == _geracao) setState(() => _carregandoMais = false);
    }
  }

  Future<void> _buscar(String termo) async {
    final g = ++_geracao;
    setState(() {
      _carregando = true;
      _carregandoMais = false;
      _erro = null;
    });
    try {
      final r = await ref
          .read(constituentDataSourceProvider)
          .getConstituents(search: termo.trim(), limit: 20);
      if (!mounted || g != _geracao) return;
      setState(() {
        _itens = r.items;
        _pagina = 1;
        _temMais = r.hasMore;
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

  /// Abre o formulário completo de munícipe; ao salvar, devolve o criado
  /// já selecionado para quem abriu o seletor.
  Future<void> _cadastrar() async {
    final criado = await context.push<ConstituentModel>(
      '/home/constituents/new',
    );
    if (criado != null && mounted) Navigator.pop(context, criado);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final altura = MediaQuery.of(context).size.height * 0.75;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: altura,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _ctrl,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Buscar munícipe por nome, CPF ou telefone',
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
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: TextButton.icon(
                  onPressed: _cadastrar,
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  label: const Text('Cadastrar munícipe'),
                ),
              ),
            ),
            if (_carregando) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: _erro != null
                  ? Center(child: Text(_erro!))
                  : _itens.isEmpty && !_carregando
                  ? const Center(child: Text('Nenhum munícipe encontrado'))
                  : ListView.builder(
                      controller: _rolagem,
                      itemCount: _itens.length + (_carregandoMais ? 1 : 0),
                      itemBuilder: (_, i) {
                        if (i >= _itens.length) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          );
                        }
                        final m = _itens[i];
                        final sub = [
                          m.telefone,
                          m.bairro,
                        ].where((e) => e != null && e.isNotEmpty).join(' · ');
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: cs.primaryContainer,
                            child: Text(
                              m.nome.isEmpty ? '?' : m.nome[0].toUpperCase(),
                              style: TextStyle(color: cs.onPrimaryContainer),
                            ),
                          ),
                          title: Text(
                            m.nome,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: sub.isEmpty ? null : Text(sub),
                          onTap: () => Navigator.pop(context, m),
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
