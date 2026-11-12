import 'package:flutter/material.dart';

// Cores do modulo (mesmos tons da web: vocabulario.ts).
const corOk = Color(0xFF10B981);
const corAtencao = Color(0xFFF59E0B);
const corEstouro = Color(0xFFF43F5E);
const corNeutra = Color(0xFF94A3B8);
const corEstorno = Color(0xFF8B5CF6);
const corInfo = Color(0xFF0EA5E9);

Color corAlerta(String nivel) => switch (nivel) {
  'estouro' => corEstouro,
  'atencao' => corAtencao,
  _ => corOk,
};

Color corStatus(String status) => switch (status) {
  'previsto' => corAtencao,
  'pago' || 'recebido' => corOk,
  _ => corNeutra,
};

Color corTipo(String tipo) => switch (tipo) {
  'receita' => corOk,
  'estorno' => corEstorno,
  _ => corEstouro,
};

Color corOrigem(String origem) => switch (origem) {
  'importacao_ceap' => corInfo,
  'recorrencia' => corEstorno,
  _ => corNeutra,
};
