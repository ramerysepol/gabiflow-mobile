import 'package:flutter/material.dart';

/// Abre um bottom sheet padrao das acoes do modulo.
Future<T?> abrirSheetFin<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: builder,
    );

/// Corpo comum: titulo, rolagem e espaco para o teclado.
class FinSheetCorpo extends StatelessWidget {
  const FinSheetCorpo({
    super.key,
    required this.titulo,
    required this.children,
    this.subtitulo,
  });
  final String titulo;
  final String? subtitulo;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(titulo, style: tt.titleMedium),
            if (subtitulo != null)
              Text(
                subtitulo!,
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Botao de confirmacao com carregamento.
class FinBotaoSheet extends StatelessWidget {
  const FinBotaoSheet({
    super.key,
    required this.rotulo,
    required this.onPressed,
    this.carregando = false,
    this.perigo = false,
    this.icone = Icons.check_rounded,
  });
  final String rotulo;
  final VoidCallback? onPressed;
  final bool carregando;
  final bool perigo;
  final IconData icone;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    style: perigo
        ? FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
          )
        : null,
    onPressed: carregando ? null : onPressed,
    icon: carregando
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(icone),
    label: Text(rotulo),
  );
}
