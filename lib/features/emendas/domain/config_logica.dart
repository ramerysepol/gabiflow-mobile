// Configurações de Emendas: corpo do PUT /config e detecção de alterações.
// Espelha ConfiguracoesEmendas.tsx (web).

import '../data/models/config_modelos.dart';
import 'emendas_vocabulario.dart';

/// Variáveis aceitas nos modelos de aviso (SecaoAvisos da web).
const variaveisAviso = <String, String>{
  '{{nome}}': 'primeiro nome de quem pediu',
  '{{objeto}}': 'objeto da destinação',
  '{{beneficiario}}': 'beneficiário',
  '{{valor}}': 'valor em reais',
  '{{status}}': 'status novo',
  '{{municipio}}': 'município',
};

/// Rascunho editável da tela (cópia profunda da configuração do servidor).
class RascunhoConfig {
  String autor;
  bool syncAutomatico;
  bool avisarMunicipe;
  Map<String, String> mensagens;
  List<PrazoPadrao> prazos;
  String textoPublico;
  String novaChave = '';

  RascunhoConfig(ConfigEmendas c)
    : autor = c.autorNomeFonte ?? '',
      syncAutomatico = c.syncAutomatico,
      avisarMunicipe = c.avisarMunicipe,
      mensagens = {
        for (final s in statusComAviso) s: c.mensagensAviso[s] ?? '',
      },
      prazos = [for (final p in c.prazosPadrao) p.copia()],
      textoPublico = c.textoPaginaPublica ?? '';
}

bool _mesmosPrazos(List<PrazoPadrao> a, List<PrazoPadrao> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i].tipo != b[i].tipo ||
        a[i].descricao != b[i].descricao ||
        a[i].mes != b[i].mes ||
        a[i].dia != b[i].dia ||
        a[i].alertarDias != b[i].alertarDias) {
      return false;
    }
  }
  return true;
}

/// Há algo a salvar? (nova chave digitada também conta.)
bool configAlterada(ConfigEmendas original, RascunhoConfig r) {
  final base = RascunhoConfig(original);
  return r.novaChave.trim().isNotEmpty ||
      r.autor.trim() != base.autor.trim() ||
      r.syncAutomatico != base.syncAutomatico ||
      r.avisarMunicipe != base.avisarMunicipe ||
      r.textoPublico.trim() != base.textoPublico.trim() ||
      !_mesmosPrazos(r.prazos, base.prazos) ||
      statusComAviso.any(
        (s) => (r.mensagens[s] ?? '') != (base.mensagens[s] ?? ''),
      );
}

/// Erros do rascunho (mês 1-12, dia 1-31, alerta 0-365).
String? validarConfig(RascunhoConfig r) {
  for (final p in r.prazos) {
    if (p.descricao.trim().isEmpty) continue; // a web descarta os vazios
    if (p.mes < 1 || p.mes > 12) {
      return 'Mês do prazo padrão deve ser de 1 a 12.';
    }
    if (p.dia < 1 || p.dia > 31) {
      return 'Dia do prazo padrão deve ser de 1 a 31.';
    }
    if (p.alertarDias < 0 || p.alertarDias > 365) {
      return 'Alertar entre 0 e 365 dias antes.';
    }
  }
  if (r.prazos.where((p) => p.descricao.trim().isNotEmpty).length > 30) {
    return 'No máximo 30 prazos padrão.';
  }
  return null;
}

/// Corpo do PUT /config. A chave só entra se digitada (nunca é devolvida).
Map<String, dynamic> corpoConfig(RascunhoConfig r) => {
  'autorNomeFonte': r.autor.trim().isEmpty ? null : r.autor.trim(),
  'syncAutomatico': r.syncAutomatico,
  'avisarMunicipe': r.avisarMunicipe,
  'mensagensAviso': {for (final e in r.mensagens.entries) e.key: e.value},
  'prazosPadrao': [
    for (final p in r.prazos)
      if (p.descricao.trim().isNotEmpty)
        {
          'tipo': p.tipo,
          'descricao': p.descricao.trim(),
          'mes': p.mes,
          'dia': p.dia,
          'alertarDias': p.alertarDias,
        },
  ],
  'textoPaginaPublica': r.textoPublico.trim().isEmpty
      ? null
      : r.textoPublico.trim(),
  if (r.novaChave.trim().isNotEmpty)
    'portalTransparenciaChave': r.novaChave.trim(),
};

/// UFs e anos de eleição da busca de candidato (VinculoTse da web).
const ufsBrasil = <String>[
  'AC',
  'AL',
  'AP',
  'AM',
  'BA',
  'CE',
  'DF',
  'ES',
  'GO',
  'MA',
  'MT',
  'MS',
  'MG',
  'PA',
  'PB',
  'PR',
  'PE',
  'PI',
  'RJ',
  'RN',
  'RS',
  'RO',
  'RR',
  'SC',
  'SP',
  'SE',
  'TO',
];
const anosEleicao = <int>[2026, 2024, 2022, 2020];
const cargosTse = <String>[
  'Vereador',
  'Prefeito',
  'Deputado Estadual',
  'Deputado Federal',
  'Senador',
  'Governador',
];

/// A busca exige ao menos 3 letras.
String? validarBuscaCandidato(String nome) =>
    nome.trim().length < 3 ? 'Informe ao menos 3 letras do nome.' : null;

/// Tela "Dados do Parlamentar", onde o vinculo com o TSE e' gravado.
const String rotaDadosParlamentar = '/home/perfil/parlamentar';

/// Permissao exigida para gravar la (a mesma da web).
const String permissaoDadosParlamentar = 'settings:parliamentarian';
