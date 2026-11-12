import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/models/analise_motor.dart';
import '../../data/models/ideia.dart';
import '../../domain/ideia_navegacao.dart';
import '../../domain/ideia_vocabulario.dart';
import '../../domain/ideias_permissoes.dart';
import '../providers/ideias_providers.dart';
import 'ideias_comuns.dart';
import 'sheet_gerar_leve.dart';

/// Ações da ideia conforme o status (mesma matriz do IdeiaItem da web).
/// [aoAnalisada] recebe o parecer logo que o Motor responde.
class AcoesIdeia extends ConsumerStatefulWidget {
  const AcoesIdeia({
    super.key,
    required this.ideia,
    required this.analise,
    required this.aoAnalisada,
  });
  final Ideia ideia;
  final AnaliseMotor? analise;
  final void Function(AnaliseMotor) aoAnalisada;

  @override
  ConsumerState<AcoesIdeia> createState() => _State();
}

class _State extends ConsumerState<AcoesIdeia> {
  String? _ocupado;

  Future<void> _executar(String rotulo, Future<String?> Function() fn) async {
    setState(() => _ocupado = rotulo);
    try {
      final msg = await fn();
      invalidarIdeias(ref, id: widget.ideia.id);
      if (mounted && msg != null) avisar(context, msg);
    } catch (e) {
      if (mounted) avisar(context, textoDoErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _ocupado = null);
    }
  }

  Future<void> _acao(String acao, String msg) => _executar(acao, () async {
    await ref.read(ideiasDataSourceProvider).aplicarAcao(widget.ideia.id, acao);
    return msg;
  });

  Future<void> _analisar() => _executar('analisar', () async {
    final a = await ref
        .read(ideiasDataSourceProvider)
        .analisar(widget.ideia.id);
    widget.aoAnalisada(a);
    return 'Motor: selo ${a.selo}';
  });

  Future<void> _excluir() async {
    final ok = await confirmar(
      context,
      titulo: 'Excluir ideia',
      texto:
          'Excluir a ideia "${widget.ideia.titulo}"? Esta ação não pode ser desfeita.',
      confirmar: 'Excluir',
      perigo: true,
    );
    if (!ok || !mounted) return;
    setState(() => _ocupado = 'excluir');
    try {
      await ref.read(ideiasDataSourceProvider).excluir(widget.ideia.id);
      invalidarIdeias(ref);
      if (!mounted) return;
      avisar(context, 'Ideia excluída');
      context.pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _ocupado = null);
        avisar(context, textoDoErro(e), erro: true);
      }
    }
  }

  Future<void> _gerarLeve() async {
    final r = await mostrarGerarLeve(
      context,
      ideia: widget.ideia,
      analise: widget.analise,
    );
    if (r?.projetoId != null && mounted)
      context.push(rotaProjeto(r!.projetoId!));
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.ideia;
    final podeEditar = ref.watch(temPermissaoProvider(PermissoesIdeias.editar));
    final podeExcluir = ref.watch(
      temPermissaoProvider(PermissoesIdeias.excluir),
    );
    final podeGerar = ref.watch(
      temPermissaoProvider(PermissoesIdeias.gerarProposicao),
    );
    final leve = motorRecomendaLeve(i.tipoProposicao, i.recomendacaoMotor);
    final livre = _ocupado == null;

    Widget botao(
      String rotulo,
      IconData icone,
      VoidCallback f, {
      bool destaque = false,
      Color? cor,
    }) {
      final filho = _ocupado == rotulo
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icone, size: 18);
      final texto = Text(rotulo[0].toUpperCase() + rotulo.substring(1));
      return destaque
          ? FilledButton.icon(
              onPressed: livre ? f : null,
              icon: filho,
              label: texto,
            )
          : OutlinedButton.icon(
              onPressed: livre ? f : null,
              icon: filho,
              label: texto,
              style: cor == null
                  ? null
                  : OutlinedButton.styleFrom(foregroundColor: cor),
            );
    }

    final botoes = <Widget>[
      if (podeEditar && (i.status == 'rascunho' || i.status == 'analisada'))
        botao(
          i.status == 'rascunho' ? 'analisar' : 'reanalisar',
          Icons.psychology_outlined,
          _analisar,
          destaque: i.status == 'rascunho',
        ),
      if (podeEditar && (i.status == 'rascunho' || i.status == 'analisada'))
        botao(
          'aprovar',
          Icons.check_circle_outline,
          () => _acao('aprovar', 'Ideia aprovada'),
        ),
      if (i.status == 'aprovada' && !i.bloqueadaPeloMotor && podeGerar)
        FilledButton.icon(
          onPressed: livre
              ? () => context.push(
                  rotaNovoProjetoDaIdeia(
                    id: i.id,
                    titulo: i.titulo,
                    descricao: i.descricao,
                    esfera: i.esfera,
                  ),
                )
              : null,
          icon: const Icon(Icons.description_outlined, size: 18),
          label: const Text('Gerar projeto de lei'),
        ),
      if (i.status == 'aprovada' && podeGerar)
        botao(
          leve && i.tipoProposicao != null
              ? 'gerar ${i.tipoProposicao}'
              : 'indicação / requerimento',
          Icons.bolt,
          _gerarLeve,
        ),
      if (i.status == 'aprovada' && podeEditar)
        botao(
          'desfazer',
          Icons.undo,
          () => _acao('reabrir', 'Aprovação desfeita'),
        ),
      if (i.status == 'projeto_gerado' && i.projetoLeiId != null)
        FilledButton.icon(
          onPressed: () => context.push(rotaProjeto(i.projetoLeiId!)),
          icon: const Icon(Icons.description_outlined, size: 18),
          label: Text(
            'Ver ${i.projetoTipo != null && i.projetoTipo != 'PL' ? i.projetoTipo : 'projeto'}',
          ),
        ),
      if (i.status == 'arquivada' && podeEditar)
        botao(
          'restaurar',
          Icons.unarchive_outlined,
          () => _acao('restaurar', 'Ideia restaurada'),
        ),
      if (podeEditar && i.editavel)
        OutlinedButton.icon(
          onPressed: livre
              ? () async {
                  final ok = await context.push<bool>(
                    '/home/ideias/${i.id}/editar',
                  );
                  if (ok == true) invalidarIdeias(ref, id: i.id);
                }
              : null,
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Editar'),
        ),
      if (podeEditar && i.editavel)
        botao(
          'arquivar',
          Icons.archive_outlined,
          () => _acao('arquivar', 'Ideia arquivada'),
        ),
      if (podeExcluir && i.excluivel)
        botao(
          'excluir',
          Icons.delete_outline,
          _excluir,
          cor: Theme.of(context).colorScheme.error,
        ),
    ];
    return Wrap(spacing: 8, runSpacing: 8, children: botoes);
  }
}
