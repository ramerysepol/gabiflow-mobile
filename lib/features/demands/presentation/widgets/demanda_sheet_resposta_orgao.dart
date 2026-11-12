import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/demanda_model.dart';
import '../providers/demanda_providers.dart';
import 'demanda_sheet_base.dart';
import 'seletores/erro_texto.dart';

/// Registra a resposta do órgão a um encaminhamento, ou marca "sem resposta".
/// A API recebe só texto e status (a data da resposta é gravada no servidor).
class DemandaSheetRespostaOrgao extends ConsumerStatefulWidget {
  const DemandaSheetRespostaOrgao({
    super.key,
    required this.demandaId,
    required this.encaminhamento,
    this.semResposta = false,
  });

  final int demandaId;
  final DemandaEncaminhamento encaminhamento;
  final bool semResposta;

  @override
  ConsumerState<DemandaSheetRespostaOrgao> createState() => _RespostaState();
}

class _RespostaState extends ConsumerState<DemandaSheetRespostaOrgao> {
  final _texto = TextEditingController();
  bool _salvando = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    var texto = _texto.text.trim();
    if (texto.isEmpty && !widget.semResposta) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escreva a resposta do órgão.')),
      );
      return;
    }
    if (texto.isEmpty) texto = 'Órgão não respondeu dentro do prazo.';
    setState(() => _salvando = true);
    try {
      await ref
          .read(demandaDataSourceProvider)
          .responderEncaminhamento(
            widget.demandaId,
            widget.encaminhamento.id,
            texto: texto,
            semResposta: widget.semResposta,
          );
      if (!mounted) return;
      demandaAtualizada(ref, widget.demandaId);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _salvando = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(erroTexto(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final sem = widget.semResposta;
    return DemandaSheetCorpo(
      titulo: sem ? 'Marcar sem resposta' : 'Registrar resposta',
      subtitulo: widget.encaminhamento.orgao.nome,
      children: [
        TextField(
          controller: _texto,
          minLines: 3,
          maxLines: 8,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: sem ? 'Observação (opcional)' : 'Resposta do órgão',
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        DemandaBotaoSheet(
          rotulo: sem ? 'Marcar sem resposta' : 'Registrar resposta',
          icone: sem
              ? Icons.report_gmailerrorred_outlined
              : Icons.check_rounded,
          carregando: _salvando,
          onPressed: _salvar,
        ),
      ],
    );
  }
}
