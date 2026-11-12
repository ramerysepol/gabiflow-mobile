import '../../domain/recarregar_apos_espera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/datasources/legislativo_http.dart';
import '../../data/models/detalhe_model.dart';
import '../providers/proposicoes_providers.dart';
import '../widgets/aba_notas.dart';
import '../widgets/abas_proposicao.dart';
import '../widgets/estados_legislativo.dart';
import '../widgets/proposicao_cabecalho.dart';
import '../widgets/sheet_nova_tramitacao.dart';

enum _Aba { tramitacao, votacoes, pauta, projeto, notas }

/// Detalhe da proposicao: cabecalho + 5 abas (Tramitacao, Votacoes, Pauta,
/// Projeto do GabiFlow e Notas).
class ProposicaoDetalhePage extends ConsumerStatefulWidget {
  const ProposicaoDetalhePage({super.key, required this.id});
  final int id;

  @override
  ConsumerState<ProposicaoDetalhePage> createState() =>
      _ProposicaoDetalhePageState();
}

class _ProposicaoDetalhePageState extends ConsumerState<ProposicaoDetalhePage> {
  _Aba _aba = _Aba.tramitacao;
  bool _sincronizando = false;
  bool _reimportando = false;

  ProposicaoDetalheNotifier get _n =>
      ref.read(proposicaoDetalheProvider(widget.id).notifier);

  Future<void> _executar({
    required void Function(bool) marcar,
    required Future<String?> Function() acao,
    required String sucesso,
  }) async {
    marcar(true);
    final msg = ScaffoldMessenger.of(context);
    String texto = sucesso;
    try {
      final erro = await acao();
      if (erro != null) texto = 'Sincronização com erro: $erro';
    } catch (e) {
      final continua = servidorContinuaTrabalhando(e);
      texto = continua
          ? 'Está demorando. A operação segue no servidor; a proposição será atualizada sozinha.'
          : mensagemDeErro(e);
      if (continua) {
        recarregarComTentativas(_n.atualizar, ativo: () => mounted);
      }
    }
    if (mounted) marcar(false);
    msg.showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(Permissoes.legislativoVer))) {
      return const SemPermissao(titulo: 'Proposição');
    }
    final async = ref.watch(proposicaoDetalheProvider(widget.id));
    final pode = ref.watch(
      temPermissaoProvider(Permissoes.legislativoGerenciar),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          async.valueOrNull?.proposicao.identificacao ?? 'Proposição',
        ),
      ),
      body: async.when(
        loading: () => const CarregandoLegislativo(linhas: 3, altura: 160),
        error: (e, _) => ErroLegislativoView(
          mensagem: (e is ErroLegislativo && e.status == 404)
              ? 'Proposição não encontrada.'
              : mensagemDeErro(e),
          onTentar: () => ref.invalidate(proposicaoDetalheProvider(widget.id)),
        ),
        data: (d) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(proposicaoDetalheProvider(widget.id));
            await ref
                .read(proposicaoDetalheProvider(widget.id).future)
                .catchError((_) => d);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              ProposicaoCabecalho(
                proposicao: d.proposicao,
                podeSincronizar: pode,
                sincronizando: _sincronizando,
                reimportando: _reimportando,
                onSincronizar: () => _executar(
                  marcar: (v) => setState(() => _sincronizando = v),
                  acao: () => _n.sincronizar(),
                  sucesso: 'Proposição sincronizada',
                ),
                onReimportar: () => _executar(
                  marcar: (v) => setState(() => _reimportando = v),
                  acao: () async {
                    await _n.reimportar();
                    return null;
                  },
                  sucesso: 'Proposição reimportada pelo link',
                ),
              ),
              const SizedBox(height: 12),
              _Abas(
                selecionada: _aba,
                detalhe: d,
                onMudar: (a) => setState(() => _aba = a),
              ),
              const SizedBox(height: 12),
              _conteudo(d, pode),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _conteudo(ProposicaoDetalhe d, bool pode) => switch (_aba) {
    _Aba.tramitacao => AbaTramitacao(
      tramitacoes: d.tramitacoes,
      podeAdicionar: pode,
      onNova: () async {
        final ok = await abrirNovaTramitacao(
          context,
          onSalvar: _n.novaTramitacao,
        );
        if (ok == true && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tramitação registrada')),
          );
        }
      },
    ),
    _Aba.votacoes => AbaVotacoes(votacoes: d.votacoes),
    _Aba.pauta => AbaPauta(pautas: d.pautas),
    _Aba.projeto => AbaProjeto(detalhe: d),
    _Aba.notas => AbaNotas(
      detalhe: d,
      podeEditar: pode,
      onSalvar: _n.salvarNotas,
    ),
  };
}

class _Abas extends StatelessWidget {
  const _Abas({
    required this.selecionada,
    required this.detalhe,
    required this.onMudar,
  });
  final _Aba selecionada;
  final ProposicaoDetalhe detalhe;
  final ValueChanged<_Aba> onMudar;

  @override
  Widget build(BuildContext context) {
    String rotulo(_Aba a) => switch (a) {
      _Aba.tramitacao => 'Tramitação (${detalhe.tramitacoes.length})',
      _Aba.votacoes => 'Votações (${detalhe.votacoes.length})',
      _Aba.pauta => 'Pauta (${detalhe.pautas.length})',
      _Aba.projeto => 'Projeto do GabiFlow',
      _Aba.notas => 'Notas',
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final a in _Aba.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(rotulo(a)),
                selected: selecionada == a,
                onSelected: (_) => onMudar(a),
              ),
            ),
        ],
      ),
    );
  }
}
