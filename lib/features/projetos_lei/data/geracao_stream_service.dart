import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/friendly_error.dart';
import '../domain/erro_servidor.dart';
import '../domain/eventos_geracao.dart';
import 'projeto_lei_models.dart';

/// Consome o SSE de POST /api/ai/projetos-lei/generate (minutos de duracao).
///
/// Mesma tecnica da central de WhatsApp: Dio com resposta em stream e sem
/// timeout de recebimento. Cada evento vira uma chamada de [aoEvento]; ao
/// final, [Future] completa sem erro quando o stream fechou normalmente.
/// Se o stream acabar sem pipeline_complete/pipeline_error, lanca
/// [GeracaoInterrompida] (queda de conexao, app em segundo plano etc.).
class GeracaoInterrompida implements Exception {
  const GeracaoInterrompida(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

class GeracaoStreamService {
  GeracaoStreamService(this._api);
  final ApiClient _api;

  StreamSubscription<String>? _sub;
  Completer<void>? _fim;
  bool _cancelado = false;

  /// Cancela: fecha a conexao (o servidor para de gerar ao ver o abort).
  void cancelar() {
    _cancelado = true;
    _sub?.cancel();
    _sub = null;
    final f = _fim;
    if (f != null && !f.isCompleted) f.complete();
  }

  Future<void> gerar({
    required DadosProjeto dados,
    required List<Map<String, String>> respostas,
    required void Function(EventoGeracao) aoEvento,
  }) async {
    _cancelado = false;
    final Response<ResponseBody> resp;
    try {
      resp = await _api.post<ResponseBody>(
        '/api/ai/projetos-lei/generate',
        data: {
          ...dados.paraJson(),
          if (dados.ideiaId != null) 'ideia_legislativa_id': dados.ideiaId,
          'respostas_clarificacao': respostas,
        },
        options: Options(
          responseType: ResponseType.stream,
          receiveTimeout: Duration.zero,
          headers: {'Accept': 'text/event-stream'},
        ),
      );
    } catch (e) {
      if (e is DioException && e.response?.data is ResponseBody) {
        // 5xx em modo stream: o corpo JSON ainda traz a mensagem do servidor.
        throw GeracaoInterrompida(
          await _erroDoCorpo(
            e.response!.data as ResponseBody,
            e.response!.statusCode,
          ),
        );
      }
      throw GeracaoInterrompida(mensagemAmigavel(e));
    }
    final corpo = resp.data;
    if (resp.statusCode != 200 || corpo == null) {
      throw GeracaoInterrompida(await _erroDoCorpo(corpo, resp.statusCode));
    }

    final leitor = LeitorSse();
    var terminou = false;
    final fim = _fim = Completer<void>();
    _sub = corpo.stream
        .cast<List<int>>()
        .transform(utf8.decoder)
        .listen(
          (pedaco) {
            for (final json in leitor.alimentar(pedaco)) {
              final e = interpretarEvento(json);
              if (e == null) continue;
              if (e.tipo == 'pipeline_complete' || e.tipo == 'pipeline_error') {
                terminou = true;
              }
              aoEvento(e);
            }
          },
          onError: (Object e) {
            if (!fim.isCompleted) {
              fim.completeError(GeracaoInterrompida(mensagemAmigavel(e)));
            }
          },
          onDone: () {
            if (!fim.isCompleted) fim.complete();
          },
          cancelOnError: true,
        );
    try {
      await fim.future;
    } finally {
      await _sub?.cancel();
      _sub = null;
    }
    if (_cancelado) return;
    if (!terminou) {
      throw const GeracaoInterrompida(
        'A conexão caiu antes de terminar a geração. Mantenha o app aberto '
        'e tente novamente.',
      );
    }
  }

  Future<String> _erroDoCorpo(ResponseBody? corpo, int? status) async {
    try {
      if (corpo != null) {
        final bytes = <int>[];
        await for (final b in corpo.stream) {
          bytes.addAll(b);
        }
        final j = jsonDecode(utf8.decode(bytes));
        final msg = mensagemDoServidor(j);
        if (msg != null) return msg;
      }
    } catch (_) {}
    if (status == 429) return 'Limite excedido. Aguarde um minuto.';
    if (status == 401 || status == 403) {
      return 'Você não tem permissão para gerar projetos.';
    }
    return 'Não foi possível iniciar a geração (erro ${status ?? '?'}).';
  }
}
