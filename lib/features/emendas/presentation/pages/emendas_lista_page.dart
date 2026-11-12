import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/network/friendly_error.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../demands/data/datasources/erro_api.dart';
import '../../data/models/envelope_modelos.dart';
import '../../domain/envelope_logica.dart';
import '../../domain/filtros_emenda.dart';
import '../providers/emendas_atualizado.dart';
import '../providers/emendas_providers.dart';
import '../providers/envelopes_providers.dart';
import '../widgets/cartao_emenda.dart';
import '../widgets/emendas_comuns.dart';
import '../widgets/emendas_filtros_barra.dart';
import '../widgets/emendas_totais_card.dart';
import '../widgets/paginacao_emendas.dart';
import '../widgets/sheet_emenda_form.dart';

/// Lista de emendas (envelopes) com filtros, busca, totais e paginação.
class EmendasListaPage extends ConsumerStatefulWidget {
  const EmendasListaPage({super.key});

  @override
  ConsumerState<EmendasListaPage> createState() => _State();
}

class _State extends ConsumerState<EmendasListaPage> {
  final _busca = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _busca.dispose();
    super.dispose();
  }

  void _aoBuscar(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      final f = ref.read(filtrosEmendaProvider);
      ref.read(filtrosEmendaProvider.notifier).state = f.copyWith(busca: v);
    });
  }

  Future<void> _nova(int? ano) async {
    final criada = await mostrarSheetEmenda(context, anoInicial: ano);
    if (criada == null || !mounted) return;
    emendasAtualizado(ref);
    avisar(context, 'Emenda "${criada.base.titulo}" criada');
    context.push('/home/emendas/emendas/${criada.id}');
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.emendasListar))) {
      return const SemPermissao(titulo: 'Emendas');
    }
    final filtro = ref.watch(filtrosEmendaProvider);
    final lista = ref.watch(listaEmendasProvider);
    final anos = ref.watch(opcoesEmendasProvider).valueOrNull?.anos ?? const [];
    final podeCriar = ref.watch(temPermissaoProvider(Permissoes.emendasCriar));
    void alterar(FiltrosEmenda f) =>
        ref.read(filtrosEmendaProvider.notifier).state = f;

    return Scaffold(
      appBar: AppBar(title: const Text('Emendas')),
      floatingActionButton: podeCriar
          ? FloatingActionButton.extended(
              onPressed: () => _nova(filtro.ano),
              icon: const Icon(Icons.add),
              label: const Text('Nova emenda'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(listaEmendasProvider);
          try {
            await ref.read(listaEmendasProvider.future);
          } catch (_) {}
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenH,
            AppSpacing.md,
            AppSpacing.screenH,
            88,
          ),
          children: [
            Text(
              lista.hasValue
                  ? '${contagemEnvelopes(lista.value!.total)} · cada emenda é o valor disponível no ano'
                  : 'Cada emenda é o valor disponível no ano',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _busca,
              onChanged: _aoBuscar,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Buscar por título, número ou autor',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            EmendasFiltrosBarra(filtro: filtro, anos: anos, aoAlterar: alterar),
            const SizedBox(height: 12),
            ..._conteudo(lista, filtro, podeCriar, alterar),
          ],
        ),
      ),
    );
  }

  List<Widget> _conteudo(
    AsyncValue<ListaEmendasResultado> lista,
    FiltrosEmenda filtro,
    bool podeCriar,
    void Function(FiltrosEmenda) alterar,
  ) {
    if (lista.hasError && !lista.hasValue) {
      final e = lista.error!;
      return [
        SizedBox(
          height: 260,
          child: EstadoErroEmenda(
            mensagem: e is ErroApi ? e.mensagem : mensagemAmigavel(e),
            aoTentar: () => ref.invalidate(listaEmendasProvider),
          ),
        ),
      ];
    }
    if (!lista.hasValue) {
      return const [
        SizedBox(
          height: 260,
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    final r = lista.value!;
    if (r.items.isEmpty) {
      return [
        const SizedBox(height: 40),
        VazioCartao(
          filtro.temFiltro
              ? 'Nenhuma emenda com esses filtros. Ajuste os filtros ou a busca.'
              : 'Nenhuma emenda cadastrada. Cadastre o envelope do ano (municipal, estadual ou federal) para começar a destinar.',
        ),
      ];
    }
    return [
      EmendasTotaisCard(totais: r.totais),
      const SizedBox(height: 12),
      for (final e in r.items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: CartaoEmenda(
            e: e,
            aoTocar: () => context.push('/home/emendas/emendas/${e.id}'),
          ),
        ),
      PaginacaoEmendas(
        pagina: filtro.pagina,
        limite: filtro.limite,
        total: r.total,
        aoMudar: (p) => alterar(filtro.comPagina(p)),
      ),
    ];
  }
}
