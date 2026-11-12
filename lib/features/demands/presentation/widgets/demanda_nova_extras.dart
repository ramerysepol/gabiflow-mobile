import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/models/demanda_extras.dart';
import '../../data/models/demanda_model.dart';
import 'demanda_saude_form.dart';
import 'demanda_tags_campo.dart';
import 'seletores/campo_seletor.dart';
import 'seletores/seletor_orgao.dart';
import 'seletores/seletor_responsavel.dart';

/// Campos complementares da nova demanda: órgão, responsável, tags,
/// observações e data da solicitação.
class DemandaNovaExtras extends StatelessWidget {
  const DemandaNovaExtras({
    super.key,
    required this.opcoes,
    required this.orgao,
    required this.responsavel,
    required this.tags,
    required this.observacoes,
    required this.dataSolicitacao,
    required this.iaCampos,
    required this.aoOrgao,
    required this.aoResponsavel,
    required this.aoTags,
    required this.aoData,
    required this.aoEscolherData,
  });

  final DemandaOpcoes? opcoes;
  final DemandaOrgao? orgao;
  final DemandaPessoa? responsavel;
  final List<String> tags;
  final TextEditingController observacoes;
  final DateTime? dataSolicitacao;
  final Set<String> iaCampos;
  final ValueChanged<DemandaOrgao?> aoOrgao;
  final ValueChanged<DemandaPessoa?> aoResponsavel;
  final ValueChanged<List<String>> aoTags;
  final ValueChanged<DateTime?> aoData;
  final VoidCallback aoEscolherData;

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.md);
    return Column(
      children: [
        SeletorOrgao(
          orgaos: opcoes?.orgaos ?? const [],
          selecionado: orgao,
          rotulo: 'Órgão de destino (opcional)',
          badge: iaCampos.contains('orgao') ? const IaBadge() : null,
          aoAlterar: aoOrgao,
        ),
        gap,
        SeletorResponsavel(
          responsaveis: opcoes?.responsaveis ?? const [],
          selecionado: responsavel,
          aoAlterar: aoResponsavel,
        ),
        gap,
        DemandaTagsCampo(
          tags: tags,
          badge: iaCampos.contains('tags') ? const IaBadge() : null,
          aoAlterar: aoTags,
        ),
        gap,
        TextFormField(
          controller: observacoes,
          minLines: 2,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Observações (opcional)',
            border: OutlineInputBorder(),
          ),
        ),
        gap,
        CampoSeletor(
          rotulo: 'Data da solicitação',
          placeholder: 'Hoje (padrão)',
          valor: dataSolicitacao == null
              ? null
              : DateFormat('dd/MM/yyyy').format(dataSolicitacao!),
          icone: Icons.event_outlined,
          aoTocar: aoEscolherData,
          aoLimpar: () => aoData(null),
        ),
      ],
    );
  }
}
