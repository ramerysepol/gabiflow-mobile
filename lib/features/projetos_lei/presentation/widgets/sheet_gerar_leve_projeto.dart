import '../../../legislativo/domain/recarregar_apos_espera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/projetos_lei_datasource.dart';
import '../../domain/gerar_leve_logica.dart';
import '../providers/projetos_lei_providers.dart';
import 'comuns.dart';

/// "Gerar como Indicacao/Requerimento/Mocao" apos o bloqueio do Motor
/// (equivale ao GerarProposicaoModal da web). Devolve o id do projeto criado
/// quando o usuario escolhe abri-lo; senao null.
Future<int?> mostrarGerarLeveProjeto(
  BuildContext context, {
  required String tema,
  required String descricao,
  required String esfera,
  required Map<String, dynamic> analise,
  int? ideiaId,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    showDragHandle: true,
    builder: (_) => _Folha(
      tema: tema,
      descricao: descricao,
      esfera: esfera,
      analise: analise,
      ideiaId: ideiaId,
    ),
  );
}

class _Folha extends ConsumerStatefulWidget {
  const _Folha({
    required this.tema,
    required this.descricao,
    required this.esfera,
    required this.analise,
    this.ideiaId,
  });
  final String tema;
  final String descricao;
  final String esfera;
  final Map<String, dynamic> analise;
  final int? ideiaId;

  @override
  ConsumerState<_Folha> createState() => _State();
}

class _State extends ConsumerState<_Folha> {
  late String _tipo = tipoLeveSugerido(widget.analise);
  bool _gerando = false;
  String? _erro;
  ProposicaoLeveGerada? _gerada;

  Future<void> _gerar() async {
    setState(() {
      _gerando = true;
      _erro = null;
    });
    try {
      final r = await ref
          .read(projetosLeiDataSourceProvider)
          .gerarLeve(
            corpoProposicaoLeve(
              tema: widget.tema,
              descricao: widget.descricao,
              esfera: widget.esfera,
              tipo: _tipo,
              ideiaId: widget.ideiaId,
              analise: widget.analise,
            ),
          );
      ref.invalidate(listaProjetosProvider);
      if (mounted) setState(() => _gerada = r);
    } on ErroProjetosLei catch (e) {
      if (e.continuaNoServidor) {
        recarregarComTentativas(
          () async => ref.invalidate(listaProjetosProvider),
          ativo: () => true,
        );
      }
      if (mounted) {
        setState(
          () => _erro = e.continuaNoServidor
              ? 'A geração está demorando e segue no servidor. Em instantes o documento aparece na lista de projetos; não é preciso gerar de novo.'
              : e.mensagem,
        );
      }
    } finally {
      if (mounted) setState(() => _gerando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final g = _gerada;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: g != null ? _resultado(g, tt) : _escolha(tt),
        ),
      ),
    );
  }

  Widget _resultado(ProposicaoLeveGerada g, TextTheme tt) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Proposição gerada', style: tt.titleMedium),
      const SizedBox(height: 8),
      Text(g.titulo, style: tt.titleSmall),
      if (g.ementa.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(g.ementa, style: tt.bodySmall),
      ],
      if (g.avisoSimilar != null) ...[
        const SizedBox(height: 10),
        Text('Atenção: ${g.avisoSimilar}', style: tt.bodySmall),
      ],
      if (g.projetoId == null) ...[
        const SizedBox(height: 10),
        Text(
          'A proposição foi gerada, mas não foi salva como projeto.',
          style: tt.bodySmall,
        ),
      ],
      const SizedBox(height: 16),
      Row(
        children: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
          const Spacer(),
          if (g.projetoId != null)
            FilledButton(
              onPressed: () => Navigator.pop(context, g.projetoId),
              child: const Text('Abrir projeto'),
            ),
        ],
      ),
    ],
  );

  Widget _escolha(TextTheme tt) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Gerar proposição', style: tt.titleMedium),
      const SizedBox(height: 4),
      Text(
        'O Motor não liberou o PL. Escolha o instrumento; a IA redige a '
        'partir dos dados informados.',
        style: tt.bodySmall,
      ),
      const SizedBox(height: 8),
      Flexible(
        child: SingleChildScrollView(
          child: RadioGroup<String>(
            groupValue: _tipo,
            onChanged: (v) => setState(() => _tipo = v ?? _tipo),
            child: Column(
              children: [
                for (final t in tiposLevesProjeto)
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    enabled: !_gerando,
                    value: t.valor,
                    title: Text(t.rotulo),
                    subtitle: Text(t.detalhe ?? ''),
                  ),
              ],
            ),
          ),
        ),
      ),
      if (_erro != null) ...[const SizedBox(height: 8), BannerErro(_erro!)],
      const SizedBox(height: 8),
      if (_gerando)
        const Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Expanded(child: Text('Gerando a proposição...')),
          ],
        )
      else
        Row(
          children: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: _gerar,
              icon: const Icon(Icons.bolt),
              label: const Text('Gerar'),
            ),
          ],
        ),
    ],
  );
}
