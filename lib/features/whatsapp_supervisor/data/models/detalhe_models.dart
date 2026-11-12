import '../../domain/leitura_json.dart';
import 'conversa_models.dart';

class MensagemSupervisor {
  const MensagemSupervisor({
    required this.id,
    required this.entrada,
    required this.tipo,
    this.texto,
    this.legenda,
    this.arquivo,
    this.remetente,
    this.status,
    this.erro,
    this.criadaEm,
  });
  final int id;
  final bool entrada;
  final String tipo;
  final String? texto;
  final String? legenda;
  final String? arquivo;
  final String? remetente;
  final String? status;
  final String? erro;
  final DateTime? criadaEm;

  /// O que mostrar na bolha: texto, legenda ou rotulo do tipo de midia.
  String get conteudo {
    final t = texto?.trim();
    if (t != null && t.isNotEmpty) return t;
    final l = legenda?.trim();
    if (l != null && l.isNotEmpty) return l;
    if (tipo == 'text') return '';
    return '[${arquivo ?? tipo}]';
  }

  factory MensagemSupervisor.fromJson(Map<String, dynamic> j) =>
      MensagemSupervisor(
        id: inteiro(j['id']),
        entrada: j['direction'] == 'inbound',
        tipo: textoOuNulo(j['content_type']) ?? 'text',
        texto: textoOuNulo(j['text_content']),
        legenda: textoOuNulo(j['caption']),
        arquivo: textoOuNulo(j['media_filename']),
        remetente: textoOuNulo(j['sent_by_user_name']),
        status: textoOuNulo(j['status']),
        erro: textoOuNulo(j['error_message']),
        criadaEm: dataUtc(j['created_at']),
      );
}

class NotaSupervisor {
  const NotaSupervisor({
    required this.id,
    required this.texto,
    this.autor,
    this.tipo = 'note',
    this.visivelAoAtendente = false,
    this.criadaEm,
  });
  final int id;
  final String texto;
  final String tipo;
  final String? autor;
  final bool visivelAoAtendente;
  final DateTime? criadaEm;

  factory NotaSupervisor.fromJson(Map<String, dynamic> j) => NotaSupervisor(
    id: inteiro(j['id']),
    texto: textoOuNulo(j['note']) ?? '',
    autor: textoOuNulo(j['supervisor_name']),
    tipo: textoOuNulo(j['type']) ?? 'note',
    visivelAoAtendente: booleanoOuNulo(j['visible_to_agent']) ?? false,
    criadaEm: dataUtc(j['created_at']),
  );
}

class Transferencia {
  const Transferencia({this.de, this.para, this.motivo, this.quando});
  final String? de;
  final String? para;
  final String? motivo;
  final DateTime? quando;

  factory Transferencia.fromJson(Map<String, dynamic> j) => Transferencia(
    de: textoOuNulo(j['from_user_name']),
    para: textoOuNulo(j['to_user_name']),
    motivo: textoOuNulo(j['transfer_reason']),
    quando: dataUtc(j['assigned_at']),
  );
}

class DetalheConversa {
  const DetalheConversa({
    required this.conversa,
    this.mensagens = const [],
    this.notas = const [],
    this.transferencias = const [],
    this.mensagensCliente = 0,
    this.mensagensAtendente = 0,
  });
  final ConversaSupervisor conversa;
  final List<MensagemSupervisor> mensagens;
  final List<NotaSupervisor> notas;
  final List<Transferencia> transferencias;
  final int mensagensCliente;
  final int mensagensAtendente;

  factory DetalheConversa.fromJson(Map<String, dynamic> j) {
    final msgs = listaDeMapas(
      j['messages'],
    ).map(MensagemSupervisor.fromJson).toList();
    return DetalheConversa(
      conversa: ConversaSupervisor.fromJson(
        Map<String, dynamic>.from((j['conversation'] as Map?) ?? const {}),
      ),
      mensagens: msgs,
      notas: listaDeMapas(
        j['supervisorNotes'],
      ).map(NotaSupervisor.fromJson).toList(),
      transferencias: listaDeMapas(
        j['transferHistory'],
      ).map(Transferencia.fromJson).toList(),
      mensagensCliente: msgs.where((m) => m.entrada).length,
      mensagensAtendente: msgs.where((m) => !m.entrada).length,
    );
  }
}
