import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/media/midia_destino.dart';

void main() {
  group('destinoDaMidia', () {
    test('imagem por mime', () {
      expect(destinoDaMidia(mime: 'image/jpeg'), DestinoMidia.galeriaImagem);
    });
    test('svg vai como arquivo', () {
      expect(destinoDaMidia(mime: 'image/svg+xml'), DestinoMidia.arquivo);
    });
    test('video por mime com parametros', () {
      expect(
        destinoDaMidia(mime: 'video/mp4; codecs=avc1'),
        DestinoMidia.galeriaVideo,
      );
    });
    test('sem mime usa extensao', () {
      expect(destinoDaMidia(nome: 'FOTO.JPG'), DestinoMidia.galeriaImagem);
      expect(destinoDaMidia(nome: 'a.mov'), DestinoMidia.galeriaVideo);
    });
    test('audio e documento viram arquivo', () {
      expect(destinoDaMidia(mime: 'audio/ogg'), DestinoMidia.arquivo);
      expect(destinoDaMidia(nome: 'oficio.pdf'), DestinoMidia.arquivo);
      expect(destinoDaMidia(), DestinoMidia.arquivo);
    });
  });

  group('nomeArquivoSeguro', () {
    test('remove caminho e caracteres invalidos', () {
      expect(nomeArquivoSeguro('../../etc/pass:wd.txt'), 'pass_wd.txt');
    });
    test('usa padrao quando vazio e extensao do mime', () {
      expect(nomeArquivoSeguro('', mime: 'image/png'), 'arquivo.png');
      expect(nomeArquivoSeguro(null, padrao: 'x'), 'x');
    });
    test('remove query de URL', () {
      expect(nomeArquivoSeguro('https://h/a/b/foto.jpg?x=1'), 'foto.jpg');
    });
    test('limita tamanho preservando extensao', () {
      final r = nomeArquivoSeguro('${'a' * 300}.pdf');
      expect(r.length, 100);
      expect(r.endsWith('.pdf'), isTrue);
    });
    test('pontos iniciais removidos', () {
      expect(nomeArquivoSeguro('.hidden.png'), 'hidden.png');
    });
  });
}
