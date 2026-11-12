import 'package:flutter/material.dart';

import '../../../data/models/casa_config_model.dart';
import '../../../domain/configuracao_logica.dart';
import '../estados_legislativo.dart';

/// Casa e fonte: esfera, fonte, "Detectar fonte", URL base e receita HTML.
class SecaoCasa extends StatelessWidget {
  const SecaoCasa({
    super.key,
    required this.casa,
    required this.rascunho,
    required this.editavel,
    required this.detectando,
    required this.sugestaoMotivo,
    required this.onEsfera,
    required this.onFonte,
    required this.onReceita,
    required this.onUrl,
    required this.onDetectar,
  });

  final Casa casa;
  final RascunhoCasa rascunho;
  final bool editavel;
  final bool detectando;
  final String? sugestaoMotivo;
  final ValueChanged<String> onEsfera;
  final ValueChanged<String> onFonte;
  final ValueChanged<String?> onReceita;
  final ValueChanged<String> onUrl;
  final VoidCallback onDetectar;

  @override
  Widget build(BuildContext context) {
    final r = rascunho;
    final tema = Theme.of(context).textTheme;
    return SecaoCartao(
      titulo: 'Casa e fonte de dados',
      icone: Icons.account_balance_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${casa.nome.isNotEmpty ? '${casa.nome} · ' : ''}A fonte diz de onde o módulo lê proposições, tramitações e votações.',
            style: tema.bodySmall,
          ),
          if (editavel) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: detectando ? null : onDetectar,
              icon: detectando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_fix_high_rounded, size: 18),
              label: Text(
                detectando ? 'Detectando…' : 'Detectar fonte automaticamente',
              ),
            ),
          ],
          if (sugestaoMotivo != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '$sugestaoMotivo Confira os campos e salve.',
                style: tema.labelSmall,
              ),
            ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('esfera-${r.esfera}'),
            initialValue: r.esfera,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Esfera'),
            items: [
              for (final e in esferas)
                DropdownMenuItem(value: e, child: Text(rotuloEsfera(e))),
            ],
            onChanged: editavel ? (v) => onEsfera(v ?? r.esfera) : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('fonte-${r.fonte}'),
            initialValue: r.fonte,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Fonte'),
            items: [
              for (final f in fontes)
                DropdownMenuItem(value: f, child: Text(rotuloFonte(f))),
            ],
            onChanged: editavel ? (v) => onFonte(v ?? r.fonte) : null,
          ),
          if (r.fonte == casa.fonte)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Fonte salva oferece: ${resumoCapacidades(casa.capacidades)}',
                style: tema.labelSmall,
              ),
            ),
          if (r.precisaUrl) ...[
            const SizedBox(height: 12),
            TextFormField(
              key: ValueKey('url-${r.fonte}-${r.urlBase ?? ''}'.hashCode),
              initialValue: r.urlBase,
              enabled: editavel,
              keyboardType: TextInputType.url,
              autocorrect: false,
              onChanged: onUrl,
              decoration: InputDecoration(
                labelText: r.fonte == 'sapl'
                    ? 'URL base do SAPL'
                    : 'URL base do portal (opcional)',
                hintText: r.fonte == 'sapl'
                    ? 'https://sapl.cidade.uf.leg.br'
                    : 'vazio = endereço oficial da receita',
                helperText: r.fonte == 'sapl' ? 'Sem /api no final.' : null,
              ),
            ),
          ],
          if (r.fonte == 'portal_html') ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              key: ValueKey('receita-${r.receitaHtml}'),
              initialValue: r.receitaHtml,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Receita de leitura',
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Selecione a Casa…'),
                ),
                for (final x in receitasHtml)
                  DropdownMenuItem<String?>(
                    value: x,
                    child: Text(rotuloReceita(x)),
                  ),
              ],
              onChanged: editavel ? onReceita : null,
            ),
          ],
        ],
      ),
    );
  }
}
