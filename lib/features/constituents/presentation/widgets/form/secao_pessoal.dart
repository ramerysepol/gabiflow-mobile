import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../../../core/widgets/app_input_field.dart';
import '../../../domain/genero_escolaridade.dart';
import '../../../domain/municipe_form_valores.dart';
import '../../../domain/validadores_municipe.dart';
import 'campos_basicos.dart';
import 'form_controladores.dart';

/// "Informações pessoais" (mesmo agrupamento do formulário do painel).
class SecaoPessoalForm extends StatelessWidget {
  const SecaoPessoalForm({
    super.key,
    required this.c,
    required this.v,
    required this.onChanged,
  });

  final FormControladores c;
  final MunicipeFormValores v;
  final ValueChanged<MunicipeFormValores> onChanged;

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.md);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TituloSecaoForm('Informações pessoais'),
        AppInputField(
          label: 'Nome completo *',
          controller: c.nome,
          keyboardType: TextInputType.name,
          textInputAction: TextInputAction.next,
          validator: (t) =>
              t == null || t.trim().isEmpty ? 'Nome é obrigatório' : null,
        ),
        gap,
        TextFormField(
          controller: c.email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          validator: validarEmail,
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        gap,
        TextFormField(
          controller: c.telefone,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          inputFormatters: [c.telefoneMask],
          validator: validarTelefone,
          decoration: const InputDecoration(
            labelText: 'Telefone',
            helperText: 'Também usado para o envio de mensagens (WhatsApp)',
          ),
        ),
        gap,
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: c.cpf,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [c.cpfMask],
                validator: validarCpf,
                decoration: const InputDecoration(labelText: 'CPF'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: CampoDataForm(
                rotulo: 'Data de Nascimento',
                valor: v.dataNascimento,
                onChanged: (d) => onChanged(v.copyWith(dataNascimento: d)),
              ),
            ),
          ],
        ),
        gap,
        SeletorForm(
          rotulo: 'Gênero',
          valor: v.genero,
          opcoes: generosWeb,
          onChanged: (g) => onChanged(v.copyWith(genero: g)),
        ),
        gap,
        AppInputField(
          label: 'Profissão',
          controller: c.profissao,
          textInputAction: TextInputAction.next,
        ),
        gap,
        SeletorForm(
          rotulo: 'Escolaridade',
          valor: v.educacao,
          opcoes: opcoesEscolaridadeParaForm(v.educacao),
          onChanged: (e) => onChanged(v.copyWith(educacao: e)),
        ),
        gap,
        TextFormField(
          controller: c.renda,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          validator: validarRenda,
          decoration: const InputDecoration(
            labelText: 'Renda',
            prefixText: 'R\$ ',
            hintText: '1500,50',
          ),
        ),
        gap,
        AppInputField(
          label: 'Origem do Cadastro',
          controller: c.origem,
          textInputAction: TextInputAction.next,
        ),
        gap,
        CampoDataForm(
          rotulo: 'Último Contato',
          valor: v.ultimoContato,
          onChanged: (d) => onChanged(v.copyWith(ultimoContato: d)),
        ),
      ],
    );
  }
}
