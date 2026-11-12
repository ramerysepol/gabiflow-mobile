// Pecas visuais compartilhadas pelas telas de Equipe e Administracao.
import 'package:flutter/material.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../demands/data/datasources/erro_api.dart';

/// Mensagem legivel de qualquer erro (ErroApi traz a frase do servidor).
String erroEquipe(Object e) {
  if (e is ErroApi) return e.mensagem;
  if (e is Exception && e.runtimeType.toString() == '_Exception') {
    return e.toString().replaceFirst('Exception: ', '');
  }
  return mensagemAmigavel(e);
}

void avisar(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(mensagem)));
}

Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String texto,
  String rotulo = 'Excluir',
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: Text(texto),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(rotulo),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Erro com botao de tentar de novo.
class EstadoErro extends StatelessWidget {
  const EstadoErro({super.key, required this.erro, required this.onTentar});
  final Object erro;
  final VoidCallback onTentar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, size: 40, color: cs.error),
            const SizedBox(height: 8),
            Text(
              erroEquipe(erro),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onTentar,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tentar de novo'),
            ),
          ],
        ),
      ),
    );
  }
}

class EstadoVazio extends StatelessWidget {
  const EstadoVazio({super.key, required this.icone, required this.texto});
  final IconData icone;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 44, color: cs.onSurfaceVariant),
            const SizedBox(height: 10),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// Linha "rotulo: valor" do detalhe.
class LinhaInfo extends StatelessWidget {
  const LinhaInfo(this.rotulo, this.valor, {super.key, this.mono = false});
  final String rotulo;
  final String? valor;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    if (valor == null || valor!.isEmpty) return const SizedBox.shrink();
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rotulo,
            style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          SelectableText(
            valor!,
            style: mono
                ? tt.bodySmall?.copyWith(fontFamily: 'monospace')
                : tt.bodyMedium,
          ),
        ],
      ),
    );
  }
}

/// Pilula pequena colorida (papel, status, acao).
class Pilula extends StatelessWidget {
  const Pilula(this.texto, {super.key, this.cor, this.fundo});
  final String texto;
  final Color? cor;
  final Color? fundo;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: fundo ?? cs.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        texto,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: cor ?? cs.onSecondaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Campo de texto padrao dos formularios.
InputDecoration decoracao(String rotulo, {String? erro, Widget? sufixo}) =>
    InputDecoration(
      labelText: rotulo,
      border: const OutlineInputBorder(),
      errorText: erro,
      suffixIcon: sufixo,
    );

/// Rotulo de secao dentro de formularios longos.
class TituloSecao extends StatelessWidget {
  const TituloSecao(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 10),
    child: Text(texto, style: Theme.of(context).textTheme.titleSmall),
  );
}
