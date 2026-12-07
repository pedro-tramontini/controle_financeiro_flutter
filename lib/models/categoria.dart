import 'transacao.dart';

class Categoria {
  final String id;
  final String nome;
  final TipoTransacao tipo;
  final int cor;

  const Categoria({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.cor,
  });

  factory Categoria.fromMap(Map<String, dynamic> map) => Categoria(
        id: map['id'] as String,
        nome: map['nome'] as String,
        tipo: TipoTransacao.deNome(map['tipo'] as String?),
        cor: map['cor'] as int,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'nome': nome,
        'tipo': tipo.name,
        'cor': cor,
      };

  Categoria copyWith({
    String? id,
    String? nome,
    TipoTransacao? tipo,
    int? cor,
  }) =>
      Categoria(
        id: id ?? this.id,
        nome: nome ?? this.nome,
        tipo: tipo ?? this.tipo,
        cor: cor ?? this.cor,
      );
}