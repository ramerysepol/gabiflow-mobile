import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../demands/presentation/widgets/demanda_sheet_base.dart';
import '../../data/emendas_extras_datasource.dart';
import '../../data/models/destinacao_detalhe_modelos.dart';
import '../../data/models/publicacao_modelos.dart';
import '../../domain/operacao_longa.dart';
import '../../domain/publicacao_logica.dart';
import '../providers/emendas_atualizado.dart';
import '../providers/envelopes_providers.dart';
import 'documento_acoes.dart';
import 'emendas_comuns.dart';

/// "Gerar ofício de indicação" por IA. Devolve true se gerou (o ofício vira
/// documento da destinação e a tela deve recarregar).
Future<bool> mostrarSheetOficio(
  BuildContext context, {
  required int destinacaoId,
}) async {
  // O ofício pode ter sido gerado mesmo que a folha seja fechada por gesto
  // (sem "Concluir"): o sinal vem da própria folha.
  var geradoOuEmAndamento = false;
  await abrirSheetDemanda<bool>(
    context,
    (_) => _SheetOficio(
      destinacaoId: destinacaoId,
      aoGerar: () => geradoOuEmAndamento = true,
    ),
  );
  if (geradoOuEmAndamento && context.mounted) emendasAtualizadoDepois(context);
  return geradoOuEmAndamento;
}

class _SheetOficio extends ConsumerStatefulWidget {
  const _SheetOficio({required this.destinacaoId, required this.aoGerar});
  final int destinacaoId;
  final VoidCallback aoGerar;

  @override
  ConsumerState<_SheetOficio> createState() => _State();
}

class _State extends ConsumerState<_SheetOficio> {
  final _dest = TextEditingController();
  final _cargo = TextEditingController();
  final _instr = TextEditingController();
  bool _gerando = false;
  String? _erro;
  OficioGerado? _gerado;

  @override
  void dispose() {
    for (final c in [_dest, _cargo, _instr]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _gerar() async {
    setState(() {
      _gerando = true;
      _erro = null;
    });
    try {
      final r = await ref
          .read(emendasExtrasDsProvider)
          .gerarOficio(
            widget.destinacaoId,
            corpoOficio(
              destinatario: _dest.text,
              cargo: _cargo.text,
              instrucoes: _instr.text,
            ),
          );
      widget.aoGerar();
      if (mounted) setState(() => _gerado = r);
    } catch (e) {
      if (servidorContinuaTrabalhando(e)) {
        // O proxy desistiu, mas o ofício continua sendo gerado no servidor.
        widget.aoGerar();
        if (mounted) {
          avisar(context, mensagemServidorContinua);
          Navigator.pop(context, true);
        }
        return;
      }
      if (mounted) setState(() => _erro = mensagemErroEmenda(e));
    } finally {
      if (mounted) setState(() => _gerando = false);
    }
  }

  void _abrir(OficioGerado g) {
    // O ofício é um documento HTML da destinação; abre na folha do sistema.
    final doc = DocumentoEmenda(
      id: g.documentoId,
      tipo: 'oficio_indicacao',
      nomeOriginal: 'oficio-indicacao-${g.numero.replaceAll('/', '-')}.html',
      mime: 'text/html',
      url:
          '${EmendasExtrasDataSource.base}/destinacoes/${widget.destinacaoId}/documentos/${g.documentoId}',
    );
    abrirDocumentoEmenda(context, ref, doc);
  }

  @override
  Widget build(BuildContext context) {
    final g = _gerado;
    if (g != null) {
      return DemandaSheetCorpo(
        titulo: 'Ofício gerado',
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle, color: Color(0xFF059669)),
                const SizedBox(width: 8),
                Expanded(child: Text(textoOficioGerado(g.numero))),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ele aparece em Documentos desta destinação. Revise o texto antes de enviar.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _abrir(g),
            icon: const Icon(Icons.description_outlined),
            label: const Text('Abrir ofício'),
          ),
          const SizedBox(height: 8),
          DemandaBotaoSheet(
            rotulo: 'Concluir',
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      );
    }
    return DemandaSheetCorpo(
      titulo: 'Gerar ofício de indicação',
      subtitulo:
          'A IA redige o ofício com os dados da destinação e o anexa como documento.',
      children: [
        TextField(
          controller: _dest,
          enabled: !_gerando,
          decoration: const InputDecoration(
            labelText: 'Destinatário',
            hintText: 'ex.: Secretário de Saúde',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _cargo,
          enabled: !_gerando,
          decoration: const InputDecoration(
            labelText: 'Cargo / órgão',
            hintText: 'ex.: Ministério da Saúde',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _instr,
          enabled: !_gerando,
          minLines: 3,
          maxLines: 6,
          maxLength: 4000,
          decoration: const InputDecoration(
            labelText: 'Instruções adicionais',
            hintText: 'Tom, justificativa, prazo, referências à LDO…',
            border: OutlineInputBorder(),
          ),
        ),
        if (_gerando)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Redigindo o ofício… isso pode levar até 2 minutos. Não feche esta tela.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (_erro != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _erro!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        DemandaBotaoSheet(
          rotulo: 'Gerar com IA',
          icone: Icons.auto_awesome,
          carregando: _gerando,
          onPressed: _gerar,
        ),
      ],
    );
  }
}
