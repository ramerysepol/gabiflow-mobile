import 'package:flutter/material.dart';

/// Paleta oferecida no celular (o painel usa o seletor nativo do navegador).
const List<String> coresDoEvento = [
  '#3498db',
  '#2563eb',
  '#8b5cf6',
  '#ec4899',
  '#ef4444',
  '#f97316',
  '#f59e0b',
  '#10b981',
  '#06b6d4',
  '#6b7280',
];

/// `#RRGGBB` -> Color, ou nulo se o texto nao for uma cor valida.
Color? corDeHex(String? hex) {
  if (hex == null) return null;
  final m = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(hex.trim());
  if (m == null) return null;
  return Color(0xFF000000 | int.parse(m.group(1)!, radix: 16));
}

/// Cor do evento: bolinhas para escolher; tocar na selecionada limpa a escolha.
class SeletorCorEvento extends StatelessWidget {
  const SeletorCorEvento({
    super.key,
    required this.valor,
    required this.aoMudar,
  });

  final String? valor;
  final ValueChanged<String?> aoMudar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final atual = valor?.toLowerCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Cor do evento', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final hex in [
              ...coresDoEvento,
              if (atual != null && !coresDoEvento.contains(atual)) atual,
            ])
              if (corDeHex(hex) != null)
                GestureDetector(
                  onTap: () => aoMudar(hex == atual ? null : hex),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: corDeHex(hex),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: hex == atual ? cs.onSurface : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: hex == atual
                        ? const Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ),
          ],
        ),
      ],
    );
  }
}
