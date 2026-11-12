import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/arquivos/arquivo_acoes.dart';
import '../../../../core/auth/permissoes.dart';
import '../../../../core/formatacao/competencia.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/datasources/erro_financeiro.dart';
import '../../data/models/prestacao_models.dart';
import '../../domain/operacao_longa.dart';
import '../../domain/prestacao_logica.dart';
import '../providers/financeiro_gestao_providers.dart';
import '../providers/financeiro_providers.dart';
import '../widgets/fin_estados.dart';
import '../widgets/prestacao_card.dart';
import '../widgets/sheet_fechar_mes.dart';
import '../widgets/sheet_reabrir.dart';

/// Prestacao de contas: verba e ano, um card por mes com fechar/PDF/CSV/reabrir.
class PrestacoesPage extends ConsumerStatefulWidget {
  const PrestacoesPage({super.key, this.competencia});

  /// Mes pedido pela rota (`?competencia=2026-11`): define o ano inicial.
  final String? competencia;

  @override
  ConsumerState<PrestacoesPage> createState() => _PrestacoesPageState();
}

class _PrestacoesPageState extends ConsumerState<PrestacoesPage> {
  late int _ano = anoDe(widget.competencia) ?? DateTime.now().year;
  int? _verbaId;
  bool _ocupado = false;

  Future<void> _baixar(Prestacao p, {required bool pdf}) async {
    setState(() => _ocupado = true);
    try {
      final ds = ref.read(prestacoesDataSourceProvider);
      if (pdf) {
        await abrirPdf(await ds.baixarPdf(p.id, p.competenciaMes));
      } else {
        await compartilharArquivo(
          await ds.baixarCsv(p.id, p.competenciaMes),
          assunto: 'Prestação ${p.competenciaMes}',
        );
      }
    } catch (e) {
      if (!mounted) return;
      if (pdf && downloadPodeEstarEmAndamento(e)) {
        // O PDF ainda está sendo gerado: avisa e recarrega a lista depois.
        avisar(
          context,
          'O PDF ainda está sendo gerado. Tente abrir de novo em instantes.',
        );
        _atualizar();
        financeiroAtualizadoDepois(context);
      } else {
        avisar(context, mensagemErro(e), erro: true);
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _fechar(int verbaId, String verbaNome, String mes) async {
    final ok = await abrirFecharMes(
      context,
      verbaId: verbaId,
      verbaNome: verbaNome,
      mes: mes,
    );
    if (ok == null || !mounted) return;
    _atualizar();
    if (ok == ResultadoFechamento.emAndamento) {
      // O proxy desistiu mas o fechamento segue no servidor: recarrega de novo
      // em instantes em vez de mostrar erro.
      avisar(
        context,
        'O fechamento continua no servidor. Atualizando em instantes…',
      );
      financeiroAtualizadoDepois(context);
      return;
    }
    avisar(context, 'Mês fechado: prestação gerada.');
  }

  Future<void> _reabrir(Prestacao p) async {
    final ok = await abrirReabrir(context, p);
    if (ok == true && mounted) {
      _atualizar();
      avisar(context, 'Prestação reaberta.');
    }
  }

  void _atualizar() {
    ref.invalidate(prestacoesProvider);
    financeiroAtualizado(ref);
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.financasVer))) {
      return const SemPermissao(titulo: 'Prestação de contas');
    }
    final editar = ref.watch(temPermissaoProvider(Permissoes.financasEditar));
    final exportar = ref.watch(
      temPermissaoProvider(Permissoes.financasExportar),
    );
    final verbas = ref.watch(verbasProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Prestação de contas')),
      body: verbas.when(
        loading: () =>
            const Padding(padding: EdgeInsets.all(16), child: FinCarregando()),
        error: (e, _) =>
            FinErro(erro: e, onTentar: () => ref.invalidate(verbasProvider)),
        data: (lista) {
          if (lista.isEmpty) {
            return const FinVazio(
              titulo: 'Nenhuma verba ativa',
              descricao:
                  'Cadastre as verbas nas configurações de Finanças para fechar os meses.',
              icone: Icons.account_balance_wallet_outlined,
            );
          }
          final verba = lista.firstWhere(
            (v) => v.id == _verbaId,
            orElse: () => lista.first,
          );
          final chave = (verba: verba.id, ano: _ano);
          final prest = ref.watch(prestacoesProvider(chave));
          final anos = anosDisponiveis(
            anoAtual: DateTime.now().year,
            extras: [
              _ano,
              ...?prest.valueOrNull?.map((p) => anoDe(p.competencia)).nonNulls,
            ],
          );
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(prestacoesProvider(chave));
              try {
                await ref.read(prestacoesProvider(chave).future);
              } catch (_) {}
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<int>(
                        key: ValueKey('verba-${verba.id}'),
                        initialValue: verba.id,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Verba'),
                        items: [
                          for (final v in lista)
                            DropdownMenuItem(
                              value: v.id,
                              child: Text(
                                v.nome,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) => setState(() => _verbaId = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<int>(
                        key: ValueKey('ano-$_ano'),
                        initialValue: _ano,
                        decoration: const InputDecoration(labelText: 'Ano'),
                        items: [
                          for (final a in anos)
                            DropdownMenuItem(value: a, child: Text('$a')),
                        ],
                        onChanged: (v) => setState(() => _ano = v ?? _ano),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                prest.when(
                  loading: () => const FinCarregando(blocos: 4, altura: 150),
                  error: (e, _) => SizedBox(
                    height: 260,
                    child: FinErro(
                      erro: e,
                      onTentar: () => ref.invalidate(prestacoesProvider(chave)),
                    ),
                  ),
                  data: (itens) => _Meses(
                    verbaId: verba.id,
                    verbaNome: verba.nome,
                    ano: _ano,
                    itens: itens,
                    ocupado: _ocupado,
                    editar: editar,
                    exportar: exportar,
                    onFechar: (mes) => _fechar(verba.id, verba.nome, mes),
                    onReabrir: _reabrir,
                    onBaixar: _baixar,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Meses extends StatelessWidget {
  const _Meses({
    required this.verbaId,
    required this.verbaNome,
    required this.ano,
    required this.itens,
    required this.ocupado,
    required this.editar,
    required this.exportar,
    required this.onFechar,
    required this.onReabrir,
    required this.onBaixar,
  });

  final int verbaId;
  final String verbaNome;
  final int ano;
  final List<Prestacao> itens;
  final bool ocupado;
  final bool editar;
  final bool exportar;
  final ValueChanged<String> onFechar;
  final ValueChanged<Prestacao> onReabrir;
  final void Function(Prestacao, {required bool pdf}) onBaixar;

  @override
  Widget build(BuildContext context) {
    final atual = competenciaDe();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            '$verbaNome · $ano: ${mesesFechados(itens)} de 12 meses fechados.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        for (final mes in mesesDoAno(ano)) ...[
          Builder(
            builder: (_) {
              final p = prestacaoDoMes(itens, verbaId, mes);
              return PrestacaoCard(
                mes: mes,
                verbaId: verbaId,
                prestacao: p,
                futuro: mesFuturo(mes, atual),
                ocupado: ocupado,
                acoes: AcoesPrestacao(
                  onFechar: editar ? () => onFechar(mes) : null,
                  onReabrir: editar && p != null ? () => onReabrir(p) : null,
                  onPdf: p != null ? () => onBaixar(p, pdf: true) : null,
                  onCsv: exportar && p != null
                      ? () => onBaixar(p, pdf: false)
                      : null,
                ),
              );
            },
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
