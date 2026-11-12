import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/projeto_lei_models.dart';
import '../../data/projetos_lei_datasource.dart';
import '../../domain/edicao_projeto.dart';
import '../../domain/permissoes_projetos.dart';
import '../../domain/tipo_proposicao.dart';
import '../providers/projetos_lei_providers.dart';
import '../widgets/comuns.dart';
import '../widgets/editor_leve.dart';
import '../widgets/editor_projeto_completo.dart';

/// Edicao do texto (PATCH /api/ai/projetos-lei/:id, com versionamento).
class ProjetoLeiEditarPage extends ConsumerWidget {
  const ProjetoLeiEditarPage({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(temPermissaoProvider(PermissoesProjetos.editar))) {
      return const SemPermissao(titulo: 'Editar projeto');
    }
    final det = ref.watch(projetoDetalheProvider(id));
    return det.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Editar')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Editar')),
        body: EstadoErro(
          erro: e is ErroProjetosLei ? e.mensagem : e,
          aoTentar: () => ref.invalidate(projetoDetalheProvider(id)),
        ),
      ),
      data: (p) => _Formulario(p: p),
    );
  }
}

class _Formulario extends ConsumerStatefulWidget {
  const _Formulario({required this.p});
  final ProjetoLeiDetalhe p;

  @override
  ConsumerState<_Formulario> createState() => _State();
}

class _State extends ConsumerState<_Formulario> {
  late final _tema = TextEditingController(text: widget.p.tema);
  late final _numero = TextEditingController(text: widget.p.numero ?? '');
  final _motivo = TextEditingController();
  late final bool _leve = proposicaoLeve(widget.p.projetoJson);
  ControladorProjeto? _completo;
  ControladorLeve? _leveCtrl;
  bool _salvando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    final json = widget.p.projetoJson ?? <String, dynamic>{};
    if (_leve) {
      _leveCtrl = ControladorLeve({
        'ementa': widget.p.ementa,
        ...json,
      }, widget.p.tipoProposicao);
    } else {
      _completo = ControladorProjeto(json);
    }
    _baseline = _montarJson();
  }

  late final String _baseline;

  String _montarJson() =>
      jsonEncode(_leve ? _leveCtrl!.montar() : _completo!.montar());

  @override
  void dispose() {
    _tema.dispose();
    _numero.dispose();
    _motivo.dispose();
    _completo?.dispose();
    _leveCtrl?.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final json = _leve ? _leveCtrl!.montar() : _completo!.montar();
    final invalido = _leve
        ? validarProposicaoLeve(json)
        : validarProjetoCompleto(json);
    if (invalido != null) {
      setState(() => _erro = invalido);
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final corpo = corpoAtualizacao(
        tema: _tema.text,
        numero: _numero.text,
        projetoJson: json,
        motivo: _motivo.text,
        temaOriginal: widget.p.tema,
        numeroOriginal: widget.p.numero,
        projetoJsonAlterado: jsonEncode(json) != _baseline,
      );
      if (corpo.isEmpty) {
        if (mounted) {
          avisar(context, 'Nenhuma alteração para salvar.');
          context.pop();
        }
        return;
      }
      await ref
          .read(projetosLeiDataSourceProvider)
          .atualizar(widget.p.id, corpo);
      ref.invalidate(projetoDetalheProvider(widget.p.id));
      ref.invalidate(revisoesProjetoProvider(widget.p.id));
      ref.invalidate(listaProjetosProvider);
      if (!mounted) return;
      avisar(context, 'Projeto salvo. A versão anterior ficou no histórico.');
      context.pop();
    } on ErroProjetosLei catch (e) {
      if (mounted) setState(() => _erro = e.mensagem);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Editar ${rotuloTipoProposicao(widget.p.tipoProposicao)}'),
        actions: [
          TextButton(
            onPressed: _salvando ? null : _salvar,
            child: _salvando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Salvar'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          const Text(
            'O documento final é regenerado ao salvar; a versão anterior fica no histórico.',
          ),
          const SizedBox(height: 12),
          if (_erro != null) ...[
            BannerErro(_erro!),
            const SizedBox(height: 12),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _tema,
                  decoration: const InputDecoration(
                    labelText: 'Tema interno',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _numero,
                  decoration: const InputDecoration(
                    labelText: 'Número',
                    hintText: '123/2026',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_leve)
            EditorLeve(controlador: _leveCtrl!)
          else
            EditorProjetoCompleto(controlador: _completo!),
          const SizedBox(height: 16),
          TextField(
            controller: _motivo,
            decoration: const InputDecoration(
              labelText: 'Motivo da alteração (opcional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _salvando ? null : _salvar,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Salvar alterações'),
          ),
        ],
      ),
    );
  }
}
