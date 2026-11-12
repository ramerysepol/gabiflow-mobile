import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../legislativo/domain/recarregar_apos_espera.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/geracao_stream_service.dart';
import '../../data/projeto_lei_models.dart';
import '../../data/projetos_lei_datasource.dart';
import '../../domain/eventos_geracao.dart';
import '../../domain/tipo_proposicao.dart';
import 'projetos_lei_providers.dart';

enum EtapaNovo { dados, perguntas, geracao, resultado }

class NovoProjetoEstado {
  const NovoProjetoEstado({
    this.etapa = EtapaNovo.dados,
    this.dados = const DadosProjeto(),
    this.perguntas = const [],
    this.respostas = const [],
    this.progresso = const ProgressoGeracao(),
    this.carregando = false,
    this.gerando = false,
    this.salvando = false,
    this.analisandoMotor = false,
    this.analiseMotor,
    this.erro,
  });

  final EtapaNovo etapa;
  final DadosProjeto dados;
  final List<PerguntaEsclarecimento> perguntas;
  final List<Map<String, String>> respostas;
  final ProgressoGeracao progresso;
  final bool carregando;
  final bool gerando;
  final bool salvando;
  final bool analisandoMotor;
  final Map<String, dynamic>? analiseMotor;
  final String? erro;

  NovoProjetoEstado copiaCom({
    EtapaNovo? etapa,
    DadosProjeto? dados,
    List<PerguntaEsclarecimento>? perguntas,
    List<Map<String, String>>? respostas,
    ProgressoGeracao? progresso,
    bool? carregando,
    bool? gerando,
    bool? salvando,
    bool? analisandoMotor,
    Map<String, dynamic>? analiseMotor,
    bool limparAnalise = false,
    String? erro,
    bool limparErro = false,
  }) => NovoProjetoEstado(
    etapa: etapa ?? this.etapa,
    dados: dados ?? this.dados,
    perguntas: perguntas ?? this.perguntas,
    respostas: respostas ?? this.respostas,
    progresso: progresso ?? this.progresso,
    carregando: carregando ?? this.carregando,
    gerando: gerando ?? this.gerando,
    salvando: salvando ?? this.salvando,
    analisandoMotor: analisandoMotor ?? this.analisandoMotor,
    analiseMotor: limparAnalise ? null : (analiseMotor ?? this.analiseMotor),
    erro: limparErro ? null : (erro ?? this.erro),
  );
}

/// Fluxo "novo projeto por IA": dados -> perguntas -> geracao -> resultado.
class NovoProjetoNotifier extends AutoDisposeNotifier<NovoProjetoEstado> {
  late final GeracaoStreamService _stream;
  bool _descartado = false;
  ProjetosLeiDataSource get _ds => ref.read(projetosLeiDataSourceProvider);

  @override
  NovoProjetoEstado build() {
    _stream = GeracaoStreamService(ref.read(apiClientProvider));
    ref.onDispose(() {
      _descartado = true;
      _stream.cancelar();
    });
    return const NovoProjetoEstado();
  }

  void atualizarDados(DadosProjeto d) =>
      state = state.copiaCom(dados: d, limparAnalise: true);

  /// Pre-preenche a partir da ideia de origem (como a web): busca a ideia por
  /// id e usa titulo/descricao/esfera da query como fallback.
  Future<void> iniciarDeIdeia({
    int? ideiaId,
    String? titulo,
    String? descricao,
    String? esfera,
  }) async {
    String? esf(String? e) => esferasProjeto.contains(e) ? e : null;
    var d = state.dados.copiaCom(
      tema: titulo,
      descricao: descricao,
      ideiaId: ideiaId,
    );
    if (esf(esfera) != null) {
      d = d.copiaCom(esfera: esfera, cargo: cargoPorEsfera[esfera]);
    }
    state = state.copiaCom(dados: d);
    if (ideiaId == null) return;
    try {
      final i = await _ds.ideia(ideiaId);
      if (_descartado) return;
      final tit = (i['titulo'] ?? '').toString().trim();
      final desc = (i['descricao'] ?? '').toString().trim();
      final tema = (i['tema'] ?? '').toString().trim();
      var n = state.dados.copiaCom(
        tema: tit.isEmpty ? null : tit,
        descricao: desc.isNotEmpty ? desc : (tit.isEmpty ? null : tit),
        contextoAdicional:
            state.dados.contextoAdicional.isEmpty && tema.isNotEmpty
            ? 'Tema: $tema'
            : null,
      );
      final e = i['esfera'] == 'senado' ? 'federal' : i['esfera']?.toString();
      if (esf(e) != null) {
        n = n.copiaCom(esfera: e, cargo: cargoPorEsfera[e]);
      }
      if (i['esfera'] == 'senado') n = n.copiaCom(cargo: 'senador');
      state = state.copiaCom(dados: n);
    } on ErroProjetosLei catch (e) {
      if (_descartado) return;
      state = state.copiaCom(
        erro:
            'Ideia #$ideiaId não carregou (${e.mensagem}). Preencha os dados manualmente.',
      );
    }
  }

