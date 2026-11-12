/// Estado de opt-out de WhatsApp de um telefone (GET /api/whatsapp/optout).
class OptOutWhatsapp {
  final bool bloqueado;
  final DateTime? desde;
  final String? template;

  const OptOutWhatsapp({required this.bloqueado, this.desde, this.template});

  factory OptOutWhatsapp.fromJson(Map<String, dynamic> data) {
    final o = data['optout'];
    final mapa = o is Map<String, dynamic> ? o : const <String, dynamic>{};
    return OptOutWhatsapp(
      bloqueado: data['bloqueado'] == true,
      desde: DateTime.tryParse(mapa['criado_em']?.toString() ?? ''),
      template: mapa['template_name']?.toString(),
    );
  }
}
