import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/profile/data/perfil_repositorio.dart';
import 'package:gabiflow_mobile/features/profile/domain/salvar_perfil_fluxo.dart';

void main() {
  test('PUT do perfil falha: a foto nem é enviada', () async {
    var fotoEnviada = false;
    var aplicou = false;
    await expectLater(
      salvarPerfilDepoisFoto(
        salvarPerfil: () async => throw PerfilErro('E-mail em uso'),
        enviarFoto: () async {
          fotoEnviada = true;
          return 'data:x';
        },
        nomeDigitado: 'A',
        emailDigitado: 'a@a',
        aplicarLocal: ({nome, email, avatar}) async => aplicou = true,
      ),
      throwsA(isA<PerfilErro>()),
    );
    expect(fotoEnviada, isFalse);
    expect(aplicou, isFalse);
  });

  test('perfil ok e foto falha: dados refletidos e erro devolvido', () async {
    final chamadas = <String?>[];
    final r = await salvarPerfilDepoisFoto(
      salvarPerfil: () async => const PerfilAtualizado(nome: 'N'),
      enviarFoto: () async => throw PerfilErro('foto grande'),
      nomeDigitado: 'A',
      emailDigitado: 'a@a',
      aplicarLocal: ({nome, email, avatar}) async => chamadas.add(nome),
    );
    expect(r.fotoFalhou, isTrue);
    expect(chamadas, ['N']);
  });

  test('tudo certo aplica o avatar novo', () async {
    String? av;
    final r = await salvarPerfilDepoisFoto(
      salvarPerfil: () async => const PerfilAtualizado(),
      enviarFoto: () async => 'data:novo',
      nomeDigitado: 'A',
      emailDigitado: 'a@a',
      aplicarLocal: ({nome, email, avatar}) async => av = avatar ?? av,
    );
    expect(r.fotoFalhou, isFalse);
    expect(av, 'data:novo');
  });
}
