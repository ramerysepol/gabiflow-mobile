import '../data/models/acao_social_models.dart';

/// Filtra pacientes por nome ou telefone (mesma busca do AttendanceList do
/// painel: nome sem diferenciar maiusculas; telefone por digitos).
List<PacienteAtendimentos> filtrarPacientes(
  List<PacienteAtendimentos> lista,
  String busca,
) {
  final termo = busca.trim().toLowerCase();
  if (termo.isEmpty) return lista;
  final digitos = termo.replaceAll(RegExp(r'\D'), '');
  return lista
      .where((p) {
        if (p.nome.toLowerCase().contains(termo)) return true;
        if (digitos.isEmpty) return false;
        final tel = (p.telefone ?? '').replaceAll(RegExp(r'\D'), '');
        return tel.contains(digitos);
      })
      .toList(growable: false);
}
