import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/permissoes.dart';
import '../../../../core/formatacao/data_hora.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../data/gestao_datasource.dart';
import '../../data/gestao_http.dart';
import '../../data/models/campanha_models.dart';
import '../../domain/campanha_logica.dart';
import '../../domain/permissoes_gestao.dart';
import '../providers/gestao_providers.dart';
import '../widgets/destinatarios_campo.dart';
import '../widgets/gestao_comuns.dart';
import '../widgets/seletor_data_hora.dart';
import '../widgets/template_campo.dart';

/// Nova campanha de envio em massa (web: CampaignForm + envio-massa/page.tsx).
/// Disparo e acao real: sempre pede confirmacao mostrando a quantidade.
class CampanhaNovaPage extends ConsumerStatefulWidget {
  const CampanhaNovaPage({super.key});

  @override
  ConsumerState<CampanhaNovaPage> createState() => _CampanhaNovaState();
}

class _CampanhaNovaState extends ConsumerState<CampanhaNovaPage> {
  final _nome = TextEditingController();
  final _descricao = TextEditingController();
  final _destinatarios = TextEditingController();
  TemplateCampanha? _template;
  String? _midiaUrl;
  DateTime? _agendamento; // null = disparo imediato
  bool _agendar = false;
  bool _enviando = false;

  @override
  void dispose() {
    _nome.dispose();
    _descricao.dispose();
    _destinatarios.dispose();
    super.dispose();
  }

  /// Texto do primeiro problema que impede o envio, ou null.
  String? _problema(List<Destinatario> lista) {
    final t = _template;
    if (_nome.text.trim().isEmpty) return 'Informe o nome da campanha';
    if (t == null) return 'Escolha um template';
    if (lista.isEmpty) return 'Adicione pelo menos um destinatário';
    final r = resumirDestinatarios(
      lista,
      variaveisExigidas: contarVariaveisTemplate(t.componentes),
    );
    if (r.excedeLimite) {
      return 'Limite máximo de $limiteDestinatariosCampanha destinatários';
    }
    if (r.semVariaveis > 0) {
      return '${r.semVariaveis} linha(s) sem todas as variáveis do template';
    }
    if (r.validos == 0) return 'Nenhum telefone válido na lista';
    final midia = midiaDoCabecalho(t.componentes);
    if (midia != null && midia != 'IMAGE') {
      return 'Template com ${midia == 'VIDEO' ? 'vídeo' : 'documento'} no cabeçalho: use o painel web';
    }
    if (midia == 'IMAGE' && (_midiaUrl ?? '').isEmpty) {
      return 'Este template requer uma imagem no cabeçalho';
    }
    if (_agendar) return validarAgendamento(_agendamento, DateTime.now());
    return null;
  }

