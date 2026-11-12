// Formulário da emenda (envelope): criar e editar. Espelha schemaCriarEmenda /
// schemaAtualizarEmenda (lib/emendas/validacao.ts) e ModalNovaEmenda da web.

import 'emendas_vocabulario.dart';

class EmendaForm {
  int ano;
  String esfera;
  String tipo;
  String titulo;
  double valorTotal;
  String numeroOficial;
  String autorNome;
  String funcaoOrcamentaria;
  String observacoes;
  bool tituloEditado;

  EmendaForm({
    int? ano,
    this.esfera = 'federal',
    this.tipo = 'individual',
    String? titulo,
    this.valorTotal = 0,
    this.numeroOficial = '',
    this.autorNome = '',
    this.funcaoOrcamentaria = '',
    this.observacoes = '',
    this.tituloEditado = false,
  }) : ano = ano ?? DateTime.now().year,
       titulo = titulo ?? '' {
    if (titulo == null) this.titulo = tituloPadraoEmenda(tipo, this.ano);
  }
}

/// "Emenda individual 2026" (igual a tituloPadrao da web).
String tituloPadraoEmenda(String tipo, int ano) =>
    'Emenda ${rotulo(rotuloTipoEmenda, tipo).toLowerCase()} $ano';

/// Mantém o título sugerido em dia enquanto o usuário não o editou.
void aplicarTituloSugerido(EmendaForm f) {
  if (!f.tituloEditado) f.titulo = tituloPadraoEmenda(f.tipo, f.ano);
}

/// Mapa campo → mensagem; vazio = válido.
Map<String, String> validarEmenda(EmendaForm f) {
  final e = <String, String>{};
  final t = f.titulo.trim();
  if (t.length < 3) e['titulo'] = 'Título deve ter pelo menos 3 caracteres';
  if (t.length > 255) e['titulo'] = 'Máximo de 255 caracteres';
  if (f.ano < 2000 || f.ano > 2100) e['ano'] = 'Ano entre 2000 e 2100';
  if (f.valorTotal < 0) e['valorTotal'] = 'Informe o valor total';
  if (f.numeroOficial.trim().length > 40) e['numeroOficial'] = 'Máximo de 40';
  if (f.funcaoOrcamentaria.trim().length > 80) {
    e['funcaoOrcamentaria'] = 'Máximo de 80';
  }
  if (f.autorNome.trim().length > 255) e['autorNome'] = 'Máximo de 255';
  return e;
}

String? _ou(String v) {
  final t = v.trim();
  return t.isEmpty ? null : t;
}

/// Corpo do POST /emendas e do PATCH /emendas/:id (a web envia tudo).
Map<String, dynamic> corpoEmenda(EmendaForm f) => {
  'ano': f.ano,
  'esfera': f.esfera,
  'tipo': f.tipo,
  'titulo': f.titulo.trim(),
  'valorTotal': f.valorTotal,
  'numeroOficial': _ou(f.numeroOficial),
  'autorNome': _ou(f.autorNome),
  'funcaoOrcamentaria': _ou(f.funcaoOrcamentaria),
  'observacoes': _ou(f.observacoes),
};
