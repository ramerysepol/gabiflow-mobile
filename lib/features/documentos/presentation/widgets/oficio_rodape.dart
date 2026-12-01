import 'package:flutter/material.dart';

const _spinner = SizedBox(
  width: 18,
  height: 18,
  child: CircularProgressIndicator(strokeWidth: 2),
);

/// Rodapé fixo fora da rolagem: um botão principal, com erro opcional acima.
class OficioRodape extends StatelessWidget {
  const OficioRodape({super.key, required this.filhos, this.erro});
  final List<Widget> filhos;
  final String? erro;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      elevation: 3,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (erro != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(erro!, style: TextStyle(color: cs.error)),
                ),
              Row(children: filhos),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Gerar com IA" (passo 1).
class BotaoGerarIa extends StatelessWidget {
  const BotaoGerarIa({
    super.key,
    required this.ocupado,
    required this.rotulo,
    required this.aoTocar,
  });
  final bool ocupado;
  final String rotulo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) => Expanded(
    child: SizedBox(
      height: 48,
      child: FilledButton.icon(
        onPressed: ocupado ? null : aoTocar,
        icon: ocupado ? _spinner : const Icon(Icons.auto_awesome),
        label: Text(rotulo),
      ),
    ),
  );
}

/// "Abrir PDF" + "Salvar" (passo 2).
class BotoesRevisao extends StatelessWidget {
  const BotoesRevisao({
    super.key,
    required this.ocupado,
    required this.aoAbrirPdf,
    required this.aoSalvar,
  });
  final bool ocupado;
  final VoidCallback aoAbrirPdf, aoSalvar;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: ocupado ? null : aoAbrirPdf,
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: const Text('Abrir PDF'),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: ocupado ? null : aoSalvar,
              icon: ocupado ? _spinner : const Icon(Icons.save_outlined),
              label: const Text('Salvar'),
            ),
          ),
        ),
      ],
    ),
  );
}
