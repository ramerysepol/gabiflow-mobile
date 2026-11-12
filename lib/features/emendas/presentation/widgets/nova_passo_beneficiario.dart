import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../demands/data/models/emenda_destinacao_model.dart'
    show MunicipioRecente;
import '../../../demands/presentation/widgets/pedido_emenda_municipio.dart';
import '../../data/models/painel_modelos.dart';
import '../../domain/emendas_vocabulario.dart';
import '../../domain/nova_destinacao_logica.dart';

/// Passo 2: beneficiário (município via IBGE, entidade ou órgão), com
/// sugestões das entidades recentes.
class NovaPassoBeneficiario extends StatefulWidget {
  const NovaPassoBeneficiario({
    super.key,
    required this.f,
    required this.opcoes,
    required this.erros,
    required this.aoMudar,
  });

  final NovaDestinacaoForm f;
  final OpcoesEmendas opcoes;
  final Map<String, String> erros;
  final VoidCallback aoMudar;

  @override
  State<NovaPassoBeneficiario> createState() => _State();
}

class _State extends State<NovaPassoBeneficiario> {
  late final _nome = TextEditingController(text: widget.f.beneficiarioNome);
  late final _cnpj = TextEditingController(text: widget.f.cnpj);
  late final _bairro = TextEditingController(text: widget.f.bairro);

  @override
  void dispose() {
    _nome.dispose();
    _cnpj.dispose();
    _bairro.dispose();
    super.dispose();
  }

  NovaDestinacaoForm get _f => widget.f;

  void _trocarTipo(String tipo) {
    _f.beneficiarioTipo = tipo;
    final nome = tipo == 'municipio' && _f.municipioNome != null
        ? nomeBeneficiarioMunicipio(_f.municipioNome!)
        : '';
    _f.beneficiarioNome = nome;
    _nome.text = nome;
    widget.aoMudar();
  }

  void _escolherMunicipio(String ibge, String nome, String uf) {
    _f
      ..municipioIbge = ibge
      ..municipioNome = nome
      ..uf = uf;
    if (_f.beneficiarioTipo == 'municipio' &&
        nomeEhAutomatico(_f.beneficiarioNome)) {
      _f.beneficiarioNome = nomeBeneficiarioMunicipio(nome);
      _nome.text = _f.beneficiarioNome;
    }
    widget.aoMudar();
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final tipo = _f.beneficiarioTipo;
    final recentes = widget.opcoes.entidadesRecentes
        .where((e) => e.tipo == tipo)
        .take(6)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quem recebe o recurso?', style: tt.titleSmall),
        Text(
          'Só beneficiários institucionais — pessoa física não é permitida.',
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: [
            for (final t in const ['municipio', 'entidade', 'orgao'])
              ButtonSegment(
                value: t,
                label: Text(
                  const {
                    'municipio': 'Município',
                    'entidade': 'Entidade',
                    'orgao': 'Órgão',
                  }[t]!,
                ),
              ),
          ],
          selected: {tipo},
          onSelectionChanged: (s) => _trocarTipo(s.first),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            rotulo(rotuloBeneficiario, tipo),
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: 12),
        PedidoEmendaMunicipio(
          recentes: [
            for (final m in widget.opcoes.municipiosRecentes)
              MunicipioRecente(ibge: m.ibge, nome: m.nome, uf: m.uf),
          ],
          nome: _f.municipioNome,
          uf: _f.uf,
          obrigatorio: tipo == 'municipio',
          erro: widget.erros['municipio'],
          aoEscolher: _escolherMunicipio,
          aoLimpar: () {
            _f
              ..municipioIbge = null
              ..municipioNome = null
              ..uf = null;
            widget.aoMudar();
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _nome,
          onChanged: (v) => _f.beneficiarioNome = v,
          decoration: InputDecoration(
            labelText: switch (tipo) {
              'municipio' => 'Prefeitura / fundo municipal *',
              'entidade' => 'Nome da entidade *',
              _ => 'Órgão público *',
            },
            errorText: widget.erros['beneficiarioNome'],
            border: const OutlineInputBorder(),
          ),
        ),
        if (tipo == 'entidade') ...[
          const SizedBox(height: 12),
          TextField(
            controller: _cnpj,
            keyboardType: TextInputType.number,
            inputFormatters: [
              TextInputFormatter.withFunction((_, novo) {
                final t = formatarCnpj(novo.text);
                return TextEditingValue(
                  text: t,
                  selection: TextSelection.collapsed(offset: t.length),
                );
              }),
            ],
            onChanged: (v) => _f.cnpj = v,
            decoration: InputDecoration(
              labelText: 'CNPJ',
              hintText: '00.000.000/0000-00',
              errorText: widget.erros['cnpj'],
              border: const OutlineInputBorder(),
            ),
          ),
        ],
        if (recentes.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final e in recentes)
                ActionChip(
                  label: SizedBox(
                    width: 200,
                    child: Text(e.nome, overflow: TextOverflow.ellipsis),
                  ),
                  onPressed: () {
                    _f.beneficiarioNome = e.nome;
                    _nome.text = e.nome;
                    if (tipo == 'entidade') {
                      _f.cnpj = formatarCnpj(e.cnpj ?? '');
                      _cnpj.text = _f.cnpj;
                    }
                    widget.aoMudar();
                  },
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _bairro,
          onChanged: (v) => _f.bairro = v,
          decoration: InputDecoration(
            labelText: 'Bairro / localidade',
            helperText: 'Usado no radar territorial por bairro',
            errorText: widget.erros['bairro'],
            border: const OutlineInputBorder(),
          ),
        ),
      ],
    );
  }
}
