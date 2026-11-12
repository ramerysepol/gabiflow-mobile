import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/integracoes_logica.dart';
import 'dialogos_gestao.dart';

/// Formulario de nova chave. Devolve o corpo pronto para o POST.
Future<Map<String, dynamic>?> pedirNovaChave(BuildContext context) =>
    showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _Form(),
    );

class _Form extends StatefulWidget {
  const _Form();
  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final _nome = TextEditingController();
  final _desc = TextEditingController();
  final _limite = TextEditingController(text: '60');
  final Set<String> _perms = {'send_message'};
  DateTime? _expira;

  @override
  void dispose() {
    _nome.dispose();
    _desc.dispose();
    _limite.dispose();
    super.dispose();
  }

  void _criar() {
    final r = montarCorpoChave(
      nome: _nome.text,
      descricao: _desc.text,
      permissoes: _perms,
      limitePorMin: int.tryParse(_limite.text.trim()) ?? 0,
      expiraEm: _expira,
    );
    if (r.erro != null) return avisar(context, r.erro!, erro: true);
    Navigator.pop(context, r.corpo);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Nova chave de API',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nome,
              decoration: const InputDecoration(labelText: 'Nome *'),
            ),
            TextField(
              controller: _desc,
              decoration: const InputDecoration(labelText: 'Descrição'),
            ),
            const SizedBox(height: 8),
            for (final (id, rotulo, desc) in permissoesChave)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(rotulo),
                subtitle: Text(desc),
                value: _perms.contains(id),
                onChanged: (v) => setState(
                  () => v == true ? _perms.add(id) : _perms.remove(id),
                ),
              ),
            TextField(
              controller: _limite,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Limite de requisições por minuto',
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _expira == null
                        ? 'Sem data de expiração'
                        : 'Expira em ${_expira!.day.toString().padLeft(2, '0')}/${_expira!.month.toString().padLeft(2, '0')}/${_expira!.year}',
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now().add(const Duration(days: 90)),
                      firstDate: DateTime.now().add(const Duration(days: 1)),
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                    );
                    if (d != null) setState(() => _expira = d);
                  },
                  child: const Text('Definir'),
                ),
                if (_expira != null)
                  IconButton(
                    onPressed: () => setState(() => _expira = null),
                    icon: const Icon(Icons.clear),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _criar,
                child: const Text('Criar chave'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mostra a chave completa UMA vez, com botao de copiar.
Future<void> mostrarChaveCriada(
  BuildContext context,
  ChaveCriada c,
) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (ctx) => AlertDialog(
    title: const Text('Chave criada'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Copie agora a chave "${c.nome}". Ela não será exibida novamente.',
        ),
        const SizedBox(height: 12),
        SelectableText(
          c.chave,
          style: const TextStyle(fontFamily: 'monospace'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: c.chave));
          if (ctx.mounted) avisar(ctx, 'Chave copiada');
        },
        child: const Text('Copiar'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(ctx),
        child: const Text('Concluir'),
      ),
    ],
  ),
);
