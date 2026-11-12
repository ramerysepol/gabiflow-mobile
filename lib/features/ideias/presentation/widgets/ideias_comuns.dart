// Peças visuais e utilitários compartilhados pelas telas de Ideias/Proposições.
import 'package:flutter/material.dart';

import '../../../../core/network/friendly_error.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../demands/data/datasources/erro_api.dart';
import '../../domain/ideia_vocabulario.dart';

/// Texto de erro para o usuário (envelope da API ou erro de rede).
String textoDoErro(Object e) => e is ErroApi ? e.mensagem : mensagemAmigavel(e);

void avisar(BuildContext context, String mensagem, {bool erro = false}) {
  final cs = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(mensagem),
        backgroundColor: erro ? cs.error : null,
      ),
    );
}

Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String texto,
  String confirmar = 'Confirmar',
  bool perigo = false,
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
          style: perigo
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(ctx).colorScheme.error,
                )
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmar),
        ),
      ],
    ),
  );
  return r ?? false;
}

class Pilula extends StatelessWidget {
  const Pilula(this.texto, this.cor, {super.key, this.icone});
  final String texto;
  final Color cor;
  final IconData? icone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(AppRadius.full),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icone != null) ...[
          Icon(icone, size: 12, color: cor),
          const SizedBox(width: 3),
        ],
        Flexible(
          child: Text(
            texto,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: cor,
            ),
          ),
        ),
      ],
    ),
  );
}

Color corDoStatus(String status) => switch (status) {
  'analisada' => AppColors.infoLight,
  'aprovada' => AppColors.successLight,
  'em_geracao' => AppColors.warningLight,
  'projeto_gerado' => const Color(0xFF7C3AED),
  'arquivada' => const Color(0xFF94A3B8),
  _ => const Color(0xFF64748B),
};

class ChipStatusIdeia extends StatelessWidget {
  const ChipStatusIdeia(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) =>
      Pilula(rotuloDe(statusIdeia, status), corDoStatus(status));
}

/// Selo de risco do Motor (verde/amarelo/vermelho), com os rótulos da web.
class SeloRiscoChip extends StatelessWidget {
  const SeloRiscoChip(this.selo, {super.key});
  final String selo;

  static (String, Color) _config(String s) => switch (s) {
    'verde' => ('Juridicamente compatível', AppColors.successLight),
    'vermelho' => ('Vício jurídico', AppColors.dangerLight),
    _ => ('Ressalvas jurídicas', AppColors.warningLight),
  };

  @override
  Widget build(BuildContext context) {
    final (rotulo, cor) = _config(selo);
    return Pilula(rotulo, cor, icone: Icons.circle);
  }
}

class EstadoVazio extends StatelessWidget {
  const EstadoVazio({super.key, required this.titulo, this.texto, this.acao});
  final String titulo;
  final String? texto;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lightbulb_outline, size: 44, color: cs.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(titulo, style: tt.titleSmall, textAlign: TextAlign.center),
          if (texto != null) ...[
            const SizedBox(height: 4),
            Text(
              texto!,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
          if (acao != null) ...[const SizedBox(height: 16), acao!],
        ],
      ),
    );
  }
}

class EstadoErro extends StatelessWidget {
  const EstadoErro(this.erro, {super.key, required this.aoTentar});
  final Object erro;
  final VoidCallback aoTentar;

  @override
  Widget build(BuildContext context) => EstadoVazio(
    titulo: 'Não foi possível carregar',
    texto: textoDoErro(erro),
    acao: OutlinedButton(
      onPressed: aoTentar,
      child: const Text('Tentar novamente'),
    ),
  );
}

/// Bloco de espera para operações de IA (leva até ~1 minuto).
class EsperaIa extends StatelessWidget {
  const EsperaIa(this.mensagem, {super.key});
  final String mensagem;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '$mensagem\nPode levar até um minuto; não feche esta tela.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
