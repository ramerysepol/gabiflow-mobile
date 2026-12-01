import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/data/models/demanda_model.dart';
import 'package:gabiflow_mobile/features/demands/domain/documento_logica.dart';

DemandaDetalhe _demanda({
  DemandaOrgao? orgao,
  DemandaMunicipe? m,
  String? pedidoLimpo,
}) => DemandaDetalhe(
  id: 7,
  protocolo: 'DEM-7',
  titulo: 'Poda de árvore',
  area: 'geral',
  status: 'nova',
  prioridade: 'alta',
  canal: 'app',
  prazo: '2026-12-05',
  municipe: m,
  orgao: orgao,
  descricao: 'Árvore na calçada',
  pedidoLimpo: pedidoLimpo,
  observacoes: 'Urgente',
);

void main() {
  test('preencherDocumento: assunto é o título puro, sem protocolo', () {
    final f = preencherDocumento(
      _demanda(orgao: const DemandaOrgao(id: 1, nome: 'Prefeitura')),
    );
    expect(f.tipo, 'oficio');
    expect(f.assunto, 'Poda de árvore');
    expect(f.assunto, isNot(contains('DEM-7')));
    expect(f.destinatarioInstituicao, 'Prefeitura');
  });

  test('pedido vem do pedidoLimpo do servidor; sem ele, da descrição', () {
    expect(
      preencherDocumento(
        _demanda(pedidoLimpo: 'Podar a árvore da calçada.'),
      ).pedido,
      'Podar a árvore da calçada.',
    );
    expect(preencherDocumento(_demanda()).pedido, 'Árvore na calçada');
  });

  test('sem órgão a instituição fica vazia', () {
    expect(preencherDocumento(_demanda()).destinatarioInstituicao, '');
  });

  test('validarGeracao exige tipo válido e assunto', () {
    expect(validarGeracao(tipo: 'oficio', assunto: 'Ok assunto'), isEmpty);
    expect(validarGeracao(tipo: 'x', assunto: ' ').keys, ['tipo', 'assunto']);
  });

  test('montarCorpoGeracao omite vazios e inclui ids', () {
    final c = montarCorpoGeracao(
      const DocumentoForm(
        assunto: ' Assunto ',
        destinatarioInstituicao: 'Pref',
      ),
      demandaId: 7,
      eleitorId: 2,
    );
    expect(c['subject'], 'Assunto');
    expect(c['recipientInstitution'], 'Pref');
    expect(c.containsKey('recipientName'), isFalse);
    expect(c['demandId'], 7);
    expect(c['constituentId'], 2);
  });

  test(
    'corpo de geração leva pedido e instruções, nunca o bloco de rótulos',
    () {
      final c = montarCorpoGeracao(
        const DocumentoForm(
          assunto: 'Poda',
          pedido: ' Podar a árvore. ',
          instrucoes: 'Citar a lei',
        ),
        demandaId: 7,
      );
      expect(c['pedido'], 'Podar a árvore.');
      expect(c['instrucoes'], 'Citar a lei');
      expect(c.containsKey('aiContext'), isFalse);
      final json = c.toString();
      for (final rotulo in [
        'Demanda nº',
        'Descrição:',
        'Solicitante:',
        'Prioridade:',
        'Prazo da demanda',
      ]) {
        expect(json, isNot(contains(rotulo)));
      }
    },
  );

  test('montarCorpoSalvar marca fromDemand e usa assunto se título vazio', () {
    final c = montarCorpoSalvar(
      tipo: 'oficio',
      titulo: ' ',
      conteudo: 'texto',
      html: '<p/>',
      numero: '2026/11/07-001',
      demandaId: 7,
      assunto: 'Assunto',
    );
    expect(c['fromDemand'], true);
    expect(c['titulo'], 'Assunto');
    expect(c['demandId'], 7);
    expect(c['conteudo'], 'texto');
    expect(c['html'], '<p/>');
  });

  test(
    'salvar sem HTML não manda htmlContent (o servidor deriva do texto)',
    () {
      final c = montarCorpoSalvar(
        tipo: 'oficio',
        titulo: 'T',
        conteudo: 'a < b',
        html: '',
        numero: '1',
        demandaId: 7,
        assunto: 'A',
      );
      expect(c.containsKey('html'), isFalse);
      expect(c['conteudo'], 'a < b');
    },
  );

  test('mensagemErroGeracao trata 429 e 503', () {
    expect(mensagemErroGeracao(429, null, null), contains('Aguarde'));
    expect(
      mensagemErroGeracao(503, 'IA_CONFIG', null),
      contains('inteligência'),
    );
    expect(mensagemErroGeracao(500, null, 'x'), 'x');
  });
}
