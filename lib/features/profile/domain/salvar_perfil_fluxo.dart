import '../data/perfil_repositorio.dart';

/// Resultado do salvamento: [erroFoto] preenchido = perfil salvo, foto não.
class ResultadoSalvarPerfil {
  const ResultadoSalvarPerfil({this.erroFoto});
  final String? erroFoto;
  bool get fotoFalhou => erroFoto != null;
}

/// Salva o perfil PRIMEIRO e só então envia a foto. Se o PUT do perfil falhar
/// (ex.: 409 e-mail em uso) a exceção sobe e a foto NÃO é enviada, então
/// servidor e app continuam iguais. Se só a foto falhar, o perfil já salvo é
/// refletido no app e o erro volta em [ResultadoSalvarPerfil.erroFoto].
Future<ResultadoSalvarPerfil> salvarPerfilDepoisFoto({
  required Future<PerfilAtualizado> Function() salvarPerfil,
  Future<String?> Function()? enviarFoto,
  required String nomeDigitado,
  required String emailDigitado,
  required Future<void> Function({String? nome, String? email, String? avatar})
  aplicarLocal,
}) async {
  final r = await salvarPerfil();
  await aplicarLocal(
    nome: r.nome ?? nomeDigitado,
    email: r.email ?? emailDigitado,
    avatar: r.avatar,
  );
  if (enviarFoto == null) return const ResultadoSalvarPerfil();
  try {
    final avatar = await enviarFoto();
    if (avatar != null) await aplicarLocal(avatar: avatar);
    return const ResultadoSalvarPerfil();
  } catch (e) {
    return ResultadoSalvarPerfil(erroFoto: e.toString());
  }
}
