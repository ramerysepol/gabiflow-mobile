import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/models/painel_modelos.dart';
import '../../domain/emendas_vocabulario.dart';
import '../../domain/filtros_destinacao.dart';

/// Painel de filtros da Mesa; devolve os filtros aplicados (ou null ao fechar).
Future<FiltrosDestinacao?> mostrarFiltrosDestinacao(
  BuildContext context, {
  required FiltrosDestinacao atual,
  required OpcoesEmendas opcoes,
}) {
  return showModalBottomSheet<FiltrosDestinacao>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _FiltrosSheet(atual: atual, opcoes: opcoes),
  );
}

class _FiltrosSheet extends StatefulWidget {
  const _FiltrosSheet({required this.atual, required this.opcoes});
  final FiltrosDestinacao atual;
  final OpcoesEmendas opcoes;

  @override
  State<_FiltrosSheet> createState() => _State();
}

class _State extends State<_FiltrosSheet> {
  late FiltrosDestinacao _f = widget.atual;
  late final _bairro = TextEditingController(text: widget.atual.bairro ?? '');

  @override
  void dispose() {
    _bairro.dispose();
    super.dispose();
  }

  Widget _campo<T>({
    required String rotuloCampo,
    required T? valor,
    required List<DropdownMenuItem<T?>> itens,
    required ValueChanged<T?> aoMudar,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField<T?>(
      initialValue: valor,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: rotuloCampo,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      items: itens,
      onChanged: aoMudar,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final o = widget.opcoes;
    final municipios = [
      ...o.municipiosRecentes,
      if (_f.municipioIbge != null &&
          !o.municipiosRecentes.any((m) => m.ibge == _f.municipioIbge))
        MunicipioOpcao(_f.municipioIbge!, 'IBGE ${_f.municipioIbge}', null),
    ];
    final anos = {...o.anos, if (_f.ano != null) _f.ano!}.toList()
      ..sort((a, b) => b.compareTo(a));
    final respValor = _f.responsavel;
    final temResp =
        respValor == null ||
        respValor == 'me' ||
        respValor == 'nenhum' ||
        o.responsaveis.any((r) => '${r.id}' == respValor);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Filtros', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 14),
            _campo<String>(
              rotuloCampo: 'Área',
              valor: _f.area.isEmpty ? null : _f.area.first,
              itens: [
                const DropdownMenuItem(value: null, child: Text('Todas')),
                for (final a in rotuloArea.entries)
                  DropdownMenuItem(value: a.key, child: Text(a.value)),
              ],
              aoMudar: (v) =>
                  setState(() => _f = _f.copyWith(area: v == null ? [] : [v])),
            ),
            _campo<String>(
              rotuloCampo: 'Esfera',
              valor: _f.esfera,
              itens: [
                const DropdownMenuItem(value: null, child: Text('Todas')),
                for (final e in rotuloEsfera.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              aoMudar: (v) => setState(() => _f = _f.copyWith(esfera: v)),
            ),
            _campo<int>(
              rotuloCampo: 'Ano',
              valor: _f.ano,
              itens: [
                const DropdownMenuItem(value: null, child: Text('Todos')),
                for (final a in anos)
                  DropdownMenuItem(value: a, child: Text('$a')),
              ],
              aoMudar: (v) => setState(() => _f = _f.copyWith(ano: v)),
            ),
            _campo<String>(
              rotuloCampo: 'Município',
              valor: _f.municipioIbge,
              itens: [
                const DropdownMenuItem(value: null, child: Text('Todos')),
                for (final m in municipios)
                  DropdownMenuItem(
                    value: m.ibge,
                    child: Text(
                      '${m.nome}${m.uf != null ? '/${m.uf}' : ''}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              aoMudar: (v) =>
                  setState(() => _f = _f.copyWith(municipioIbge: v)),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _bairro,
                decoration: const InputDecoration(
                  labelText: 'Bairro (contém…)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            _campo<String>(
              rotuloCampo: 'Origem',
              valor: _f.origem,
              itens: [
                const DropdownMenuItem(value: null, child: Text('Todas')),
                for (final e in rotuloOrigem.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              aoMudar: (v) => setState(() => _f = _f.copyWith(origem: v)),
            ),
            _campo<String>(
              rotuloCampo: 'Responsável',
              valor: temResp ? respValor : null,
              itens: [
                const DropdownMenuItem(value: null, child: Text('Todos')),
                const DropdownMenuItem(value: 'me', child: Text('Minhas')),
                const DropdownMenuItem(
                  value: 'nenhum',
                  child: Text('Sem responsável'),
                ),
                for (final r in o.responsaveis)
                  DropdownMenuItem(value: '${r.id}', child: Text(r.nome)),
              ],
              aoMudar: (v) => setState(() => _f = _f.copyWith(responsavel: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Só destinações públicas'),
              value: _f.somentePublicas,
              onChanged: (v) =>
                  setState(() => _f = _f.copyWith(somentePublicas: v)),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(
                      context,
                      widget.atual.limpos().copyWith(busca: widget.atual.busca),
                    ),
                    child: const Text('Limpar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      final b = _bairro.text.trim();
                      Navigator.pop(
                        context,
                        _f.copyWith(bairro: b.isEmpty ? null : b, pagina: 1),
                      );
                    },
                    child: const Text('Aplicar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
