import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/friendly_error.dart';
import '../../data/models/demanda_model.dart';
import '../providers/demanda_providers.dart';
import 'demanda_saude_form.dart';
import 'demanda_sheet_base.dart';

/// Edita os dados de saúde da demanda (PATCH `saude`).
class DemandaSheetSaude extends ConsumerStatefulWidget {
  const DemandaSheetSaude({super.key, required this.demanda});
  final DemandaDetalhe demanda;

  @override
  ConsumerState<DemandaSheetSaude> createState() => _SaudeSheetState();
}

class _SaudeSheetState extends ConsumerState<DemandaSheetSaude> {
  final _c = SaudeFormController();
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final s = widget.demanda.saude;
    if (s != null) _c.preencher(s);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_c.outraPessoa && _c.paciente.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe o nome do paciente.')),
      );
      return;
    }
    setState(() => _salvando = true);
    try {
      await ref.read(demandaDataSourceProvider).editar(widget.demanda.id, {
        'saude': _c.toPatch(),
      });
      if (!mounted) return;
      demandaAtualizada(ref, widget.demanda.id);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _salvando = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensagemAmigavel(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = ref.watch(demandaOpcoesProvider).valueOrNull;
    return DemandaSheetCorpo(
      titulo: 'Editar dados de saúde',
      children: [
        DemandaSaudeForm(
          controller: _c,
          especialidades: o?.especialidades ?? const [],
          unidadesSaude: o?.unidadesSaude ?? const [],
          nomeMunicipe: widget.demanda.municipe?.nome,
        ),
        const SizedBox(height: 16),
        DemandaBotaoSheet(
          rotulo: 'Salvar dados de saúde',
          carregando: _salvando,
          onPressed: _salvar,
        ),
      ],
    );
  }
}
