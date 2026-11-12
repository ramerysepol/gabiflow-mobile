// Numeros do gabinete (web: settings/channels + whatsapp-credentials).
// Rotas: /api/whatsapp/credentials/{list,set-default}, /api/channels/{connect,
// disconnect}, /api/whatsapp/zapi/*, /api/whatsapp/phone-management/*.

class NumeroGabinete {
  const NumeroGabinete({
    required this.id,
    required this.servico,
    required this.rotulo,
    required this.padrao,
    required this.telefone,
    required this.nome,
    required this.statusConexao,
    this.smartphoneConectado,
  });
  final int id;
  final String servico; // zapi | meta_oficial
  final String rotulo;
  final bool padrao;
  final String telefone;
  final String nome;
  final String statusConexao;
  final bool? smartphoneConectado;

  bool get zapi => servico == 'zapi';
  String get provedor => zapi ? 'Z-API' : 'Meta oficial';

  factory NumeroGabinete.fromJson(Map<String, dynamic> j) => NumeroGabinete(
    id: int.tryParse('${j['id']}') ?? 0,
    servico: '${j['servico'] ?? ''}',
    rotulo: '${j['label'] ?? ''}',
    padrao: j['isDefault'] == true,
    telefone: '${j['phoneNumber'] ?? ''}',
    nome: '${j['displayName'] ?? ''}',
    statusConexao: '${j['connectionStatus'] ?? ''}',
    smartphoneConectado: j['smartphoneConnected'] as bool?,
  );
}

/// Lista de data (`credentials/list` devolve data[] e channels.whatsapp[]).
List<NumeroGabinete> numerosDeResposta(Map<String, dynamic> env) {
  final ch = env['channels'];
  final l = (ch is Map ? ch['whatsapp'] : null) ?? env['data'];
  return [
    if (l is List)
      for (final e in l)
        if (e is Map) NumeroGabinete.fromJson(e.cast<String, dynamic>()),
  ];
}

String rotuloConexao(NumeroGabinete n) {
  if (n.zapi) {
    if (n.statusConexao == 'connected') {
      return n.smartphoneConectado == false
          ? 'Conectado (celular offline)'
          : 'Conectado';
    }
    return n.statusConexao.isEmpty ? 'Não conectado' : 'Desconectado';
  }
  return 'Ativo';
}

// ── Meta: nomes e validacoes das acoes por numero ─────────────────────────

String rotuloStatusNome(String s) => switch (s.toUpperCase()) {
  'APPROVED' => 'Aprovado',
  'PENDING_REVIEW' || 'PENDING' => 'Em análise',
  'DECLINED' => 'Recusado',
  'AVAILABLE_WITHOUT_REVIEW' => 'Disponível',
  '' => '—',
  _ => s,
};

String rotuloVerificacao(String s) => switch (s.toUpperCase()) {
  'VERIFIED' => 'Verificado',
  'NOT_VERIFIED' => 'Não verificado',
  'EXPIRED' => 'Expirado',
  '' => '—',
  _ => s,
};

/// O servidor (phone-management/register) exige exatamente 6 digitos numericos.
String? validarPin(String pin) => RegExp(r'^\d{6}$').hasMatch(pin.trim())
    ? null
    : 'O PIN deve ter exatamente 6 dígitos numéricos.';

String? validarNomeExibicao(String nome) {
  final n = nome.trim();
  if (n.length < 3) return 'O nome deve ter pelo menos 3 caracteres.';
  if (n.length > 75) return 'O nome deve ter no máximo 75 caracteres.';
  return null;
}

String? validarCodigo(String c) =>
    c.trim().length < 6 ? 'Digite o código de 6 dígitos recebido.' : null;
