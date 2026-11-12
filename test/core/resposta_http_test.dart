import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/core/network/resposta_http.dart';

bool _exp({
  int? status = 200,
  String caminho = '/api/constituents/statistics',
  Uri? url,
  String? location,
  Object? corpo,
  bool json = true,
}) => respostaIndicaSessaoExpirada(
  statusCode: status,
  caminhoRequisicao: caminho,
  urlFinal: url,
  location: location,
  corpo: corpo,
  esperavaJson: json,
);

void main() {
  group('respostaIndicaSessaoExpirada', () {
    test('401 é sessão expirada', () => expect(_exp(status: 401), isTrue));
    test('307 para /auth/login em /api é sessão expirada', () {
      expect(_exp(status: 307, location: '/auth/login?next=/api/x'), isTrue);
    });
    test('redirect seguido que terminou em /auth/login', () {
      expect(
        _exp(url: Uri.parse('https://a.gabiflow.com.br/auth/login')),
        isTrue,
      );
    });
    test('corpo HTML numa chamada /api esperando JSON', () {
      expect(_exp(corpo: '<!DOCTYPE html><html></html>'), isTrue);
      expect(_exp(corpo: '  <html lang="pt">'), isTrue);
    });
    test('JSON normal não é', () {
      expect(_exp(corpo: {'success': true}), isFalse);
      expect(_exp(corpo: '{"success":false}'), isFalse);
      expect(_exp(status: 403, corpo: {'code': 'FEATURE_DISABLED'}), isFalse);
    });
    test('download binário não é tocado pela regra do HTML', () {
      expect(_exp(corpo: '<html>', json: false), isFalse);
      expect(_exp(corpo: <int>[1, 2, 3], json: false), isFalse);
    });
    test('fora de /api e 5xx com HTML não contam', () {
      expect(_exp(caminho: '/pagina', corpo: '<html>'), isFalse);
      expect(_exp(status: 502, corpo: '<html>'), isFalse);
    });
  });

  group('respostaIndicaModuloDesativado', () {
    test('403 com FEATURE_DISABLED', () {
      expect(
        respostaIndicaModuloDesativado(403, {
          'success': false,
          'code': 'FEATURE_DISABLED',
          'feature': 'whatsapp',
        }),
        isTrue,
      );
      expect(
        respostaIndicaModuloDesativado(403, '{"code":"FEATURE_DISABLED"}'),
        isTrue,
      );
    });
    test('outros casos não', () {
      expect(
        respostaIndicaModuloDesativado(403, {'code': 'FORBIDDEN'}),
        isFalse,
      );
      expect(
        respostaIndicaModuloDesativado(401, {'code': 'FEATURE_DISABLED'}),
        isFalse,
      );
      expect(respostaIndicaModuloDesativado(403, null), isFalse);
    });
  });

  test('LimitadorDeRajada permite um disparo por janela', () {
    var agora = DateTime(2026, 1, 1);
    final l = LimitadorDeRajada(
      const Duration(seconds: 30),
      agora: () => agora,
    );
    expect(l.permitir(), isTrue);
    expect(l.permitir(), isFalse);
    agora = agora.add(const Duration(seconds: 31));
    expect(l.permitir(), isTrue);
  });
}
