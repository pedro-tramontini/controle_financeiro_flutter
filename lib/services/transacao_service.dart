import '../models/transacao.dart';
import '../utils/constantes.dart';
import 'armazenamento_service.dart';

enum OrdenacaoTransacao { data, valor }

class ResumoFinanceiro {
  final double receitas;
  final double despesas;

  const ResumoFinanceiro({required this.receitas, required this.despesas});

  double get saldo => receitas - despesas;
}


class TransacaoService {
  TransacaoService(this._armazenamento);

  final ArmazenamentoService _armazenamento;

  // ---------------------------------------------------------------- CRUD

  Future<List<Transacao>> listar() async {
    final mapas = await _armazenamento.lerLista(Constantes.chaveTransacoes);
    return mapas.map(Transacao.fromMap).toList();
  }

  Future<Transacao?> buscarPorId(String id) async {
    final todas = await listar();
    for (final t in todas) {
      if (t.id == id) return t;
    }
    return null;
  }

  Future<Transacao> criar(Transacao transacao) async {
    final todas = await listar();
    final nova = transacao.copyWith(id: _gerarId());
    todas.add(nova);
    await _salvar(todas);
    return nova;
  }

  Future<void> atualizar(Transacao transacao) async {
    final todas = await listar();
    final indice = todas.indexWhere((t) => t.id == transacao.id);
    if (indice == -1) {
      throw StateError('Transação não encontrada');
    }
    todas[indice] = transacao;
    await _salvar(todas);
  }

  Future<void> excluir(String id) async {
    final todas = await listar();
    final tamanhoAntes = todas.length;
    todas.removeWhere((t) => t.id == id);
    if (todas.length == tamanhoAntes) {
      throw StateError('Transação não encontrada');
    }
    await _salvar(todas);
  }

  Future<void> _salvar(List<Transacao> transacoes) => _armazenamento
      .gravarLista(Constantes.chaveTransacoes, transacoes.map((t) => t.toMap()).toList());

  String _gerarId() => DateTime.now().microsecondsSinceEpoch.toString();

  static List<Transacao> filtrar(
    List<Transacao> transacoes, {
    TipoTransacao? tipo,
    String? categoriaId,
    DateTime? inicio,
    DateTime? fim,
  }) {
    final inicioDia =
        inicio == null ? null : DateTime(inicio.year, inicio.month, inicio.day);

    final limiteFim =
        fim == null ? null : DateTime(fim.year, fim.month, fim.day + 1);

    return transacoes.where((t) {
      if (tipo != null && t.tipo != tipo) return false;
      if (categoriaId != null && t.categoriaId != categoriaId) return false;
      if (inicioDia != null && t.data.isBefore(inicioDia)) return false;
      if (limiteFim != null && !t.data.isBefore(limiteFim)) return false;
      return true;
    }).toList();
  }

  static List<Transacao> pesquisar(List<Transacao> transacoes, String texto) {
    final termo = texto.trim().toLowerCase();
    if (termo.isEmpty) return List.of(transacoes);

    return transacoes.where((t) {
      final descricao = t.descricao.toLowerCase();
      final observacao = (t.observacao ?? '').toLowerCase();
      return descricao.contains(termo) || observacao.contains(termo);
    }).toList();
  }

  static List<Transacao> ordenar(
    List<Transacao> transacoes, {
    OrdenacaoTransacao criterio = OrdenacaoTransacao.data,
    bool crescente = false,
  }) {
    final copia = List.of(transacoes);
    copia.sort((a, b) {
      final comparacao = switch (criterio) {
        OrdenacaoTransacao.data => a.data.compareTo(b.data),
        OrdenacaoTransacao.valor => a.valor.compareTo(b.valor),
      };
      return crescente ? comparacao : -comparacao;
    });
    return copia;
  }

  // -------------------------------------------------------------- Totais

  static ResumoFinanceiro calcularResumo(List<Transacao> transacoes) {
    var receitas = 0.0;
    var despesas = 0.0;
    for (final t in transacoes) {
      if (t.tipo == TipoTransacao.receita) {
        receitas += t.valor;
      } else {
        despesas += t.valor;
      }
    }
    return ResumoFinanceiro(receitas: receitas, despesas: despesas);
  }
}