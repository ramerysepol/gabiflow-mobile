import 'package:flutter/material.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../../../core/widgets/app_input_field.dart';
import '../../../domain/municipe_form_valores.dart';
import 'campos_basicos.dart';
import 'form_controladores.dart';

class SecaoEnderecoForm extends StatelessWidget {
  const SecaoEnderecoForm({
    super.key,
    required this.c,
    required this.v,
    required this.onChanged,
    this.onBuscarCep,
    this.buscandoCep = false,
  });

  final FormControladores c;
  final MunicipeFormValores v;
  final ValueChanged<MunicipeFormValores> onChanged;

  /// Busca o endereço pelo CEP (e as coordenadas). Nulo esconde o botão.
  final VoidCallback? onBuscarCep;
  final bool buscandoCep;

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.md);
    final semNumero = c.numero.text.trim().toUpperCase() == 'S/N';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TituloSecaoForm('Endereço'),
        TextFormField(
          controller: c.cep,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          inputFormatters: [c.cepMask],
          decoration: InputDecoration(
            labelText: 'CEP',
            helperText: v.latitude != null && v.longitude != null
                ? 'Localização no mapa encontrada'
                : null,
            suffixIcon: onBuscarCep == null
                ? null
                : buscandoCep
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    tooltip: 'Buscar endereço pelo CEP',
                    icon: const Icon(Icons.search_rounded),
                    onPressed: onBuscarCep,
                  ),
          ),
          onFieldSubmitted: (_) => onBuscarCep?.call(),
        ),
        gap,
        AppInputField(
          label: 'Rua',
          controller: c.endereco,
          textInputAction: TextInputAction.next,
        ),
        gap,
        Row(
          children: [
            Expanded(
              child: AppInputField(
                label: 'Número',
                controller: c.numero,
                textInputAction: TextInputAction.next,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            FilterChip(
              label: const Text('S/N'),
              selected: semNumero,
              onSelected: (marcado) {
                c.numero.text = marcado ? 'S/N' : '';
                onChanged(v);
              },
            ),
          ],
        ),
        gap,
        AppInputField(
          label: 'Complemento',
          controller: c.complemento,
          hintText: 'Apto, Bloco, etc.',
          textInputAction: TextInputAction.next,
        ),
        gap,
        AppInputField(
          label: 'Bairro',
          controller: c.bairro,
          textInputAction: TextInputAction.next,
        ),
        gap,
        Row(
          children: [
            Expanded(
              flex: 3,
              child: AppInputField(
                label: 'Cidade',
                controller: c.cidade,
                textInputAction: TextInputAction.next,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 2,
              child: SeletorForm(
                rotulo: 'Estado',
                valor: v.estado,
                opcoes: [for (final uf in ufsBrasil) (valor: uf, rotulo: uf)],
                onChanged: (uf) => onChanged(v.copyWith(estado: uf)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
