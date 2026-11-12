import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/ideias_datasource.dart';
import '../../data/models/ideia.dart';
import '../../domain/ideia_form_logica.dart';
import '../../domain/ideia_vocabulario.dart';
import '../../domain/ideias_permissoes.dart';
import '../providers/ideias_providers.dart';
import '../widgets/ideias_comuns.dart';

/// Criar (`ideiaId` nulo) ou editar uma ideia. Mesmos campos da web: esfera,
/// tema, título e descrição, com "Sugerir com IA" e "Salvar e analisar".
class IdeiaFormPage extends ConsumerStatefulWidget {
  const IdeiaFormPage({super.key, this.ideiaId});
  final int? ideiaId;

  @override
  ConsumerState<IdeiaFormPage> createState() => _State();
}

class _State extends ConsumerState<IdeiaFormPage> {
  final _tema = TextEditingController();
  final _titulo = TextEditingController();
  final _descricao = TextEditingController();
  String _esfera = 'municipal';
  bool _preenchido = false;
  Ideia? _original;
  String? _fase; // null | 'salvando' | 'analisando' | 'sugerindo'
  List<SugestaoIdeia> _sugestoes = const [];

  bool get _editando => widget.ideiaId != null;

  @override
  void dispose() {
    _tema.dispose();
    _titulo.dispose();
    _descricao.dispose();
    super.dispose();
  }

  void _preencher(Ideia i) {
    if (_preenchido) return;
    _preenchido = true;
    _original = i;
    _tema.text = i.tema ?? '';
    _titulo.text = i.titulo;
    _descricao.text = i.descricao ?? '';
    _esfera = i.esfera;
  }

  String get _detalheEsfera {
    for (final e in esferasFormulario) {
      if (e.valor == _esfera) return e.detalhe ?? '';
    }
    return rotuloDaEsfera(_esfera);
  }

  DadosIdeia get _dados => DadosIdeia(
    titulo: _titulo.text,
    descricao: _descricao.text,
    tema: _tema.text,
    esfera: _esfera,
  );

  Future<void> _sugerir() async {
    setState(() {
      _fase = 'sugerindo';
      _sugestoes = const [];
    });
    try {
      final s = await ref
          .read(ideiasDataSourceProvider)
          .sugerir(
            tema: _tema.text,
            esfera: _esfera,
            descricao: _descricao.text,
          );
      if (mounted) setState(() => _sugestoes = s);
    } catch (e) {
      if (mounted) avisar(context, textoDoErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _fase = null);
    }
  }

  Future<void> _salvar({required bool analisar}) async {
    final erro = validarIdeia(_dados, analisarDepois: analisar);
    if (erro != null) {
      avisar(context, erro, erro: true);
      return;
    }
    final ds = ref.read(ideiasDataSourceProvider);
    setState(() => _fase = 'salvando');
    Ideia salva;
    try {
      if (_editando) {
        final original = _original;
        final mudou = original == null
            ? _dados.paraJson()
            : _dados.alteradosEm(original);
        // Sem alteração não há PATCH: evita zerar a análise do Motor.
        salva = mudou.isEmpty && original != null
            ? original
            : await ds.editar(widget.ideiaId!, mudou);
      } else {
        salva = await ds.criar(_dados.paraJson());
      }
    } catch (e) {
      if (mounted) {
        setState(() => _fase = null);
        avisar(context, textoDoErro(e), erro: true);
      }
      return;
    }
    String mensagem = _editando ? 'Ideia atualizada' : 'Ideia salva';
    if (analisar) {
      if (mounted) setState(() => _fase = 'analisando');
      try {
        final a = await ds.analisar(salva.id);
        mensagem = 'Ideia salva. Motor: selo ${a.selo}';
      } catch (e) {
        mensagem = 'Ideia salva, mas o Motor falhou: ${textoDoErro(e)}';
      }
    }
    invalidarIdeias(ref, id: salva.id);
    if (!mounted) return;
    avisar(context, mensagem);
    context.pop(true);
  }

