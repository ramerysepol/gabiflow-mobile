import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/permissoes.dart';
import '../../data/config_http.dart';
import '../../data/providers.dart';
import '../../domain/permissoes_config.dart';
import '../../domain/regimentos_acesso.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/regimento_modelos.dart';
import '../providers/config_providers.dart';
import '../widgets/comuns.dart';
import 'regimento_novo_page.dart';

/// Configurações → Regimentos e Normas: documentos que o Motor Legislativo
/// consulta (RAG). Ver: settings:identity. Enviar/excluir: o servidor exige
/// papel administrador.
class RegimentosPage extends ConsumerStatefulWidget {
  const RegimentosPage({super.key});

  @override
  ConsumerState<RegimentosPage> createState() => _State();
}

class _State extends ConsumerState<RegimentosPage> {
  int? _excluindo;

  Future<void> _excluir(DocumentoRegimento d) async {
    final ok = await confirmar(
      context,
      titulo: 'Excluir documento?',
      conteudo: Text(
        '"${d.nome}" e todos os seus ${d.numChunks} trechos indexados serão '
        'removidos. O Motor deixa de citar este documento.',
      ),
      rotuloConfirmar: 'Excluir',
      destrutivo: true,
    );
    if (!ok || !mounted) return;
    setState(() => _excluindo = d.id);
    try {
      await ref.read(regimentosRepositorioProvider).excluir(d.id);
      ref.invalidate(regimentosProvider);
      if (mounted) avisar(context, 'Documento removido');
    } on ConfigErro catch (e) {
      if (mounted) avisar(context, e.mensagem, erro: true);
    } finally {
      if (mounted) setState(() => _excluindo = null);
    }
  }

  Future<void> _novo() async {
    final enviou = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const RegimentoNovoPage()));
    if (enviou == true) ref.invalidate(regimentosProvider);
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(temPermissaoProvider(PermissoesConfig.identidade))) {
      return const SemPermissao(titulo: 'Regimentos e Normas');
    }
    final async = ref.watch(regimentosProvider);
    final gerencia = podeGerirRegimentos(
      ref.watch(authProvider.select((a) => a.user?.role)),
    );
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Regimentos e Normas')),
      floatingActionButton: gerencia
          ? FloatingActionButton.extended(
              onPressed: _novo,
              icon: const Icon(Icons.upload_file_rounded),
              label: const Text('Adicionar'),
            )
          : null,
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EstadoErro(
          mensagem: e is ConfigErro
              ? e.mensagem
              : 'Erro ao carregar documentos.',
          aoTentar: () => ref.invalidate(regimentosProvider),
        ),
        data: (docs) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(regimentosProvider);
            await ref.read(regimentosProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              const CaixaAviso(
                'Indexe o Regimento Interno e a Lei Orgânica para o Motor de '
                'Constitucionalidade citar artigos reais do seu Legislativo. '
                'O servidor aceita texto colado ou arquivo .txt (PDF ainda não).',
              ),
              const SizedBox(height: 16),
              Text(
                'DOCUMENTOS INDEXADOS (${docs.length})',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              if (docs.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(
                        Icons.menu_book_outlined,
                        size: 40,
                        color: cs.onSurfaceVariant,
                      ),
                      const SizedBox(height: 8),
                      const Text('Nenhum documento indexado ainda.'),
                    ],
                  ),
                ),
              for (final d in docs)
                _CartaoDoc(
                  doc: d,
                  excluindo: _excluindo == d.id,
                  aoExcluir: gerencia ? () => _excluir(d) : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartaoDoc extends StatelessWidget {
  const _CartaoDoc({
    required this.doc,
    required this.excluindo,
    required this.aoExcluir,
  });
  final DocumentoRegimento doc;
  final bool excluindo;
  final VoidCallback? aoExcluir;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final data = doc.criadoEm;
    final dataTxt = data == null
        ? ''
        : ' · ${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
    return Card(
      elevation: 0,
      color: cs.surfaceContainerLow,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: ListTile(
        leading: Icon(
          doc.indexado
              ? Icons.check_circle_rounded
              : Icons.error_outline_rounded,
          color: doc.indexado ? Colors.green.shade700 : cs.error,
        ),
        title: Text(
          doc.nome,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${rotuloTipoRegimento(doc.tipo)}'
          '${doc.descricao == null ? '' : '\n${doc.descricao}'}\n'
          '${doc.indexado ? 'Indexado' : 'Sem trechos indexados'}: ${doc.numChunks} trechos · '
          '${(doc.tamanhoChars / 1000).toStringAsFixed(1)}k caracteres$dataTxt',
        ),
        isThreeLine: true,
        trailing: aoExcluir == null
            ? null
            : excluindo
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : IconButton(
                tooltip: 'Excluir',
                icon: Icon(Icons.delete_outline_rounded, color: cs.error),
                onPressed: aoExcluir,
              ),
      ),
    );
  }
}
