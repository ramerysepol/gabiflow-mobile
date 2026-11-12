// ignore_for_file: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gabiflow_mobile/features/ia_saude/data/ia_saude_repositorio.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/alerta_ia.dart';
import 'package:gabiflow_mobile/features/ia_saude/domain/situacao_ia.dart';
import 'package:gabiflow_mobile/features/ia_saude/presentation/providers/saude_ia_provider.dart';

import 'apoio/repo_falso.dart';

SaudeIa _comAlerta([SituacaoIa s = SituacaoIa.semCreditos]) => SaudeIa(
  alertas: [alertaTeste(situacao: s)],
  pior: s,
  completa: true,
);

void main() {
  test('carrega ao criar e consulta a cada 5 minutos', () {
    fakeAsync((fa) {
      final repo = RepoFalso(saudeInicial: _comAlerta());
      final n = SaudeIaNotifier(repo, logado: true, observarCiclo: false);
      fa.flushMicrotasks();
      expect(repo.consultasSaude, 1);
      expect(n.state.saude.alertas, hasLength(1));
      fa.elapse(const Duration(minutes: 5));
      expect(repo.consultasSaude, 2);
      fa.elapse(const Duration(minutes: 10));
      expect(repo.consultasSaude, 4);
      n.dispose();
      fa.elapse(const Duration(minutes: 30));
      expect(repo.consultasSaude, 4, reason: 'timer cancelado ao descartar');
    });
  });

  test('sem sessão não consulta nada', () {
    fakeAsync((fa) {
      final repo = RepoFalso(saudeInicial: _comAlerta());
      final n = SaudeIaNotifier(repo, logado: false, observarCiclo: false);
      fa.elapse(const Duration(minutes: 20));
      expect(repo.consultasSaude, 0);
      expect(n.state.saude.alertas, isEmpty);
      n.dispose();
    });
  });

  test('adiar esconde e depois do prazo volta', () {
    fakeAsync((fa) {
      var agora = DateTime(2026, 11, 11, 10);
      final repo = RepoFalso(saudeInicial: _comAlerta());
      final n = SaudeIaNotifier(
        repo,
        logado: true,
        observarCiclo: false,
        agora: () => agora,
      );
      fa.flushMicrotasks();
      expect(n.adiada, isFalse);
      n.adiar();
      expect(n.adiada, isTrue);
      agora = agora.add(const Duration(minutes: 31));
      expect(n.adiada, isFalse);
      n.dispose();
    });
  });

  test('alerta novo reabre a faixa na hora', () async {
    final repo = RepoFalso(saudeInicial: _comAlerta(SituacaoIa.creditosBaixos));
    final n = SaudeIaNotifier(repo, logado: true, observarCiclo: false);
    await Future<void>.delayed(Duration.zero);
    n.adiar();
    expect(n.adiada, isTrue);
    repo.saudeInicial = SaudeIa(
      alertas: [
        alertaTeste(origem: 'hub', situacao: SituacaoIa.creditosBaixos),
        alertaTeste(situacao: SituacaoIa.creditosBaixos),
      ],
      pior: SituacaoIa.creditosBaixos,
      completa: true,
    );
    await n.atualizar();
    expect(n.adiada, isFalse);
    n.dispose();
  });

  group('falhas depois de uma leitura boa', () {
    Future<(RepoFalso, SaudeIaNotifier)> boa() async {
      final repo = RepoFalso(saudeInicial: _comAlerta());
      final n = SaudeIaNotifier(repo, logado: true, observarCiclo: false);
      await Future<void>.delayed(Duration.zero);
      expect(n.state.saude.alertas, hasLength(1));
      return (repo, n);
    }

    test('falha de rede mantém o alerta', () async {
      final (repo, n) = await boa();
      repo.erroSaude = IaSaudeErro('rede');
      await n.atualizar();
      expect(n.state.saude.alertas, hasLength(1));
      n.dispose();
    });

    test('5xx mantém o alerta', () async {
      final (repo, n) = await boa();
      repo.erroSaude = IaSaudeErro('x', status: 503);
      await n.atualizar();
      expect(n.state.saude.alertas, hasLength(1));
      n.dispose();
    });

    for (final codigo in [401, 403, 404]) {
      test('$codigo zera', () async {
        final (repo, n) = await boa();
        repo.erroSaude = IaSaudeErro('x', status: codigo);
        await n.atualizar();
        expect(n.state.saude.alertas, isEmpty);
        n.dispose();
      });
    }

    test('primeira leitura com falha de rede: sem alerta', () async {
      final repo = RepoFalso(saudeInicial: _comAlerta())
        ..erroSaude = IaSaudeErro('rede');
      final n = SaudeIaNotifier(repo, logado: true, observarCiclo: false);
      await Future<void>.delayed(Duration.zero);
      expect(n.state.saude.alertas, isEmpty);
      n.dispose();
    });
  });
}
