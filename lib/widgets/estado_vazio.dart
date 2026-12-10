import 'package:flutter/material.dart';

import '../utils/constantes.dart';

/// Mensagem centralizada para lista vazia, sem resultados ou erro.
class EstadoVazio extends StatelessWidget {
  const EstadoVazio({
    super.key,
    required this.icone,
    required this.titulo,
    this.mensagem,
    this.textoAcao,
    this.onAcao,
  });

  final IconData icone;
  final String titulo;
  final String? mensagem;
  final String? textoAcao;
  final VoidCallback? onAcao;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final conteudo = Padding(
      padding: const EdgeInsets.all(Constantes.espacamentoGrande),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 64, color: tema.colorScheme.outline),
          const SizedBox(height: Constantes.espacamentoMedio),
          Text(
            titulo,
            style: tema.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          if (mensagem != null) ...[
            const SizedBox(height: Constantes.espacamentoPequeno),
            Text(
              mensagem!,
              style: tema.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
          if (textoAcao != null && onAcao != null) ...[
            const SizedBox(height: Constantes.espacamentoMedio),
            FilledButton.tonal(
              onPressed: onAcao,
              child: Text(textoAcao!),
            ),
          ],
        ],
      ),
    );

    // Com altura limitada (corpo de tela) permite rolar em telas pequenas;
    // dentro de uma lista (altura ilimitada) não cria rolagem aninhada.
    return LayoutBuilder(
      builder: (context, restricoes) => Center(
        child: restricoes.hasBoundedHeight
            ? SingleChildScrollView(child: conteudo)
            : conteudo,
      ),
    );
  }
}
