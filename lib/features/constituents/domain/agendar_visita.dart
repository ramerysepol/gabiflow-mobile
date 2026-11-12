/// Corpos enviados ao agendar uma visita ao munícipe (como a web).
library;

import '../../../core/formatacao/data_hora.dart';

String tituloVisita(String nome) => 'Visita ao constituinte $nome';

/// POST /api/mobile/events. O evento fica vinculado ao munícipe por
/// `eleitor_id` (aparece na seção Agenda da ficha) e ele segue também em
/// `participants`.
Map<String, dynamic> montarEventoVisita({
  int? eleitorId,
  required String nome,
  required DateTime inicio,
  required DateTime fim,
  String? cidade,
  String? telefone,
  String? email,
}) {
  final tel = (telefone ?? '').trim();
  final mail = (email ?? '').trim();
  return {
    'titulo': tituloVisita(nome),
    'descricao': 'Visita para atendimento ao constituinte $nome',
    'start_date': inicio.toUtc().toIso8601String(),
    'end_date': fim.toUtc().toIso8601String(),
    'location': (cidade ?? '').trim(),
    'agenda_tipo': 'visita',
    'status': 'pending',
    if (eleitorId != null && eleitorId > 0) 'eleitor_id': eleitorId,
    'participants': [
      {
        'nome': nome,
        if (tel.isNotEmpty) 'telefone': tel,
        if (mail.isNotEmpty) 'email': mail,
      },
    ],
  };
}

/// POST /api/mobile/constituents/{id}/interacoes.
Map<String, dynamic> montarInteracaoVisita(String nome, DateTime inicio) => {
  'tipo': 'visita',
  'descricao':
      'Agendamento de visita: ${tituloVisita(nome)} (${formatarDataHora(inicio)})',
};

/// Fim padrão: uma hora depois do início (igual ao modal da web).
DateTime fimPadraoVisita(DateTime inicio) =>
    inicio.add(const Duration(hours: 1));
