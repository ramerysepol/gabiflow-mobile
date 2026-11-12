import 'package:flutter/material.dart';

import '../../domain/documento_vocab.dart';

/// Controladores do formulário de novo documento.
class ControladoresDocumento {
  final assunto = TextEditingController();
  final nome = TextEditingController();
  final cargo = TextEditingController();
  final instituicao = TextEditingController();
  final tratamento = TextEditingController(text: tratamentoPadrao);
  final finalidade = TextEditingController();
  final prazo = TextEditingController();
  final detalhes = TextEditingController();
  final extras = TextEditingController();

  void dispose() {
    for (final c in [
      assunto,
      nome,
      cargo,
      instituicao,
      tratamento,
      finalidade,
      prazo,
      detalhes,
      extras,
    ]) {
      c.dispose();
    }
  }
}

/// Passo 1: os mesmos campos da página de criação da web.
class DocumentoFormCampos extends StatelessWidget {
  const DocumentoFormCampos({
    super.key,
    required this.c,
    required this.tipo,
    required this.tom,
    required this.erros,
    required this.aoMudarTipo,
    required this.aoMudarTom,
  });

  final ControladoresDocumento c;
  final String tipo, tom;
  final Map<String, String> erros;
  final ValueChanged<String> aoMudarTipo, aoMudarTom;

  Widget _campo(
    String rotulo,
    TextEditingController ctl, {
    String? dica,
    int linhas = 1,
    String? erro,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: ctl,
      minLines: linhas,
      maxLines: linhas == 1 ? 1 : linhas + 3,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: rotulo,
        hintText: dica,
        errorText: erro,
      ),
    ),
  );

  Widget _lista(
    String rotulo,
    String valor,
    Map<String, String> ops,
    ValueChanged<String> ao, {
    String? erro,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField<String>(
      initialValue: valor,
      isExpanded: true,
      decoration: InputDecoration(labelText: rotulo, errorText: erro),
      items: [
        for (final e in ops.entries)
          DropdownMenuItem(value: e.key, child: Text(e.value)),
      ],
      onChanged: (v) => v == null ? null : ao(v),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _lista(
          'Tipo de documento',
          tipo,
          tiposCriacao,
          aoMudarTipo,
          erro: erros['tipo'],
        ),
        _campo(
          'Assunto *',
          c.assunto,
          dica: 'Ex.: Inclusão de rota de ônibus no bairro Centro',
          erro: erros['assunto'],
        ),
        Text('Destinatário', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        _campo('Nome', c.nome, dica: 'Ex.: João da Silva'),
        _campo(
          'Cargo',
          c.cargo,
          dica: 'Ex.: Secretário Municipal de Transportes',
        ),
        _campo(
          'Órgão / instituição',
          c.instituicao,
          dica: 'Ex.: Secretaria Municipal de Transportes',
        ),
        _campo('Tratamento', c.tratamento),
        _campo(
          'Finalidade',
          c.finalidade,
          dica: 'Ex.: Solicitar atendimento urgente',
        ),
        _campo('Data / prazo', c.prazo, dica: 'Ex.: 15 de maio de 2026'),
        _lista('Tom', tom, tonsDocumento, aoMudarTom),
        _campo(
          'Detalhes para a IA',
          c.detalhes,
          linhas: 4,
          dica: 'Descreva o máximo de detalhes relevantes',
        ),
        _campo('Informações adicionais', c.extras, linhas: 2),
      ],
    );
  }
}
