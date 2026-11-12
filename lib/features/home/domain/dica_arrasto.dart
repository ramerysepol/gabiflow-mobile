/// Dica "Segure e arraste um modulo para o Acesso rapido": aparece so nas
/// primeiras vezes, ou ate o usuario arrastar algo (guardado por usuario).
library;

const textoDicaArrasto = 'Segure um módulo e arraste para o Acesso rápido';
const vezesMaximasDica = 3;

/// Valor que marca "ja arrastou": nunca mais mostra.
const dicaUsada = 99;

String chaveDicaArrasto(String chaveAcessoRapido) =>
    'dica_arrasto_v1_$chaveAcessoRapido';

bool deveMostrarDica(int? vezesVista) => (vezesVista ?? 0) < vezesMaximasDica;
