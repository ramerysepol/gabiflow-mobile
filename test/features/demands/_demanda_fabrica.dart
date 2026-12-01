import 'package:gabiflow_mobile/features/demands/data/models/demanda_model.dart';

/// Demanda de teste (dados fictícios, só para os testes).
DemandaDetalhe demandaDeTeste({
  String descricao =
      'Paciente aguarda cirurgia de catarata há oito meses. Pede apoio.',
  String? pedidoLimpo = 'Agilizar a marcação da cirurgia de catarata.',
  DemandaOrgao? orgao = const DemandaOrgao(id: 3, nome: 'Secretaria de Saúde'),
  String area = 'geral',
  String? resumoIa,
}) => DemandaDetalhe(
  id: 14,
  protocolo: '20261130000014',
  titulo: 'Cirurgia de catarata',
  area: area,
  status: 'nova',
  prioridade: 'media',
  canal: 'presencial',
  prazo: '2030-12-07',
  municipe: const DemandaMunicipe(
    id: 9,
    nome: 'Maria Souza',
    telefone: '71999990000',
    bairro: 'Engenho Velho',
  ),
  responsavel: const DemandaPessoa(id: 1, nome: 'Iremar Dourado'),
  orgao: orgao,
  descricao: descricao,
  pedidoLimpo: pedidoLimpo,
  resumoIa: resumoIa,
);
