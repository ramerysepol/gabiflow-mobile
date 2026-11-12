/// Regras dos participantes de um compromisso. Lógica pura, com teste.
library;

typedef ParticipanteEvento = ({String nome, String? telefone, String? email});

String _digitos(String? s) => (s ?? '').replaceAll(RegExp(r'\D'), '');

/// Identidade de um participante: nome (sem caixa/espaços extras) + telefone.
/// Não usa id: o id de um participante da agenda é de outra tabela que o id
/// de um munícipe.
String chaveParticipante(ParticipanteEvento p) =>
    '${p.nome.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ')}|${_digitos(p.telefone)}';

/// Verdadeiro se a lista atual difere da original (ordem não importa).
/// O servidor apaga e reinsere todos os participantes a cada envio, perdendo
/// a confirmação de presença; por isso só se envia quando algo mudou.
bool participantesMudaram(
  List<ParticipanteEvento> originais,
  List<ParticipanteEvento> atuais,
) {
  final a = originais.map(chaveParticipante).toList()..sort();
  final b = atuais.map(chaveParticipante).toList()..sort();
  if (a.length != b.length) return true;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return true;
  }
  return false;
}

bool jaTemParticipante(
  List<ParticipanteEvento> lista,
  ParticipanteEvento novo,
) => lista.map(chaveParticipante).contains(chaveParticipante(novo));

/// Participante como o formulário o mantém. [idServidor] é o id da linha em
/// `agenda_participantes` (nulo para quem acabou de ser adicionado); o
/// servidor usa-o para preservar a confirmação ao salvar a lista.
class ParticipanteForm {
  const ParticipanteForm({
    this.idServidor,
    required this.nome,
    this.telefone,
    this.email,
    this.confirmado = false,
  });

  final String? idServidor;
  final String nome;
  final String? telefone;
  final String? email;
  final bool confirmado;

  ParticipanteForm comConfirmado(bool valor) => ParticipanteForm(
    idServidor: idServidor,
    nome: nome,
    telefone: telefone,
    email: email,
    confirmado: valor,
  );

  ParticipanteEvento get identidade =>
      (nome: nome, telefone: telefone, email: email);

  /// Item de `participants` no POST/PUT: reenvia o `id` de quem já existe e
  /// sempre o `confirmado` atual (o servidor grava a data ao confirmar).
  Map<String, dynamic> paraCorpo() {
    final idNumerico = int.tryParse(idServidor ?? '');
    final tel = (telefone ?? '').trim();
    final mail = (email ?? '').trim();
    return {
      if (idNumerico != null) 'id': idNumerico,
      'nome': nome,
      // Participante que já existe e teve o campo apagado: `null` explícito
      // limpa no servidor (chave ausente não mexe). Novo sem valor: omite.
      if (tel.isNotEmpty)
        'telefone': tel
      else if (idNumerico != null)
        'telefone': null,
      if (mail.isNotEmpty)
        'email': mail
      else if (idNumerico != null)
        'email': null,
      'confirmado': confirmado,
    };
  }
}

/// Verdadeiro se a lista mudou em quem participa OU na confirmação de alguém.
bool participantesFormMudaram(
  List<ParticipanteForm> originais,
  List<ParticipanteForm> atuais,
) {
  List<String> assinaturas(List<ParticipanteForm> l) =>
      l
          .map((p) => '${chaveParticipante(p.identidade)}|${p.confirmado}')
          .toList()
        ..sort();
  final a = assinaturas(originais);
  final b = assinaturas(atuais);
  if (a.length != b.length) return true;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return true;
  }
  return false;
}
