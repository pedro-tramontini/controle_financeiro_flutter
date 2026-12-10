import 'package:flutter/material.dart';

import '../models/categoria.dart';
import '../models/transacao.dart';
import '../services/armazenamento_service.dart';
import '../services/categoria_service.dart';
import '../services/transacao_service.dart';
import '../utils/constantes.dart';
import '../utils/mensagens.dart';
import '../utils/validadores.dart';
import '../widgets/campo_texto_validado.dart';
import '../widgets/dialogo_confirmacao.dart';
import '../widgets/estado_vazio.dart';

/// Gerenciamento de categorias, separadas em receitas e despesas.
class CategoriasScreen extends StatefulWidget {
  const CategoriasScreen({super.key});

  @override
  State<CategoriasScreen> createState() => _CategoriasScreenState();
}

class _CategoriasScreenState extends State<CategoriasScreen> {
  late final ArmazenamentoService _armazenamento = ArmazenamentoService();
  late final TransacaoService _transacaoService =
      TransacaoService(_armazenamento);
  late final CategoriaService _categoriaService =
      CategoriaService(_armazenamento, _transacaoService);

  bool _carregando = true;
  bool _processando = false;
  String? _erro;
  List<Categoria> _categorias = [];

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final categorias = await _categoriaService.listar();
      if (!mounted) return;
      setState(() {
        _categorias = categorias;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = Mensagens.deErro(e);
        _carregando = false;
      });
    }
  }

  void _mostrarMensagem(String texto, {bool erro = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(texto),
          backgroundColor: erro ? Constantes.corDespesa : null,
        ),
      );
  }

  /// Abre o diálogo de criação ([original] nulo) ou edição e salva o resultado.
  Future<void> _abrirDialogo([Categoria? original]) async {
    if (_processando) return;
    final resultado = await showDialog<Categoria>(
      context: context,
      builder: (_) => _DialogoCategoria(original: original),
    );
    if (resultado == null || !mounted) return;

    setState(() => _processando = true);
    try {
      if (original == null) {
        await _categoriaService.criar(resultado);
      } else {
        await _categoriaService.atualizar(resultado);
      }
      if (!mounted) return;
      _mostrarMensagem(
        original == null ? 'Categoria criada.' : 'Categoria atualizada.',
      );
      await _carregar();
    } catch (e) {
      if (!mounted) return;
      _mostrarMensagem(Mensagens.deErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _processando = false);
    }
  }

  Future<void> _excluir(Categoria categoria) async {
    if (_processando) return;
    final confirmou = await DialogoConfirmacao.mostrar(
      context,
      titulo: 'Excluir categoria',
      mensagem: 'Deseja excluir a categoria "${categoria.nome}"?',
    );
    if (!confirmou || !mounted) return;

    setState(() => _processando = true);
    try {
      await _categoriaService.excluir(categoria.id);
      if (!mounted) return;
      _mostrarMensagem('Categoria excluída.');
      await _carregar();
    } catch (e) {
      if (!mounted) return;
      _mostrarMensagem(Mensagens.deErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _processando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Categorias'),
        bottom: _processando
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Nova categoria',
        onPressed: _carregando || _processando ? null : () => _abrirDialogo(),
        child: const Icon(Icons.add),
      ),
      body: _construirCorpo(),
    );
  }

  Widget _construirCorpo() {
    if (_carregando && _categorias.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erro != null) {
      return EstadoVazio(
        icone: Icons.error_outline,
        titulo: 'Não foi possível carregar as categorias',
        mensagem: _erro,
        textoAcao: 'Tentar novamente',
        onAcao: _carregar,
      );
    }
    if (_categorias.isEmpty) {
      return EstadoVazio(
        icone: Icons.label_off_outlined,
        titulo: 'Nenhuma categoria cadastrada',
        textoAcao: 'Nova categoria',
        onAcao: () => _abrirDialogo(),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 88),
          children: [
            for (final tipo in TipoTransacao.values) ..._secao(tipo),
          ],
        ),
      ),
    );
  }

  List<Widget> _secao(TipoTransacao tipo) {
    final itens = _categorias.where((c) => c.tipo == tipo).toList();
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          Constantes.espacamentoMedio,
          Constantes.espacamentoMedio,
          Constantes.espacamentoMedio,
          Constantes.espacamentoPequeno,
        ),
        child: Text(
          '${tipo.rotulo}s',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: tipo == TipoTransacao.receita
                    ? Constantes.corReceita
                    : Constantes.corDespesa,
              ),
        ),
      ),
      if (itens.isEmpty)
        const ListTile(title: Text('Nenhuma categoria deste tipo.'))
      else
        for (final c in itens)
          ListTile(
            leading: CircleAvatar(radius: 12, backgroundColor: Color(c.cor)),
            title: Text(c.nome, overflow: TextOverflow.ellipsis),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Editar',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: _processando ? null : () => _abrirDialogo(c),
                ),
                IconButton(
                  tooltip: 'Excluir',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: _processando ? null : () => _excluir(c),
                ),
              ],
            ),
          ),
    ];
  }
}

