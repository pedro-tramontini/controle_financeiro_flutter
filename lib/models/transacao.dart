enum TipoTransacao {
  receita,
  despesa;

  String get rotulo => this == TipoTransacao.receita ? 'Receita' : 'Despesa';

  static TipoTransacao deNome(String? nome) => TipoTransacao.values.firstWhere(
        (t) => t.name == nome,
        orElse: () => TipoTransacao.despesa,
      );
}

class Transacao {
  final String id;
  final String descricao;
  final double valor;
  final DateTime data;
  final TipoTransacao tipo;
  final String categoriaId;
  final String? observacao;

  const Transacao({
    required this.id,
    required this.descricao,
    required this.valor,
    required this.data,
    required this.tipo,
    required this.categoriaId,
    this.observacao,
  });

  factory Transacao.fromMap(Map<String, dynamic> map) => Transacao(
        id: map['id'] as String,
        descricao: map['descricao'] as String,
        valor: (map['valor'] as num).toDouble(),
        data: DateTime.parse(map['data'] as String),
        tipo: TipoTransacao.deNome(map['tipo'] as String?),
        categoriaId: map['categoriaId'] as String,
        observacao: map['observacao'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'descricao': descricao,
        'valor': valor,
        'data': data.toIso8601String(),
        'tipo': tipo.name,
        'categoriaId': categoriaId,
        'observacao': observacao,
      };

  Transacao copyWith({
    String? id,
    String? descricao,
    double? valor,
    DateTime? data,
    TipoTransacao? tipo,
    String? categoriaId,
    String? observacao,
    bool limparObservacao = false,
  }) =>
      Transacao(
        id: id ?? this.id,
        descricao: descricao ?? this.descricao,
        valor: valor ?? this.valor,
        data: data ?? this.data,
        tipo: tipo ?? this.tipo,
        categoriaId: categoriaId ?? this.categoriaId,
        observacao: limparObservacao ? null : (observacao ?? this.observacao),
      );
}