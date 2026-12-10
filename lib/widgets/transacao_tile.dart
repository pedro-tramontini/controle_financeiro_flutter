import 'package:flutter/material.dart';

import '../models/categoria.dart';
import '../models/transacao.dart';
import '../utils/constantes.dart';
import '../utils/formatadores.dart';

/// Item de lista de uma transação.
/// Receita aparece em verde com "+", despesa em vermelho com "-".
class TransacaoTile extends StatelessWidget {
  const TransacaoTile({
    super.key,
    required this.transacao,
    this.categoria,
    required this.onTap,
    this.margemHorizontal = 16,
  });

  final Transacao transacao;
  final Categoria? categoria;
  final VoidCallback onTap;
  final double margemHorizontal;

  @override
  Widget build(BuildContext context) {
    final ehReceita = transacao.tipo == TipoTransacao.receita;
    final corValor = ehReceita ? Constantes.corReceita : Constantes.corDespesa;
    final sinal = ehReceita ? '+' : '-';
    final corCategoria =
        categoria == null ? Colors.grey : Color(categoria!.cor);
    final nomeCategoria = categoria?.nome ?? 'Sem categoria';

    return Card(
      margin: EdgeInsets.symmetric(
        horizontal: margemHorizontal,
        vertical: 4,
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: corCategoria.withValues(alpha: 0.15),
          foregroundColor: corCategoria,
          child: Icon(ehReceita ? Icons.arrow_downward : Icons.arrow_upward),
        ),
        title: Text(
          transacao.descricao,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '$nomeCategoria • ${Formatadores.data(transacao.data)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 130),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              '$sinal ${Formatadores.moeda(transacao.valor)}',
              style: TextStyle(
                color: corValor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
