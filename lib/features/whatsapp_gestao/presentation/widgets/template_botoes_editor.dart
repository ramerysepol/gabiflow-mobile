import 'package:flutter/material.dart';

import '../../domain/template_logica.dart';

/// Lista de botoes do template (resposta rapida, link, ligacao).
class TemplateBotoesEditor extends StatelessWidget {
  const TemplateBotoesEditor({
    super.key,
    required this.botoes,
    required this.onMudou,
  });
  final List<BotaoTemplate> botoes;
  final ValueChanged<List<BotaoTemplate>> onMudou;

  void _troca(int i, BotaoTemplate b) {
    final l = List.of(botoes);
    l[i] = b;
    onMudou(l);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Máximo 10 botões: até 2 de link e 1 de ligação. Texto de até 25 caracteres.',
          style: TextStyle(fontSize: 12),
        ),
        for (var i = 0; i < botoes.length; i++)
          Card(
            margin: const EdgeInsets.only(top: 8),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: botoes[i].tipo,
                          decoration: const InputDecoration(labelText: 'Tipo'),
                          items: const [
                            DropdownMenuItem(
                              value: 'QUICK_REPLY',
                              child: Text('Resposta rápida'),
                            ),
                            DropdownMenuItem(value: 'URL', child: Text('Link')),
                            DropdownMenuItem(
                              value: 'PHONE_NUMBER',
                              child: Text('Ligação'),
                            ),
                          ],
                          onChanged: (v) => _troca(
                            i,
                            botoes[i].copiar(tipo: v, valor: '', exemplo: ''),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remover botão',
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () => onMudou(List.of(botoes)..removeAt(i)),
                      ),
                    ],
                  ),
                  TextFormField(
                    initialValue: botoes[i].texto,
                    maxLength: 25,
                    decoration: const InputDecoration(
                      labelText: 'Texto do botão',
                    ),
                    onChanged: (v) => _troca(i, botoes[i].copiar(texto: v)),
                  ),
                  if (botoes[i].tipo == 'URL') ...[
                    TextFormField(
                      initialValue: botoes[i].valor,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'URL',
                        hintText: 'https://exemplo.com.br',
                      ),
                      onChanged: (v) => _troca(i, botoes[i].copiar(valor: v)),
                    ),
                    if (botoes[i].valor.contains('{{1}}'))
                      TextFormField(
                        initialValue: botoes[i].exemplo,
                        decoration: const InputDecoration(
                          labelText: 'Exemplo para {{1}}',
                        ),
                        onChanged: (v) =>
                            _troca(i, botoes[i].copiar(exemplo: v)),
                      ),
                  ],
                  if (botoes[i].tipo == 'PHONE_NUMBER')
                    TextFormField(
                      initialValue: botoes[i].valor,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Telefone com código do país',
                        hintText: '+5571999999999',
                      ),
                      onChanged: (v) => _troca(i, botoes[i].copiar(valor: v)),
                    ),
                ],
              ),
            ),
          ),
        if (botoes.length < 10)
          TextButton.icon(
            onPressed: () => onMudou([...botoes, const BotaoTemplate()]),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Adicionar botão'),
          ),
      ],
    );
  }
}
