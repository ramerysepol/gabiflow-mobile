import 'package:flutter/material.dart';

import '../../../../../core/theme/design_tokens.dart';
import '../../../domain/aniversario_filtro.dart';
import '../../../domain/filtro_avancado.dart';
import '../lista/mascara_dia_mes.dart';

/// Valor da condição "Aniversário (dia/mês)": um campo dd/MM em "É igual a",
/// dois (de/até) em "Intervalo". Máscara e teclado numérico; o erro aparece
/// quando a data está completa (dd/MM) e não existe.
class CampoAniversarioCondicao extends StatefulWidget {
  const CampoAniversarioCondicao({
    super.key,
    required this.filtro,
    required this.onChanged,
  });

  final FiltroAvancado filtro;
  final ValueChanged<FiltroAvancado> onChanged;

  @override
  State<CampoAniversarioCondicao> createState() =>
      _CampoAniversarioCondicaoState();
}

class _CampoAniversarioCondicaoState extends State<CampoAniversarioCondicao> {
  late final TextEditingController _de = TextEditingController();
  late final TextEditingController _ate = TextEditingController();

  bool get _intervalo => widget.filtro.operador == 'between';

  @override
  void initState() {
    super.initState();
    _sincronizar();
  }

  @override
  void didUpdateWidget(covariant CampoAniversarioCondicao old) {
    super.didUpdateWidget(old);
    _sincronizar();
  }

  void _sincronizar() {
    final (de, ate) = _intervalo
        ? separarIntervalo(widget.filtro.valor)
        : (widget.filtro.valor, '');
    if (_de.text != de) _de.text = de;
    if (_ate.text != ate) _ate.text = ate;
  }

  @override
  void dispose() {
    _de.dispose();
    _ate.dispose();
    super.dispose();
  }

  void _alterou() {
    final valor = _intervalo ? juntarIntervalo(_de.text, _ate.text) : _de.text;
    widget.onChanged(widget.filtro.copyWith(valor: valor));
  }

  Widget _campo(TextEditingController c, String rotulo, Key chave) {
    final erro = c.text.length == 5 ? erroCampoDiaMes(c.text) : null;
    return TextField(
      key: chave,
      controller: c,
      keyboardType: TextInputType.number,
      inputFormatters: const [MascaraDiaMes()],
      decoration: InputDecoration(
        labelText: rotulo,
        hintText: 'dd/MM',
        isDense: true,
        errorText: erro,
        errorMaxLines: 2,
      ),
      onChanged: (_) => _alterou(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.filtro.id;
    if (!_intervalo) {
      return _campo(_de, 'Dia e mês', ValueKey('aniv-dia-$id'));
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _campo(_de, 'De', ValueKey('aniv-de-$id'))),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: _campo(_ate, 'Até', ValueKey('aniv-ate-$id'))),
      ],
    );
  }
}
