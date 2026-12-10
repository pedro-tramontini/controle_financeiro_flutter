/// Converte exceções em textos amigáveis para exibir ao usuário.
class Mensagens {
  Mensagens._();

  static String deErro(Object erro) {
    if (erro is StateError) return erro.message;
    if (erro is FormatException) {
      return 'Os dados salvos estão corrompidos (${erro.message}).';
    }
    final texto = erro.toString();
    const prefixo = 'Exception: ';
    return texto.startsWith(prefixo) ? texto.substring(prefixo.length) : texto;
  }
}
