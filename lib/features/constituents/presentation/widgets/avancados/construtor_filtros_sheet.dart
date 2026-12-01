import 'package:flutter/material.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../domain/aniversario_avancado.dart';
import '../../../domain/filtro_avancado.dart';
import 'filtros_salvos_secao.dart';
import 'linha_condicao.dart';

/// Abre o construtor; devolve as condições aplicadas (lista vazia = limpar)
/// ou nulo se o usuário cancelou.
Future<List<FiltroAvancado>?> abrirConstrutorFiltros(
  BuildContext context,
  List<FiltroAvancado> atuais,
) {
  return showModalBottomSheet<List<FiltroAvancado>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ConstrutorSheet(atuais: atuais),
  );
}

class _ConstrutorSheet extends StatefulWidget {
  const _ConstrutorSheet({required this.atuais});
  final List<FiltroAvancado> atuais;

  @override
  State<_ConstrutorSheet> createState() => _ConstrutorSheetState();
}

class _ConstrutorSheetState extends State<_ConstrutorSheet> {
  late List<FiltroAvancado> _lista = List.of(widget.atuais);
  int _seq = 0;

  /// Aniversário com data que não existe ou intervalo pela metade: não aplica.
  String? _erro;

  void _aplicar(BuildContext ctx) {
    final erro = primeiroErroAniversario(_lista);
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    Navigator.pop(ctx, _lista);
  }

  FiltroAvancado _nova() => FiltroAvancado(
    id: 'n${DateTime.now().microsecondsSinceEpoch}_${_seq++}',
    campo: 'name',
    operador: 'contains',
  );

  @override
  Widget build(BuildContext context) {
    final validas = _lista.where((f) => f.valido).length;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.sm,
              0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Filtros avançados',
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                ),
                if (_lista.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(() => _lista = []),
                    child: const Text('Limpar tudo'),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                FiltrosSalvosSecao(
                  condicoes: _lista,
                  onCarregar: (l) => setState(() => _lista = List.of(l)),
                ),
                const Divider(height: AppSpacing.xl),
                Text(
                  'Construtor de condições',
                  style: Theme.of(ctx).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                for (var i = 0; i < _lista.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: LinhaCondicao(
                      key: ValueKey(_lista[i].id),
                      filtro: _lista[i],
                      temProxima: i < _lista.length - 1,
                      onChanged: (f) => setState(() {
                        _lista[i] = f;
                        _erro = null;
                      }),
                      onRemover: () => setState(() {
                        _lista.removeAt(i);
                        _erro = null;
                      }),
                    ),
                  ),
                if (_lista.length < maximoFiltrosAvancados)
                  OutlinedButton.icon(
                    onPressed: () => setState(() => _lista.add(_nova())),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Adicionar condição'),
                  ),
                if (_lista.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _lista
                        .where((f) => f.valido)
                        .map((f) => f.descricao())
                        .join(' · '),
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          if (_erro != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                0,
              ),
              child: Text(
                _erro!,
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _aplicar(ctx),
                    child: Text(validas > 0 ? 'Aplicar ($validas)' : 'Aplicar'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