/// Diálogo com o formulário de categoria. Retorna a categoria preenchida
/// (com o id original na edição) ou `null` se o usuário cancelar.
class _DialogoCategoria extends StatefulWidget {
  const _DialogoCategoria({this.original});

  final Categoria? original;

  @override
  State<_DialogoCategoria> createState() => _DialogoCategoriaState();
}

class _DialogoCategoriaState extends State<_DialogoCategoria> {
  static const List<int> _paleta = [
    0xFF2E7D32,
    0xFF00897B,
    0xFF00838F,
    0xFF1565C0,
    0xFF4527A0,
    0xFF6A1B9A,
    0xFFAD1457,
    0xFFC62828,
    0xFFEF6C00,
    0xFFF9A825,
    0xFF6D4C41,
    0xFF546E7A,
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomeController =
      TextEditingController(text: widget.original?.nome ?? '');
  late TipoTransacao _tipo = widget.original?.tipo ?? TipoTransacao.despesa;
  late int _cor = widget.original?.cor ?? _paleta.first;

  bool get _editando => widget.original != null;

  @override
  void dispose() {
    _nomeController.dispose();
    super.dispose();
  }

  void _confirmar() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      Categoria(
        id: widget.original?.id ?? '',
        nome: _nomeController.text.trim(),
        tipo: _tipo,
        cor: _cor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_editando ? 'Editar categoria' : 'Nova categoria'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CampoTextoValidado(
                  controller: _nomeController,
                  rotulo: 'Nome',
                  maxLength: 30,
                  textInputAction: TextInputAction.done,
                  validator: (v) =>
                      Validadores.obrigatorio(v, campo: 'O nome') ??
                      Validadores.tamanho(
                        v,
                        minimo: 2,
                        maximo: 30,
                        campo: 'O nome',
                      ),
                ),
                const SizedBox(height: Constantes.espacamentoPequeno),
                SegmentedButton<TipoTransacao>(
                  segments: const [
                    ButtonSegment(
                      value: TipoTransacao.receita,
                      label: Text('Receita'),
                    ),
                    ButtonSegment(
                      value: TipoTransacao.despesa,
                      label: Text('Despesa'),
                    ),
                  ],
                  selected: {_tipo},
                  // O tipo não muda na edição: as transações vinculadas
                  // ficariam com uma categoria de outro tipo.
                  onSelectionChanged: _editando
                      ? null
                      : (selecao) => setState(() => _tipo = selecao.first),
                ),
                if (_editando)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'O tipo não pode ser alterado na edição.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                const SizedBox(height: Constantes.espacamentoMedio),
                Text('Cor', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: Constantes.espacamentoPequeno),
                Wrap(
                  spacing: Constantes.espacamentoPequeno,
                  runSpacing: Constantes.espacamentoPequeno,
                  children: [
                    for (final cor in _paleta)
                      Semantics(
                        button: true,
                        selected: cor == _cor,
                        label: 'Cor',
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => setState(() => _cor = cor),
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: Color(cor),
                            child: cor == _cor
                                ? const Icon(Icons.check, color: Colors.white)
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _confirmar,
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}
