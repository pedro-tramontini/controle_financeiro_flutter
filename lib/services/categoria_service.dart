import '../models/categoria.dart';
import '../models/transacao.dart';
import '../utils/constantes.dart';
import 'armazenamento_service.dart';
import 'transacao_service.dart';

class CategoriaEmUsoException implements Exception {
  final int quantidadeTransacoes;
  const CategoriaEmUsoException(this.quantidadeTransacoes);

  @override
  String toString() =>
      'Categoria em uso por $quantidadeTransacoes transação(ões). '
      'Exclua ou altere essas transações antes.';
}

class CategoriaService {
  CategoriaService(this._armazenamento, this._transacaoService);

  final ArmazenamentoService _armazenamento;

  final TransacaoService _transacaoService;

  static const List<Categoria> _padrao = [
    Categoria(id: 'cat_salario', nome: 'Salário', tipo: TipoTransacao.receita, cor: 0xFF2E7D32),
    Categoria(id: 'cat_freelance', nome: 'Freelance', tipo: TipoTransacao.receita, cor: 0xFF00897B),
    Categoria(id: 'cat_alimentacao', nome: 'Alimentação', tipo: TipoTransacao.despesa, cor: 0xFFEF6C00),
    Categoria(id: 'cat_moradia', nome: 'Moradia', tipo: TipoTransacao.despesa, cor: 0xFF6A1B9A),
    Categoria(id: 'cat_transporte', nome: 'Transporte', tipo: TipoTransacao.despesa, cor: 0xFF1565C0),
    Categoria(id: 'cat_lazer', nome: 'Lazer', tipo: TipoTransacao.despesa, cor: 0xFFAD1457),
    Categoria(id: 'cat_saude', nome: 'Saúde', tipo: TipoTransacao.despesa, cor: 0xFFC62828),
    Categoria(id: 'cat_educacao', nome: 'Educação', tipo: TipoTransacao.despesa, cor: 0xFF4527A0),
  ];

  Future<List<Categoria>> listar() async {
    final jaInicializado =
        await _armazenamento.existeChave(Constantes.chaveCategorias);
    if (!jaInicializado) {
      await _salvar(List.of(_padrao));
    }

    final mapas = await _armazenamento.lerLista(Constantes.chaveCategorias);
    final categorias = mapas.map(Categoria.fromMap).toList();
    categorias.sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
    return categorias;
  }

  Future<Categoria?> buscarPorId(String id) async {
    final todas = await listar();
    for (final c in todas) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<Categoria> criar(Categoria categoria) async {
    final todas = await listar();
    _validarNomeUnico(todas, categoria);

    final nova = categoria.copyWith(id: _gerarId());
    todas.add(nova);
    await _salvar(todas);
    return nova;
  }

  Future<void> atualizar(Categoria categoria) async {
    final todas = await listar();
    final indice = todas.indexWhere((c) => c.id == categoria.id);
    if (indice == -1) {
      throw StateError('Categoria não encontrada');
    }
    _validarNomeUnico(todas, categoria);
    todas[indice] = categoria;
    await _salvar(todas);
  }

  Future<void> excluir(String id) async {
    final transacoes = await _transacaoService.listar();
    final emUso = transacoes.where((t) => t.categoriaId == id).length;
    if (emUso > 0) {
      throw CategoriaEmUsoException(emUso);
    }

    final todas = await listar();
    final tamanhoAntes = todas.length;
    todas.removeWhere((c) => c.id == id);
    if (todas.length == tamanhoAntes) {
      throw StateError('Categoria não encontrada');
    }
    await _salvar(todas);
  }

  void _validarNomeUnico(List<Categoria> existentes, Categoria candidata) {
    final nome = candidata.nome.trim().toLowerCase();
    final duplicada = existentes.any((c) =>
        c.id != candidata.id &&
        c.tipo == candidata.tipo &&
        c.nome.trim().toLowerCase() == nome);
    if (duplicada) {
      throw StateError('Já existe uma categoria com esse nome');
    }
  }

  Future<void> _salvar(List<Categoria> categorias) => _armazenamento
      .gravarLista(Constantes.chaveCategorias, categorias.map((c) => c.toMap()).toList());

  String _gerarId() => DateTime.now().microsecondsSinceEpoch.toString();
}