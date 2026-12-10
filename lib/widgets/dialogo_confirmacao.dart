import 'package:flutter/material.dart';

/// Diálogo "Cancelar / Confirmar". Retorna `true` somente se o usuário confirmar.
class DialogoConfirmacao {
  DialogoConfirmacao._();

  static Future<bool> mostrar(
    BuildContext context, {
    required String titulo,
    required String mensagem,
    String textoConfirmar = 'Excluir',
  }) async {
    final resultado = await showDialog<bool>(
      context: context,
      builder: (contextoDialogo) => AlertDialog(
        title: Text(titulo),
        content: Text(mensagem),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contextoDialogo).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(contextoDialogo).pop(true),
            child: Text(textoConfirmar),
          ),
        ],
      ),
    );
    return resultado ?? false;
  }
}
