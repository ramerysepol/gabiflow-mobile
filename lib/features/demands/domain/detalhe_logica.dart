// Lógica pura da tela de detalhe da demanda: quais ações aparecem (conforme
// permissão/módulo) e os resumos de uma linha das seções recolhíveis.

import '../data/models/demanda_model.dart';
import '../data/models/demanda_vocab.dart';

/// Ações da grade (além do botão principal "Mudar status").
enum AcaoDetalhe {
  atribuir('Atribuir'),
  encaminhar('Encaminhar ao órgão'),
  retornar('Retornar ao munícipe'),
  gerarOficio('Gerar ofício'),
  anexar('Anexar'),
  agendar('Agendar');

  const AcaoDetalhe(this.rotulo);
  final String rotulo;
}

/// O que o usuário pode fazer nesta demanda (mesmas regras de antes do redesenho).
class PermissoesDetalhe {
  const PermissoesDetalhe({
    this.status = false,
    this.editar = false,
    this.documento = false,
    this.agendar = false,
  });

  /// `demandas:status` — mudar status, atribuir, encaminhar, retornar.
  final bool status;

  /// `demandas:editar` — anexar e comentar.
  final bool editar;

  /// Gerar documentos (gerar + criar) e módulo ligado.
  final bool documento;

  /// Módulo de agenda ligado e permissão de criar compromisso.
  final bool agendar;
}

/// Ações da grade, na ordem do desenho; as que faltam permissão somem e a
/// grade se rearranja.
List<AcaoDetalhe> acoesDaGrade(PermissoesDetalhe p) => [
  if (p.status) AcaoDetalhe.atribuir,
  if (p.status) AcaoDetalhe.encaminhar,
  if (p.status) AcaoDetalhe.retornar,
  if (p.documento) AcaoDetalhe.gerarOficio,
  if (p.editar) AcaoDetalhe.anexar,
  if (p.agendar) AcaoDetalhe.agendar,
];

String _plural(int n, String singular, String plural) =>
    '$n ${n == 1 ? singular : plural}';

/// "Cirurgia · Oftalmologia · Prioritária".
String resumoSaude(DemandaSaude s) => [
  DemandaVocab.tipoPedido(s.tipoPedido),
  if ((s.especialidade ?? '').isNotEmpty) s.especialidade!,
  DemandaVocab.urgencia(s.urgenciaClinica),
].join(' · ');

/// "Secretaria Municipal de Saúde · 1 encaminhamento".
String resumoOrgao(DemandaDetalhe d) {
  final partes = <String>[
    if (d.orgao != null) d.orgao!.nome,
    if (d.encaminhamentos.isNotEmpty)
      _plural(d.encaminhamentos.length, 'encaminhamento', 'encaminhamentos'),
  ];
  return partes.isEmpty ? 'Nenhum encaminhamento' : partes.join(' · ');
}

String resumoDocumentos(int n) => _plural(n, 'documento', 'documentos');
String resumoEmendas(int n) => _plural(n, 'pedido', 'pedidos');
String resumoAnexos(int n) =>
    n == 0 ? 'Nenhum anexo' : _plural(n, 'anexo', 'anexos');
String resumoHistorico(int n) => _plural(n, 'evento', 'eventos');
String resumoVinculos(int n) => _plural(n, 'vínculo', 'vínculos');
String resumoAgenda(int n) =>
    n == 0 ? 'Nenhum compromisso' : _plural(n, 'compromisso', 'compromissos');

/// "Protocolo 2026… · Responsável: Iremar" (linha pequena do cabeçalho).
String linhaProtocolo(DemandaDetalhe d) {
  final partes = <String>[
    'Protocolo ${d.protocolo}',
    if (d.responsavel != null) 'Responsável: ${d.responsavel!.nome}',
  ];
  return partes.join(' · ');
}