  void trocarEsfera(String esfera) => atualizarDados(
    state.dados.copiaCom(esfera: esfera, cargo: cargoPorEsfera[esfera]),
  );

  bool _validar() {
    if (!state.dados.valido) {
      state = state.copiaCom(erro: 'Preencha tema e descrição.');
      return false;
    }
    return true;
  }

  Future<void> analisarMotor() async {
    if (!_validar()) return;
    state = state.copiaCom(analisandoMotor: true, limparErro: true);
    try {
      final a = await _ds.analisarMotor(state.dados);
      if (_descartado) return;
      state = state.copiaCom(analisandoMotor: false, analiseMotor: a);
    } on ErroProjetosLei catch (e) {
      if (_descartado) return;
      state = state.copiaCom(analisandoMotor: false, erro: e.mensagem);
    }
  }

  Future<void> irParaPerguntas() async {
    if (!_validar()) return;
    state = state.copiaCom(carregando: true, limparErro: true);
    try {
      final p = await _ds.perguntas(state.dados);
      if (_descartado) return;
      if (p.isEmpty) {
        state = state.copiaCom(carregando: false);
        await gerar(const []);
        return;
      }
      state = state.copiaCom(
        carregando: false,
        perguntas: p,
        etapa: EtapaNovo.perguntas,
      );
    } on ErroProjetosLei catch (e) {
      if (_descartado) return;
      state = state.copiaCom(carregando: false, erro: e.mensagem);
    }
  }

  void voltarParaDados() {
    _stream.cancelar();
    state = state.copiaCom(
      etapa: EtapaNovo.dados,
      progresso: const ProgressoGeracao(),
      gerando: false,
      limparErro: true,
    );
  }

  /// Cancela a geracao em andamento e volta ao formulario.
  void cancelar() => voltarParaDados();

  Future<void> gerar(List<Map<String, String>> respostas) async {
    if (!_validar()) return;
    state = state.copiaCom(
      respostas: respostas,
      etapa: EtapaNovo.geracao,
      gerando: true,
      progresso: const ProgressoGeracao(),
      limparErro: true,
    );
    try {
      await _stream.gerar(
        dados: state.dados,
        respostas: respostas,
        aoEvento: (e) {
          if (_descartado) return;
          state = state.copiaCom(progresso: aplicarEvento(state.progresso, e));
        },
      );
    } on GeracaoInterrompida catch (e) {
      if (_descartado) return;
      state = state.copiaCom(
        progresso: state.progresso.copiaCom(erro: e.mensagem),
      );
    }
    if (_descartado || state.etapa != EtapaNovo.geracao) return; // cancelado
    state = state.copiaCom(
      gerando: false,
      etapa: state.progresso.concluido
          ? EtapaNovo.resultado
          : EtapaNovo.geracao,
    );
  }

  /// Salva o resultado; devolve o id criado (ou nulo, com [erro] no estado).
  Future<int?> salvar() async {
    final resultado = state.progresso.resultado;
    if (resultado == null || state.salvando) return null;
    state = state.copiaCom(salvando: true, limparErro: true);
    try {
      final id = await _ds.salvar(
        dados: state.dados,
        respostas: state.respostas,
        resultado: resultado,
      );
      if (_descartado) return id;
      state = state.copiaCom(salvando: false);
      return id;
    } on ErroProjetosLei catch (e) {
      if (e.continuaNoServidor) {
        recarregarComTentativas(
          () async => ref.invalidate(listaProjetosProvider),
          ativo: () => true,
        );
      }
      if (_descartado) return null;
      state = state.copiaCom(
        salvando: false,
        erro: e.continuaNoServidor
            ? 'O servidor segue salvando o projeto. Confira a lista de projetos em instantes antes de salvar de novo.'
            : e.mensagem,
      );
      return null;
    }
  }
}

final novoProjetoProvider =
    NotifierProvider.autoDispose<NovoProjetoNotifier, NovoProjetoEstado>(
      NovoProjetoNotifier.new,
    );
