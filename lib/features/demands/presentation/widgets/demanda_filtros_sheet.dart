import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/demanda_extras.dart';
import '../../data/models/demanda_model.dart';
import '../../data/models/demanda_vocab.dart';
import '../providers/demanda_providers.dart';
import 'seletores/campo_seletor.dart';
import 'seletores/seletor_busca_sheet.dart';
import 'seletores/seletor_orgao.dart';
import 'seletores/seletor_responsavel.dart';

/// Filtros completos da Mesa: área, prioridades, responsável, órgão, bairro,
/// canal, tag e "minhas".
Future<DemandaFiltros?> mostrarFiltrosDemanda(
  BuildContext context,
  DemandaFiltros atual,
) {
  return showModalBottomSheet<DemandaFiltros>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _FiltrosSheet(atual: atual),
  );
}

class _FiltrosSheet extends ConsumerStatefulWidget {
  const _FiltrosSheet({required this.atual});
  final DemandaFiltros atual;

  @override
  ConsumerState<_FiltrosSheet> createState() => _FiltrosSheetState();
}

class _FiltrosSheetState extends ConsumerState<_FiltrosSheet> {
  late DemandaFiltros _f = widget.atual;
  late final _tag = TextEditingController(text: widget.atual.tag ?? '');

  @override
  void dispose() {
    _tag.dispose();
    super.dispose();
  }

  bool get _respEspecifico =>
      _f.responsavel != null &&
      _f.responsavel != 'me' &&
      _f.responsavel != 'nenhum';

  Future<void> _escolherBairro(List<String> bairros) async {
    final r = await abrirSeletorBusca<String>(
      context,
      titulo: 'Bairro',
      tipoRecentes: 'bairro_filtro',
      hint: 'Buscar bairro',
      opcoes: [
        for (final b in bairros) OpcaoBusca(valor: b, chave: b, titulo: b),
      ],
      chaveSelecionada: _f.bairro,
      rotuloNenhum: 'Todos os bairros',
    );
    if (r != null) setState(() => _f = _f.copyWith(bairro: () => r.valor));
  }

  void _togglePrioridade(String p, bool v) {
    final l = [..._f.prioridades]..remove(p);
    if (v) l.add(p);
    setState(() => _f = _f.copyWith(prioridades: l));
  }

  Widget _secao(String t) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(t, style: Theme.of(context).textTheme.labelLarge),
  );

  @override
  Widget build(BuildContext context) {
    final opcoes = ref.watch(demandaOpcoesProvider).valueOrNull;
    final pessoa = _respEspecifico
        ? DemandaPessoa(
            id: int.tryParse(_f.responsavel!) ?? 0,
            nome: _f.responsavelNome ?? 'Responsável',
          )
        : null;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Filtrar demandas',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            _secao('Área'),
            Wrap(
              spacing: 8,
              children: [
                for (final a in const ['geral', 'saude'])
                  ChoiceChip(
                    label: Text(DemandaVocab.area(a)),
                    selected: _f.area == a,
                    onSelected: (v) => setState(
                      () => _f = _f.copyWith(area: () => v ? a : null),
                    ),
                  ),
              ],
            ),
            _secao('Prioridade'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final p in DemandaVocab.prioridadeLista)
                  FilterChip(
                    label: Text(DemandaVocab.prioridade(p)),
                    selected: _f.prioridades.contains(p),
                    onSelected: (v) => _togglePrioridade(p, v),
                  ),
              ],
            ),
            _secao('Responsável'),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Todos'),
                  selected: _f.responsavel == null,
                  onSelected: (_) =>
                      setState(() => _f = _f.copyWith(responsavel: () => null)),
                ),
                ChoiceChip(
                  label: const Text('Eu'),
                  selected: _f.responsavel == 'me',
                  onSelected: (_) =>
                      setState(() => _f = _f.copyWith(responsavel: () => 'me')),
                ),
                ChoiceChip(
                  label: const Text('Sem responsável'),
                  selected: _f.responsavel == 'nenhum',
                  onSelected: (_) => setState(
                    () => _f = _f.copyWith(responsavel: () => 'nenhum'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SeletorResponsavel(
              rotulo: 'Pessoa específica',
              rotuloNenhum: 'Qualquer pessoa',
              responsaveis: opcoes?.responsaveis ?? const [],
              selecionado: pessoa,
              aoAlterar: (p) => setState(
                () => _f = _f.copyWith(
                  responsavel: () => p == null ? null : '${p.id}',
                  responsavelNome: () => p?.nome,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SeletorOrgao(
              orgaos: opcoes?.orgaos ?? const [],
              selecionado: _f.orgaoId == null
                  ? null
                  : DemandaOrgao(id: _f.orgaoId, nome: _f.orgaoNome ?? 'Órgão'),
              aoAlterar: (o) => setState(
                () => _f = _f.copyWith(
                  orgaoId: () => o?.id,
                  orgaoNome: () => o?.nome,
                ),
              ),
            ),
            const SizedBox(height: 12),
            CampoSeletor(
              rotulo: 'Bairro',
              placeholder: 'Todos os bairros',
              valor: _f.bairro,
              icone: Icons.location_on_outlined,
              aoTocar: () => _escolherBairro(opcoes?.bairros ?? const []),
              aoLimpar: () =>
                  setState(() => _f = _f.copyWith(bairro: () => null)),
            ),
            _secao('Canal'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final c in DemandaVocab.canalLista)
                  ChoiceChip(
                    label: Text(DemandaVocab.canal(c)),
                    selected: _f.canal == c,
                    onSelected: (v) => setState(
                      () => _f = _f.copyWith(canal: () => v ? c : null),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _tag,
              decoration: const InputDecoration(
                labelText: 'Tag',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) => _f = _f.copyWith(
                tag: () => v.trim().isEmpty ? null : v.trim(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, _f.semRapidos()),
                    child: const Text('Limpar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _f),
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
