import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../whatsapp/presentation/widgets/whatsapp_send_sheet.dart';
import '../../../data/models/constituent_filters.dart';
import '../../../domain/envio_em_massa.dart';
import '../../providers/constituent_provider.dart';
import '../../providers/selecao_municipes_provider.dart';

/// Como o envio de WhatsApp vai escolher os munícipes.
enum OpcaoEnvioWhatsapp { escolher, filtro, todos }

/// Folha "Enviar WhatsApp para…": a seleção manual vem primeiro; "todos" só
/// depois, para ninguém disparar para a base inteira sem querer.
Future<OpcaoEnvioWhatsapp?> abrirOpcoesEnvioWhatsapp(
  BuildContext context, {
  required bool temFiltroOuBusca,
  required int totalLista,
}) {
  return showModalBottomSheet<OpcaoEnvioWhatsapp>(
    context: context,
    useSafeArea: true,
    builder: (ctx) {
      final cs = Theme.of(ctx).colorScheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Enviar WhatsApp para…',
                style: Theme.of(
                  ctx,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () =>
                    Navigator.of(ctx).pop(OpcaoEnvioWhatsapp.escolher),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Escolher munícipes'),
                    SizedBox(height: 2),
                    Text(
                      textoDicaEscolher,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (temFiltroOuBusca)
                ListTile(
                  leading: Icon(Icons.filter_alt_rounded, color: cs.primary),
                  title: Text(rotuloEnvioFiltro(totalLista)),
                  onTap: () => Navigator.of(ctx).pop(OpcaoEnvioWhatsapp.filtro),
                ),
              ListTile(
                leading: Icon(Icons.groups_rounded, color: cs.primary),
                title: Text(
                  rotuloEnvioTodos(temFiltroOuBusca ? null : totalLista),
                ),
                onTap: () => Navigator.of(ctx).pop(OpcaoEnvioWhatsapp.todos),
              ),
            ],
          ),
        ),
      );
    },
  );
}

const textoDicaEscolher =
    'Depois é só tocar em cada um. Na lista, tocar e segurar um munícipe '
    'também começa a seleção.';

String rotuloEnvioFiltro(int total) => 'Todos do filtro atual ($total)';

String rotuloEnvioTodos(int? total) => total == null
    ? 'Todos os munícipes com telefone'
    : 'Todos os munícipes com telefone ($total)';

/// Ponto de entrada do chip "WhatsApp".
Future<void> abrirEnvioWhatsapp(BuildContext context, WidgetRef ref) async {
  final estado = ref.read(constituentListProvider);
  final busca = estado.searchQuery.isEmpty ? null : estado.searchQuery;
  final temFiltroOuBusca = !estado.filters.vazio || busca != null;
  final opcao = await abrirOpcoesEnvioWhatsapp(
    context,
    temFiltroOuBusca: temFiltroOuBusca,
    totalLista: estado.total,
  );
  if (opcao == null || !context.mounted) return;
  switch (opcao) {
    case OpcaoEnvioWhatsapp.escolher:
      ref.read(selecaoMunicipesProvider.notifier).ligar();
    case OpcaoEnvioWhatsapp.filtro:
      await envioEmMassaDaLista(
        context,
        ref,
        filtros: estado.filters,
        busca: busca,
      );
    case OpcaoEnvioWhatsapp.todos:
      await envioEmMassaDaLista(
        context,
        ref,
        filtros: ConstituentFilters.vazios,
        busca: null,
        base: true,
      );
  }
}

/// O envio em massa legado só entende etiqueta única e aniversariantes.
/// Com qualquer outro filtro (ou busca), resolve a lista de ids pelo mesmo
/// filtro e envia para eles. Antes de abrir o envio confere que a
/// quantidade de destinatários bate com o total esperado.
///
/// Com [base] verdadeiro envia para toda a base (sem filtro nem busca); se a
/// lista atual está filtrada, o total vem de uma consulta sem filtros.
Future<void> envioEmMassaDaLista(
  BuildContext context,
  WidgetRef ref, {
  required ConstituentFilters filtros,
  required String? busca,
  bool base = false,
}) async {
  final estado = ref.read(constituentListProvider);
  final messenger = ScaffoldMessenger.of(context);
  void aviso(String texto) =>
      messenger.showSnackBar(SnackBar(content: Text(texto)));

  if (estado.isLoading || estado.isLoadingMore || estado.error != null) {
    aviso('Aguarde a lista carregar antes de enviar.');
    return;
  }

  int esperado;
  if (base && (!estado.filters.vazio || estado.searchQuery.isNotEmpty)) {
    try {
      final r = await ref
          .read(constituentDataSourceProvider)
          .getConstituents(limit: 1);
      esperado = r.total;
    } catch (e) {
      return aviso(mensagemAmigavelMunicipe(e));
    }
  } else {
    esperado = destinatariosEsperados(
      totalLista: estado.total,
      sorteio: filtros.linhaSorteio != null,
    );
  }
  if (!context.mounted) return;

  if (filtroEntendidoPeloEnvioLegado(filtros, busca: busca)) {
    final erro = validarContagemEnvio(esperado: esperado, resolvido: esperado);
    if (erro != null) return aviso(erro);
    if (modoDoEnvio(filtros: filtros, busca: busca) == ModoEnvio.todos) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Enviar para todos?'),
          content: Text(
            'Enviar para TODOS os $esperado munícipes com telefone?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Sim, continuar'),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
    }
    await WhatsAppSendSheet.showBulk(
      context,
      filtros: filtros,
      search: busca,
      totalEstimado: esperado,
    );
    return;
  }

  aviso('Montando a lista de destinatários do filtro...');
  try {
    final ids = await ref
        .read(constituentDataSourceProvider)
        .resolverIds(
          search: busca,
          filters: filtros,
          maximo: maximoDestinatariosEnvioEmMassa,
        );
    messenger.hideCurrentSnackBar();
    if (ids == null) {
      return aviso(
        'O filtro tem mais de $maximoDestinatariosEnvioEmMassa munícipes. '
        'Refine o filtro para enviar pelo app.',
      );
    }
    if (ids.isEmpty) return aviso('Nenhum munícipe no filtro atual.');
    final erro = validarContagemEnvio(
      esperado: esperado,
      resolvido: ids.length,
    );
    if (erro != null) return aviso(erro);
    if (!context.mounted) return;
    await WhatsAppSendSheet.showBulk(
      context,
      filtros: ConstituentFilters.vazios,
      totalEstimado: ids.length,
      ids: ids,
    );
  } catch (e) {
    messenger.hideCurrentSnackBar();
    aviso(mensagemAmigavelMunicipe(e));
  }
}
