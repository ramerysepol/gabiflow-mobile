import 'package:flutter/material.dart';

import '../../../demands/domain/pedido_emenda_logica.dart'
    show formatarReais, valorDeTexto;
import '../../../demands/presentation/widgets/valor_moeda_formatter.dart';

/// Campo de valor em reais com máscara ("R$ 1.234,56"). Vazio = [valor] zero.
class CampoValorEmenda extends StatefulWidget {
  const CampoValorEmenda({
    super.key,
    required this.valor,
    required this.aoMudar,
    this.rotulo = 'Valor total',
    this.erro,
  });

  final double valor;
  final ValueChanged<double> aoMudar;
  final String rotulo;
  final String? erro;

  @override
  State<CampoValorEmenda> createState() => _State();
}

class _State extends State<CampoValorEmenda> {
  late final _c = TextEditingController(
    text: widget.valor > 0 ? formatarReais(widget.valor) : '',
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _c,
    keyboardType: TextInputType.number,
    inputFormatters: [ValorMoedaFormatter()],
    onChanged: (v) => widget.aoMudar(valorDeTexto(v) ?? 0),
    decoration: InputDecoration(
      labelText: widget.rotulo,
      errorText: widget.erro,
      border: const OutlineInputBorder(),
    ),
  );
}
