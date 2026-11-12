// Validação do formulário de ideia (mesmas regras da web e da API).
import '../data/models/ideia.dart';
import 'ideia_vocabulario.dart';

class DadosIdeia {
  final String titulo;
  final String descricao;
  final String tema;
  final String esfera;
  const DadosIdeia({
    required this.titulo,
    required this.descricao,
    required this.tema,
    required this.esfera,
  });

  Map<String, dynamic> paraJson() => {
    'titulo': titulo.trim(),
    'descricao': descricao.trim(),
    'tema': tema.trim(),
    'esfera': esfera,
  };

  /// Só os campos diferentes da ideia carregada. O servidor zera a análise do
  /// Motor e volta a ideia para rascunho se titulo/descricao/tema/esfera
  /// vierem no PATCH, mesmo sem mudança.
  Map<String, dynamic> alteradosEm(Ideia o) => {
    if (titulo.trim() != o.titulo.trim()) 'titulo': titulo.trim(),
    if (descricao.trim() != (o.descricao ?? '').trim())
      'descricao': descricao.trim(),
    if (tema.trim() != (o.tema ?? '').trim()) 'tema': tema.trim(),
    if (esfera != o.esfera) 'esfera': esfera,
  };
}

/// Devolve a mensagem de erro ou null. [analisarDepois] exige descrição, pois
/// o Motor analisa a partir dela.
String? validarIdeia(DadosIdeia d, {bool analisarDepois = false}) {
  if (d.titulo.trim().isEmpty) return 'Título obrigatório';
  if (!esferasFormulario.any((e) => e.valor == d.esfera) &&
      d.esfera != 'senado') {
    return 'Escolha a esfera legislativa';
  }
  if (d.tema.trim().length > limiteTemaIdeia) {
    return 'O tema deve ter até $limiteTemaIdeia caracteres';
  }
  if (d.titulo.trim().length > limiteTituloIdeia) {
    return 'O título deve ter até $limiteTituloIdeia caracteres';
  }
  if (d.descricao.trim().length > limiteDescricaoIdeia) {
    return 'A descrição deve ter até $limiteDescricaoIdeia caracteres';
  }
  if (analisarDepois && d.descricao.trim().isEmpty) {
    return 'Descreva a ideia: o Motor precisa da descrição para analisar';
  }
  return null;
}

/// Sugerir com IA exige tema de 3 a 200 caracteres (regra da rota).
bool podeSugerir(String tema) {
  final t = tema.trim();
  return t.length >= 3 && t.length <= 200;
}
