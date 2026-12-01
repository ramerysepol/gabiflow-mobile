import '../../../demands/data/models/documento_model.dart';

/// Garante que o texto revisado está gravado no servidor, sem duplicar o
/// documento: o primeiro uso cria (POST), os seguintes só editam (PATCH) se o
/// texto mudou. Serve a "Abrir PDF" e "Salvar" do passo 2, que precisam do
/// documento gravado.
class SalvadorDocumento {
  SalvadorDocumento({required this.criar, required this.editar});

  /// Cria o documento com o texto revisado (texto puro).
  final Future<DocumentoSalvo> Function(String texto) criar;

  /// Atualiza só o conteúdo (texto puro) de um documento já criado.
  final Future<void> Function(int id, String texto) editar;

  int? _id;
  String? _textoGravado;
  String? numero;

  int? get id => _id;

  /// Devolve o id do documento gravado com [texto].
  Future<int> garantir(String texto) async {
    final atual = _id;
    if (atual == null) {
      final s = await criar(texto);
      _id = s.id;
      numero = s.numero;
      _textoGravado = texto;
      return s.id;
    }
    if (texto != _textoGravado) {
      await editar(atual, texto);
      _textoGravado = texto;
    }
    return atual;
  }
}
