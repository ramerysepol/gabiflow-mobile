import 'package:flutter/material.dart';

import '../../data/models/emenda_destinacao_model.dart';
import '../../domain/pedido_emenda_logica.dart';

InputDecoration decoracaoPedido(String rotulo, {String? erro, String? dica}) =>
    InputDecoration(
      labelText: rotulo,
      hintText: dica,
      errorText: erro,
      border: const OutlineInputBorder(),
    );

/// Lista suspensa de vocabulário (chave → rótulo pt-BR).
class DropPedido extends StatelessWidget {
  const DropPedido(
    this.titulo,
    this.valor,
    this.mapa,
    this.chaves,
    this.aoMudar, {
    super.key,
  });

  final String titulo;
  final String valor;
  final Map<String, String> mapa;
  final List<String> chaves;
  final ValueChanged<String> aoMudar;

  @override
  Widget build(BuildContext context) {
    final ks = chaves.isEmpty ? mapa.keys.toList() : chaves;
    return DropdownButtonFormField<String>(
      initialValue: ks.contains(valor) ? valor : null,
      isExpanded: true,
      decoration: decoracaoPedido(titulo),
      items: [
        for (final k in ks)
          DropdownMenuItem(value: k, child: Text(rotulo(mapa, k))),
      ],
      onChanged: (v) => v == null ? null : aoMudar(v),
    );
  }
}

Future<bool?> confirmarExcessoSaldo(BuildContext context, String msg) =>
    showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Valor acima do saldo'),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Registrar mesmo assim'),
          ),
        ],
      ),
    );

Future<void> mostrarPedidoCriado(BuildContext context, EmendaDestinacao d) =>
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Pedido de emenda criado'),
        content: Text(
          'Protocolo do pedido: #${d.id}\n'
          '${rotulo(rotuloArea, d.area)} · ${formatarReais(d.valor)}',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('OK'),
          ),
        ],
      ),
    );
