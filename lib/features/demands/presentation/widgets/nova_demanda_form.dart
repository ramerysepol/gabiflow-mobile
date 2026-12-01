import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../constituents/data/models/constituent_model.dart';
import '../../data/models/demanda_extras.dart';
import '../../data/models/demanda_model.dart';
import '../../data/models/demanda_vocab.dart';
import 'demanda_saude_form.dart';

/// Estado do formulário "Nova demanda" (campos, marcação de IA, corpo da API).
class NovaDemandaForm {
  NovaDemandaForm({required String canalInicial}) : canal = canalInicial;

  final titulo = TextEditingController();
  final descricao = TextEditingController();
  final observacoes = TextEditingController();
  final saude = SaudeFormController();
  final Set<String> ia = {};

  ConstituentModel? municipe;
  String area = 'geral';
  String prioridade = 'media';
  String canal;
  DemandaOrgao? orgao;
  DemandaPessoa? responsavel;
  DateTime? dataSolicitacao;
  DateTime? prazoManual;
  String? resumoIa;
  List<String> tags = const [];

  void dispose() {
    titulo.dispose();
    descricao.dispose();
    observacoes.dispose();
    saude.dispose();
  }

  /// Aplica a sugestão da IA marcando os campos preenchidos com o selo "IA".
  /// Título, tipo, órgão e prioridade são sugeridos; a descrição digitada fica.
  void aplicarSugestao(DemandaSugestaoIa s) {
    ia.clear();
    if (s.titulo.isNotEmpty) {
      titulo.text = s.titulo;
      ia.add('titulo');
    }
    if (s.resumo.isNotEmpty) {
      resumoIa = s.resumo;
      // O texto que o usuário digitou nunca é sobrescrito (como na web): o
      // resumo só vira descrição quando o campo está vazio.
      if (descricao.text.trim().isEmpty) {
        descricao.text = s.resumo;
        ia.add('descricao');
      }
    }
    area = s.area == 'saude' ? 'saude' : 'geral';
    ia.add('area');
    if (DemandaVocab.prioridadeLista.contains(s.prioridade)) {
      prioridade = s.prioridade;
      ia.add('prioridade');
    }
    if (s.canal != null && DemandaVocab.canalLista.contains(s.canal)) {
      canal = s.canal!;
    }
    if (s.orgaoSugerido?.id != null) {
      orgao = s.orgaoSugerido;
      ia.add('orgao');
    }
    if (area == 'saude' && s.saude != null) {
      saude.preencher(s.saude!);
      ia.addAll(['tipoPedido', 'urgenciaClinica']);
      if ((s.saude!.especialidade ?? '').isNotEmpty) ia.add('especialidade');
    }
    if (s.tags.isNotEmpty) {
      tags = s.tags;
      ia.add('tags');
    }
  }

  DateTime prazoCalculado(DemandaConfig cfg) {
    final dias = cfg.diasPara(
      area: area,
      prioridade: prioridade,
      urgenciaClinica: saude.urgencia,
    );
    final h = DateTime.now();
    return DateTime(h.year, h.month, h.day).add(Duration(days: dias));
  }

  /// Corpo do POST /demandas — nomes de campos iguais aos do contrato.
  Map<String, dynamic> corpo({int? conversationId}) {
    String data(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
    return {
      'titulo': titulo.text.trim(),
      'descricao': descricao.text.trim(),
      'eleitorId': int.parse(municipe!.id),
      'area': area,
      'prioridade': prioridade,
      'canal': canal,
      if (orgao?.id != null) 'orgaoId': orgao!.id,
      if (responsavel != null) 'responsavelUserId': responsavel!.id,
      if (observacoes.text.trim().isNotEmpty)
        'observacoes': observacoes.text.trim(),
      if (dataSolicitacao != null) 'dataSolicitacao': data(dataSolicitacao!),
      if (prazoManual != null) 'prazo': data(prazoManual!),
      if (tags.isNotEmpty) 'tags': tags,
      if (conversationId != null) 'conversationId': conversationId,
      if (resumoIa != null) 'resumoIa': resumoIa,
      if (area == 'saude') 'saude': saude.toJson(),
    };
  }
}
