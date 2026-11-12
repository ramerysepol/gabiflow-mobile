import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/preferencias_aparencia.dart';
import '../../configuracoes/data/erro_servidor.dart';
import '../domain/aparencia_modelo.dart';
import '../domain/parlamentar_modelo.dart';
import 'package:flutter/material.dart' show ThemeMode;

/// Erro com mensagem pronta para mostrar ao usuário.
class PerfilErro implements Exception {
  PerfilErro(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

/// Resultado do perfil devolvido pelo servidor.
class PerfilAtualizado {
  const PerfilAtualizado({this.nome, this.email, this.avatar});
  final String? nome;
  final String? email;
  final String? avatar;
}

/// Rotas WEB (com Bearer) de perfil, senha, aparência e parlamentar.
/// Token vencido vira 307/HTML nessas rotas: qualquer resposta que não seja
/// um JSON de objeto é tratada como sessão inválida.
class PerfilRepositorio {
  PerfilRepositorio(this._api);
  final ApiClient _api;

  static const _sessao = 'Sessão expirada. Entre novamente para continuar.';

  Map<String, dynamic> _corpo(Response<dynamic> r) {
    final d = r.data;
    if (d is! Map) throw PerfilErro(_sessao);
    return Map<String, dynamic>.from(d);
  }

  /// Garante sucesso (2xx + success != false) e devolve o corpo.
  Map<String, dynamic> _ok(Response<dynamic> r, String padrao) {
    final corpo = _corpo(r);
    final status = r.statusCode ?? 0;
    if (status == 401) throw PerfilErro(_sessao);
    if (status >= 400 || corpo['success'] == false) {
      final msg = corpo['error'] ?? corpo['message'];
      throw PerfilErro(msg is String && msg.isNotEmpty ? msg : padrao);
    }
    return corpo;
  }

  Future<Response<dynamic>> _tentar(
    Future<Response<dynamic>> Function() f,
    String padrao,
  ) async {
    try {
      return await f();
    } on DioException catch (e) {
      // Resposta do servidor (ex.: 503 com explicação) não é "sem conexão".
      if (e.response != null) throw PerfilErro(mensagemDeFalha(e));
      throw PerfilErro('Sem conexão com o servidor. Tente novamente.');
    }
  }

  PerfilAtualizado _usuario(Map<String, dynamic> corpo) {
    final u = corpo['user'] ?? corpo['data'];
    if (u is! Map) return const PerfilAtualizado();
    return PerfilAtualizado(
      nome: u['name']?.toString(),
      email: u['email']?.toString(),
      avatar: u['avatar']?.toString(),
    );
  }

  Future<PerfilAtualizado> salvarPerfil(String nome, String email) async {
    final r = await _tentar(
      () => _api.put<dynamic>(
        '/api/profile',
        data: {'name': nome.trim(), 'email': email.trim()},
      ),
      'Erro ao atualizar perfil',
    );
    return _usuario(_ok(r, 'Erro ao atualizar perfil'));
  }

  /// Envia a foto (JPEG já reduzido para ≤ 100 KB). Devolve o avatar (data URI).
  Future<String?> enviarAvatar(Uint8List jpeg) async {
    final form = FormData.fromMap({
      'avatar': MultipartFile.fromBytes(
        jpeg,
        filename: 'avatar.jpg',
        contentType: DioMediaType('image', 'jpeg'),
      ),
    });
    final r = await _tentar(
      () => _api.post<dynamic>('/api/upload/avatar', data: form),
      'Erro ao enviar a foto',
    );
    final corpo = _ok(r, 'Erro ao enviar a foto');
    return corpo['avatarUrl']?.toString() ?? _usuario(corpo).avatar;
  }

  /// Nunca registra nem devolve as senhas.
  Future<void> trocarSenha(String atual, String nova) async {
    final r = await _tentar(
      () => _api.post<dynamic>(
        '/api/user/change-password',
        data: {'currentPassword': atual, 'newPassword': nova},
      ),
      'Erro ao alterar senha',
    );
    _ok(r, 'Erro ao alterar senha');
  }

  /// Lê o `appearance` salvo (mapa vazio se nada configurado).
  Future<Map<String, dynamic>> lerAparencia() async {
    final r = await _tentar(
      () => _api.get<dynamic>('/api/mobile/settings/appearance'),
      'Erro ao carregar a aparência',
    );
    final corpo = _ok(r, 'Erro ao carregar a aparência');
    final a = (corpo['data'] is Map)
        ? (corpo['data'] as Map)['appearance']
        : null;
    return a is Map ? Map<String, dynamic>.from(a) : <String, dynamic>{};
  }

  Future<void> salvarAparencia({
    ThemeMode? modo,
    TemaCor? tema,
    DensidadeApp? densidade,
    RaioApp? raio,
    FonteApp? fonte,
  }) async {
    final r = await _tentar(
      () => _api.put<dynamic>(
        '/api/settings/appearance',
        data: corpoAparencia(
          modo: modo,
          tema: tema,
          densidade: densidade,
          raio: raio,
          fonte: fonte,
        ),
      ),
      'Erro ao salvar a aparência',
    );
    _ok(r, 'Erro ao salvar a aparência');
  }

  Future<Parlamentar> lerParlamentar() async {
    final r = await _tentar(
      () => _api.get<dynamic>('/api/settings/parliamentarian'),
      'Erro ao carregar os dados',
    );
    final corpo = _ok(r, 'Erro ao carregar os dados do parlamentar');
    final d = corpo['data'];
    return d is Map
        ? Parlamentar.fromJson(Map<String, dynamic>.from(d))
        : const Parlamentar();
  }

  Future<void> salvarParlamentar(Parlamentar p) async {
    final r = await _tentar(
      () =>
          _api.post<dynamic>('/api/settings/parliamentarian', data: p.toJson()),
      'Erro ao salvar',
    );
    _ok(r, 'Não foi possível salvar as informações. Tente novamente.');
  }

  Future<List<CandidatoTse>> buscarCandidatos({
    required String nome,
    String? uf,
    String? cargo,
    int? ano,
  }) async {
    final r = await _tentar(
      () => _api.get<dynamic>(
        '/api/emendas/parlamentar-tse/buscar',
        queryParameters: {
          'nome': nome.trim(),
          if ((uf ?? '').isNotEmpty) 'uf': uf,
          if ((cargo ?? '').isNotEmpty) 'cargo': cargo,
          if (ano != null) 'ano': ano,
        },
      ),
      'Erro ao buscar candidatos',
    );
    final corpo = _ok(r, 'Erro ao buscar candidatos');
    final d = corpo['data'];
    final lista = (d is Map ? d['candidatos'] : null) ?? corpo['candidatos'];
    if (lista is! List) return const [];
    return lista
        .whereType<Map<dynamic, dynamic>>()
        .map((m) => CandidatoTse.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }
}
