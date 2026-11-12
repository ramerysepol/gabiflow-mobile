import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../core/formatacao/moeda.dart';
import '../../../../../core/theme/design_tokens.dart';
import '../../../data/models/constituent_model.dart';
import '../../../domain/formatacao_municipe.dart';
import '../../../domain/genero_escolaridade.dart';
import '../../../domain/redes_sociais.dart';
import 'info_widgets.dart';

bool _tem(String? s) => s != null && s.trim().isNotEmpty;

/// Blocos de dados da ficha, na ordem e com os rótulos do painel.
class DadosFicha extends StatelessWidget {
  const DadosFicha({super.key, required this.c});
  final ConstituentModel c;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final idade = idadeEm(c.dataNascimento, DateTime.now());
    final pessoais = <Widget>[
      if (_tem(c.cpf))
        LinhaInfo(Icons.badge_rounded, 'CPF', formatarCpf(c.cpf!)),
      if (_tem(c.dataNascimento))
        LinhaInfo(
          Icons.cake_rounded,
          'Data de Nascimento',
          '${dataDoTexto(c.dataNascimento)}${idade != null ? ' ($idade anos)' : ''}',
        ),
      if (_tem(c.genero))
        LinhaInfo(Icons.wc_rounded, 'Gênero', rotuloGenero(c.genero)),
      if (_tem(c.profissao))
        LinhaInfo(Icons.work_outline_rounded, 'Profissão', c.profissao!),
      if (_tem(c.educacao))
        LinhaInfo(
          Icons.school_rounded,
          'Escolaridade',
          rotuloEscolaridade(c.educacao),
        ),
      if (_tem(c.renda) && rendaFormatada(c.renda).isNotEmpty)
        LinhaInfo(Icons.attach_money_rounded, 'Renda', rendaFormatada(c.renda)),
      if (_tem(c.origem))
        LinhaInfo(Icons.info_outline_rounded, 'Origem do Cadastro', c.origem!),
      if (_tem(c.ultimoContato))
        LinhaInfo(
          Icons.schedule_rounded,
          'Último Contato',
          dataDoTexto(c.ultimoContato),
        ),
      if (_tem(c.email)) LinhaInfo(Icons.email_rounded, 'Email', c.email!),
      if (_tem(c.telefone))
        LinhaInfo(
          Icons.phone_rounded,
          'Telefone',
          formatarTelefone(c.telefone!),
        ),
      if (_tem(c.whatsapp) && c.whatsapp != c.telefone)
        LinhaInfo(
          Icons.chat_rounded,
          'WhatsApp',
          formatarTelefone(c.whatsapp!),
        ),
    ];

    final endereco = <Widget>[
      if (_tem(c.endereco))
        LinhaInfo(
          Icons.home_rounded,
          'Endereço',
          [
            c.endereco,
            if (_tem(c.numero)) 'nº ${c.numero}',
            if (_tem(c.complemento)) c.complemento,
          ].join(', '),
        ),
      if (_tem(c.bairro)) LinhaInfo(Icons.map_rounded, 'Bairro', c.bairro!),
      if (_tem(c.cidade) || _tem(c.estado))
        LinhaInfo(
          Icons.location_city_rounded,
          'Cidade',
          [c.cidade, c.estado].where(_tem).join(' - '),
        ),
      if (_tem(c.cep))
        LinhaInfo(Icons.pin_drop_rounded, 'CEP', formatarCep(c.cep!)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TituloSecaoFicha('Informações pessoais'),
        const SizedBox(height: AppSpacing.sm),
        if (pessoais.isEmpty)
          const CartaoVazio(
            icone: Icons.person_outline_rounded,
            texto: 'Nenhuma informação pessoal cadastrada.',
          )
        else
          CartaoInfo(children: pessoais),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (_tem(c.nivelApoio)) SeloApoio(nivel: c.nivelApoio!),
            Chip(
              avatar: Icon(
                Icons.volunteer_activism_rounded,
                size: 16,
                color: c.voluntario ? Colors.green : cs.outline,
              ),
              label: Text(c.voluntario ? 'Voluntário: Sim' : 'Voluntário: Não'),
              visualDensity: VisualDensity.compact,
            ),
            if (c.contribuinte || c.totalContribuicao > 0)
              Chip(
                avatar: const Icon(Icons.wallet_rounded, size: 16),
                label: Text(
                  'Contribuições: ${formatarMoeda(c.totalContribuicao)}',
                ),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        if (endereco.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          const TituloSecaoFicha('Endereço'),
          const SizedBox(height: AppSpacing.sm),
          CartaoInfo(children: endereco),
        ],
        if (c.representante != null) ...[
          const SizedBox(height: AppSpacing.md),
          const TituloSecaoFicha('Liderança responsável'),
          const SizedBox(height: AppSpacing.sm),
          CartaoInfo(
            children: [
              LinhaInfo(
                Icons.groups_rounded,
                c.representante!.nome,
                c.representante!.descricao.isEmpty
                    ? 'Representante'
                    : c.representante!.descricao,
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        const TituloSecaoFicha('Redes sociais'),
        const SizedBox(height: AppSpacing.sm),
        _Redes(redes: c.redesSociais),
        if (c.interesses.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          const TituloSecaoFicha('Interesses'),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [for (final i in c.interesses) Chip(label: Text(i))],
          ),
        ],
      ],
    );
  }
}

class _Redes extends StatelessWidget {
  const _Redes({required this.redes});
  final Map<String, String> redes;

  static const _icones = {
    'facebook': Icons.facebook_rounded,
    'instagram': Icons.camera_alt_outlined,
    'twitter': Icons.alternate_email_rounded,
    'linkedin': Icons.work_outline_rounded,
    'other': Icons.public_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final itens = [
      for (final r in redesSociais)
        if (redes[r.chave] != null)
          LinhaInfo(
            _icones[r.chave] ?? Icons.public_rounded,
            r.rotulo,
            redes[r.chave]!,
            onTap: () {
              final uri = linkRedeSocial(r.chave, redes[r.chave]!);
              if (uri != null) {
                launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
          ),
    ];
    if (itens.isEmpty) {
      return const CartaoVazio(
        icone: Icons.public_off_rounded,
        texto: 'Nenhuma rede social cadastrada.',
      );
    }
    return CartaoInfo(children: itens);
  }
}
