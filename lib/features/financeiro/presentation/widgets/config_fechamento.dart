import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models/config_models.dart';
import '../../domain/config_logica.dart';

/// Secoes "Fechamento e alertas" e "Textos da prestacao".
class ConfigFechamento extends StatefulWidget {
  const ConfigFechamento({
    super.key,
    required this.config,
    required this.onAlterar,
  });
  final FinanceiroConfig config;
  final ValueChanged<FinanceiroConfig> onAlterar;

  @override
  State<ConfigFechamento> createState() => _ConfigFechamentoState();
}

class _ConfigFechamentoState extends State<ConfigFechamento> {
  late final _dia = TextEditingController(
    text: '${widget.config.diaFechamento}',
  );
  late final _alerta = TextEditingController(
    text: '${widget.config.alertaPercentual}',
  );
  late final _cab = TextEditingController(
    text: widget.config.cabecalhoPrestacao ?? '',
  );
  late final _rod = TextEditingController(
    text: widget.config.rodapePrestacao ?? '',
  );

  @override
  void dispose() {
    for (final c in [_dia, _alerta, _cab, _rod]) {
      c.dispose();
    }
    super.dispose();
  }

  FinanceiroConfig get _c => widget.config;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final numeros = [FilteringTextInputFormatter.digitsOnly];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Fechamento e alertas', style: tt.titleMedium),
        Text(
          'Quando o mês deve ser fechado e a partir de que percentual do teto a rubrica entra em atenção.',
          style: tt.bodySmall,
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _dia,
                keyboardType: TextInputType.number,
                inputFormatters: numeros,
                decoration: const InputDecoration(
                  labelText: 'Dia do fechamento',
                  helperText: '1 a 28, do mês seguinte',
                  helperMaxLines: 2,
                ),
                onChanged: (v) {
                  final n = int.tryParse(v);
                  if (n != null)
                    widget.onAlterar(_c.copiar(diaFechamento: limitarDia(n)));
                },
                onEditingComplete: () {
                  _dia.text = '${_c.diaFechamento}';
                  FocusScope.of(context).nextFocus();
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _alerta,
                keyboardType: TextInputType.number,
                inputFormatters: numeros,
                decoration: const InputDecoration(
                  labelText: 'Alerta de teto (%)',
                  helperText: 'Acima disso: atenção',
                  helperMaxLines: 2,
                ),
                onChanged: (v) {
                  final n = int.tryParse(v);
                  if (n != null)
                    widget.onAlterar(
                      _c.copiar(alertaPercentual: limitarAlerta(n)),
                    );
                },
                onEditingComplete: () {
                  _alerta.text = '${_c.alertaPercentual}';
                  FocusScope.of(context).nextFocus();
                },
              ),
            ),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Novas rubricas exigem comprovante'),
          subtitle: const Text(
            'Cada rubrica pode ser ajustada individualmente',
          ),
          value: _c.exigirComprovantePadrao,
          onChanged: (v) =>
              widget.onAlterar(_c.copiar(exigirComprovantePadrao: v)),
        ),
        const SizedBox(height: 16),
        Text('Textos da prestação de contas', style: tt.titleMedium),
        Text(
          'Aparecem no PDF gerado ao fechar o mês, abaixo da identidade do mandato e no rodapé.',
          style: tt.bodySmall,
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _cab,
          minLines: 3,
          maxLines: 6,
          maxLength: 2000,
          decoration: const InputDecoration(
            labelText: 'Cabeçalho',
            hintText:
                'Ex.: Prestação de contas da verba indenizatória nos termos do Ato da Mesa nº …',
          ),
          onChanged: (v) => widget.onAlterar(_c.copiar(cabecalhoPrestacao: v)),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _rod,
          minLines: 2,
          maxLines: 5,
          maxLength: 2000,
          decoration: const InputDecoration(
            labelText: 'Rodapé',
            hintText:
                'Ex.: Declaro, sob as penas da lei, que as despesas acima foram realizadas…',
          ),
          onChanged: (v) => widget.onAlterar(_c.copiar(rodapePrestacao: v)),
        ),
      ],
    );
  }
}
