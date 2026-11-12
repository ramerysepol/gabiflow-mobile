import 'package:flutter/material.dart';

import '../../../data/models/opcao_cadastro_model.dart';
import '../../../domain/opcoes_logica.dart';
import 'aviso_cadastro_existente.dart';
import 'erro_texto.dart';

/// Textos e ações de uma edição de opção (especialidade ou órgão).
class ConfigEdicaoOpcao {
  const ConfigEdicaoOpcao({
    required this.titulo,
    required this.descricao,
    required this.rotuloNome,
    required this.nomeAtual,
    required this.maxNome,
    this.comSigla = false,
    this.siglaAtual,
    required this.rotuloDesativar,
    required this.avisoDesativar,
    required this.aoSalvar,
    required this.aoDesativar,
    required this.aoReativar,
  });

  final String titulo;
  final String descricao;
  final String rotuloNome;
  final String nomeAtual;
  final int maxNome;
  final bool comSigla;
  final String? siglaAtual;
  final String rotuloDesativar;
  final String avisoDesativar;
  final Future<OpcaoEditada> Function(String nome, String? sigla) aoSalvar;
  final Future<OpcaoEditada> Function() aoDesativar;
  final Future<OpcaoEditada> Function(CadastroExistente existente) aoReativar;
}

enum AcaoEdicao { salvou, desativou, usarExistente }

/// O que aconteceu na folha: [editada] vem do servidor (salvou/desativou/
/// reativou); [existente] é o registro escolhido no atalho do 409.
class DecisaoEdicao {
  final AcaoEdicao acao;
  final OpcaoEditada? editada;
  final CadastroExistente? existente;
  const DecisaoEdicao(this.acao, {this.editada, this.existente});
}

Future<DecisaoEdicao?> abrirFolhaEditarOpcao(
  BuildContext context,
  ConfigEdicaoOpcao config,
) {
  return showModalBottomSheet<DecisaoEdicao>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _FolhaEditarOpcao(config: config),
  );
}

class _FolhaEditarOpcao extends StatefulWidget {
  const _FolhaEditarOpcao({required this.config});
  final ConfigEdicaoOpcao config;

  @override
  State<_FolhaEditarOpcao> createState() => _FolhaEditarOpcaoState();
}

class _FolhaEditarOpcaoState extends State<_FolhaEditarOpcao> {
  late final _nome = TextEditingController(text: widget.config.nomeAtual);
  late final _sigla = TextEditingController(
    text: widget.config.siglaAtual ?? '',
  );
  bool _ocupado = false;
  bool _confirmando = false;
  String? _erro;
  CadastroExistente? _existente;

  ConfigEdicaoOpcao get _c => widget.config;

  @override
  void dispose() {
    _nome.dispose();
    _sigla.dispose();
    super.dispose();
  }

  void _limparErro() {
    if (_erro != null || _existente != null) {
      setState(() {
        _erro = null;
        _existente = null;
      });
    }
  }

  Future<void> _executar(Future<DecisaoEdicao> Function() fn) async {
    setState(() {
      _ocupado = true;
      _erro = null;
      _existente = null;
    });
    try {
      final d = await fn();
      if (mounted) Navigator.pop(context, d);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _ocupado = false;
        _erro = erroTexto(e);
        _existente = CadastroExistente.doErro(e);
      });
    }
  }

  void _salvar() {
    final invalido = validarNomeOpcao(_nome.text, _c.maxNome);
    if (invalido != null) {
      setState(() {
        _existente = null;
        _erro = invalido;
      });
      return;
    }
    final nome = limparTextoOpcao(_nome.text);
    final sigla = limparTextoOpcao(_sigla.text);
    final siglaFinal = sigla.isEmpty ? null : sigla;
    final igual =
        nome == _c.nomeAtual && (!_c.comSigla || siglaFinal == _c.siglaAtual);
    if (igual) {
      Navigator.pop(context);
      return;
    }
    _executar(() async {
      final r = await _c.aoSalvar(nome, _c.comSigla ? siglaFinal : null);
      return DecisaoEdicao(AcaoEdicao.salvou, editada: r);
    });
  }

  void _desativar() => _executar(() async {
    final r = await _c.aoDesativar();
    return DecisaoEdicao(AcaoEdicao.desativou, editada: r);
  });

  void _usar(CadastroExistente e) => Navigator.pop(
    context,
    DecisaoEdicao(AcaoEdicao.usarExistente, existente: e),
  );

  void _reativar(CadastroExistente e) => _executar(() async {
    final r = await _c.aoReativar(e);
    return DecisaoEdicao(AcaoEdicao.usarExistente, editada: r, existente: e);
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_c.titulo, style: tt.titleMedium),
            const SizedBox(height: 4),
            Text(
              _c.descricao,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nome,
              autofocus: true,
              enabled: !_ocupado,
              maxLength: _c.maxNome,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => _limparErro(),
              onSubmitted: (_) => _salvar(),
              decoration: InputDecoration(
                labelText: '${_c.rotuloNome} *',
                border: const OutlineInputBorder(),
                counterText: '',
              ),
            ),
            if (_c.comSigla) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _sigla,
                enabled: !_ocupado,
                maxLength: 20,
                textCapitalization: TextCapitalization.characters,
                onChanged: (_) => _limparErro(),
                decoration: const InputDecoration(
                  labelText: 'Sigla',
                  border: OutlineInputBorder(),
                  counterText: '',
                ),
              ),
            ],
            AvisoCadastroExistente(
              erro: _erro,
              existente: _existente,
              ocupado: _ocupado,
              aoUsar: _usar,
              aoReativar: _reativar,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _ocupado ? null : _salvar,
              icon: _ocupado && !_confirmando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: const Text('Salvar'),
            ),
            const Divider(height: 28),
            if (!_confirmando)
              TextButton.icon(
                onPressed: _ocupado
                    ? null
                    : () => setState(() => _confirmando = true),
                icon: const Icon(Icons.visibility_off_outlined),
                label: Text(_c.rotuloDesativar),
                style: TextButton.styleFrom(foregroundColor: cs.error),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.errorContainer.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(_c.avisoDesativar, style: tt.bodySmall),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: _ocupado
                              ? null
                              : () => setState(() => _confirmando = false),
                          child: const Text('Voltar'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _ocupado ? null : _desativar,
                          style: FilledButton.styleFrom(
                            backgroundColor: cs.error,
                            foregroundColor: cs.onError,
                          ),
                          child: const Text('Desativar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
