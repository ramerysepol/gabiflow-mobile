import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/formatacao/competencia.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/fornecedor_models.dart';
import '../../domain/fornecedor_logica.dart';
import '../providers/financeiro_gestao_providers.dart';
import '../widgets/fin_estados.dart';
import '../widgets/fornecedor_item.dart';
import '../widgets/sheet_fornecedor_form.dart';

/// Fornecedores: busca, total lancado em 12 meses, cadastro, ativar e excluir.
class FornecedoresPage extends ConsumerStatefulWidget {
  const FornecedoresPage({super.key});

  @override
  ConsumerState<FornecedoresPage> createState() => _FornecedoresPageState();
}

class _FornecedoresPageState extends ConsumerState<FornecedoresPage> {
  Timer? _deb;
  String _q = '';
  bool _soAtivos = true;

  @override
  void dispose() {
    _deb?.cancel();
    super.dispose();
  }

  // Total em 12 meses: a lista de lancamentos abre no mesmo periodo.
  String get _ate => competenciaDe();
  String get _de => deslocarCompetencia(_ate, -11);

  ChaveFornecedores get _chave => (q: _q, soAtivos: _soAtivos);

  void _recarregar() => ref.invalidate(fornecedoresListaProvider);

  Future<void> _abrirForm([Fornecedor? f]) async {
    final ok = await abrirFormFornecedor(context, fornecedor: f);
    if (ok == true && mounted) {
      _recarregar();
      avisar(
        context,
        f == null ? 'Fornecedor cadastrado.' : 'Fornecedor atualizado.',
      );
    }
  }

  Future<void> _alternar(Fornecedor f) async {
    try {
      await ref.read(fornecedoresDataSourceProvider).atualizar(f.id, {
        'ativo': !f.ativo,
      });
      if (!mounted) return;
      _recarregar();
      avisar(
        context,
        f.ativo ? 'Fornecedor desativado.' : 'Fornecedor ativado.',
      );
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    }
  }

  Future<void> _excluir(Fornecedor f) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Excluir fornecedor?'),
        content: Text(
          'Excluir “${f.nome}”? Se houver lançamentos ligados a ele, '
          'o fornecedor será apenas desativado.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(c).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final r = await ref.read(fornecedoresDataSourceProvider).excluir(f.id);
      if (!mounted) return;
      _recarregar();
      avisar(context, mensagemExclusao(desativado: r.desativado));
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.financasVer))) {
      return const SemPermissao(titulo: 'Fornecedores');
    }
    final criar = ref.watch(temPermissaoProvider(Permissoes.financasCriar));
    final editar = ref.watch(temPermissaoProvider(Permissoes.financasEditar));
    final excluir = ref.watch(temPermissaoProvider(Permissoes.financasExcluir));
    final lista = ref.watch(fornecedoresListaProvider(_chave));
    return Scaffold(
      appBar: AppBar(title: const Text('Fornecedores')),
      floatingActionButton: criar
          ? FloatingActionButton.extended(
              onPressed: () => _abrirForm(),
              icon: const Icon(Icons.add_business_outlined),
              label: const Text('Novo'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              0,
            ),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Buscar por nome ou CNPJ/CPF…',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
              onChanged: (v) {
                _deb?.cancel();
                _deb = Timer(const Duration(milliseconds: 350), () {
                  if (mounted) setState(() => _q = v.trim());
                });
              },
            ),
          ),
          SwitchListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
            ),
            title: const Text('Mostrar inativos'),
            value: !_soAtivos,
            onChanged: (v) => setState(() => _soAtivos = !v),
          ),
          Expanded(
            child: lista.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16),
                child: FinCarregando(),
              ),
              error: (e, _) => FinErro(erro: e, onTentar: _recarregar),
              data: (bruto) {
                final itens = ordenarFornecedores(bruto);
                return itens.isEmpty
                    ? FinVazio(
                        titulo: 'Nenhum fornecedor',
                        descricao: _q.isNotEmpty
                            ? 'Nada encontrado para a busca.'
                            : 'Fornecedores também são criados direto no lançamento, pelo CNPJ.',
                        icone: Icons.business_outlined,
                      )
                    : RefreshIndicator(
                        onRefresh: () async => _recarregar(),
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            4,
                            AppSpacing.md,
                            96,
                          ),
                          itemCount: itens.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final f = itens[i];
                            return FornecedorItem(
                              fornecedor: f,
                              podeEditar: editar,
                              podeExcluir: excluir,
                              onTap: () => context.push(
                                '/home/financeiro/lancamentos?fornecedor=${f.id}&de=$_de&ate=$_ate',
                              ),
                              onAcao: (a) => switch (a) {
                                AcaoFornecedor.editar => _abrirForm(f),
                                AcaoFornecedor.alternarAtivo => _alternar(f),
                                AcaoFornecedor.excluir => _excluir(f),
                              },
                            );
                          },
                        ),
                      );
              },
            ),
          ),
        ],
      ),
    );
  }
}
