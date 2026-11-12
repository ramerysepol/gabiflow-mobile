// Montagem das rotas de destino a partir de uma ideia.

/// Rota de "Gerar Projeto de Lei". A web abre
/// `/dashboard/projetos-lei/novo?ideia_id=ID` e a tela busca o resto pela API;
/// titulo/descricao/esfera seguem como fallback, igual aos parâmetros que a
/// página web lê (a esfera 'senado' vira 'federal', como no modal web).
String rotaNovoProjetoDaIdeia({
  required int id,
  String? titulo,
  String? descricao,
  String? esfera,
}) {
  final q = <String, String>{
    'ideia_id': '$id',
    if (titulo != null && titulo.trim().isNotEmpty) 'titulo': titulo.trim(),
    if (descricao != null && descricao.trim().isNotEmpty)
      'descricao': descricao.trim(),
    if (esfera != null && esfera.isNotEmpty)
      'esfera': esfera == 'senado' ? 'federal' : esfera,
  };
  return Uri(path: '/home/projetos-lei/novo', queryParameters: q).toString();
}

String rotaProjeto(int id) => '/home/projetos-lei/$id';
String rotaIdeia(int id) => '/home/ideias/$id';
