import 'package:flutter/material.dart';

import '../../../../core/widgets/linha_recolhivel.dart';

/// Controladores do passo 1 (gerar documento): o mesmo conjunto serve ao
/// fluxo a partir da demanda e ao documento avulso.
class ControladoresOficio {
  ControladoresOficio({String tratamento = ''})
    : tratamento = TextEditingController(text: tratamento);

  final assunto = TextEditingController();
  final destinatario = TextEditingController(); // instituição
  final pedido = TextEditingController();
  final instrucoes = TextEditingController();
  final nome = TextEditingController();
  final cargo = TextEditingController();
  final TextEditingController tratamento;
  final prazo = TextEditingController();
  final finalidade = TextEditingController();
  final extras = TextEditingController();

  void dispose() {
    for (final c in [
      assunto,
      destinatario,
      pedido,
      instrucoes,
      nome,
      cargo,
      tratamento,
      prazo,
      finalidade,
      extras,
    ]) {
      c.dispose();
    }
  }
}

/// Passo 1: Tipo e Assunto, Destinatário, Pedido, Instruções e "Mais opções".
class OficioPasso1 extends StatelessWidget {
  const OficioPasso1({
    super.key,
    required this.c,
    required this.tipo,
    required this.tipos,
    required this.aoMudarTipo,
    required this.tom,
    required this.tons,
    required this.aoMudarTom,
    required this.erros,
    required this.habilitado,
    this.dicaDestinatario,
    this.dicaPedido,
    this.aviso,
    this.aoEscolherPrazo,
    this.aoLimparPrazo,
    this.comFinalidadeEExtras = false,
  });

  final ControladoresOficio c;
  final String tipo, tom;
  final Map<String, String> tipos, tons;
  final ValueChanged<String> aoMudarTipo, aoMudarTom;
  final Map<String, String> erros;
  final bool habilitado;
  final String? dicaDestinatario, dicaPedido, aviso;

  /// Quando informado, o prazo é escolhido num calendário (somente leitura).
  final VoidCallback? aoEscolherPrazo, aoLimparPrazo;

  /// Documento avulso: mantém "Finalidade" e "Informações adicionais".
  final bool comFinalidadeEExtras;

  Widget _drop(
    String rotulo,
    String valor,
    Map<String, String> itens,
    ValueChanged<String> aoMudar,
  ) => DropdownButtonFormField<String>(
    initialValue: itens.containsKey(valor) ? valor : null,
    isExpanded: true,
    decoration: InputDecoration(
      labelText: rotulo,
      border: const OutlineInputBorder(),
    ),
    items: [
      for (final e in itens.entries)
        DropdownMenuItem(value: e.key, child: Text(e.value)),
    ],
    onChanged: habilitado ? (v) => aoMudar(v ?? valor) : null,
  );

  Widget _txt(
    String rotulo,
    TextEditingController ctl, {
    String? chaveErro,
    int linhas = 1,
    String? ajuda,
    String? dica,
  }) => TextField(
    controller: ctl,
    enabled: habilitado,
    minLines: linhas,
    maxLines: linhas == 1 ? 1 : linhas + 6,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(
      labelText: rotulo,
      hintText: dica,
      helperText: ajuda,
      helperMaxLines: 2,
      border: const OutlineInputBorder(),
      errorText: chaveErro == null ? null : erros[chaveErro],
    ),
  );

  Widget _prazo() => TextField(
    controller: c.prazo,
    enabled: habilitado,
    readOnly: aoEscolherPrazo != null,
    onTap: aoEscolherPrazo,
    decoration: InputDecoration(
      labelText: 'Prazo de resposta',
      hintText: aoEscolherPrazo == null ? 'Ex.: 15 de maio de 2026' : null,
      border: const OutlineInputBorder(),
      suffixIcon: aoEscolherPrazo == null
          ? null
          : (c.prazo.text.isEmpty
                ? const Icon(Icons.event_outlined)
                : IconButton(
                    tooltip: 'Limpar prazo',
                    icon: const Icon(Icons.clear),
                    onPressed: habilitado ? aoLimparPrazo : null,
                  )),
    ),
  );

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 4, child: _drop('Tipo', tipo, tipos, aoMudarTipo)),
            const SizedBox(width: 10),
            Expanded(
              flex: 6,
              child: _txt('Assunto *', c.assunto, chaveErro: 'assunto'),
            ),
          ],
        ),
        gap,
        _txt('Destinatário', c.destinatario, ajuda: dicaDestinatario),
        gap,
        _txt(
          'Pedido: o que o ofício deve solicitar',
          c.pedido,
          linhas: 5,
          ajuda: dicaPedido,
        ),
        gap,
        _txt(
          'Instruções adicionais (opcional)',
          c.instrucoes,
          dica: 'Ex.: citar a Lei da Fila Única',
        ),
        gap,
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: cs.outlineVariant),
            borderRadius: BorderRadius.circular(14),
          ),
          clipBehavior: Clip.antiAlias,
          child: LinhaRecolhivel(
            titulo: 'Mais opções',
            resumo: 'Cargo, tratamento, tom e prazo de resposta',
            filhos: [
              const SizedBox(height: 4),
              _txt('Nome do destinatário', c.nome),
              gap,
              _txt('Cargo do destinatário', c.cargo),
              gap,
              _txt(
                'Tratamento',
                c.tratamento,
                ajuda: 'Ex.: Ilustríssimo Senhor. Vazio = a IA escolhe.',
              ),
              gap,
              _drop('Tom', tom, tons, aoMudarTom),
              gap,
              _prazo(),
              if (comFinalidadeEExtras) ...[
                gap,
                _txt('Finalidade', c.finalidade),
                gap,
                _txt('Informações adicionais', c.extras, linhas: 2),
              ],
            ],
          ),
        ),
        if (aviso != null) ...[
          const SizedBox(height: 12),
          Text(
            aviso!,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}
