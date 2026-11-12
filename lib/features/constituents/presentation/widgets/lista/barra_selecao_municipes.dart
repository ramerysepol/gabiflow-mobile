import 'package:flutter/material.dart';

String textoBarraSelecao(int selecionados) => selecionados == 0
    ? 'Toque nos munícipes para selecionar'
    : '$selecionados selecionado(s)';

/// Barra compacta de UMA linha do modo de seleção: sair, texto e ícones com
/// tooltip. Nada de botão com rótulo (o tema do app dá largura total a eles).
class BarraSelecaoMunicipes extends StatelessWidget {
  const BarraSelecaoMunicipes({
    super.key,
    required this.selecionados,
    required this.carregados,
    required this.total,
    required this.haMais,
    required this.onSair,
    required this.onSelecionarCarregados,
    required this.onEtiquetas,
    required this.onEnviar,
  });

  final int selecionados, carregados, total;
  final bool haMais;
  final VoidCallback onSair, onSelecionarCarregados, onEtiquetas, onEnviar;

  @override
  Widget build(BuildContext context) {
    final vazio = selecionados == 0;
    final tooltipTodos = haMais && total > carregados
        ? 'Selecionar os $carregados carregados (de $total)'
        : 'Selecionar todos ($carregados)';
    return Material(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.close_rounded),
              tooltip: 'Sair da seleção',
              onPressed: onSair,
            ),
            Expanded(
              child: Text(
                textoBarraSelecao(selecionados),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: tooltipTodos,
              icon: const Icon(Icons.select_all_rounded),
              onPressed: onSelecionarCarregados,
            ),
            IconButton(
              tooltip: 'Gerar etiquetas',
              icon: const Icon(Icons.local_post_office_rounded),
              onPressed: vazio ? null : onEtiquetas,
            ),
            IconButton(
              tooltip: 'Enviar WhatsApp ($selecionados)',
              icon: const Icon(Icons.send_rounded),
              onPressed: vazio ? null : onEnviar,
            ),
          ],
        ),
      ),
    );
  }
}
