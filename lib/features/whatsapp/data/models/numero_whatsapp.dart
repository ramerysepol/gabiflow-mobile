/// Numero/linha de WhatsApp do gabinete (GET /api/whatsapp/credentials/list).
class NumeroWhatsapp {
  final String phoneNumberId; // vira channelAccountId ao criar a conversa
  final String rotulo;
  final String telefone;
  final String provedor; // 'Z-API' | 'Meta API'
  final bool padrao;

  const NumeroWhatsapp({
    required this.phoneNumberId,
    required this.rotulo,
    required this.telefone,
    required this.provedor,
    required this.padrao,
  });

  factory NumeroWhatsapp.fromJson(Map<String, dynamic> j) {
    String s(dynamic v) => v?.toString() ?? '';
    final tel = s(j['phoneNumber']);
    final rotulo = [
      s(j['label']),
      s(j['displayName']),
      tel,
      s(j['provider']),
    ].firstWhere((e) => e.isNotEmpty, orElse: () => 'WhatsApp');
    return NumeroWhatsapp(
      phoneNumberId: s(j['phoneNumberId']),
      rotulo: rotulo,
      telefone: tel,
      provedor: s(j['provider']),
      padrao: j['isDefault'] == true,
    );
  }

  /// Padrao primeiro; senao o primeiro da lista (igual a web).
  static NumeroWhatsapp? escolherPadrao(List<NumeroWhatsapp> lista) {
    if (lista.isEmpty) return null;
    return lista.firstWhere((n) => n.padrao, orElse: () => lista.first);
  }
}
