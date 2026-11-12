import 'package:flutter/material.dart';

import '../../../../../core/formatacao/moeda.dart';
import '../../../../../core/theme/design_tokens.dart';
import '../../../data/models/constituent_model.dart';
import '../../../domain/municipe_form_valores.dart';
import '../../../domain/nivel_apoio.dart';
import '../../../domain/redes_sociais.dart';
import 'campos_basicos.dart';
import 'form_controladores.dart';
import 'seletor_representante.dart';

/// "Detalhes": apoio, voluntário, representante, etiquetas, interesses,
/// redes sociais e observações.
class SecaoDetalhesForm extends StatelessWidget {
  const SecaoDetalhesForm({
    super.key,
    required this.c,
    required this.v,
    required this.representanteNome,
    required this.onChanged,
    required this.onRepresentante,
    this.existente,
  });

  final FormControladores c;
  final MunicipeFormValores v;
  final String? representanteNome;
  final ValueChanged<MunicipeFormValores> onChanged;
  final ValueChanged<RepresentanteResumo?> onRepresentante;

  /// Presente na edição: mostra contribuinte/total (somente leitura).
  final ConstituentModel? existente;

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.md);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TituloSecaoForm('Detalhes'),
        SeletorForm(
          rotulo: 'Nível de Apoio',
          valor: v.nivelApoio,
          opcoes: opcoesNivelApoioParaForm(v.nivelApoio),
          onChanged: (n) => onChanged(v.copyWith(nivelApoio: n)),
        ),
        const SizedBox(height: AppSpacing.sm),
        SwitchListTile(
          value: v.voluntario,
          onChanged: (x) => onChanged(v.copyWith(voluntario: x)),
          title: const Text('É voluntário'),
          contentPadding: EdgeInsets.zero,
          dense: true,
        ),
        if (existente != null) _Contribuicao(m: existente!),
        gap,
        CampoRepresentante(
          rotulo: 'Representante',
          nome: representanteNome,
          onEscolher: () async {
            final r = await escolherRepresentante(context);
            if (r != null) onRepresentante(r);
          },
          onLimpar: () => onRepresentante(null),
        ),
        gap,
        EditorChipsForm(
          rotulo: 'Tags',
          dica: 'Digite uma tag e toque em adicionar',
          itens: v.tags,
          onChanged: (t) => onChanged(v.copyWith(tags: t)),
        ),
        gap,
        EditorChipsForm(
          rotulo: 'Interesses',
          dica: 'Digite um interesse e toque em adicionar',
          itens: v.interesses,
          onChanged: (t) => onChanged(v.copyWith(interesses: t)),
        ),
        gap,
        Text('Redes Sociais', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        for (final r in redesSociais) ...[
          TextFormField(
            controller: c.redes[r.chave],
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: r.rotulo,
              hintText: r.chave == 'other' ? 'Site ou link' : 'Usuário',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        gap,
        TextFormField(
          controller: c.observacoes,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Observações',
            hintText: 'Observações importantes sobre o constituinte',
            alignLabelWithHint: true,
          ),
        ),
      ],
    );
  }
}

class _Contribuicao extends StatelessWidget {
  const _Contribuicao({required this.m});
  final ConstituentModel m;

  @override
  Widget build(BuildContext context) {
    if (!m.contribuinte && m.totalContribuicao <= 0) {
      return const SizedBox.shrink();
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: const Icon(Icons.wallet_rounded),
      title: Text(m.contribuinte ? 'Contribuinte' : 'Contribuições'),
      subtitle: Text(
        'Total de contribuições: ${formatarMoeda(m.totalContribuicao)} '
        '(somente leitura)',
      ),
    );
  }
}
