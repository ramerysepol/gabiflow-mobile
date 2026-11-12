import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../domain/colaborador_filtros.dart';
import '../../domain/colaborador_modelo.dart';
import '../../domain/permissoes_equipe.dart';
import '../providers/equipe_providers.dart';
import '../widgets/colaborador_detalhe_sheet.dart';
import '../widgets/colaborador_form_sheet.dart';
import '../widgets/colaborador_item.dart';
import '../widgets/colaboradores_filtros_sheet.dart';
import '../widgets/equipe_comuns.dart';

/// Colaboradores (people no painel): busca, filtros, aniversariantes,
/// cadastro, edicao e exclusao (paridade com /dashboard/people).
class ColaboradoresPage extends ConsumerStatefulWidget {
  const ColaboradoresPage({super.key});

  @override
  ConsumerState<ColaboradoresPage> createState() => _State();
}

class _State extends ConsumerState<ColaboradoresPage> {
  final _busca = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _busca.dispose();
    super.dispose();
  }

  void _recarregar() {
    ref.invalidate(colaboradoresListaProvider);
    ref.invalidate(colaboradoresOpcoesProvider);
  }

  void _mudar(FiltrosColaborador f) =>
      ref.read(colaboradoresFiltrosProvider.notifier).state = f;

  Future<void> _novo() async {
    final c = await abrirColaboradorForm(context);
    if (c == null || !mounted) return;
    _recarregar();
    avisar(context, 'Colaborador "${c.nome}" cadastrado');
  }

  Future<void> _filtros() async {
    final f = await abrirFiltrosColaboradores(
      context,
      ref.read(colaboradoresFiltrosProvider),
      ref.read(colaboradoresOpcoesProvider).valueOrNull ??
          const OpcoesColaboradores(),
    );
    if (f != null) _mudar(f);
  }

  Widget _faixaAniversarios(FiltrosColaborador f, OpcoesColaboradores o) {
    Widget chip(String rotulo, int n, String chave) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        avatar: const Icon(Icons.cake_outlined, size: 18),
        label: Text('$rotulo: $n'),
        selected: f.aniversario == chave,
        onSelected: (s) => _mudar(f.copyWith(aniversario: s ? chave : 'all')),
      ),
    );
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          chip('Hoje', o.aniversHoje, 'hoje'),
          chip('7 dias', o.aniversSemana, 'semana'),
          chip('Este mês', o.aniversMes, 'mes'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(
      temPermissaoProvider(PermissoesEquipe.colaboradoresListar),
    )) {
      return const SemPermissao(titulo: 'Colaboradores');
    }
    final f = ref.watch(colaboradoresFiltrosProvider);
    final lista = ref.watch(colaboradoresListaProvider);
    final opcoes =
        ref.watch(colaboradoresOpcoesProvider).valueOrNull ??
        const OpcoesColaboradores();
    final podeCriar = ref.watch(
      temPermissaoProvider(PermissoesEquipe.colaboradoresCriar),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Colaboradores'),
        actions: [
          IconButton(
            tooltip: 'Filtros',
            onPressed: _filtros,
            icon: Badge(
              isLabelVisible: f.ativos > 0,
              label: Text('${f.ativos}'),
              child: const Icon(Icons.tune_rounded),
            ),
          ),
        ],
      ),
      floatingActionButton: podeCriar
          ? FloatingActionButton.extended(
              onPressed: _novo,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Novo colaborador'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              controller: _busca,
              decoration: InputDecoration(
                hintText: 'Nome, telefone, cargo, bairro...',
                prefixIcon: const Icon(Icons.search_rounded),
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: f.busca.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _busca.clear();
                          _mudar(f.copyWith(busca: ''));
                        },
                      ),
              ),
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 350), () {
                  _mudar(
                    ref.read(colaboradoresFiltrosProvider).copyWith(busca: v),
                  );
                });
              },
            ),
          ),
          _faixaAniversarios(f, opcoes),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                _recarregar();
                await ref.read(colaboradoresListaProvider.future);
              },
              child: lista.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => EstadoErro(erro: e, onTentar: _recarregar),
                data: (itens) => itens.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 80),
                          EstadoVazio(
                            icone: Icons.groups_2_outlined,
                            texto: 'Nenhum colaborador encontrado.',
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 90),
                        itemCount: itens.length + 1,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) => i == itens.length
                            ? Padding(
                                padding: const EdgeInsets.all(16),
                                child: Center(
                                  child: Text(
                                    '${itens.length} colaborador(es)',
                                  ),
                                ),
                              )
                            : ColaboradorItem(
                                colaborador: itens[i],
                                onTap: () async {
                                  final mudou = await abrirColaboradorDetalhe(
                                    context,
                                    itens[i],
                                  );
                                  if (mudou == true) _recarregar();
                                },
                              ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
