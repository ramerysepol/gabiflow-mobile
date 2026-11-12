import 'package:flutter/material.dart';

import '../../domain/documento_filtro.dart';
import '../../domain/documento_vocab.dart';

/// Busca + filtros de tipo e período (os da web, mais o período).
class DocumentosFiltrosBarra extends StatelessWidget {
  const DocumentosFiltrosBarra({
    super.key,
    required this.busca,
    required this.aoBuscar,
    required this.filtro,
    required this.aoMudar,
  });

  final TextEditingController busca;
  final ValueChanged<String> aoBuscar;
  final FiltroDocumentos filtro;
  final ValueChanged<FiltroDocumentos> aoMudar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        children: [
          TextField(
            controller: busca,
            onChanged: aoBuscar,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Buscar por título ou texto',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: busca.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpar busca',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        busca.clear();
                        aoBuscar('');
                      },
                    ),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _Menu<String?>(
                  rotulo: filtro.tipo == null
                      ? 'Tipo'
                      : rotuloTipo(filtro.tipo!),
                  ativo: filtro.tipo != null,
                  opcoes: {
                    null: 'Todos os tipos',
                    for (final e in tiposCriacao.entries) e.key: e.value,
                  },
                  aoEscolher: (v) => aoMudar(filtro.copyWith(tipo: v)),
                ),
                const SizedBox(width: 8),
                _Menu<PeriodoDocumento>(
                  rotulo: filtro.periodo.rotulo,
                  ativo: filtro.periodo != PeriodoDocumento.todos,
                  opcoes: {
                    for (final p in PeriodoDocumento.values) p: p.rotulo,
                  },
                  aoEscolher: (v) => aoMudar(filtro.copyWith(periodo: v)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Menu<T> extends StatelessWidget {
  const _Menu({
    required this.rotulo,
    required this.ativo,
    required this.opcoes,
    required this.aoEscolher,
  });
  final String rotulo;
  final bool ativo;
  final Map<T, String> opcoes;
  final ValueChanged<T> aoEscolher;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      onSelected: aoEscolher,
      itemBuilder: (_) => [
        for (final e in opcoes.entries)
          PopupMenuItem<T>(value: e.key, child: Text(e.value)),
      ],
      child: Chip(
        label: Text(rotulo),
        avatar: Icon(
          ativo ? Icons.filter_alt : Icons.filter_alt_outlined,
          size: 16,
        ),
        deleteIcon: const Icon(Icons.arrow_drop_down),
        onDeleted: null,
      ),
    );
  }
}
