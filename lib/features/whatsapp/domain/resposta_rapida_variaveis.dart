// Substituicao de variaveis em respostas rapidas — espelho de
// `selectQuickReply` em components/whatsapp/chat/ChatInput.tsx (central web):
//   {nome} / {name}  -> nome do contato inteiro (sem cortar no primeiro nome);
//                       ausente ou vazio => 'Cidadão'
//   {protocolo}      -> numero do protocolo; ausente => '' (vazio)
// Case-insensitive, todas as ocorrencias.

const String nomePadraoContato = 'Cidadão';

String aplicarVariaveisRespostaRapida(
  String conteudo, {
  String? nomeContato,
  String? protocolo,
}) {
  final nome = (nomeContato == null || nomeContato.isEmpty)
      ? nomePadraoContato
      : nomeContato;
  return conteudo
      .replaceAll(RegExp(r'\{nome\}', caseSensitive: false), nome)
      .replaceAll(RegExp(r'\{name\}', caseSensitive: false), nome)
      .replaceAll(
        RegExp(r'\{protocolo\}', caseSensitive: false),
        protocolo ?? '',
      );
}
