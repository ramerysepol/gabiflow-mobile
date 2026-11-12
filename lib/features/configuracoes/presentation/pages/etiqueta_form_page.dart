import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/config_http.dart';
import '../../data/providers.dart';
import '../../domain/etiqueta_modelo.dart';
import '../widgets/comuns.dart';
import '../widgets/previa_etiqueta.dart';

/// Cria/edita um modelo de etiqueta com prévia da folha em escala.
/// O PUT do servidor regrava todos os campos, então sempre vai o conjunto
/// completo (valores não exibidos como `active` são preservados do original).
class EtiquetaFormPage extends ConsumerStatefulWidget {
  const EtiquetaFormPage({super.key, this.modelo});
  final ModeloEtiqueta? modelo;

  @override
  ConsumerState<EtiquetaFormPage> createState() => _State();
}

class _State extends ConsumerState<EtiquetaFormPage> {
  late final ModeloEtiqueta _base =
      widget.modelo ?? const ModeloEtiqueta(nome: '');
  late String _papel = papeisEtiqueta.containsKey(_base.tipoPapel)
      ? _base.tipoPapel
      : 'A4';
  final Map<String, TextEditingController> _c = {};
  bool _salvando = false;

  String _fmt(num v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  TextEditingController _ctrl(String k, String inicial) =>
      _c.putIfAbsent(k, () => TextEditingController(text: inicial));

  @override
  void initState() {
    super.initState();
    _ctrl('nome', _base.nome);
    _ctrl('lp', _fmt(_base.larguraPapel));
    _ctrl('ap', _fmt(_base.alturaPapel));
    _ctrl('col', '${_base.colunas}');
    _ctrl('lin', '${_base.linhas}');
    _ctrl('le', _fmt(_base.larguraEtiqueta));
    _ctrl('ae', _fmt(_base.alturaEtiqueta));
    _ctrl('mt', _fmt(_base.margemTopo));
    _ctrl('ml', _fmt(_base.margemEsquerda));
    _ctrl('fonte', _fmt(_base.tamanhoFonte));
    _ctrl('eh', _fmt(_base.espacoHorizontal));
    _ctrl('ev', _fmt(_base.espacoVertical));
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  double _n(String k, double padrao) => lerNumero(_c[k]!.text) ?? padrao;

  /// Modelo a partir dos campos; números ilegíveis viram NaN para a validação barrar.
  ModeloEtiqueta _montar() {
    double n(String k) => lerNumero(_c[k]!.text) ?? double.nan;
    final col = int.tryParse(_c['col']!.text.trim());
    final lin = int.tryParse(_c['lin']!.text.trim());
    return _base.copiarCom(
      nome: _c['nome']!.text,
      tipoPapel: _papel,
      larguraPapel: n('lp'),
      alturaPapel: n('ap'),
      colunas: col ?? 0,
      linhas: lin ?? 0,
      larguraEtiqueta: n('le'),
      alturaEtiqueta: n('ae'),
      margemTopo: n('mt'),
      margemEsquerda: n('ml'),
      tamanhoFonte:
          int.tryParse(_c['fonte']!.text.trim())?.toDouble() ?? double.nan,
      espacoHorizontal: n('eh'),
      espacoVertical: n('ev'),
    );
  }

  /// Versão da prévia: usa o último valor válido de cada campo.
  ModeloEtiqueta _paraPrevia() => _base.copiarCom(
    larguraPapel: _n('lp', 210),
    alturaPapel: _n('ap', 297),
    colunas: (int.tryParse(_c['col']!.text.trim()) ?? 1).clamp(1, 20),
    linhas: (int.tryParse(_c['lin']!.text.trim()) ?? 1).clamp(1, 100),
    larguraEtiqueta: _n('le', 50),
    alturaEtiqueta: _n('ae', 20),
    margemTopo: _n('mt', 0),
    margemEsquerda: _n('ml', 0),
    tamanhoFonte: (int.tryParse(_c['fonte']!.text.trim()) ?? 12).toDouble(),
    espacoHorizontal: _n('eh', 0),
    espacoVertical: _n('ev', 0),
  );

  Future<void> _salvar() async {
    final m = _montar();
    final erro =
        (m.larguraPapel.isNaN ||
            m.alturaPapel.isNaN ||
            m.larguraEtiqueta.isNaN ||
            m.alturaEtiqueta.isNaN ||
            m.margemTopo.isNaN ||
            m.margemEsquerda.isNaN ||
            m.tamanhoFonte.isNaN ||
            m.espacoHorizontal.isNaN ||
            m.espacoVertical.isNaN)
        ? 'Há campos numéricos inválidos. Use apenas números.'
        : validarModeloEtiqueta(m);
    if (erro != null) {
      avisar(context, erro, erro: true);
      return;
    }
    setState(() => _salvando = true);
    try {
      final repo = ref.read(etiquetasRepositorioProvider);
      if (_base.id == null) {
        await repo.criar(m);
      } else {
        await repo.atualizar(_base.id!, m);
      }
      if (!mounted) return;
      avisar(context, _base.id == null ? 'Modelo criado' : 'Modelo atualizado');
      Navigator.of(context).pop(true);
    } on ConfigErro catch (e) {
      if (mounted) avisar(context, e.mensagem, erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Widget _campo(
    String k,
    String rotulo, {
    bool inteiro = false,
    String? sufixo,
  }) {
    return TextField(
      controller: _c[k],
      enabled: !_salvando,
      onChanged: (_) => setState(() {}),
      keyboardType: TextInputType.numberWithOptions(decimal: !inteiro),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(inteiro ? r'[0-9]' : r'[0-9.,]'),
        ),
      ],
      decoration: InputDecoration(
        labelText: rotulo,
        suffixText: sufixo,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _par(Widget a, Widget b) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(child: a),
        const SizedBox(width: 12),
        Expanded(child: b),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final previa = _paraPrevia();
    final aviso = avisoDeEncaixe(previa);
    return Scaffold(
      appBar: AppBar(
        title: Text(_base.id == null ? 'Novo modelo' : 'Editar modelo'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: PreviaEtiqueta(modelo: previa),
          ),
          if (aviso != null) ...[
            const SizedBox(height: 8),
            CaixaAviso(aviso, alerta: true),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _c['nome'],
            enabled: !_salvando,
            decoration: const InputDecoration(
              labelText: 'Nome do modelo',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _papel,
            decoration: const InputDecoration(
              labelText: 'Tipo de papel',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final p in papeisEtiqueta.keys)
                DropdownMenuItem(value: p, child: Text(p)),
            ],
            onChanged: _salvando
                ? null
                : (v) => setState(() {
                    _papel = v ?? _papel;
                    final d = papeisEtiqueta[_papel]!;
                    _c['lp']!.text = _fmt(d.largura);
                    _c['ap']!.text = _fmt(d.altura);
                  }),
          ),
          const SizedBox(height: 12),
          _par(
            _campo('lp', 'Largura do papel', sufixo: 'mm'),
            _campo('ap', 'Altura do papel', sufixo: 'mm'),
          ),
          _par(
            _campo('col', 'Colunas', inteiro: true),
            _campo('lin', 'Linhas', inteiro: true),
          ),
          _par(
            _campo('le', 'Largura da etiqueta', sufixo: 'mm'),
            _campo('ae', 'Altura da etiqueta', sufixo: 'mm'),
          ),
          _par(
            _campo('mt', 'Margem superior', sufixo: 'mm'),
            _campo('ml', 'Margem esquerda', sufixo: 'mm'),
          ),
          _par(
            _campo('eh', 'Espaço horizontal', sufixo: 'mm'),
            _campo('ev', 'Espaço vertical', sufixo: 'mm'),
          ),
          _campo(
            'fonte',
            'Tamanho da fonte (4 a 72)',
            inteiro: true,
            sufixo: 'pt',
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _salvando ? null : _salvar,
            icon: _salvando
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(
              _base.id == null ? 'Criar modelo' : 'Salvar alterações',
            ),
          ),
        ],
      ),
    );
  }
}
