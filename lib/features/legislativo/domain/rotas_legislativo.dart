// Conversao de enderecos do servidor/web em rotas do app (logica pura).
//
// O servidor grava `urlInterna` (alertas) e `dados.rota` (push) como
// '/legislativo/proposicoes/12', '/dashboard/legislativo/sessoes/3' etc.
// Aqui viram '/home/legislativo/...'. Somente telas que EXISTEM no app entram;
// o resto devolve nulo.

const rotaRaizLegislativo = '/home/legislativo';

String rotaProposicao(int id) => '$rotaRaizLegislativo/proposicoes/$id';
String rotaSessao(int id) => '$rotaRaizLegislativo/sessoes/$id';
String rotaMonitorado(int id) => '$rotaRaizLegislativo/monitorados/$id';
const rotaNovaProposicao = '$rotaRaizLegislativo/proposicoes/nova';
const rotaImportarProposicao = '$rotaRaizLegislativo/proposicoes/importar';
const rotaMonitorados = '$rotaRaizLegislativo/monitorados';
const rotaConfiguracaoLegislativo = '$rotaRaizLegislativo/configuracao';

/// Rota do app para um projeto de lei (tela de outro modulo).
String rotaProjetoLei(int id) => '/home/projetos-lei/$id';

/// Rota do app para um endereco do servidor, ou nulo se a tela nao existe.
String? rotaDoApp(String? endereco) {
  final bruto = endereco?.trim();
  if (bruto == null || bruto.isEmpty) return null;
  final uri = Uri.tryParse(bruto);
  if (uri == null) return null;

  var segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segs.isNotEmpty && segs.first == 'dashboard') segs = segs.sublist(1);
  if (segs.isNotEmpty && segs.first == 'home') segs = segs.sublist(1);
  if (segs.isEmpty || segs.first != 'legislativo') return null;

  final consulta = uri.hasQuery ? '?${uri.query}' : '';
  final resto = segs.sublist(1);

  if (resto.isEmpty) return rotaRaizLegislativo;
  switch (resto.first) {
    case 'proposicoes':
      if (resto.length == 1) return '$rotaRaizLegislativo/proposicoes$consulta';
      if (resto.length == 2 && (resto[1] == 'nova' || resto[1] == 'importar')) {
        return '$rotaRaizLegislativo/proposicoes/${resto[1]}';
      }
      final id = int.tryParse(resto[1]);
      return (resto.length == 2 && id != null) ? rotaProposicao(id) : null;
    case 'sessoes':
      if (resto.length == 1) return '$rotaRaizLegislativo/sessoes$consulta';
      final id = int.tryParse(resto[1]);
      return (resto.length == 2 && id != null) ? rotaSessao(id) : null;
    case 'monitorados':
      if (resto.length == 1) return '$rotaMonitorados$consulta';
      final id = int.tryParse(resto[1]);
      return (resto.length == 2 && id != null) ? rotaMonitorado(id) : null;
    case 'configuracao':
      return resto.length == 1 ? rotaConfiguracaoLegislativo : null;
    case 'alertas':
      return resto.length == 1 ? '$rotaRaizLegislativo/alertas$consulta' : null;
  }
  return null;
}

/// Destino do toque num alerta: urlInterna, senao a proposicao/sessao ligada.
String? rotaDoAlerta({String? urlInterna, int? proposicaoId, int? sessaoId}) {
  final r = rotaDoApp(urlInterna);
  if (r != null) return r;
  if (proposicaoId != null) return rotaProposicao(proposicaoId);
  if (sessaoId != null) return rotaSessao(sessaoId);
  return null;
}

/// Destino do toque num push do legislativo (`dados.rota`); sem tela
/// correspondente abre o painel.
String rotaDoPushLegislativo(String? rota) =>
    rotaDoApp(rota) ?? rotaRaizLegislativo;
