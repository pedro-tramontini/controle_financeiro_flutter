import 'package:flutter/material.dart';

import '../utils/constantes.dart';
import '../utils/formatadores.dart';

/// Cartão com um valor monetário de resumo (receitas, despesas ou saldo).
class ResumoCard extends StatelessWidget {
  const ResumoCard({
    super.key,
    required this.titulo,
    required this.valor,
    required this.cor,
    required this.icone,
  });

  final String titulo;
  final double valor;
  final Color cor;
  final IconData icone;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Constantes.espacamentoMedio),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: cor.withValues(alpha: 0.15),
              foregroundColor: cor,
              child: Icon(icone),
            ),
            const SizedBox(width: Constantes.espacamentoMedio),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: tema.textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      Formatadores.moeda(valor),
                      style: tema.textTheme.titleLarge?.copyWith(
                        color: cor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
