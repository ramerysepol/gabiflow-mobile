import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/constituent_filters.dart';
import '../../../domain/aniversario_filtro.dart';
import '../../../domain/municipe_form_valores.dart';
import '../../../domain/nivel_apoio.dart';
import '../../providers/constituent_provider.dart';
import '../form/campos_basicos.dart';
import '../form/seletor_representante.dart';
import 'filtros_aniversario.dart';
import 'filtros_widgets.dart';

/// Abre os filtros e devolve o novo conjunto (ou null se fechar sem aplicar).
Future<ConstituentFilters?> abrirFiltrosMunicipes(
  BuildContext context,
  ConstituentFilters atual,
) {
  return showModalBottomSheet<ConstituentFilters>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => FiltrosMunicipesSheet(atual: atual),
  );
}

class FiltrosMunicipesSheet extends ConsumerStatefulWidget {
  const FiltrosMunicipesSheet({super.key, required this.atual});

  final ConstituentFilters atual;

  @override
  ConsumerState<FiltrosMunicipesSheet> createState() =>
      _FiltrosMunicipesSheetState();
}

class _FiltrosMunicipesSheetState extends ConsumerState<FiltrosMunicipesSheet> {
  late ConstituentFilters _f = widget.atual;
  late final _cidade = TextEditingController(text: widget.atual.cidade ?? '');
  late final _bairro = TextEditingController(text: widget.atual.bairro ?? '');
  late final _dia = TextEditingController(
    text: widget.atual.aniversarioDia ?? '',
  );
  late final _de = TextEditingController(
    text: widget.atual.aniversarioDe ?? '',
  );
  late final _ate = TextEditingController(
    text: widget.atual.aniversarioAte ?? '',
  );
  String? _erroAniversario;

