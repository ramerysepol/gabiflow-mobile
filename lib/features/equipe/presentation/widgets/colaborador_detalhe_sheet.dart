import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/auth/permissoes.dart';
import '../../domain/colaborador_form_logica.dart';
import '../../domain/colaborador_modelo.dart';
import '../../domain/permissoes_equipe.dart';
import '../providers/equipe_providers.dart';
import 'colaborador_form_sheet.dart';
import 'equipe_comuns.dart';

/// Detalhe com ligar / WhatsApp / e-mail, editar e excluir.
/// Devolve true quando houve alteracao (recarregar a lista).
Future<bool?> abrirColaboradorDetalhe(BuildContext context, Colaborador c) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _Detalhe(colaborador: c),
  );
}

class _Detalhe extends ConsumerStatefulWidget {
  const _Detalhe({required this.colaborador});
  final Colaborador colaborador;

  @override
  ConsumerState<_Detalhe> createState() => _State();
}

class _State extends ConsumerState<_Detalhe> {
  bool _excluindo = false;

  Future<void> _abrir(Uri uri) async {
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && mounted) avisar(context, 'Não foi possível abrir o aplicativo.');
  }

  Future<void> _editar() async {
    final c = await abrirColaboradorForm(
      context,
      existente: widget.colaborador,
    );
    if (c != null && mounted) {
      avisar(context, 'Colaborador atualizado');
      Navigator.pop(context, true);
    }
  }

  Future<void> _excluir() async {
    final ok = await confirmar(
      context,
      titulo: 'Excluir colaborador?',
      texto: '"${widget.colaborador.nome}" será removido da lista.',
    );
    if (!ok || !mounted) return;
    setState(() => _excluindo = true);
    try {
      await ref.read(colaboradoresDsProvider).excluir(widget.colaborador.id);
      if (!mounted) return;
      avisar(context, 'Colaborador excluído');
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _excluindo = false);
      avisar(context, erroEquipe(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.colaborador;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final podeEditar = ref.watch(
      temPermissaoProvider(PermissoesEquipe.colaboradoresEditar),
    );
    final podeExcluir = ref.watch(
      temPermissaoProvider(PermissoesEquipe.colaboradoresExcluir),
    );
    final fone = c.telefone ?? c.telefoneAdicional;
    final zap = fone == null ? '' : telefoneParaWhatsapp(fone);
    final endereco = [
      [c.endereco, c.numero].whereType<String>().join(', '),
      c.complemento,
      c.bairro,
      [c.cidade, c.estado].whereType<String>().join(' - '),
      c.cep,
    ].whereType<String>().where((s) => s.isNotEmpty).join('\n');

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(c.nome, style: tt.titleLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              if (c.funcao.isNotEmpty) Pilula(c.funcao),
              if (c.assessor) const Pilula('Assessor'),
              if (c.vinculadoUsuario) const Pilula('Usuário do sistema'),
              if (!c.ativo)
                Pilula(
                  'Inativo',
                  cor: cs.onErrorContainer,
                  fundo: cs.errorContainer,
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (fone != null || c.email != null)
            Wrap(
              spacing: 8,
              children: [
                if (fone != null)
                  OutlinedButton.icon(
                    onPressed: () => _abrir(Uri(scheme: 'tel', path: fone)),
                    icon: const Icon(Icons.call_outlined),
                    label: const Text('Ligar'),
                  ),
                if (zap.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => _abrir(Uri.parse('https://wa.me/$zap')),
                    icon: const Icon(Icons.chat_outlined),
                    label: const Text('WhatsApp'),
                  ),
                if (c.email != null)
                  OutlinedButton.icon(
                    onPressed: () =>
                        _abrir(Uri(scheme: 'mailto', path: c.email)),
                    icon: const Icon(Icons.mail_outline_rounded),
                    label: const Text('E-mail'),
                  ),
              ],
            ),
          const SizedBox(height: 16),
          LinhaInfo('Telefone', c.telefone),
          LinhaInfo('Telefone adicional', c.telefoneAdicional),
          LinhaInfo('E-mail', c.email),
          LinhaInfo('Organização', c.organizacao),
          LinhaInfo('Cargo', c.cargo),
          LinhaInfo(
            'Nascimento',
            c.dataNascimento == null
                ? null
                : '${isoParaDataBr(c.dataNascimento)}'
                      '${c.idade != null ? ' (${c.idade} anos)' : ''}',
          ),
          if (c.diasParaAniversario != null)
            LinhaInfo(
              'Próximo aniversário',
              textoAniversario(c.diasParaAniversario),
            ),
          LinhaInfo('Endereço', endereco),
          LinhaInfo('Região de atuação', c.regiao),
          LinhaInfo('Abrangência', c.abrangencia),
          LinhaInfo('Observações', c.observacoes),
          const SizedBox(height: 8),
          if (podeEditar)
            FilledButton.icon(
              onPressed: _excluindo ? null : _editar,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Editar'),
            ),
          if (podeExcluir)
            TextButton.icon(
              onPressed: _excluindo ? null : _excluir,
              style: TextButton.styleFrom(foregroundColor: cs.error),
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Excluir colaborador'),
            ),
        ],
      ),
    );
  }
}
