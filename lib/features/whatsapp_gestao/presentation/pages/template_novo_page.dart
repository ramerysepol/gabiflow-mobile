import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../data/gestao_http.dart';
import '../../domain/template_logica.dart';
import '../providers/templates_providers.dart';
import '../widgets/analise_risco_painel.dart';
import '../widgets/dialogos_gestao.dart';
import '../widgets/template_botoes_editor.dart';

/// Criar template (web: modal em 2 etapas — conteudo, depois exemplos/envio).
class TemplateNovoPage extends ConsumerStatefulWidget {
  const TemplateNovoPage({super.key});

  @override
  ConsumerState<TemplateNovoPage> createState() => _State();
}

class _State extends ConsumerState<TemplateNovoPage> {
  RascunhoTemplate _r = const RascunhoTemplate();
  final _corpo = TextEditingController();
  int _etapa = 1;
  bool _ocupado = false;
  bool _melhorando = false;
  PlatformFile? _arquivo;

  @override
  void dispose() {
    _corpo.dispose();
    super.dispose();
  }

  void _set(RascunhoTemplate r) => setState(() => _r = r);

  Future<void> _melhorar() async {
    if (_r.corpo.trim().isEmpty)
      return avisar(context, 'Digite um texto para aprimorar', erro: true);
    setState(() => _melhorando = true);
    try {
      final res = await ref
          .read(templatesDataSourceProvider)
          .melhorarComIa(_r.corpo, _r.categoria);
      _corpo.text = res.texto;
      _set(_r.copiar(corpo: res.texto));
      if (!mounted) return;
      avisar(
        context,
        res.variaveisPerdidas.isEmpty
            ? 'Texto aprimorado com sucesso'
            : 'Atenção: variáveis alteradas: ${res.variaveisPerdidas.join(', ')}',
        erro: res.variaveisPerdidas.isNotEmpty,
      );
    } catch (e) {
      if (mounted) avisar(context, textoErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _melhorando = false);
    }
  }

  void _inserirVariavel() {
    final novo = '${_corpo.text}${proximaVariavel(_corpo.text)}';
    _corpo.text = novo;
    _set(_r.copiar(corpo: novo));
  }

  Future<void> _escolherArquivo() async {
    final f = await FilePicker.pickFile();
    if (f == null || !mounted) return;
    if (mimeCabecalho(_r.formatoCabecalho, f.name) == null) {
      return avisar(
        context,
        'Formato de arquivo não aceito para este cabeçalho',
        erro: true,
      );
    }
    final tamanho = await f.length() ?? 0;
    if (!mounted) return;
    if (f.path == null) {
      return avisar(context, 'Não foi possível acessar o arquivo', erro: true);
    }
    if (tamanho > limiteMidiaCabecalho(_r.formatoCabecalho)) {
      return avisar(
        context,
        'Arquivo muito grande para este tipo de cabeçalho',
        erro: true,
      );
    }
    setState(() => _arquivo = f);
  }

  void _proxima() {
    final erro =
        _r.validarEtapa1() ??
        (_r.cabecalhoMidia && _arquivo == null
            ? 'Selecione um arquivo para o cabeçalho'
            : null);
    if (erro != null) return avisar(context, erro, erro: true);
    setState(() => _etapa = 2);
  }

