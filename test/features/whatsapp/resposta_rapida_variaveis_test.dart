import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/whatsapp/domain/resposta_rapida_variaveis.dart';

void main() {
  group('aplicarVariaveisRespostaRapida (paridade ChatInput.tsx)', () {
    test('troca {nome} e {name} pelo nome completo, sem cortar', () {
      expect(
        aplicarVariaveisRespostaRapida(
          'Olá {nome}! Hi {name}.',
          nomeContato: 'Maria da Silva',
        ),
        'Olá Maria da Silva! Hi Maria da Silva.',
      );
    });

    test('nome ausente ou vazio vira Cidadão', () {
      expect(aplicarVariaveisRespostaRapida('Oi {nome}'), 'Oi Cidadão');
      expect(
        aplicarVariaveisRespostaRapida('Oi {name}', nomeContato: ''),
        'Oi Cidadão',
      );
    });

    test('{protocolo} usa o numero, ausente vira vazio', () {
      expect(
        aplicarVariaveisRespostaRapida(
          'Protocolo {protocolo}.',
          protocolo: '20261107-0042',
        ),
        'Protocolo 20261107-0042.',
      );
      expect(
        aplicarVariaveisRespostaRapida('Protocolo {protocolo}.'),
        'Protocolo .',
      );
    });

    test('case-insensitive e todas as ocorrencias', () {
      expect(
        aplicarVariaveisRespostaRapida(
          '{NOME}, {Nome} e {nOmE} #{PROTOCOLO}',
          nomeContato: 'Ana',
          protocolo: '1',
        ),
        'Ana, Ana e Ana #1',
      );
    });

    test('texto sem variaveis e outras chaves ficam intactos', () {
      expect(
        aplicarVariaveisRespostaRapida('Bom dia {outro} {1}'),
        'Bom dia {outro} {1}',
      );
    });
  });
}
