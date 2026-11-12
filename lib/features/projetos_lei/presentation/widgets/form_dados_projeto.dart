import 'package:flutter/material.dart';

import '../../data/projeto_lei_models.dart';
import '../../domain/tipo_proposicao.dart';
import 'analise_motor_card.dart';
import 'comuns.dart';

/// Passo 1: tema, descricao, esfera, cargo e contexto + analise do Motor.
class FormDadosProjeto extends StatefulWidget {
  const FormDadosProjeto({
    super.key,
    required this.dados,
    required this.aoMudar,
    required this.aoEsfera,
    required this.aoContinuar,
    required this.aoPular,
    required this.aoAnalisar,
    required this.carregando,
    required this.analisando,
    this.analise,
    this.erro,
  });

  final DadosProjeto dados;
  final ValueChanged<DadosProjeto> aoMudar;
  final ValueChanged<String> aoEsfera;
  final VoidCallback aoContinuar;
  final VoidCallback aoPular;
  final VoidCallback aoAnalisar;
  final bool carregando;
  final bool analisando;
  final Map<String, dynamic>? analise;
  final String? erro;

  @override
  State<FormDadosProjeto> createState() => _State();
}

class _State extends State<FormDadosProjeto> {
  late final _tema = TextEditingController(text: widget.dados.tema);
  late final _desc = TextEditingController(text: widget.dados.descricao);
  late final _ctx = TextEditingController(text: widget.dados.contextoAdicional);

  @override
  void dispose() {
    _tema.dispose();
    _desc.dispose();
    _ctx.dispose();
    super.dispose();
  }

  void _emitir() => widget.aoMudar(
    widget.dados.copiaCom(
      tema: _tema.text,
      descricao: _desc.text,
      contextoAdicional: _ctx.text,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final d = widget.dados;
    final ocupado = widget.carregando || widget.analisando;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _tema,
          onChanged: (_) => _emitir(),
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Tema *',
            hintText: 'Ex.: Isenção de pedágio para veículos elétricos',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _desc,
          onChanged: (_) => _emitir(),
          minLines: 4,
          maxLines: 8,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Descrição detalhada *',
            hintText: 'O que a lei deve fazer, quem beneficia, obrigações...',
            alignLabelWithHint: true,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        Text('Esfera', style: Theme.of(context).textTheme.labelLarge),
        Wrap(
          spacing: 8,
          children: [
            for (final e in esferasProjeto)
              ChoiceChip(
                label: Text(rotuloEsfera(e)),
                selected: d.esfera == e,
                onSelected: (_) => widget.aoEsfera(e),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Cargo do propositor',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final c in rotuloCargo.entries)
              ChoiceChip(
                label: Text(c.value),
                selected: d.cargo == c.key,
                onSelected: (_) => widget.aoMudar(d.copiaCom(cargo: c.key)),
              ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _ctx,
          onChanged: (_) => _emitir(),
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Contexto adicional (opcional)',
            hintText:
                'Referências, justificativas políticas, dados de apoio...',
            alignLabelWithHint: true,
            border: OutlineInputBorder(),
          ),
        ),
        if (widget.erro != null) ...[
          const SizedBox(height: 12),
          BannerErro(widget.erro!),
        ],
        if (widget.analise != null) ...[
          const SizedBox(height: 12),
          AnaliseMotorCard(analise: widget.analise!),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: ocupado || !d.valido ? null : widget.aoContinuar,
          icon: widget.carregando
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.help_outline),
          label: Text(
            widget.carregando
                ? 'Analisando tema...'
                : 'Continuar para perguntas',
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: ocupado || !d.valido ? null : widget.aoAnalisar,
                icon: widget.analisando
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.balance_outlined, size: 18),
                label: const Text('Checar constitucionalidade'),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: ocupado || !d.valido ? null : widget.aoPular,
              child: const Text('Pular perguntas'),
            ),
          ],
        ),
      ],
    );
  }
}
