import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/arquivos/arquivo_acoes.dart';
import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/lancamento_models.dart';
import '../../domain/acoes_massa.dart';
import '../../domain/filtros_lancamentos.dart';
import '../../domain/formatos.dart';
import '../../domain/vocabulario.dart';
import '../providers/financeiro_providers.dart';
import '../widgets/fin_estados.dart';
import '../widgets/lancamento_item.dart';
import '../widgets/lista_barra_selecao.dart';
import '../widgets/lista_filtros_sheet.dart';
import '../widgets/lista_totais.dart';

/// Lista de lancamentos: busca, filtros, totais, selecao em massa, exportar.
class LancamentosListaPage extends ConsumerStatefulWidget {
  const LancamentosListaPage({super.key, required this.inicial});

  /// Filtros iniciais (vindos do painel por query string).
  final FiltrosLancamentos inicial;

  @override
  ConsumerState<LancamentosListaPage> createState() => _ListaState();
}

class _ListaState extends ConsumerState<LancamentosListaPage> {
  late FiltrosLancamentos _f = widget.inicial;
  final _busca = TextEditingController();
  Timer? _deb;
  final Set<int> _sel = {};
  bool _executando = false;
  bool _exportando = false;

  @override
  void initState() {
    super.initState();
    _busca.text = _f.q;
  }

  @override
  void dispose() {
    _deb?.cancel();
    _busca.dispose();
    super.dispose();
  }

  void _aplicar(FiltrosLancamentos f) => setState(() {
    _f = f;
    _sel.clear();
  });

  Future<void> _filtros() async {
    final novo = await abrirFiltrosLancamentos(context, _f);
    if (novo != null) _aplicar(novo.copiar(page: 1));
  }

