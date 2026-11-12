/// Decisões puras sobre pushes recebidos (sem Firebase/Flutter), testáveis.
library;

import '../../features/legislativo/domain/rotas_legislativo.dart';

enum DecisaoPush { exibir, ignorarNaoAutenticado, ignorarOutroTenant }

String? _norm(Object? v) {
  final s = v?.toString().trim().toLowerCase();
  return (s == null || s.isEmpty) ? null : s;
}

/// Decide se o push deve ser exibido/aberto. Sem `tenantId` no payload ou
/// sem tenant atual conhecido, não há como comparar: segue se autenticado.
DecisaoPush decidirPush({
  required Map<dynamic, dynamic> data,
  required String? tenantAtual,
  required bool autenticado,
}) {
  if (!autenticado) return DecisaoPush.ignorarNaoAutenticado;
  final doPush = _norm(data['tenantId']);
  final atual = _norm(tenantAtual);
  if (doPush != null && atual != null && doPush != atual) {
    return DecisaoPush.ignorarOutroTenant;
  }
  return DecisaoPush.exibir;
}

/// Destino do toque: `l:<rota>` (Legislativo), `d:<id>` (detalhe da demanda), `atrasadas` (Mesa filtrada)
/// ou o conversationId do WhatsApp (ou null para a lista).
String? destinoDoPayload(Map<dynamic, dynamic> dados) {
  // Legislativo: `l:<rota do servidor>` (ex.: l:/legislativo/proposicoes/12).
  if (dados['modulo']?.toString() == 'legislativo') {
    return 'l:${dados['rota'] ?? ''}';
  }
  final tipo = dados['tipo']?.toString();
  final d = dados['demandaId']?.toString();
  final idValido = d != null && int.tryParse(d) != null;
  if (tipo == 'demanda' || tipo == 'demandas_atrasadas') {
    if (idValido) return 'd:$d';
    if (tipo == 'demandas_atrasadas') return 'atrasadas';
  }
  return dados['conversationId']?.toString();
}

/// Rota GoRouter para um destino produzido por [destinoDoPayload].
String rotaDoDestino(String? id, {required String rotaLista}) {
  if (id != null && id.startsWith('l:')) {
    return rotaDoPushLegislativo(id.substring(2));
  }
  if (id == 'atrasadas') return '/home/demands?atrasadas=1';
  if (id != null && id.startsWith('d:')) {
    return '/home/demands/${id.substring(2)}';
  }
  final valido = id != null && int.tryParse(id) != null;
  return valido ? '$rotaLista/chat/$id' : rotaLista;
}
