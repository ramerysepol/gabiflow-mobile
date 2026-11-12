// Conexao Z-API por QR Code: estados e regras (rotas zapi/connect e
// zapi/status). Logica pura: a tela so desenha o que daqui sair.
import 'dart:convert';
import 'dart:typed_data';

enum FaseQr { desconhecida, semCredenciais, aguardandoLeitura, conectado, erro }

class EstadoQr {
  const EstadoQr(this.fase, {this.qrcode, this.telefone, this.mensagem});
  final FaseQr fase;

  /// Valor devolvido por `data.qrcode` (data URI base64 ou URL).
  final String? qrcode;
  final String? telefone;
  final String? mensagem;

  bool get conectado => fase == FaseQr.conectado;
  bool get mostraQr => fase == FaseQr.aguardandoLeitura && qrcode != null;
}

/// GET /api/whatsapp/zapi/connect -> data: {connected, qrcode?, phoneNumber?}.
/// Falha 400 "Credenciais ... nao configuradas" vira [FaseQr.semCredenciais].
EstadoQr interpretarConnect(Map<String, dynamic> data) {
  if (data['connected'] == true) {
    return EstadoQr(
      FaseQr.conectado,
      telefone: data['phoneNumber']?.toString(),
    );
  }
  final qr = data['qrcode']?.toString();
  if (qr != null && qr.isNotEmpty) {
    return EstadoQr(FaseQr.aguardandoLeitura, qrcode: qr);
  }
  return const EstadoQr(
    FaseQr.erro,
    mensagem: 'QR Code indisponível. Toque em atualizar para tentar de novo.',
  );
}

/// GET /api/whatsapp/zapi/status -> data. Mantem o QR atual se continua
/// aguardando a leitura.
EstadoQr interpretarStatus(Map<String, dynamic> data, EstadoQr atual) {
  if (data['configured'] == false) {
    return const EstadoQr(FaseQr.semCredenciais);
  }
  if (data['connected'] == true) {
    return EstadoQr(
      FaseQr.conectado,
      telefone: data['phoneNumber']?.toString(),
    );
  }
  if (atual.fase == FaseQr.aguardandoLeitura) return atual;
  return const EstadoQr(FaseQr.desconhecida);
}

/// O QR da Z-API vence em ~20 s; renova um pouco antes.
bool qrPrecisaRenovar(DateTime geradoEm, DateTime agora, {int segundos = 18}) =>
    agora.difference(geradoEm).inSeconds >= segundos;

/// Imagem do QR: bytes (data URI/base64 puro) ou URL http(s).
({Uint8List? bytes, String? url}) decodificarQr(String valor) {
  final v = valor.trim();
  if (v.startsWith('http://') || v.startsWith('https://')) {
    return (bytes: null, url: v);
  }
  final i = v.indexOf('base64,');
  final b64 = i >= 0 ? v.substring(i + 7) : v;
  try {
    return (bytes: base64Decode(b64.replaceAll(RegExp(r'\s'), '')), url: null);
  } catch (_) {
    return (bytes: null, url: null);
  }
}
