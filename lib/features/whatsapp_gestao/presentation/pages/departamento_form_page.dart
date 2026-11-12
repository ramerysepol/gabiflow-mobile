import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../domain/departamento_logica.dart';
import '../providers/departamentos_providers.dart';
import '../widgets/departamento_card.dart';
import '../widgets/dialogos_gestao.dart';
import '../widgets/horarios_editor.dart';

/// Criar/editar departamento (mesmos campos do DepartmentFormModal da web).
class DepartamentoFormPage extends ConsumerStatefulWidget {
  const DepartamentoFormPage({super.key, this.dep});
  final Departamento? dep;

  @override
  ConsumerState<DepartamentoFormPage> createState() => _State();
}

class _State extends ConsumerState<DepartamentoFormPage> {
  late final _nome = TextEditingController(text: widget.dep?.nome);
  late final _desc = TextEditingController(text: widget.dep?.descricao);
  late final _slaPrim = TextEditingController(
    text: '${widget.dep?.slaPrimeiraResposta ?? 15}',
  );
  late final _slaRes = TextEditingController(
    text: '${widget.dep?.slaResolucao ?? 1440}',
  );
  late final _palavras = TextEditingController(
    text: widget.dep?.palavras.join(', '),
  );
  late String _cor = widget.dep?.cor.toUpperCase() ?? coresDepartamento.first;
  late bool _auto = widget.dep?.autoAtribuir ?? false;
  late bool _padrao = widget.dep?.padrao ?? false;
  late bool _ia = widget.dep?.ia ?? false;
  late bool _menu = widget.dep?.noMenuBot ?? true;
  late Map<String, List<Turno>> _horarios = widget.dep == null
      ? horariosPadrao()
      : {for (final e in widget.dep!.horarios.entries) e.key: List.of(e.value)};
  bool _salvando = false;

  @override
  void dispose() {
    for (final c in [_nome, _desc, _slaPrim, _slaRes, _palavras]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _salvar() async {
    final erroHorario = validarHorarios(_horarios);
    final prim = int.tryParse(_slaPrim.text.trim());
    final res = int.tryParse(_slaRes.text.trim());
    final erro = _nome.text.trim().isEmpty
        ? 'Informe o nome do departamento'
        : (prim == null || prim < 1 || res == null || res < 1)
        ? 'SLA deve ser de pelo menos 1 minuto'
        : erroHorario;
    if (erro != null) return avisar(context, erro, erro: true);

    final corpo = corpoDepartamento(
      nome: _nome.text,
      descricao: _desc.text,
      cor: _cor,
      icone: widget.dep?.icone,
      autoAtribuir: _auto,
      padrao: _padrao,
      padraoAnterior: widget.dep?.padrao,
      ia: _ia,
      noMenuBot: _menu,
      slaPrimeiraResposta: prim!,
      slaResolucao: res!,
      palavras: _palavras.text,
      horarios: _horarios,
    );
    setState(() => _salvando = true);
    final ds = ref.read(departamentosDataSourceProvider);
    final editando = widget.dep != null;
    final ok = await executarComAviso(
      context,
      () => editando ? ds.atualizar(widget.dep!.id, corpo) : ds.criar(corpo),
      sucesso: editando ? 'Departamento atualizado' : 'Departamento criado',
    );
    if (!mounted) return;
    setState(() => _salvando = false);
    if (ok) Navigator.pop(context);
  }

  Widget _chave(String t, String d, bool v, ValueChanged<bool> f) =>
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(t),
        subtitle: Text(d, style: const TextStyle(fontSize: 12)),
        value: v,
        onChanged: f,
      );

  @override
  Widget build(BuildContext context) {
    const esp = SizedBox(height: AppSpacing.md);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.dep == null ? 'Novo departamento' : 'Editar departamento',
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: FilledButton(
            onPressed: _salvando ? null : _salvar,
            child: Text(_salvando ? 'Salvando...' : 'Salvar'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenH),
        children: [
          TextField(
            controller: _nome,
            decoration: const InputDecoration(
              labelText: 'Nome do departamento *',
              hintText: 'Ex: Suporte, Atendimento, Comercial',
            ),
          ),
          esp,
          TextField(
            controller: _desc,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Descrição'),
          ),
          esp,
          Text(
            'Cor de identificação',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            children: [
              for (final c in coresDepartamento)
                GestureDetector(
                  onTap: () => setState(() => _cor = c),
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: corHex(c, Colors.blue),
                    child: _cor.toUpperCase() == c
                        ? const Icon(Icons.check, size: 18, color: Colors.white)
                        : null,
                  ),
                ),
            ],
          ),
          esp,
          Text(
            'Dias e horários de funcionamento',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 6),
          HorariosEditor(
            horarios: _horarios,
            onMudou: (h) => setState(() => _horarios = h),
          ),
          esp,
          _chave(
            'Auto-atribuir',
            'Atribuir conversas automaticamente aos agentes disponíveis',
            _auto,
            (v) => setState(() => _auto = v),
          ),
          _chave(
            'Departamento padrão',
            'Recebe as conversas sem roteamento, inclusive com o bot desligado. '
                'Só um pode ser o padrão: marcar aqui desmarca o anterior',
            _padrao,
            (v) => setState(() => _padrao = v),
          ),
          _chave(
            'Departamento de IA',
            'Usa IA para responder automaticamente (só administradores alteram)',
            _ia,
            (v) => setState(() => _ia = v),
          ),
          _chave(
            'Aparecer no menu do bot',
            'Desativado, fica oculto dos clientes e só serve para transferência interna',
            _menu,
            (v) => setState(() => _menu = v),
          ),
          esp,
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _slaPrim,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'SLA 1ª resposta (min)',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _slaRes,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'SLA resolução (min)',
                  ),
                ),
              ),
            ],
          ),
          esp,
          TextField(
            controller: _palavras,
            decoration: const InputDecoration(
              labelText: 'Palavras-chave de roteamento',
              helperText: 'Separe por vírgula: suporte, ajuda, problema',
            ),
          ),
        ],
      ),
    );
  }
}
