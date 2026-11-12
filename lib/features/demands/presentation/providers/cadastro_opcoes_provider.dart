import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/demanda_model.dart';
import '../../data/models/opcao_cadastro_model.dart';
import '../../domain/opcoes_logica.dart';
import 'demanda_providers.dart';

/// Ações de cadastro/edição das opções dos seletores. Cada ação chama a API e
/// atualiza o estado das opções (todas as telas) e o grupo "Cadastradas agora".
class CadastroOpcoes {
  CadastroOpcoes(this._ref);
  final Ref _ref;

  DemandaOpcoesNotifier get _opcoes =>
      _ref.read(demandaOpcoesProvider.notifier);

  void _marcarNova(String tipo, String chave) {
    final n = _ref.read(cadastradasAgoraProvider(tipo).notifier);
    n.state = comNovaNoTopo(n.state, chave);
  }

  void _trocarNova(String tipo, String antiga, String nova) {
    final n = _ref.read(cadastradasAgoraProvider(tipo).notifier);
    n.state = trocarChave(n.state, antiga, nova);
  }

  /// Renomear muda o texto guardado nas demandas: a lista e os detalhes abertos
  /// precisam reler.
  void _revalidarDemandas() {
    _ref.invalidate(demandaDetalheProvider);
    _ref.read(demandaListaProvider.notifier).recarregar(silencioso: true);
  }

  // ── Especialidade ──────────────────────────────────────────────────────

  Future<EspecialidadeCadastrada> cadastrarEspecialidade(String texto) async {
    final r = await _ref
        .read(demandaDataSourceProvider)
        .cadastrarEspecialidade(texto);
    _opcoes.aplicar((o) => comEspecialidadeNova(o, r.id, r.nome));
    _marcarNova('especialidade', r.nome);
    return r;
  }

  /// Id do catálogo; texto livre legado é adotado antes (POST devolve o id).
  Future<String> _idEspecialidade(String nome) async {
    final catalogo = _ref.read(demandaOpcoesProvider).valueOrNull;
    final id = idNoCatalogo(catalogo?.especialidadesCatalogo, nome);
    if (id != null) return id;
    final r = await _ref
        .read(demandaDataSourceProvider)
        .cadastrarEspecialidade(nome);
    if (r.id == null) {
      throw StateError('Servidor sem catálogo de especialidades');
    }
    return r.id!;
  }

  Future<OpcaoEditada> renomearEspecialidade(String antigo, String nome) async {
    final id = await _idEspecialidade(antigo);
    final r = await _ref.read(demandaDataSourceProvider).editarEspecialidade(
      id,
      {'nome': nome.trim()},
    );
    _opcoes.aplicar((o) => comEspecialidadeRenomeada(o, id, antigo, r.nome));
    _trocarNova('especialidade', antigo, r.nome);
    _revalidarDemandas();
    return r;
  }

  Future<OpcaoEditada> desativarEspecialidade(String nome) async {
    final id = await _idEspecialidade(nome);
    final r = await _ref.read(demandaDataSourceProvider).editarEspecialidade(
      id,
      {'ativo': false},
    );
    _opcoes.aplicar((o) => semEspecialidade(o, id, nome));
    return r;
  }

  Future<OpcaoEditada> reativarEspecialidade(CadastroExistente e) async {
    final r = await _ref.read(demandaDataSourceProvider).editarEspecialidade(
      e.id!,
      {'ativo': true},
    );
    _opcoes.aplicar((o) => comEspecialidadeNova(o, r.id, r.nome));
    _marcarNova('especialidade', r.nome);
    return r;
  }

  // ── Responsável ────────────────────────────────────────────────────────

  void registrarResponsavel(DemandaPessoa p) {
    _opcoes.registrarResponsavel(p);
    _marcarNova('responsavel', '${p.id}');
  }

  // ── Órgão ──────────────────────────────────────────────────────────────

  void registrarOrgao(DemandaOrgao orgao) {
    _opcoes.aplicar((o) => comOrgao(o, orgao));
    _marcarNova('orgao', '${orgao.id ?? orgao.nome}');
  }

  DemandaOrgao _orgaoDe(OpcaoEditada r, DemandaOrgao? base) => DemandaOrgao(
    id: int.tryParse(r.id) ?? base?.id,
    nome: r.nome,
    sigla: r.sigla,
    tipo: base?.tipo,
  );

  Future<OpcaoEditada> editarOrgao(
    DemandaOrgao atual,
    String nome,
    String? sigla,
  ) async {
    final r = await _ref.read(demandaDataSourceProvider).editarOrgao(
      atual.id!,
      {'nome': nome.trim(), 'sigla': sigla},
    );
    _opcoes.aplicar((o) => comOrgao(o, _orgaoDe(r, atual)));
    _revalidarDemandas();
    return r;
  }

  Future<OpcaoEditada> desativarOrgao(DemandaOrgao atual) async {
    final r = await _ref.read(demandaDataSourceProvider).editarOrgao(
      atual.id!,
      {'ativo': false},
    );
    _opcoes.aplicar((o) => semOrgao(o, atual.id!));
    return r;
  }

  Future<OpcaoEditada> reativarOrgao(CadastroExistente e) async {
    final r = await _ref.read(demandaDataSourceProvider).editarOrgao(
      int.parse(e.id!),
      {'ativo': true},
    );
    registrarOrgao(_orgaoDe(r, null));
    return r;
  }
}

final cadastroOpcoesProvider = Provider<CadastroOpcoes>(CadastroOpcoes.new);
