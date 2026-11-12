import 'package:flutter/material.dart';
import '../../../domain/filtros_query.dart';
import 'mascara_dia_mes.dart';

class TituloFiltro extends StatelessWidget {
  const TituloFiltro(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(
      texto,
      style: Theme.of(
        context,
      ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

class OpcaoFiltro extends StatelessWidget {
  const OpcaoFiltro({
    super.key,
    required this.rotulo,
    required this.marcada,
    required this.onTap,
  });

  final String rotulo;
  final bool marcada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(rotulo, style: const TextStyle(fontSize: 12)),
    selected: marcada,
    onSelected: (_) => onTap(),
    visualDensity: VisualDensity.compact,
  );
}

/// Campo de dia/mês (dd/MM): teclado numérico, máscara que põe a barra
/// sozinha e botão de calendário (o ano é ignorado).
class CampoDiaMes extends StatelessWidget {
  const CampoDiaMes({
    super.key,
    required this.controller,
    required this.rotulo,
  });
  final TextEditingController controller;
  final String rotulo;

  Future<void> _escolherNoCalendario(BuildContext context) async {
    // 2024 é bissexto: 29/02 fica disponível. O ano não vai para o filtro.
    final atual = normalizarDiaMes(controller.text)?.split('/');
    final hoje = DateTime.now();
    final inicial = DateTime(
      2024,
      atual != null ? int.parse(atual[1]) : hoje.month,
      atual != null ? int.parse(atual[0]) : (hoje.day),
    );
    final d = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(2024, 12, 31),
      helpText: 'Escolha o dia e o mês (o ano é ignorado)',
    );
    if (d == null) return;
    controller.text =
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: const [MascaraDiaMes()],
    decoration: InputDecoration(
      labelText: rotulo,
      suffixIcon: IconButton(
        tooltip: 'Escolher no calendário',
        icon: const Icon(Icons.calendar_month_rounded),
        onPressed: () => _escolherNoCalendario(context),
      ),
    ),
  );
}