  Future<bool> _confirmar(int validos, int total) async {
    final quando = _agendar
        ? 'Será disparada em ${formatarDataHora(_agendamento)}.'
        : 'O envio começa AGORA e não pode ser desfeito para quem já recebeu.';
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(_agendar ? 'Agendar campanha?' : 'Disparar campanha?'),
            content: Text(
              '"${_nome.text.trim()}" será enviada para $validos destinatário(s) válido(s)'
              '${total != validos ? ' (de $total na lista)' : ''}.\n\n$quando',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Voltar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(_agendar ? 'Agendar' : 'Disparar'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _enviar() async {
    final msg = ScaffoldMessenger.of(context);
    final lista = lerDestinatarios(_destinatarios.text);
    final erro = _problema(lista);
    if (erro != null) {
      msg.showSnackBar(SnackBar(content: Text(erro)));
      return;
    }
    final t = _template!;
    final r = resumirDestinatarios(lista);
    if (!await _confirmar(r.validos, r.total) || !mounted) return;

    setState(() => _enviando = true);
    final ds = ref.read(gestaoDataSourceProvider);
    try {
      final corpo = corpoEnvio(
        template: t,
        destinatarios: lista,
        midiaUrl: _midiaUrl,
      );
      final id = await ds.criarCampanha(
        nome: _nome.text.trim(),
        descricao: _descricao.text.trim(),
        totalDestinatarios: lista.length,
        totalValidos: r.validos,
        templateId: t.id,
        agendadaPara: _agendar ? _agendamento : null,
        payloadAgendado: _agendar ? {'provider': 'meta', ...corpo} : null,
      );
      if (_agendar) {
        msg.showSnackBar(
          SnackBar(
            content: Text(
              'Campanha agendada para ${formatarDataHora(_agendamento)}.',
            ),
          ),
        );
      } else {
        final res = await ds.iniciarEnvio(id, corpo);
        msg.showSnackBar(
          SnackBar(
            content: Text(
              'Campanha iniciada: ${res.validos} destinatários, ~${res.minutos} min.'
              '${res.invalidos + res.optout > 0 ? ' ${res.invalidos + res.optout} ignorado(s) (inválidos ou que pediram para sair).' : ''}',
            ),
          ),
        );
      }
      ref.invalidate(campanhasProvider);
      if (mounted)
        context.pushReplacement('/home/whatsapp-gestao/campanhas/$id');
    } catch (e) {
      msg.showSnackBar(SnackBar(content: Text(textoErro(e))));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pode = ref.watch(temPermissaoProvider(PermissoesGestao.envioMassa));
    if (!pode) return const SemPermissao(titulo: 'Nova campanha');

    final elegivel = ref.watch(elegibilidadeMetaProvider);
    final templates = ref.watch(templatesAprovadosProvider);
    final cs = Theme.of(context).colorScheme;
    final bloqueio = elegivel.valueOrNull;
    final vars = _template == null
        ? 0
        : contarVariaveisTemplate(_template!.componentes);

    return Scaffold(
      appBar: AppBar(title: const Text('Nova campanha')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenH),
        children: [
          if (elegivel.isLoading)
            const LinearProgressIndicator()
          else if (bloqueio != null)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              decoration: BoxDecoration(
                color: cs.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                bloqueio,
                style: TextStyle(color: cs.onErrorContainer),
              ),
            ),
          TextField(
            controller: _nome,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Nome da campanha *',
              hintText: 'Ex: Comunicado Janeiro',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _descricao,
            decoration: const InputDecoration(
              labelText: 'Descrição (opcional)',
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          templates.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ErroCarregar(
              erro: e,
              onTentar: () => ref.invalidate(templatesAprovadosProvider),
            ),
            data: (lista) => TemplateCampo(
              templates: lista,
              escolhido: _template,
              midiaUrl: _midiaUrl,
              onTemplate: (t) => setState(() => _template = t),
              onMidia: (u) => setState(() => _midiaUrl = u),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          DestinatariosCampo(
            controlador: _destinatarios,
            variaveis: vars,
            onMudou: () => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Quando enviar', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.send_rounded),
                label: Text('Imediato'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.schedule_rounded),
                label: Text('Agendar'),
              ),
            ],
            selected: {_agendar},
            onSelectionChanged: (s) => setState(() => _agendar = s.first),
          ),
          if (_agendar) ...[
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () async {
                final q = await escolherDataHora(
                  context,
                  inicial: _agendamento,
                );
                if (q != null) setState(() => _agendamento = q);
              },
              icon: const Icon(Icons.event_rounded),
              label: Text(
                _agendamento == null
                    ? 'Escolher data e hora'
                    : formatarDataHora(_agendamento),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'O servidor dispara automaticamente na hora escolhida (horário de Brasília).',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          FilledButton.icon(
            onPressed: _enviando || elegivel.isLoading || bloqueio != null
                ? null
                : _enviar,
            icon: _enviando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    _agendar ? Icons.schedule_send_rounded : Icons.send_rounded,
                  ),
            label: Text(
              _agendar ? 'Agendar campanha' : 'Criar e enviar campanha',
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}