  Future<void> _exportar(String formato) async {
    setState(() => _exportando = true);
    try {
      final arq = await ref
          .read(lancamentosDataSourceProvider)
          .exportar(_f, formato);
      if (!mounted) return;
      await compartilharArquivo(arq, assunto: 'Lançamentos');
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _exportando = false);
    }
  }

  Future<void> _acaoMassa(AcaoMassa acao, List<LancamentoResumo> itens) async {
    final alvos = alvosAcaoMassa(acao, itens);
    if (alvos.isEmpty) {
      avisar(
        context,
        acao == AcaoMassa.pagar
            ? 'Nenhum lançamento previsto na seleção.'
            : 'Nenhum lançamento ativo na seleção.',
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          acao == AcaoMassa.pagar ? 'Marcar como pago' : 'Cancelar lançamentos',
        ),
        content: Text(perguntaAcaoMassa(acao, alvos.length)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _executando = true);
    final ds = ref.read(lancamentosDataSourceProvider);
    var feitos = 0;
    final falhas = <String>[];
    for (final l in alvos) {
      final a = statusDaAcaoMassa(acao, l);
      try {
        await ds.mudarStatus(
          l.id,
          status: a.status,
          pagamento: acao == AcaoMassa.pagar ? dataHoje() : null,
          motivo: a.motivo,
        );
        feitos++;
      } catch (e) {
        falhas.add('#${l.id}: ${mensagemErro(e)}');
      }
    }
    if (!mounted) return;
    financeiroAtualizado(ref);
    setState(() {
      _executando = false;
      _sel.clear();
    });
    avisar(
      context,
      [
        if (feitos > 0)
          '$feitos lançamento(s) ${acao == AcaoMassa.pagar ? 'marcado(s) como pago' : 'cancelado(s)'}',
        if (falhas.isNotEmpty) '${falhas.length} falha(s): ${falhas.first}',
      ].join(' · '),
      erro: falhas.isNotEmpty && feitos == 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.financasVer))) {
      return const SemPermissao(titulo: 'Lançamentos');
    }
    final criar = ref.watch(temPermissaoProvider(Permissoes.financasCriar));
    final editar = ref.watch(temPermissaoProvider(Permissoes.financasEditar));
    final exportar = ref.watch(
      temPermissaoProvider(Permissoes.financasExportar),
    );
    final async = ref.watch(lancamentosListaProvider(_f));
    final itens = async.valueOrNull?.items ?? const <LancamentoResumo>[];
    final selecionados = [
      for (final l in itens)
        if (_sel.contains(l.id)) l,
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lançamentos'),
        actions: [
          if (exportar)
            _exportando
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : PopupMenuButton<String>(
                    tooltip: 'Exportar',
                    icon: const Icon(Icons.ios_share_rounded),
                    onSelected: _exportar,
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'csv', child: Text('Exportar CSV')),
                      PopupMenuItem(
                        value: 'xlsx',
                        child: Text('Exportar XLSX'),
                      ),
                    ],
                  ),
        ],
      ),
      floatingActionButton: criar && _sel.isEmpty
          ? FloatingActionButton.extended(
              onPressed: () => context.push(
                '/home/financeiro/lancamentos/novo?tipo=despesa${_f.competencia != null ? '&competencia=${_f.competencia}' : ''}',
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Novo'),
            )
          : null,
      bottomNavigationBar: _sel.isEmpty
          ? null
          : ListaBarraSelecao(
              selecionados: selecionados,
              podeEditar: editar,
              executando: _executando,
              onAcao: (a) => _acaoMassa(a, selecionados),
              onLimpar: () => setState(_sel.clear),
            ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(lancamentosListaProvider(_f));
          try {
            await ref.read(lancamentosListaProvider(_f).future);
          } catch (_) {}
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            _BarraBusca(
              controller: _busca,
              ativos: _f.ativos,
              ordem: _f.ordem,
              onTexto: (v) {
                _deb?.cancel();
                _deb = Timer(
                  const Duration(milliseconds: 400),
                  () => _aplicar(_f.copiar(q: v)),
                );
              },
              onFiltros: _filtros,
              onOrdem: (o) => _aplicar(_f.copiar(ordem: o)),
            ),
            const SizedBox(height: 12),
            async.when(
              loading: () => const FinCarregando(blocos: 5, altura: 90),
              error: (e, _) => SizedBox(
                height: 280,
                child: FinErro(
                  erro: e,
                  onTentar: () => ref.invalidate(lancamentosListaProvider(_f)),
                ),
              ),
              data: (r) => Column(
                children: [
                  ListaTotais(totais: r.totais, total: r.total),
                  const SizedBox(height: 12),
                  if (r.items.isEmpty)
                    SizedBox(
                      height: 260,
                      child: FinVazio(
                        titulo: 'Nenhum lançamento encontrado',
                        descricao: _f.ativos > 0 || _f.q.isNotEmpty
                            ? 'Ajuste os filtros ou a busca.'
                            : 'Registre a primeira despesa ou receita do gabinete.',
                      ),
                    )
                  else
                    for (final l in r.items) ...[
                      LancamentoItem(
                        l: l,
                        selecionando: _sel.isNotEmpty,
                        selecionado: _sel.contains(l.id),
                        onLongPress: () => setState(() => _sel.add(l.id)),
                        onTap: () {
                          if (_sel.isEmpty) {
                            context.push(
                              '/home/financeiro/lancamentos/${l.id}',
                            );
                          } else {
                            setState(
                              () => _sel.contains(l.id)
                                  ? _sel.remove(l.id)
                                  : _sel.add(l.id),
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                  _Paginacao(
                    page: r.page,
                    totalPaginas: r.totalPaginas,
                    onPagina: (p) => _aplicar(_f.copiar(page: p)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 72),
          ],
        ),
      ),
    );
  }
}

class _BarraBusca extends StatelessWidget {
  const _BarraBusca({
    required this.controller,
    required this.ativos,
    required this.ordem,
    required this.onTexto,
    required this.onFiltros,
    required this.onOrdem,
  });
  final TextEditingController controller;
  final int ativos;
  final String ordem;
  final ValueChanged<String> onTexto;
  final VoidCallback onFiltros;
  final ValueChanged<String> onOrdem;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: TextField(
          controller: controller,
          onChanged: onTexto,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Descrição, fornecedor, nº do documento…',
            prefixIcon: Icon(Icons.search_rounded),
            isDense: true,
          ),
        ),
      ),
      PopupMenuButton<String>(
        tooltip: 'Ordenar',
        icon: const Icon(Icons.sort_rounded),
        initialValue: ordem,
        onSelected: onOrdem,
        itemBuilder: (_) => [
          for (final e in labelOrdem.entries)
            PopupMenuItem(value: e.key, child: Text(e.value)),
        ],
      ),
      Badge(
        isLabelVisible: ativos > 0,
        label: Text('$ativos'),
        child: IconButton(
          tooltip: 'Filtros',
          icon: const Icon(Icons.tune_rounded),
          onPressed: onFiltros,
        ),
      ),
    ],
  );
}

class _Paginacao extends StatelessWidget {
  const _Paginacao({
    required this.page,
    required this.totalPaginas,
    required this.onPagina,
  });
  final int page;
  final int totalPaginas;
  final ValueChanged<int> onPagina;

  @override
  Widget build(BuildContext context) {
    if (totalPaginas <= 1) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Página anterior',
          onPressed: page > 1 ? () => onPagina(page - 1) : null,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Text('Página $page de $totalPaginas'),
        IconButton(
          tooltip: 'Próxima página',
          onPressed: page < totalPaginas ? () => onPagina(page + 1) : null,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}
