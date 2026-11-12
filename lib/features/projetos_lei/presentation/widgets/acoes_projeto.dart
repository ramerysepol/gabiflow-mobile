import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/arquivos/arquivo_acoes.dart';
import '../../../../core/arquivos/arquivo_remoto.dart';
import '../../data/projeto_lei_models.dart';
import '../../data/projetos_lei_datasource.dart';
import '../../domain/tipo_proposicao.dart';
import '../../domain/texto_projeto.dart';
import '../providers/projetos_lei_providers.dart';
import 'comuns.dart';

/// Acoes do detalhe (PDF, status, numero oficial, copiar). Cada uma avisa o
/// resultado por SnackBar e invalida os providers afetados.
class AcoesProjeto {
  AcoesProjeto(this.context, this.ref, this.projeto);
  final BuildContext context;
  final WidgetRef ref;
  final ProjetoLeiDetalhe projeto;

  ProjetosLeiDataSource get _ds => ref.read(projetosLeiDataSourceProvider);

  void _recarregar() {
    ref.invalidate(projetoDetalheProvider(projeto.id));
    ref.invalidate(listaProjetosProvider);
  }

  Future<void> pdf({required bool compartilhar}) async {
    avisar(context, 'Gerando PDF...');
    try {
      final f = await _ds.baixarPdf(projeto.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      if (compartilhar) {
        await compartilharArquivo(f, assunto: projeto.tema);
      } else {
        await abrirPdf(f);
      }
    } on ArquivoRemotoException catch (e) {
      if (context.mounted) avisar(context, e.mensagem);
    } on ErroProjetosLei catch (e) {
      if (context.mounted) avisar(context, e.mensagem);
    }
  }

  Future<void> copiarTexto() async {
    await Clipboard.setData(
      ClipboardData(text: textoCorrido(projeto.projetoJson)),
    );
    if (context.mounted) avisar(context, 'Texto copiado');
  }

  Future<void> alterarStatus() async {
    final novo = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final s in statusProjetos)
              ListTile(
                leading: Icon(
                  s.valor == projeto.status
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                title: Text(s.rotulo),
                onTap: () => Navigator.pop(ctx, s.valor),
              ),
          ],
        ),
      ),
    );
    if (novo == null || novo == projeto.status) return;
    try {
      await _ds.atualizar(projeto.id, {'status': novo});
      _recarregar();
      if (context.mounted) avisar(context, 'Status: ${statusDe(novo).rotulo}');
    } on ErroProjetosLei catch (e) {
      if (context.mounted) avisar(context, e.mensagem);
    }
  }

  /// Informa o numero oficial e, opcionalmente, marca como protocolado (o
  /// servidor entao vincula a proposicao do Legislativo). Reenvia o
  /// projeto_json para o documento sair com o numero novo.
  Future<void> informarNumero() async {
    final ctrl = TextEditingController(text: projeto.numero ?? '');
    var protocolar = projeto.status != 'protocolado';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Número oficial'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Número (ex.: 123/2026)',
                ),
              ),
              if (projeto.status != 'protocolado')
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: protocolar,
                  onChanged: (v) => setSt(() => protocolar = v ?? false),
                  title: const Text('Marcar como protocolado'),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
    final numero = ctrl.text.trim();
    ctrl.dispose();
    if (ok != true) return;
    final mudouNumero = numero != (projeto.numero ?? '').trim();
    final marcar = protocolar && numero.isNotEmpty;
    if (!mudouNumero && !marcar) {
      if (context.mounted) avisar(context, 'Nenhuma alteração para salvar.');
      return;
    }
    try {
      // Só o que mudou: reenviar projeto_json sem mudança de número grava uma
      // revisão e re-renderiza o documento à toa.
      await _ds.atualizar(projeto.id, {
        if (mudouNumero) 'numero': numero.isEmpty ? null : numero,
        if (marcar) 'status': 'protocolado',
        if (mudouNumero && projeto.projetoJson != null)
          'projeto_json': projeto.projetoJson,
        if (mudouNumero) 'motivo': 'Número oficial informado',
      });
      _recarregar();
      ref.invalidate(revisoesProjetoProvider(projeto.id));
      if (context.mounted) avisar(context, 'Número atualizado');
    } on ErroProjetosLei catch (e) {
      if (context.mounted) avisar(context, e.mensagem);
    }
  }
}
