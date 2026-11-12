import 'package:flutter/material.dart';

import '../../data/models/config_modelos.dart';
import '../../domain/config_logica.dart';
import '../../domain/emendas_vocabulario.dart';
import 'emendas_comuns.dart';

/// Prazos padrão do ano (dia/mês fixos) e texto da página pública.
class ConfigSecaoPrazos extends StatelessWidget {
  const ConfigSecaoPrazos({
    super.key,
    required this.r,
    required this.somenteLeitura,
    required this.aoMudar,
  });

  final RascunhoConfig r;
  final bool somenteLeitura;
  final VoidCallback aoMudar;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CartaoSecao(
          titulo: 'Prazos padrão do calendário',
          icone: Icons.event_repeat_outlined,
          subtitulo:
              'Datas fixas de cada ano (LDO, limite de indicação, prestação de contas). Viram prazos de toda emenda nova.',
          acao: somenteLeitura
              ? null
              : TextButton.icon(
                  onPressed: () {
                    r.prazos.add(PrazoPadrao());
                    aoMudar();
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Adicionar'),
                ),
          child: r.prazos.isEmpty
              ? const VazioCartao('Nenhum prazo padrão.')
              : Column(
                  children: [
                    for (final p in r.prazos)
                      _LinhaPrazo(
                        key: ObjectKey(p),
                        p: p,
                        somenteLeitura: somenteLeitura,
                        aoRemover: () {
                          r.prazos.remove(p);
                          aoMudar();
                        },
                        aoMudar: aoMudar,
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        CartaoSecao(
          titulo: 'Texto da página pública',
          icone: Icons.public,
          subtitulo:
              'Aparece em todas as páginas de destinação publicadas (QR Code da placa), abaixo da identidade do mandato.',
          child: TextFormField(
            initialValue: r.textoPublico,
            enabled: !somenteLeitura,
            minLines: 4,
            maxLines: 10,
            maxLength: 5000,
            onChanged: (v) {
              r.textoPublico = v;
              aoMudar();
            },
            decoration: const InputDecoration(
              hintText:
                  'ex.: Este recurso foi destinado pelo mandato por indicação da comunidade. Acompanhe cada etapa e fale com o gabinete.',
              border: OutlineInputBorder(),
            ),
          ),
        ),
      ],
    );
  }
}

class _LinhaPrazo extends StatelessWidget {
  const _LinhaPrazo({
    super.key,
    required this.p,
    required this.somenteLeitura,
    required this.aoRemover,
    required this.aoMudar,
  });

  final PrazoPadrao p;
  final bool somenteLeitura;
  final VoidCallback aoRemover;
  final VoidCallback aoMudar;

  Widget _num(String rotulo, int valor, ValueChanged<int> aoDigitar) =>
      Expanded(
        child: TextFormField(
          initialValue: '$valor',
          enabled: !somenteLeitura,
          keyboardType: TextInputType.number,
          onChanged: (v) {
            aoDigitar(int.tryParse(v) ?? 0);
            aoMudar();
          },
          decoration: InputDecoration(
            labelText: rotulo,
            isDense: true,
            border: const OutlineInputBorder(),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: rotuloTipoPrazo.containsKey(p.tipo)
                      ? p.tipo
                      : 'outro',
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Tipo',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final t in rotuloTipoPrazo.entries)
                      DropdownMenuItem(value: t.key, child: Text(t.value)),
                  ],
                  onChanged: somenteLeitura
                      ? null
                      : (v) {
                          p.tipo = v ?? p.tipo;
                          aoMudar();
                        },
                ),
              ),
              if (!somenteLeitura)
                IconButton(
                  tooltip: 'Remover prazo padrão',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: aoRemover,
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            initialValue: p.descricao,
            enabled: !somenteLeitura,
            maxLength: 255,
            onChanged: (v) {
              p.descricao = v;
              aoMudar();
            },
            decoration: const InputDecoration(
              labelText: 'Descrição',
              hintText: 'ex.: Prazo de indicação das emendas',
              isDense: true,
              border: OutlineInputBorder(),
            ),
          ),
          Row(
            children: [
              _num('Dia', p.dia, (v) => p.dia = v),
              const SizedBox(width: 8),
              _num('Mês', p.mes, (v) => p.mes = v),
              const SizedBox(width: 8),
              _num('Alertar (d)', p.alertarDias, (v) => p.alertarDias = v),
            ],
          ),
        ],
      ),
    );
  }
}
