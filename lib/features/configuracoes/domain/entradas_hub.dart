import 'permissoes_config.dart';

/// Uma entrada do hub /home/configuracoes. [permissao] é a chave que o hub
/// web (app/dashboard/settings/page.tsx) exige para mostrar o item.
class EntradaConfig {
  const EntradaConfig({
    required this.rota,
    required this.titulo,
    required this.descricao,
    required this.permissao,
    required this.grupo,
    this.exigeTambem = const [],
  });
  final String rota;
  final String titulo;
  final String descricao;
  final String permissao;
  final String grupo;

  /// Chaves que a PÁGINA exige além da do hub (a web checa as duas em
  /// momentos diferentes; no app o item só aparece quando todas valem).
  final List<String> exigeTambem;

  bool liberadaPara(Iterable<String> minhas) =>
      minhas.contains('*') ||
      ((minhas.contains(permissao)) && exigeTambem.every(minhas.contains));
}

const entradasConfiguracoes = [
  EntradaConfig(
    rota: '/home/configuracoes/seguranca',
    titulo: 'Segurança',
    descricao: 'Permissões de usuários e papéis do sistema',
    permissao: PermissoesConfig.usuariosEditar,
    exigeTambem: [PermissoesConfig.seguranca],
    grupo: 'AVANÇADO',
  ),
  EntradaConfig(
    rota: '/home/configuracoes/etiquetas',
    titulo: 'Modelos de Etiquetas',
    descricao: 'Modelos personalizados de etiquetas',
    permissao: PermissoesConfig.modelosEtiquetas,
    exigeTambem: [PermissoesConfig.paginaEtiquetas],
    grupo: 'DOCUMENTOS',
  ),
  EntradaConfig(
    rota: '/home/configuracoes/qrcode',
    titulo: 'QR Code para Eventos',
    descricao: 'QR Codes para cadastro de constituintes em eventos',
    permissao: PermissoesConfig.qrcode,
    grupo: 'DOCUMENTOS',
  ),
  EntradaConfig(
    rota: '/home/configuracoes/ia',
    titulo: 'Inteligência Artificial',
    descricao: 'Chaves de API e modelo de cada módulo de IA',
    permissao: PermissoesConfig.identidade,
    grupo: 'INTELIGÊNCIA ARTIFICIAL',
  ),
  EntradaConfig(
    rota: '/home/configuracoes/regimentos',
    titulo: 'Regimentos e Normas',
    descricao: 'Documentos que o Motor Legislativo cita',
    permissao: PermissoesConfig.identidade,
    grupo: 'MOTOR LEGISLATIVO',
  ),
];

/// Permissões que abrem ao menos uma entrada (visibilidade da linha no Perfil).
List<String> get permissoesDoHubConfiguracoes =>
    {for (final e in entradasConfiguracoes) e.permissao}.toList();
