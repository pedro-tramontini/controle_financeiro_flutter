import 'formatadores.dart';


class Validadores {
  Validadores._();

  static String? obrigatorio(String? valor, {String campo = 'Este campo'}) {
    if (valor == null || valor.trim().isEmpty) {
      return '$campo é obrigatório';
    }
    return null;
  }

  static String? tamanho(String? valor,
      {int minimo = 0, int maximo = 100, String campo = 'Este campo'}) {
    final texto = valor?.trim() ?? '';
    if (texto.length < minimo) {
      return '$campo deve ter pelo menos $minimo caracteres';
    }
    if (texto.length > maximo) {
      return '$campo deve ter no máximo $maximo caracteres';
    }
    return null;
  }

  static String? valorPositivo(String? valor) {
    final obrigatorioErro = obrigatorio(valor, campo: 'O valor');
    if (obrigatorioErro != null) return obrigatorioErro;

    final numero = Formatadores.paraValor(valor);
    if (numero == null) return 'Informe um valor numérico válido';
    if (numero <= 0) return 'O valor deve ser maior que zero';
    return null;
  }

  static String? dataValida(String? valor) {
    final obrigatorioErro = obrigatorio(valor, campo: 'A data');
    if (obrigatorioErro != null) return obrigatorioErro;

    if (Formatadores.paraData(valor) == null) {
      return 'Data inválida. Use o formato dd/mm/aaaa';
    }
    return null;
  }
}