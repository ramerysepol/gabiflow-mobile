import 'package:flutter/material.dart';

import '../../../data/models/constituent_filters.dart';
import '../../../domain/aniversario_filtro.dart';
import 'filtros_aniversario.dart';

/// Folha curta só de aniversário (hoje / este mês / um dia / um período).
/// Devolve o novo conjunto de filtros (ou null se fechar sem aplicar).
Future<ConstituentFilters?> abrirFolhaAniversario(
  BuildContext context,
  ConstituentFilters atual, {
  int? aniversariantesHoje,
}) {
  return showModalBottomSheet<ConstituentFilters>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => FolhaAniversario(
      atual: atual,
      aniversariantesHoje: aniversariantesHoje,
    ),
  );
}

class FolhaAniversario extends StatefulWidget {
  const FolhaAniversario({
    super.key,
    required this.atual,
    this.aniversariantesHoje,
  });

  final ConstituentFilters atual;
  final int? aniversariantesHoje;

  @override
  State<FolhaAniversario> createState() => _FolhaAniversarioState();
}

class _FolhaAniversarioState extends State<FolhaAniversario> {
  late ConstituentFilters _f = widget.atual;
  late final _dia = TextEditingController(
    text: widget.atual.aniversarioDia ?? '',
  );
  late final _de = TextEditingController(
    text: widget.atual.aniversarioDe ?? '',
  );
  late final _ate = TextEditingController(
    text: widget.atual.aniversarioAte ?? '',
  );
  String? _erro;

  @override
  void dispose() {
    _dia.dispose();
    _de.dispose();
    _ate.dispose();
    super.dispose();
  }

  void _aplicar() {
    final r = validarAniversario(
      _f,
      dia: _dia.text,
      de: _de.text,
      ate: _ate.text,
      exigirPreenchido: true,
    );
    if (r.erro != null) {
      setState(() => _erro = r.erro);
      return;
    }
    Navigator.of(context).pop(r.filtros);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Aniversariantes',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).pop(semAniversario(widget.atual)),
                  child: const Text('Limpar'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SecaoAniversarioFiltro(
              filtros: _f,
              dia: _dia,
              de: _de,
              ate: _ate,
              erro: _erro,
              contagemHoje: widget.aniversariantesHoje,
              onChanged: (f) => setState(() {
                _f = f;
                _erro = null;
              }),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _aplicar,
                child: const Text('Aplicar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
