class Lembrete {
  final String id;
  final String titulo;
  final DateTime dataHora;
  final int notificacaoId;
  final String? transacaoId;
  final bool ativo;

  const Lembrete({
    required this.id,
    required this.titulo,
    required this.dataHora,
    required this.notificacaoId,
    this.transacaoId,
    this.ativo = true,
  });

  factory Lembrete.fromMap(Map<String, dynamic> map) => Lembrete(
        id: map['id'] as String,
        titulo: map['titulo'] as String,
        dataHora: DateTime.parse(map['dataHora'] as String),
        notificacaoId: map['notificacaoId'] as int,
        transacaoId: map['transacaoId'] as String?,
        ativo: map['ativo'] as bool? ?? true,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'titulo': titulo,
        'dataHora': dataHora.toIso8601String(),
        'notificacaoId': notificacaoId,
        'transacaoId': transacaoId,
        'ativo': ativo,
      };

  Lembrete copyWith({
    String? id,
    String? titulo,
    DateTime? dataHora,
    int? notificacaoId,
    String? transacaoId,
    bool? ativo,
    bool removerVinculo = false,
  }) =>
      Lembrete(
        id: id ?? this.id,
        titulo: titulo ?? this.titulo,
        dataHora: dataHora ?? this.dataHora,
        notificacaoId: notificacaoId ?? this.notificacaoId,
        transacaoId: removerVinculo ? null : (transacaoId ?? this.transacaoId),
        ativo: ativo ?? this.ativo,
      );
}