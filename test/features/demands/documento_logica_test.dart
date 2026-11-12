import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/demands/data/models/demanda_model.dart';
import 'package:gabiflow_mobile/features/demands/domain/documento_logica.dart';

DemandaDetalhe _demanda({DemandaOrgao? orgao, DemandaMunicipe? m}) =>
    DemandaDetalhe(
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
      observacoes: 'Urgente',
    );

void main() {
  test('preencherDocumento usa título, protocolo e órgão', () {
    final f = preencherDocumento(
      _demanda(orgao: const DemandaOrgao(id: 1, nome: 'Prefeitura')),
    );
    expect(f.tipo, 'oficio');
    expect(f.assunto, 'Poda de árvore (Demanda DEM-7)');
    expect(f.destinatarioInstituicao, 'Prefeitura');
    expect(f.contexto, contains('Órgão de destino: Prefeitura'));
  });

  test('contexto traz prioridade, prazo em dd/MM/aaaa e solicitante', () {
    final c = contextoDaDemanda(
      _demanda(
        m: const DemandaMunicipe(id: 2, nome: 'Ana', bairro: 'Centro'),
      ),
    );
    expect(c, contains('Prioridade: Alta'));
    expect(c, contains('Prazo da demanda: 05/12/2026'));
    expect(c, contains('Solicitante: Ana, bairro Centro'));
    expect(c, contains('Observações: Urgente'));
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
  });

  test('mensagemErroGeracao trata 429 e 503', () {
    expect(mensagemErroGeracao(429, null, null), contains('Aguarde'));
    expect(
      mensagemErroGeracao(503, 'IA_CONFIG', null),
      contains('inteligência'),
    );
    expect(mensagemErroGeracao(500, null, 'x'), 'x');
  });
}
