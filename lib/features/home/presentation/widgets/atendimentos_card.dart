import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Painel de atendimentos do dia: recebidos, atendidos, aguardando e
/// arquivados — direto da central. Toca → abre a central.
class AtendimentosCard extends StatelessWidget {
  const AtendimentosCard({
    super.key,
    required this.recebidos,
    required this.atendidos,
    required this.aguardando,
    required this.arquivados,
  });

  final int recebidos;
  final int atendidos;
  final int aguardando;
  final int arquivados;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.go('/home/atendimento'),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xFF16213E), Color(0xFF128C7E)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.support_agent_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Atendimentos hoje',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white.withValues(alpha: 0.7),
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  MiniStat(valor: recebidos, rotulo: 'Recebidos'),
                  _divisor(),
                  MiniStat(valor: atendidos, rotulo: 'Atendidos'),
                  _divisor(),
                  MiniStat(
                    valor: aguardando,
                    rotulo: 'Aguardando',
                    destaque: aguardando > 0,
                  ),
                  _divisor(),
                  MiniStat(valor: arquivados, rotulo: 'Arquivados'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divisor() => Container(
    width: 1,
    height: 28,
    color: Colors.white.withValues(alpha: 0.15),
  );
}

class MiniStat extends StatelessWidget {
  const MiniStat({
    super.key,
    required this.valor,
    required this.rotulo,
    this.destaque = false,
  });

  final int valor;
  final String rotulo;
  final bool destaque;

  @override
  Widget build(BuildContext context) {
    final cor = destaque ? const Color(0xFFFFD54F) : Colors.white;
    return Expanded(
      child: Column(
        children: [
          Text(
            '$valor',
            style: TextStyle(
              color: cor,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            rotulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: (destaque ? cor : Colors.white).withValues(
                alpha: destaque ? 0.95 : 0.7,
              ),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
