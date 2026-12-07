import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';


class ArmazenamentoService {

  Future<bool> existeChave(String chave) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(chave);
  }


  Future<List<Map<String, dynamic>>> lerLista(String chave) async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(chave);
    if (texto == null || texto.isEmpty) return [];

    final decodificado = jsonDecode(texto);
    if (decodificado is! List) {
      throw const FormatException('Formato de dados inválido no armazenamento');
    }
    return decodificado.cast<Map<String, dynamic>>();
  }

  Future<void> gravarLista(
      String chave, List<Map<String, dynamic>> lista) async {
    final prefs = await SharedPreferences.getInstance();
    final sucesso = await prefs.setString(chave, jsonEncode(lista));
    if (!sucesso) {
      throw StateError('Não foi possível gravar os dados em "$chave"');
    }
  }

  Future<void> limpar(String chave) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(chave);
  }
}