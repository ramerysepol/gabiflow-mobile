// Quais botões do detalhe do lançamento aparecem, na mesma regra das rotas
// do servidor (app/api/mobile/financeiro/lancamentos/[id]/**).

/// Editar: rota PATCH exige finances:edit, e o servidor recusa editar um
/// estorno ("Estorno não pode ser editado").
bool mostrarEditar({required bool temEditar, required String tipo}) =>
    temEditar && tipo != 'estorno';

/// Estornar: a rota POST estornar exige finances:create (não edit) e não se
/// estorna um estorno.
bool mostrarEstornar({required bool temCriar, required String tipo}) =>
    temCriar && tipo != 'estorno';
