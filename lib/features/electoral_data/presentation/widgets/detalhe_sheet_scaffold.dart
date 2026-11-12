import 'package:flutter/material.dart';

import '../providers/coligacoes_providers.dart';
import 'municipio_filtro_chip.dart';

/// Estrutura comum das sheets de partido e coligação: alça, filtro de
/// município e abas Estatísticas | Candidatos | Municípios. Só a aba ativa é
/// construída, então Candidatos e Municípios carregam sob demanda.
class DetalheSheetScaffold extends StatefulWidget {
  const DetalheSheetScaffold({
    super.key,
    required this.municipio,
    required this.onMunicipio,
    required this.estatisticas,
    required this.candidatos,
    required this.municipios,
  });

  final MunicipioSel? municipio;
  final ValueChanged<MunicipioSel?> onMunicipio;
  final WidgetBuilder estatisticas;
  final WidgetBuilder candidatos;
  final WidgetBuilder municipios;

  @override
  State<DetalheSheetScaffold> createState() => _DetalheSheetScaffoldState();
}

class _DetalheSheetScaffoldState extends State<DetalheSheetScaffold>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this)
      ..addListener(() {
        if (!_tab.indexIsChanging) setState(() {});
      });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final altura = MediaQuery.sizeOf(context).height * 0.88;
    final builders = [
      widget.estatisticas,
      widget.candidatos,
      widget.municipios,
    ];
    return SizedBox(
      height: altura,
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: cs.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: MunicipioFiltroChip(
                valor: widget.municipio,
                onChanged: widget.onMunicipio,
              ),
            ),
          ),
          TabBar(
            controller: _tab,
            tabs: const [
              Tab(text: 'Estatísticas'),
              Tab(text: 'Candidatos'),
              Tab(text: 'Municípios'),
            ],
          ),
          Expanded(child: builders[_tab.index](context)),
        ],
      ),
    );
  }
}
