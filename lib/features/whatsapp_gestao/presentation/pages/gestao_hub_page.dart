import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/modulos.dart';
import '../../../../core/auth/permissoes.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/models/estatisticas_models.dart';
import '../../domain/formatacao_gestao.dart';
import '../../domain/permissoes_gestao.dart';
import '../providers/gestao_providers.dart';
import '../widgets/bot_cartao.dart';
import '../widgets/gestao_comuns.dart';

/// Entrada de uma tela de gestao. A segunda etapa (departamentos, templates,
/// bot, IA) acrescenta itens em [_entradas] sem mexer no resto do hub.
typedef _Entrada = ({
  String titulo,
  String descricao,
  IconData icone,
  String rota,
  List<String> permissoes,
});

const _base = '/home/whatsapp-gestao';

const List<_Entrada> _entradas = [
  (
    titulo: 'Campanhas',
    descricao: 'Histórico, status e taxas de entrega e leitura',
    icone: Icons.campaign_outlined,
    rota: '$_base/campanhas',
    permissoes: [PermissoesGestao.campanhas, PermissoesGestao.envioMassa],
  ),
  (
    titulo: 'Nova campanha',
    descricao: 'Envio em massa com template aprovado pela Meta',
    icone: Icons.send_rounded,
    rota: '$_base/campanhas/nova',
    permissoes: [PermissoesGestao.envioMassa],
  ),
  (
    titulo: 'Estatísticas',
    descricao: 'Conversas, atendentes e taxas de entrega',
    icone: Icons.bar_chart_rounded,
    rota: '$_base/estatisticas',
    permissoes: [PermissoesGestao.estatisticas],
  ),
  (
    titulo: 'Relatório de uso',
    descricao: 'Volume, horários de pico e sentimento',
    icone: Icons.insights_rounded,
    rota: '$_base/uso',
    permissoes: [PermissoesGestao.estatisticas],
  ),
  (
    titulo: 'Gastos com a Meta',
    descricao: 'Custo por categoria em dólar e real',
    icone: Icons.attach_money_rounded,
    rota: '$_base/gastos',
    permissoes: [PermissoesGestao.gastos],
  ),
  (
    titulo: 'Departamentos',
    descricao: 'Equipes de atendimento, horários, SLA e agentes',
    icone: Icons.groups_2_outlined,
    rota: '$_base/departamentos',
    permissoes: [PermissoesGestao.departamentos],
  ),
  (
    titulo: 'Templates Meta',
    descricao: 'Aprovação, sincronização e criação de templates',
    icone: Icons.description_outlined,
    rota: '$_base/templates',
    permissoes: [PermissoesGestao.templates],
  ),
  (
    titulo: 'Aprendizado da IA',
    descricao: 'Artigos para revisar, lacunas e clusters de perguntas',
    icone: Icons.psychology_outlined,
    rota: '$_base/aprendizado',
    permissoes: [PermissoesGestao.aprendizadoIa],
  ),
  (
    titulo: 'Integrações',
    descricao: 'Chaves da API externa e status dos números',
    icone: Icons.hub_outlined,
    rota: '$_base/integracoes',
    permissoes: [PermissoesGestao.integracoes],
  ),
  (
    titulo: 'Bot de atendimento',
    descricao: 'Configuração completa, base de conhecimento e testes',
    icone: Icons.smart_toy_outlined,
    rota: '$_base/bot',
    permissoes: [PermissoesGestao.bot],
  ),
  (
    titulo: 'Números e conexão',
    descricao: 'Z-API por QR Code, números Meta e número principal',
    icone: Icons.phone_android_rounded,
    rota: '$_base/numeros',
    permissoes: [PermissoesGestao.credenciais],
  ),
  (
    titulo: 'Canais',
    descricao: 'Instagram, Messenger e chat do site',
    icone: Icons.alt_route_rounded,
    rota: '$_base/canais',
    permissoes: [PermissoesGestao.canais],
  ),
  (
    titulo: 'Supervisor',
    descricao: 'Acompanhar conversas e auditoria do atendimento',
    icone: Icons.visibility_outlined,
    rota: '/home/whatsapp-supervisor',
    permissoes: [PermissoesGestao.supervisor],
  ),
];

/// Hub da gestao do WhatsApp: resumo de hoje + atalhos permitidos.
class GestaoHubPage extends ConsumerWidget {
  const GestaoHubPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modulo = ref.watch(moduloHabilitadoProvider(Modulos.whatsapp));
    final pode = ref.watch(temAlgumaPermissaoProvider(PermissoesGestao.hub));
    if (!modulo || !pode) {
      return const SemPermissao(titulo: 'Gestão do WhatsApp');
    }

    final resumo = ref.watch(resumoHubProvider);
    final cs = Theme.of(context).colorScheme;
    final permitidas = [
      for (final e in _entradas)
        if (ref.watch(temAlgumaPermissaoProvider(e.permissoes))) e,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Gestão do WhatsApp')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(resumoHubProvider);
          await ref
              .read(resumoHubProvider.future)
              .catchError((_) => const ResumoHub());
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenH),
          children: [
            Text('Hoje', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            resumo.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => SizedBox(
                height: 180,
                child: ErroCarregar(
                  erro: e,
                  onTentar: () => ref.invalidate(resumoHubProvider),
                ),
              ),
              data: (r) => KpiGrade(
                itens: [
                  (
                    'Conversas ativas',
                    inteiroPtBr(r.ativas),
                    Icons.chat_bubble_outline_rounded,
                    const Color(0xFF16A34A),
                  ),
                  (
                    'Aguardando',
                    inteiroPtBr(r.aguardando),
                    Icons.schedule_rounded,
                    cs.primary,
                  ),
                  (
                    'Mensagens hoje',
                    inteiroPtBr(r.mensagensHoje),
                    Icons.forum_outlined,
                    const Color(0xFF7C3AED),
                  ),
                  (
                    'Templates aprovados',
                    r.templatesAprovados == null
                        ? '—'
                        : inteiroPtBr(r.templatesAprovados),
                    Icons.description_outlined,
                    const Color(0xFFD97706),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Gestão', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            if (ref.watch(temPermissaoProvider(PermissoesGestao.bot)))
              const BotCartao(),
            for (final e in permitidas)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Icon(e.icone, color: cs.primary),
                  title: Text(e.titulo),
                  subtitle: Text(e.descricao),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(e.rota),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
