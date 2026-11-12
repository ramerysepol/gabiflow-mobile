import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/friendly_error.dart';
import '../../data/models/emenda_destinacao_model.dart';
import '../providers/emenda_demanda_providers.dart';
import 'seletores/campo_seletor.dart';
import 'seletores/seletor_busca_sheet.dart';
import 'seletores/ufs_brasil.dart';

/// Município do pedido: UF + busca na lista do IBGE (código de 7 dígitos),
/// com os municípios recentes das emendas como atalho.
class PedidoEmendaMunicipio extends ConsumerStatefulWidget {
  const PedidoEmendaMunicipio({
    super.key,
    required this.recentes,
    required this.nome,
    required this.uf,
    required this.aoEscolher,
    required this.aoLimpar,
    this.obrigatorio = false,
    this.erro,
  });

  final List<MunicipioRecente> recentes;
  final String? nome;
  final String? uf;
  final bool obrigatorio;
  final String? erro;
  final void Function(String ibge, String nome, String uf) aoEscolher;
  final VoidCallback aoLimpar;

  @override
  ConsumerState<PedidoEmendaMunicipio> createState() => _State();
}

class _State extends ConsumerState<PedidoEmendaMunicipio> {
  late String _uf = widget.uf ?? 'BA';
  bool _carregando = false;

  OpcaoBusca<MunicipioIbge> _opcao(MunicipioIbge m) =>
      OpcaoBusca(valor: m, chave: m.ibge, titulo: m.nome, secundario: m.uf);

  Future<void> _abrir() async {
    setState(() => _carregando = true);
    List<MunicipioIbge> lista;
    try {
      lista = await ref
          .read(emendaDemandaDataSourceProvider)
          .municipiosDaUf(_uf);
    } catch (e) {
      lista = [
        for (final r in widget.recentes)
          MunicipioIbge(ibge: r.ibge, nome: r.nome, uf: r.uf ?? _uf),
      ];
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Lista do IBGE indisponível (${mensagemAmigavel(e)}). Mostrando municípios recentes.',
            ),
          ),
        );
      }
    }
    if (!mounted) return;
    setState(() => _carregando = false);
    final r = await abrirSeletorBusca<MunicipioIbge>(
      context,
      titulo: 'Município ($_uf)',
      tipoRecentes: 'emenda_municipio',
      hint: 'Buscar município',
      opcoes: lista.map(_opcao).toList(),
      destaques: [
        for (final m in widget.recentes)
          _opcao(MunicipioIbge(ibge: m.ibge, nome: m.nome, uf: m.uf ?? _uf)),
      ],
    );
    final m = r?.valor;
    if (m != null) widget.aoEscolher(m.ibge, m.nome, m.uf);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 92,
              child: DropdownButtonFormField<String>(
                initialValue: _uf,
                decoration: const InputDecoration(
                  labelText: 'UF',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final u in ufsBrasil)
                    DropdownMenuItem(value: u, child: Text(u)),
                ],
                onChanged: (v) => setState(() => _uf = v ?? _uf),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: CampoSeletor(
                rotulo: widget.obrigatorio ? 'Município *' : 'Município',
                placeholder: _carregando
                    ? 'Carregando…'
                    : 'Toque para buscar o município',
                valor: widget.nome == null
                    ? null
                    : '${widget.nome}${widget.uf != null ? ' - ${widget.uf}' : ''}',
                icone: Icons.location_city_outlined,
                aoTocar: _carregando ? () {} : _abrir,
                aoLimpar: widget.aoLimpar,
              ),
            ),
          ],
        ),
        if (widget.erro != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 12),
            child: Text(
              widget.erro!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }
}