  @override
  void dispose() {
    for (final c in [_cidade, _bairro, _dia, _de, _ate]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _nulo(String t) => t.trim().isEmpty ? null : t.trim();

  void _aplicar() {
    var f = _f.copyWith(
      cidade: _nulo(_cidade.text),
      bairro: _nulo(_bairro.text),
    );
    final r = validarAniversario(
      f,
      dia: _dia.text,
      de: _de.text,
      ate: _ate.text,
    );
    if (r.erro != null) {
      setState(() => _erroAniversario = r.erro);
      return;
    }
    f = r.filtros!;
    Navigator.of(context).pop(f);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final facets = ref.watch(constituentFacetsProvider);
    final niveis = [...niveisApoioWeb, (valor: 'neutro', rotulo: 'Neutro')];

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (context, scroll) => Column(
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
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
            child: Row(
              children: [
                Text(
                  'Filtrar munícipes',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).pop(ConstituentFilters.vazios),
                  child: const Text('Limpar tudo'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: scroll,
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              children: [
                const TituloFiltro('Ordenação'),
                _ordenacao(),
                const TituloFiltro('Localização'),
                TextField(
                  controller: _cidade,
                  decoration: const InputDecoration(
                    labelText: 'Cidade',
                    hintText: 'Filtrar por cidade',
                  ),
                ),
                const SizedBox(height: 12),
                SeletorForm(
                  rotulo: 'Estado',
                  valor: _f.estado ?? '',
                  opcoes: [for (final uf in ufsBrasil) (valor: uf, rotulo: uf)],
                  onChanged: (uf) => setState(
                    () => _f = _f.copyWith(estado: uf.isEmpty ? null : uf),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bairro,
                  decoration: const InputDecoration(labelText: 'Bairro'),
                ),
                const TituloFiltro('Nível de apoio'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final n in niveis)
                      OpcaoFiltro(
                        rotulo: n.rotulo,
                        marcada: _f.nivelApoio == n.valor,
                        onTap: () => setState(
                          () => _f = _f.copyWith(
                            nivelApoio: _f.nivelApoio == n.valor
                                ? null
                                : n.valor,
                          ),
                        ),
                      ),
                  ],
                ),
                const TituloFiltro('Tipo de munícipe'),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text('Voluntários'),
                  value: _f.voluntarios,
                  onChanged: (v) =>
                      setState(() => _f = _f.copyWith(voluntarios: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text('Somente celulares válidos'),
                  value: _f.apenasCelularValido,
                  onChanged: (v) =>
                      setState(() => _f = _f.copyWith(apenasCelularValido: v)),
                ),
                const TituloFiltro('WhatsApp'),
                Wrap(
                  spacing: 8,
                  children: [
                    OpcaoFiltro(
                      rotulo: 'Todos',
                      marcada: _f.whatsappBloqueado == null,
                      onTap: () => setState(
                        () => _f = _f.copyWith(whatsappBloqueado: null),
                      ),
                    ),
                    OpcaoFiltro(
                      rotulo: 'Bloqueados',
                      marcada: _f.whatsappBloqueado == true,
                      onTap: () => setState(
                        () => _f = _f.copyWith(whatsappBloqueado: true),
                      ),
                    ),
                    OpcaoFiltro(
                      rotulo: 'Não bloqueados',
                      marcada: _f.whatsappBloqueado == false,
                      onTap: () => setState(
                        () => _f = _f.copyWith(whatsappBloqueado: false),
                      ),
                    ),
                  ],
                ),
                const TituloFiltro('Representante'),
                CampoRepresentante(
                  rotulo: 'Representante',
                  nome: _f.representanteNome,
                  onEscolher: () async {
                    final r = await escolherRepresentante(context);
                    if (r != null) {
                      setState(
                        () => _f = _f.copyWith(
                          representanteId: r.id,
                          representanteNome: r.nome,
                        ),
                      );
                    }
                  },
                  onLimpar: () => setState(
                    () => _f = _f.copyWith(
                      representanteId: null,
                      representanteNome: null,
                    ),
                  ),
                ),
                const TituloFiltro('Etiquetas (qualquer uma das marcadas)'),
                facets.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, __) =>
                      const Text('Não foi possível carregar as etiquetas'),
                  data: (d) => d.tags.isEmpty
                      ? const Text('Nenhuma etiqueta cadastrada')
                      : Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final t in {
                              ...d.tags.take(40).map((e) => e.valor),
                              ..._f.tags,
                            })
                              OpcaoFiltro(
                                rotulo: t,
                                marcada: _f.tags.contains(t),
                                onTap: () => setState(
                                  () => _f = _f.copyWith(
                                    tags: _f.tags.contains(t)
                                        ? _f.tags.where((e) => e != t).toList()
                                        : [..._f.tags, t],
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
                const TituloFiltro('Aniversário'),
                SecaoAniversarioFiltro(
                  filtros: _f,
                  dia: _dia,
                  de: _de,
                  ate: _ate,
                  erro: _erroAniversario,
                  contagemHoje: facets.valueOrNull?.aniversariantesHoje,
                  onChanged: (f) => setState(() => _f = f),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _aplicar,
                  child: const Text('Aplicar filtros'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ordenacao() {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          initialValue: _f.ordenarPor ?? '',
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Ordenar por'),
          items: [
            const DropdownMenuItem(value: '', child: Text('Mais recentes')),
            for (final c in camposOrdenacao)
              DropdownMenuItem(value: c.campo, child: Text(c.rotulo)),
          ],
          onChanged: (v) => setState(
            () => _f = _f.copyWith(
              ordenarPor: (v == null || v.isEmpty) ? null : v,
            ),
          ),
        ),
        if (_f.ordenarPor != null)
          Row(
            children: [
              const Text('Ordem:'),
              const SizedBox(width: 8),
              OpcaoFiltro(
                rotulo: 'Crescente',
                marcada: !_f.ordemDescendente,
                onTap: () =>
                    setState(() => _f = _f.copyWith(ordemDescendente: false)),
              ),
              const SizedBox(width: 8),
              OpcaoFiltro(
                rotulo: 'Decrescente',
                marcada: _f.ordemDescendente,
                onTap: () =>
                    setState(() => _f = _f.copyWith(ordemDescendente: true)),
              ),
            ],
          ),
      ],
    );
  }
}
