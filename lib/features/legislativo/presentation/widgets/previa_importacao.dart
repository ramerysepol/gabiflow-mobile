import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/importacao_model.dart';
import '../../domain/formatos.dart';
import '../../domain/proposicao_form.dart';
import '../../domain/rotas_legislativo.dart';
import 'campo_data.dart';
import 'seletor_relacao.dart';
import 'tramitacao_importada_tile.dart';

/// Previa editavel da importacao: campos da proposicao, tramitacoes
/// extraidas, aviso "ja existe" e botao de confirmar.
class PreviaImportacaoView extends StatefulWidget {
  const PreviaImportacaoView({
    super.key,
    required this.previa,
    required this.confirmando,
    required this.onConfirmar,
    required this.onCancelar,
  });

  final PreviaImportacao previa;
  final bool confirmando;
  final void Function(DadosImportacao dados, String relacao) onConfirmar;
  final VoidCallback onCancelar;

  @override
  State<PreviaImportacaoView> createState() => _PreviaImportacaoViewState();
}

class _PreviaImportacaoViewState extends State<PreviaImportacaoView> {
  late final DadosImportacao _d0 = widget.previa.dados!;
  late final _tipo = TextEditingController(text: _d0.tipo);
  late final _numero = TextEditingController(text: _d0.numero);
  late final _ano = TextEditingController(text: '${_d0.ano}');
  late final _ementa = TextEditingController(text: _d0.ementa);
  late final _autoria = TextEditingController(text: _d0.autoria);
  late final _situacao = TextEditingController(text: _d0.situacao);
  late final _orgao = TextEditingController(text: _d0.orgaoAtual);
  late String? _data = _d0.dataApresentacao;
  String _relacao = 'autor';

  // Cada tramitacao tem uma chave propria para os campos nao se misturarem ao remover.
  int _seq = 0;
  late final List<({int chave, TramitacaoImportada t})> _tram = [
    for (final t in _d0.tramitacoes) (chave: _seq++, t: t),
  ];

  @override
  void dispose() {
    for (final c in [
      _tipo,
      _numero,
      _ano,
      _ementa,
      _autoria,
      _situacao,
      _orgao,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  DadosImportacao get _dados {
    String? ou(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    return DadosImportacao(
      tipo: _tipo.text,
      numero: _numero.text,
      ano: int.tryParse(_ano.text.trim()) ?? 0,
      ementa: _ementa.text,
      autoria: ou(_autoria),
      dataApresentacao: _data,
      situacao: ou(_situacao),
      orgaoAtual: ou(_orgao),
      tramitacoes: [for (final x in _tram) x.t],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.previa;
    final tema = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final problema = validarDadosImportacao(_dados);
    final semData = tramitacoesSemData([for (final x in _tram) x.t]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (p.jaExiste)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.tertiaryContainer.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: p.jaExisteIdentificacao ?? 'Esta proposição',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const TextSpan(
                        text:
                            ' já está cadastrada. Confirmar vai atualizar a situação e acrescentar só as tramitações novas.',
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => context.push(rotaProposicao(p.jaExisteId!)),
                  child: const Text('Abrir a existente'),
                ),
              ],
            ),
          ),
        Text('Dados extraídos — confira e ajuste', style: tema.titleSmall),
        Text(
          '${p.titulo != null ? 'Página: ${p.titulo}' : p.url}'
          '${p.textoTruncado ? ' · texto longo, lido parcialmente' : ''}',
          style: tema.labelSmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _tipo,
                maxLength: tiposProposicaoMax,
                textCapitalization: TextCapitalization.characters,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Tipo',
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _numero,
                maxLength: 20,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Número',
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _ano,
                maxLength: 4,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Ano',
                  counterText: '',
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 8),
          child: Text(
            'Identificação: ${montarIdentificacao(_tipo.text, _numero.text, _ano.text)}',
            style: tema.labelMedium,
          ),
        ),
        SeletorRelacao(
          valor: _relacao,
          onChanged: (v) => setState(() => _relacao = v),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ementa,
          minLines: 3,
          maxLines: 8,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Ementa',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _autoria,
          decoration: const InputDecoration(labelText: 'Autoria'),
        ),
        const SizedBox(height: 12),
        CampoData(
          rotulo: 'Data de apresentação',
          valor: _data,
          onChanged: (v) => setState(() => _data = v),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _situacao,
          decoration: const InputDecoration(
            labelText: 'Situação (texto da Casa)',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _orgao,
          decoration: const InputDecoration(labelText: 'Órgão atual'),
        ),
        const SizedBox(height: 18),
        Text(
          'Tramitações encontradas (${_tram.length})',
          style: tema.titleSmall,
        ),
        const SizedBox(height: 8),
        if (_tram.isEmpty)
          Text(
            'Nenhuma tramitação na página. Você pode registrar à mão depois.',
            style: tema.bodySmall,
          )
        else
          for (var i = 0; i < _tram.length; i++)
            TramitacaoImportadaTile(
              key: ValueKey(_tram[i].chave),
              indice: i,
              tramitacao: _tram[i].t,
              onChanged: (t) => setState(() {
                _tram[i] = (chave: _tram[i].chave, t: t);
              }),
              onRemover: () => setState(() => _tram.removeAt(i)),
            ),
        if (semData > 0)
          Text(
            '${plural(semData, 'tramitação sem data será ignorada', 'tramitações sem data serão ignoradas')} ao salvar.',
            style: tema.labelSmall?.copyWith(color: cs.tertiary),
          ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: (problema == null && !widget.confirmando)
              ? () => widget.onConfirmar(_dados, _relacao)
              : null,
          icon: const Icon(Icons.save_outlined),
          label: Text(
            widget.confirmando
                ? 'Salvando…'
                : (p.jaExiste ? 'Atualizar existente' : 'Confirmar e salvar'),
          ),
        ),
        TextButton(
          onPressed: widget.confirmando ? null : widget.onCancelar,
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}
