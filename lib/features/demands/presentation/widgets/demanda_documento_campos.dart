import 'package:flutter/material.dart';

import '../../domain/documento_logica.dart';

/// Campos do passo 1 (formulário de geração) do documento da demanda.
class DemandaDocumentoCampos extends StatelessWidget {
  const DemandaDocumentoCampos({
    super.key,
    required this.tipo,
    required this.aoMudarTipo,
    required this.tom,
    required this.aoMudarTom,
    required this.assunto,
    required this.nome,
    required this.cargo,
    required this.instituicao,
    required this.tratamento,
    required this.contexto,
    required this.prazo,
    required this.aoEscolherPrazo,
    required this.aoLimparPrazo,
    required this.erros,
    required this.habilitado,
  });

  final String tipo;
  final ValueChanged<String> aoMudarTipo;
  final String tom;
  final ValueChanged<String> aoMudarTom;
  final TextEditingController assunto, nome, cargo, instituicao, tratamento;
  final TextEditingController contexto, prazo;
  final VoidCallback aoEscolherPrazo, aoLimparPrazo;
  final Map<String, String> erros;
  final bool habilitado;

  Widget _e(Widget w) =>
      Padding(padding: const EdgeInsets.only(bottom: 12), child: w);

  Widget _txt(
    String rotulo,
    TextEditingController c, {
    String? chaveErro,
    int linhas = 1,
    String? ajuda,
  }) => _e(
    TextField(
      controller: c,
      enabled: habilitado,
      minLines: linhas,
      maxLines: linhas == 1 ? 1 : linhas + 6,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: rotulo,
        helperText: ajuda,
        helperMaxLines: 2,
        border: const OutlineInputBorder(),
        errorText: chaveErro == null ? null : erros[chaveErro],
      ),
    ),
  );

  Widget _drop(
    String rotulo,
    String valor,
    Map<String, String> itens,
    ValueChanged<String> aoMudar,
  ) => DropdownButtonFormField<String>(
    initialValue: valor,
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

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _drop('Tipo', tipo, tiposDocumento, aoMudarTipo)),
            const SizedBox(width: 10),
            Expanded(child: _drop('Tom', tom, tonsDocumento, aoMudarTom)),
          ],
        ),
        const SizedBox(height: 12),
        _txt('Assunto *', assunto, chaveErro: 'assunto'),
        _txt('Destinatário (nome)', nome),
        _txt('Cargo do destinatário', cargo),
        _txt('Instituição', instituicao),
        _txt(
          'Tratamento',
          tratamento,
          ajuda: 'Ex.: Ilustríssimo Senhor. Vazio = a IA escolhe.',
        ),
        _e(
          TextField(
            controller: prazo,
            readOnly: true,
            enabled: habilitado,
            onTap: aoEscolherPrazo,
            decoration: InputDecoration(
              labelText: 'Prazo de resposta',
              border: const OutlineInputBorder(),
              suffixIcon: prazo.text.isEmpty
                  ? const Icon(Icons.event_outlined)
                  : IconButton(
                      tooltip: 'Limpar prazo',
                      icon: const Icon(Icons.clear),
                      onPressed: habilitado ? aoLimparPrazo : null,
                    ),
            ),
          ),
        ),
        _txt(
          'Contexto para a IA',
          contexto,
          linhas: 5,
          ajuda: 'Pré-preenchido com os dados da demanda. Edite à vontade.',
        ),
      ],
    );
  }
}