  Future<void> _enviar() async {
    final erro = _r.validarExemplos();
    if (erro != null) return avisar(context, erro, erro: true);
    final ok = await confirmarAcao(
      context,
      titulo: 'Enviar para aprovação?',
      texto:
          'O template "${_r.nome}" será enviado à Meta para análise. '
          'A categoria (${rotuloCategoriaTemplate(_r.categoria)}) pode ser '
          'alterada pela Meta e, depois de enviado, o nome não pode ser reutilizado.',
      rotulo: 'Enviar',
    );
    if (!ok || !mounted) return;
    setState(() => _ocupado = true);
    try {
      final ds = ref.read(templatesDataSourceProvider);
      String? handle;
      if (_r.cabecalhoMidia) {
        final a = _arquivo!;
        handle = await ds.enviarMidiaCabecalho(
          caminho: a.path!,
          nomeArquivo: a.name,
          formato: _r.formatoCabecalho,
          mime: mimeCabecalho(_r.formatoCabecalho, a.name)!,
        );
      }
      await ds.enviarParaAprovacao(_r.corpoEnvio(handleCabecalho: handle));
      if (!mounted) return;
      avisar(context, 'Template enviado para aprovação na Meta');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) avisar(context, textoErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _etapa == 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _etapa = 1);
      },
      child: Scaffold(
        appBar: AppBar(title: Text('Novo template · etapa $_etapa de 2')),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: FilledButton(
              onPressed: _ocupado ? null : (_etapa == 1 ? _proxima : _enviar),
              child: Text(
                _etapa == 1
                    ? 'Continuar'
                    : (_ocupado ? 'Enviando...' : 'Enviar para aprovação'),
              ),
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenH),
          children: _etapa == 1 ? _etapa1(context) : _etapa2(context),
        ),
      ),
    );
  }

  List<Widget> _etapa1(BuildContext context) {
    const esp = SizedBox(height: AppSpacing.md);
    return [
      TextFormField(
        initialValue: _r.nome,
        decoration: const InputDecoration(
          labelText: 'Nome do template *',
          helperText:
              'Só letras minúsculas, números e _ (ex: confirmacao_agenda)',
        ),
        onChanged: (v) => _set(_r.copiar(nome: v.trim())),
      ),
      esp,
      Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _r.categoria,
              decoration: const InputDecoration(labelText: 'Categoria'),
              items: [
                for (final (v, r) in categoriasTemplate)
                  DropdownMenuItem(value: v, child: Text(r)),
              ],
              onChanged: (v) => _set(_r.copiar(categoria: v)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _r.idioma,
              decoration: const InputDecoration(labelText: 'Idioma'),
              items: [
                for (final (v, r) in idiomasTemplate)
                  DropdownMenuItem(value: v, child: Text(r)),
              ],
              onChanged: (v) => _set(_r.copiar(idioma: v)),
            ),
          ),
        ],
      ),
      esp,
      DropdownButtonFormField<String>(
        initialValue: _r.formatoCabecalho,
        decoration: const InputDecoration(labelText: 'Cabeçalho (opcional)'),
        items: [
          for (final (v, r) in formatosCabecalho)
            DropdownMenuItem(value: v, child: Text(r)),
        ],
        onChanged: (v) {
          setState(() => _arquivo = null);
          _set(_r.copiar(formatoCabecalho: v));
        },
      ),
      if (_r.formatoCabecalho == 'TEXT') ...[
        const SizedBox(height: 8),
        TextFormField(
          initialValue: _r.textoCabecalho,
          maxLength: 60,
          decoration: const InputDecoration(labelText: 'Texto do cabeçalho'),
          onChanged: (v) => _set(_r.copiar(textoCabecalho: v)),
        ),
      ],
      if (_r.cabecalhoMidia)
        OutlinedButton.icon(
          onPressed: _escolherArquivo,
          icon: const Icon(Icons.attach_file_rounded),
          label: Text(_arquivo?.name ?? 'Escolher arquivo de exemplo'),
        ),
      esp,
      TextField(
        controller: _corpo,
        maxLines: 6,
        maxLength: 1024,
        decoration: const InputDecoration(
          labelText: 'Corpo da mensagem *',
          hintText: 'Olá {{1}}! Sua solicitação {{2}} foi registrada.',
          alignLabelWithHint: true,
        ),
        onChanged: (v) => _set(_r.copiar(corpo: v)),
      ),
      Wrap(
        spacing: 8,
        children: [
          ActionChip(
            avatar: const Icon(Icons.add, size: 16),
            label: const Text('Variável'),
            onPressed: _inserirVariavel,
          ),
          ActionChip(
            avatar: _melhorando
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome, size: 16),
            label: const Text('Melhorar com IA'),
            onPressed: _melhorando ? null : _melhorar,
          ),
        ],
      ),
      const SizedBox(height: 8),
      AnaliseRiscoPainel(texto: _r.corpo, categoria: _r.categoria),
      esp,
      TextFormField(
        initialValue: _r.rodape,
        maxLength: 60,
        decoration: const InputDecoration(labelText: 'Rodapé (opcional)'),
        onChanged: (v) => _set(_r.copiar(rodape: v)),
      ),
      Text('Botões (opcional)', style: Theme.of(context).textTheme.labelLarge),
      TemplateBotoesEditor(
        botoes: _r.botoes,
        onMudou: (b) => _set(_r.copiar(botoes: b)),
      ),
    ];
  }

  List<Widget> _etapa2(BuildContext context) {
    final vars = _r.variaveis;
    return [
      Text(
        'Exemplos das variáveis',
        style: Theme.of(context).textTheme.titleSmall,
      ),
      const SizedBox(height: 4),
      const Text(
        'A Meta exige um exemplo de cada variável para aprovar o template.',
      ),
      const SizedBox(height: 8),
      if (vars.isEmpty && _r.variaveisCabecalho.isEmpty)
        const Text('Este template não tem variáveis.'),
      for (final v in _r.variaveisCabecalho)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: TextFormField(
            initialValue: _r.exemplosCabecalho[v],
            decoration: InputDecoration(
              labelText: 'Exemplo para $v (cabeçalho)',
            ),
            onChanged: (t) => _set(
              _r.copiar(exemplosCabecalho: {..._r.exemplosCabecalho, v: t}),
            ),
          ),
        ),
      for (final v in vars)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: TextFormField(
            initialValue: _r.exemplos[v],
            decoration: InputDecoration(labelText: 'Exemplo para $v'),
            onChanged: (t) => _set(_r.copiar(exemplos: {..._r.exemplos, v: t})),
          ),
        ),
      const SizedBox(height: AppSpacing.md),
      Text('Pré-visualização', style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 8),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_r.formatoCabecalho == 'TEXT')
                Text(
                  previaTexto(_r.textoCabecalho, _r.exemplosCabecalho),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              if (_r.cabecalhoMidia)
                Text('[${_r.formatoCabecalho}] ${_arquivo?.name ?? ''}'),
              Text(previaTexto(_r.corpo, _r.exemplos)),
              if (_r.rodape.isNotEmpty)
                Text(_r.rodape, style: Theme.of(context).textTheme.bodySmall),
              for (final b in _r.botoes)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: OutlinedButton(onPressed: null, child: Text(b.texto)),
                ),
            ],
          ),
        ),
      ),
    ];
  }
}
