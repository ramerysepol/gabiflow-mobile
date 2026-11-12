import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../domain/permissoes_projetos.dart';
import '../providers/novo_projeto_notifier.dart';
import '../providers/projetos_lei_providers.dart';
import '../widgets/agentes_painel.dart';
import '../widgets/analise_motor_card.dart';
import '../widgets/comuns.dart';
import '../widgets/form_dados_projeto.dart';
import '../widgets/form_perguntas.dart';
import '../widgets/previa_resultado.dart';
import '../widgets/sheet_gerar_leve_projeto.dart';
import '../../domain/gerar_leve_logica.dart';

/// Novo projeto por IA: dados -> perguntas -> geracao ao vivo -> previa/salvar.
class ProjetoLeiNovoPage extends ConsumerStatefulWidget {
  const ProjetoLeiNovoPage({super.key, this.consulta = const {}});

  /// Query da rota: ideia_id, titulo, descricao, esfera (vindos de Ideias).
  final Map<String, String> consulta;

  static const _rotulos = ['Dados', 'Perguntas', 'Geração', 'Resultado'];

  @override
  ConsumerState<ProjetoLeiNovoPage> createState() => _State();
}

class _State extends ConsumerState<ProjetoLeiNovoPage> {
  @override
  void initState() {
    super.initState();
    final q = widget.consulta;
    if (q.isEmpty) return;
    // Sem permissao a tela mostra SemPermissao; nao chama a API a toa.
    Future.microtask(() {
      if (!mounted ||
          !ref.read(temPermissaoProvider(PermissoesProjetos.criar))) {
        return;
      }
      ref
          .read(novoProjetoProvider.notifier)
          .iniciarDeIdeia(
            ideiaId: int.tryParse(q['ideia_id'] ?? ''),
            titulo: q['titulo'],
            descricao: q['descricao'],
            esfera: q['esfera'],
          );
    });
  }

  Future<bool> _confirmarSaida(BuildContext context) => confirmar(
    context,
    titulo: 'Cancelar a geração?',
    mensagem: 'O projeto em andamento será descartado.',
    confirmar: 'Descartar',
    perigoso: true,
  );

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(PermissoesProjetos.criar))) {
      return const SemPermissao(titulo: 'Novo projeto');
    }
    final e = ref.watch(novoProjetoProvider);
    final n = ref.read(novoProjetoProvider.notifier);
    final bloqueado = e.gerando || e.etapa == EtapaNovo.resultado;

    return PopScope(
      canPop: !bloqueado,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final sair = await _confirmarSaida(context);
        if (sair && context.mounted) context.pop();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Novo projeto com IA')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            _Etapas(atual: e.etapa.index),
            const SizedBox(height: 16),
            ..._corpo(e, n),
          ],
        ),
      ),
    );
  }

  List<Widget> _corpo(NovoProjetoEstado e, NovoProjetoNotifier n) {
    switch (e.etapa) {
      case EtapaNovo.dados:
        return [
          FormDadosProjeto(
            dados: e.dados,
            aoMudar: n.atualizarDados,
            aoEsfera: n.trocarEsfera,
            aoContinuar: n.irParaPerguntas,
            aoPular: () => n.gerar(const []),
            aoAnalisar: n.analisarMotor,
            carregando: e.carregando,
            analisando: e.analisandoMotor,
            analise: e.analiseMotor,
            erro: e.erro,
          ),
        ];
      case EtapaNovo.perguntas:
        return [
          FormPerguntas(
            perguntas: e.perguntas,
            aoVoltar: n.voltarParaDados,
            aoGerar: n.gerar,
          ),
        ];
      case EtapaNovo.geracao:
        return _geracao(e, n);
      case EtapaNovo.resultado:
        return [
          PreviaResultado(
            resultado: e.progresso.resultado!,
            salvando: e.salvando,
            erro: e.erro,
            aoSalvar: () async {
              final id = await n.salvar();
              if (id == null || !mounted) return;
              ref.invalidate(listaProjetosProvider);
              context.pushReplacement('/home/projetos-lei/$id');
            },
          ),
        ];
    }
  }

  Future<void> _gerarLeve(
    NovoProjetoEstado e,
    Map<String, dynamic> bloqueio,
  ) async {
    final id = await mostrarGerarLeveProjeto(
      context,
      tema: e.dados.tema,
      descricao: e.dados.descricao,
      esfera: e.dados.esfera,
      analise: bloqueio,
      ideiaId: e.dados.ideiaId,
    );
    if (id == null || !mounted) return;
    ref.invalidate(listaProjetosProvider);
    context.pushReplacement('/home/projetos-lei/$id');
  }

  List<Widget> _geracao(NovoProjetoEstado e, NovoProjetoNotifier n) {
    final p = e.progresso;
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              e.gerando
                  ? 'Os agentes estão trabalhando. Isso pode levar alguns minutos; mantenha o app aberto.'
                  : 'Geração interrompida',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      AgentesPainel(agentes: p.agentes),
      LogGeracao(linhas: p.log, aberto: e.gerando),
      if (p.bloqueio != null) ...[
        const SizedBox(height: 8),
        AnaliseMotorCard(analise: p.bloqueio!),
      ],
      if (p.erro != null && !e.gerando) ...[
        const SizedBox(height: 12),
        BannerErro(p.erro!),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: n.voltarParaDados,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Voltar e ajustar'),
            ),
            if (p.bloqueio != null &&
                ref.watch(temPermissaoProvider(PermissoesProjetos.criar)))
              FilledButton.icon(
                onPressed: () => _gerarLeve(e, p.bloqueio!),
                icon: const Icon(Icons.bolt),
                label: Text(rotuloGerarComo(p.bloqueio)),
              ),
            if (p.bloqueio == null)
              FilledButton.icon(
                onPressed: () => n.gerar(e.respostas),
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar novamente'),
              ),
          ],
        ),
      ],
      if (e.gerando) ...[
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () async {
            if (await _confirmarSaida(context)) n.cancelar();
          },
          icon: const Icon(Icons.stop_circle_outlined),
          label: const Text('Cancelar geração'),
        ),
      ],
    ];
  }
}

class _Etapas extends StatelessWidget {
  const _Etapas({required this.atual});
  final int atual;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (var i = 0; i < ProjetoLeiNovoPage._rotulos.length; i++)
          Expanded(
            child: Container(
              margin: EdgeInsets.only(right: i == 3 ? 0 : 6),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: i == atual
                      ? cs.primary
                      : i < atual
                      ? cs.tertiary
                      : cs.outlineVariant,
                ),
                color: i == atual ? cs.primary.withValues(alpha: 0.08) : null,
              ),
              child: Text(
                '${i + 1}. ${ProjetoLeiNovoPage._rotulos[i]}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: i == atual ? FontWeight.w700 : FontWeight.w500,
                  color: i == atual ? cs.primary : cs.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