  Widget _campo(
    TextEditingController c,
    String rotulo,
    int max, {
    int linhas = 1,
    String? dica,
  }) {
    return TextField(
      controller: c,
      maxLength: max,
      minLines: linhas,
      maxLines: linhas == 1 ? 1 : 10,
      enabled: _fase == null,
      onChanged: (_) => setState(() {}),
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: rotulo,
        helperText: dica,
        helperMaxLines: 2,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final permissao = _editando
        ? PermissoesIdeias.editar
        : PermissoesIdeias.criar;
    if (!ref.watch(temPermissaoProvider(permissao))) {
      return const SemPermissao(titulo: 'Ideia');
    }
    if (_editando) {
      final det = ref.watch(ideiaDetalheProvider(widget.ideiaId!));
      return det.when(
        loading: () => Scaffold(
          appBar: AppBar(title: const Text('Editar ideia')),
          body: const Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Scaffold(
          appBar: AppBar(title: const Text('Editar ideia')),
          body: EstadoErro(
            e,
            aoTentar: () =>
                ref.invalidate(ideiaDetalheProvider(widget.ideiaId!)),
          ),
        ),
        data: (d) {
          _preencher(d.ideia);
          return _tela(editandoAnalisada: d.ideia.seloRisco != null);
        },
      );
    }
    return _tela();
  }

  Widget _tela({bool editandoAnalisada = false}) {
    final tt = Theme.of(context).textTheme;
    final ocupado = _fase != null;
    return Scaffold(
      appBar: AppBar(title: Text(_editando ? 'Editar ideia' : 'Nova ideia')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenH),
          children: [
            if (editandoAnalisada)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Alterar título, descrição ou esfera invalida a análise do Motor: a ideia volta para rascunho.',
                  style: tt.bodySmall,
                ),
              ),
            Text('Esfera legislativa', style: tt.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in esferasFormulario)
                  ChoiceChip(
                    label: Text(e.rotulo),
                    selected: _esfera == e.valor,
                    onSelected: ocupado
                        ? null
                        : (_) => setState(() => _esfera = e.valor),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(_detalheEsfera, style: tt.bodySmall),
            const SizedBox(height: 16),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in temasPopulares.take(6))
                  ActionChip(
                    label: Text(t),
                    onPressed: ocupado
                        ? null
                        : () => setState(() => _tema.text = t),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _campo(
              _tema,
              'Tema',
              limiteTemaIdeia,
              dica: 'Categoria curta; o detalhamento vai na descrição.',
            ),
            const SizedBox(height: 8),
            _campo(_titulo, 'Título da ideia *', limiteTituloIdeia),
            const SizedBox(height: 8),
            _campo(
              _descricao,
              'Descrição / contexto',
              limiteDescricaoIdeia,
              linhas: 5,
              dica:
                  'O Motor usa esta descrição para analisar a constitucionalidade.',
            ),
            if (_fase == 'sugerindo') ...[
              const SizedBox(height: 8),
              const EsperaIa('Gerando sugestões...'),
            ],
            if (_sugestoes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Sugestões: toque para usar', style: tt.labelMedium),
              for (final s in _sugestoes)
                Card(
                  child: ListTile(
                    title: Text(s.titulo),
                    subtitle: s.descricao.isEmpty ? null : Text(s.descricao),
                    onTap: () => setState(() {
                      _titulo.text = s.titulo;
                      _descricao.text = s.descricao;
                      _sugestoes = const [];
                    }),
                  ),
                ),
            ],
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: ocupado || !podeSugerir(_tema.text) ? null : _sugerir,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Sugerir com IA (usa o tema)'),
            ),
            const SizedBox(height: 16),
            if (_fase == 'analisando')
              const EsperaIa('O Motor está analisando a ideia...'),
            if (_fase == 'salvando') const LinearProgressIndicator(),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: ocupado ? null : () => _salvar(analisar: false),
                    child: const Text('Salvar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: ocupado ? null : () => _salvar(analisar: true),
                    icon: const Icon(Icons.psychology_outlined),
                    label: const Text('Salvar e analisar'),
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
