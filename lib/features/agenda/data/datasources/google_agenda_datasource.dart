// Integracao Google Calendar — consome as rotas maduras do web
// (/api/agenda/google/*), que aceitam Authorization Bearer.
// O OAuth em si acontece no navegador (authUrl); o servidor sincroniza
// bidirecionalmente e os eventos caem na mesma tabela que o app ja le.

import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';

class GoogleAgendaStatus {
  final bool conectado;
  final String? calendario;
  final DateTime? ultimaSync;
  final String? erroSync;
  final DateTime? conectadoEm;

  const GoogleAgendaStatus({
    required this.conectado,
    this.calendario,
    this.ultimaSync,
    this.erroSync,
    this.conectadoEm,
  });

  factory GoogleAgendaStatus.fromJson(Map<String, dynamic> json) {
    final cal = json['calendar'] as Map<String, dynamic>?;
    return GoogleAgendaStatus(
      conectado: json['connected'] == true,
      calendario: cal?['summary'] as String?,
      ultimaSync: cal?['last_synced_at'] != null
          ? DateTime.tryParse(cal!['last_synced_at'].toString())
          : null,
      erroSync: cal?['last_sync_error'] as String?,
      conectadoEm: cal?['connected_at'] != null
          ? DateTime.tryParse(cal!['connected_at'].toString())
          : null,
    );
  }
}

/// Calendario da conta Google (`GET /api/agenda/google/calendars`).
class CalendarioGoogle {
  const CalendarioGoogle({
    required this.id,
    required this.nome,
    this.descricao,
    this.principal = false,
    this.selecionado = false,
    this.proprio = false,
    this.podeEscrever = false,
    this.corHex,
  });

  final String id;
  final String nome;
  final String? descricao;
  final bool principal;
  final bool selecionado;
  final bool proprio;
  final bool podeEscrever;
  final String? corHex;

  factory CalendarioGoogle.fromJson(Map<String, dynamic> j) => CalendarioGoogle(
    id: j['id']?.toString() ?? '',
    nome: j['summary']?.toString() ?? j['id']?.toString() ?? '',
    descricao: j['description']?.toString(),
    principal: j['primary'] == true,
    selecionado: j['selected'] == true,
    proprio: j['owned'] == true,
    podeEscrever: j['canWrite'] == true,
    corHex: j['backgroundColor']?.toString(),
  );
}

class GoogleAgendaDatasource {
  final ApiClient _client;

  GoogleAgendaDatasource(this._client);

  Map<String, dynamic> _data(dynamic raw, String contexto) {
    if (raw is Map<String, dynamic> && raw['success'] == true) {
      final data = raw['data'];
      if (data is Map<String, dynamic>) return data;
      return raw;
    }
    final erro = raw is Map<String, dynamic> ? raw['error'] : null;
    throw Exception(erro?.toString() ?? 'Falha em $contexto');
  }

  Future<GoogleAgendaStatus> status() async {
    final res = await _client.get<dynamic>('/api/agenda/google/status');
    return GoogleAgendaStatus.fromJson(_data(res.data, 'status do Google'));
  }

  /// URL de autorizacao — abrir no navegador; o callback conclui no web.
  Future<String> authUrl() async {
    final res = await _client.get<dynamic>('/api/agenda/google/auth');
    final data = _data(res.data, 'conectar Google');
    final url = data['authUrl']?.toString();
    if (url == null || url.isEmpty) {
      throw Exception('Servidor nao retornou a URL de autorizacao');
    }
    return url;
  }

  /// Puxa os eventos do Google agora (sync manual).
  ///
  /// Um 500 aqui traz o motivo real no corpo (`error` vem de
  /// last_sync_error do servidor) — repassa-lo e' o que permite ao
  /// atendente distinguir "token do Google expirou" de "sem internet".
  Future<void> sincronizar() async {
    try {
      final res = await _client.post<dynamic>(
        '/api/agenda/google/sync',
        data: const <String, dynamic>{},
        // O sync completo pagina o Google e grava evento a evento — passa
        // facil dos 30s padrao, e o timeout virava um falso "sem conexao".
        options: Options(receiveTimeout: const Duration(minutes: 2)),
      );
      _data(res.data, 'sincronizar Google');
    } on DioException catch (e) {
      final body = e.response?.data;
      final motivo = body is Map<String, dynamic> ? body['error'] : null;
      if (motivo != null && motivo.toString().isNotEmpty) {
        throw Exception('sync falhou: $motivo');
      }
      rethrow;
    }
  }

  /// Calendarios disponiveis na conta conectada (proprios e compartilhados).
  Future<List<CalendarioGoogle>> calendarios() async {
    final res = await _client.get<dynamic>('/api/agenda/google/calendars');
    final data = _data(res.data, 'listar calendários');
    final lista = data['calendars'];
    if (lista is! List) return const [];
    return lista
        .whereType<Map<String, dynamic>>()
        .map(CalendarioGoogle.fromJson)
        .toList();
  }

  /// Troca o calendario sincronizado. O servidor para o watch, zera o token
  /// de sync e importa tudo do novo calendario — por isso o timeout longo.
  /// Devolve quantos eventos foram importados.
  Future<int> selecionarCalendario(CalendarioGoogle c) async {
    try {
      final res = await _client.post<dynamic>(
        '/api/agenda/google/select-calendar',
        data: {'calendarId': c.id, 'calendarSummary': c.nome},
        options: Options(receiveTimeout: const Duration(minutes: 2)),
      );
      final data = _data(res.data, 'trocar calendário');
      final pull = data['pull'];
      return pull is Map ? (pull['synced'] as num?)?.toInt() ?? 0 : 0;
    } on DioException catch (e) {
      final body = e.response?.data;
      final motivo = body is Map<String, dynamic> ? body['error'] : null;
      if (motivo != null && motivo.toString().isNotEmpty) {
        throw Exception(motivo.toString());
      }
      rethrow;
    }
  }

  /// Revoga a conexao. Eventos ja' sincronizados continuam no sistema.
  Future<void> desconectar() async {
    final res = await _client.post<dynamic>(
      '/api/agenda/google/disconnect',
      data: const <String, dynamic>{},
    );
    _data(res.data, 'desconectar Google');
  }
}
