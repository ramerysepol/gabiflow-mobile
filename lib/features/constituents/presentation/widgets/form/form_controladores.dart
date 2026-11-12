import 'package:flutter/material.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';

import '../../../domain/municipe_form_valores.dart';
import '../../../domain/redes_sociais.dart';

/// Controladores de texto e máscaras do formulário de munícipe.
class FormControladores {
  FormControladores(MunicipeFormValores v)
    : cpfMask = MaskTextInputFormatter(
        mask: '###.###.###-##',
        filter: {'#': RegExp(r'[0-9]')},
      ),
      telefoneMask = MaskTextInputFormatter(
        mask: '(##) #####-####',
        filter: {'#': RegExp(r'[0-9]')},
      ),
      cepMask = MaskTextInputFormatter(
        mask: '#####-###',
        filter: {'#': RegExp(r'[0-9]')},
      ) {
    nome = TextEditingController(text: v.nome);
    cpf = TextEditingController(
      text: v.cpf.isEmpty ? '' : cpfMask.maskText(v.cpf),
    );
    email = TextEditingController(text: v.email);
    telefone = TextEditingController(
      text: v.telefone.isEmpty ? '' : telefoneMask.maskText(v.telefone),
    );
    endereco = TextEditingController(text: v.endereco);
    numero = TextEditingController(text: v.numero);
    complemento = TextEditingController(text: v.complemento);
    bairro = TextEditingController(text: v.bairro);
    cidade = TextEditingController(text: v.cidade);
    cep = TextEditingController(
      text: v.cep.isEmpty ? '' : cepMask.maskText(v.cep),
    );
    profissao = TextEditingController(text: v.profissao);
    origem = TextEditingController(text: v.origem);
    renda = TextEditingController(text: v.renda);
    observacoes = TextEditingController(text: v.observacoes);
    for (final r in redesSociais) {
      redes[r.chave] = TextEditingController(
        text: v.redesSociais[r.chave] ?? '',
      );
    }
  }

  final MaskTextInputFormatter cpfMask, telefoneMask, cepMask;
  late final TextEditingController nome,
      cpf,
      email,
      telefone,
      endereco,
      numero,
      complemento,
      bairro,
      cidade,
      cep,
      profissao,
      origem,
      renda,
      observacoes;
  final Map<String, TextEditingController> redes = {};

  String _digitos(TextEditingController c) =>
      c.text.replaceAll(RegExp(r'\D'), '');

  /// Redes sociais preenchidas, mais as chaves que já existiam no cadastro e
  /// o formulário não edita (nunca descartar dado desconhecido).
  Map<String, String> lerRedes(Map<String, String> originais) {
    final r = Map<String, String>.of(originais);
    redes.forEach((chave, c) {
      final t = c.text.trim();
      if (t.isEmpty) {
        r.remove(chave);
      } else {
        r[chave] = t;
      }
    });
    return r;
  }

  /// Valores atuais dos campos de texto, sobre [base] (que traz os campos
  /// que não são de texto: seletores, datas, listas).
  MunicipeFormValores aplicarEm(MunicipeFormValores base) => base.copyWith(
    nome: nome.text.trim(),
    cpf: _digitos(cpf),
    email: email.text.trim(),
    telefone: _digitos(telefone),
    endereco: endereco.text.trim(),
    numero: numero.text.trim(),
    complemento: complemento.text.trim(),
    bairro: bairro.text.trim(),
    cidade: cidade.text.trim(),
    cep: _digitos(cep),
    profissao: profissao.text.trim(),
    origem: origem.text.trim(),
    renda: renda.text.trim(),
    observacoes: observacoes.text.trim(),
    redesSociais: lerRedes(base.redesSociais),
  );

  void dispose() {
    for (final c in [
      nome,
      cpf,
      email,
      telefone,
      endereco,
      numero,
      complemento,
      bairro,
      cidade,
      cep,
      profissao,
      origem,
      renda,
      observacoes,
      ...redes.values,
    ]) {
      c.dispose();
    }
  }
}
