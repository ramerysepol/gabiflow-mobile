/// Rotulos do painel, iguais aos da web (app/dashboard/page.tsx).
library;

/// Verbo da linha do feed: `autor` + rotulo + titulo relacionado.
String rotuloAtividade(String tipo) => switch (tipo) {
  'create' => 'criou',
  'update' => 'atualizou',
  'comment' => 'comentou em',
  'file' => 'anexou arquivo em',
  'status' => 'mudou status de',
  'milestone' => 'marcou marco em',
  _ => 'atualizou',
};

/// Grupo visual do status da demanda (a web mostra 4 estados).
enum GrupoStatusDemanda { pendente, emAndamento, concluida, cancelada }

GrupoStatusDemanda grupoStatusDemanda(String? status) => switch (status) {
  'em_andamento' => GrupoStatusDemanda.emAndamento,
  'concluida' => GrupoStatusDemanda.concluida,
  'cancelada' => GrupoStatusDemanda.cancelada,
  _ => GrupoStatusDemanda.pendente,
};

String rotuloStatusDemanda(String? status) =>
    switch (grupoStatusDemanda(status)) {
      GrupoStatusDemanda.pendente => 'Pendente',
      GrupoStatusDemanda.emAndamento => 'Em andamento',
      GrupoStatusDemanda.concluida => 'Concluída',
      GrupoStatusDemanda.cancelada => 'Cancelada',
    };
