import 'package:intl/intl.dart';
class Formatadores {
  Formatadores._();

  static final NumberFormat _moeda =
      NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');
  static final DateFormat _data = DateFormat('dd/MM/yyyy');
  static final DateFormat _dataHora = DateFormat('dd/MM/yyyy HH:mm');

  static String moeda(double valor) => _moeda.format(valor);

  static String data(DateTime data) => _data.format(data);

  static String dataHora(DateTime data) => _dataHora.format(data);

  static double? paraValor(String? texto) {
    if (texto == null) return null;
    var limpo = texto.trim().replaceAll(r'R$', '').replaceAll(' ', '');
    if (limpo.isEmpty) return null;
    if (limpo.contains(',')) {

      limpo = limpo.replaceAll('.', '').replaceAll(',', '.');
    }
    return double.tryParse(limpo);
  }

  static DateTime? paraData(String? texto) {
    if (texto == null || texto.trim().isEmpty) return null;
    try {
      return _data.parseStrict(texto.trim());
    } on FormatException {
      return null;
    }
  }
}