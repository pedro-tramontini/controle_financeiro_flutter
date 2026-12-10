import 'package:flutter/material.dart';

import '../models/categoria.dart';
import '../models/transacao.dart';
import '../services/armazenamento_service.dart';
import '../services/categoria_service.dart';
import '../services/transacao_service.dart';
import '../utils/constantes.dart';
import '../utils/formatadores.dart';
import '../utils/mensagens.dart';
import '../widgets/estado_vazio.dart';
import '../widgets/filtro_barra.dart';
import '../widgets/transacao_tile.dart';
import 'detalhes_transacao_screen.dart';
import 'formulario_transacao_screen.dart';

/// Lista de transações com pesquisa, filtros e ordenação.
class ListaTransacoesScreen extends StatefulWidget {
  const ListaTransacoesScreen({super.key});

  @override
  State<ListaTransacoesScreen> createState() => _ListaTransacoesScreenState();
}

class _ListaTransacoesScreenState extends State<ListaTransacoesScreen> {
  late final ArmazenamentoService _armazenamento = ArmazenamentoService();
  late final TransacaoService _transacaoService =
      TransacaoService(_armazenamento);
  late final CategoriaService _categoriaService =
      CategoriaService(_armazenamento, _transacaoService);

  bool _carregando = true;
  bool _jaCarregou = false;
  String? _erro;
  List<Transacao> _transacoes = [];
  List<Categoria> _categorias = [];
  Map<String, Categoria> _categoriasPorId = {};

  // Estado dos filtros.
  String _texto = '';
  TipoTransacao? _tipo;
  String? _categoriaId;
  DateTimeRange? _periodo;
  OrdenacaoTransacao _criterio = OrdenacaoTransacao.data;
  bool _crescente = false;

  /// Trocar a chave recria a [FiltroBarra], limpando o campo de pesquisa.
  Key _chaveFiltro = UniqueKey();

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
      final transacoes = await _transacaoService.listar();
      if (!mounted) return;
      setState(() {
        _categorias = categorias;
        _categoriasPorId = {for (final c in categorias) c.id: c};
        _transacoes = transacoes;
        _jaCarregou = true;
        // A categoria filtrada pode ter sido excluída em outra tela.
        if (_categoriaId != null &&
            !_categoriasPorId.containsKey(_categoriaId)) {
          _categoriaId = null;
        }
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

  List<Transacao> get _resultado {
    final filtradas = TransacaoService.filtrar(
      _transacoes,
      tipo: _tipo,
      categoriaId: _categoriaId,
      inicio: _periodo?.start,
      fim: _periodo?.end,
    );
    final pesquisadas = TransacaoService.pesquisar(filtradas, _texto);
    return TransacaoService.ordenar(
      pesquisadas,
      criterio: _criterio,
      crescente: _crescente,
    );
  }

  bool get _temFiltroAtivo =>
      _texto.trim().isNotEmpty ||
      _tipo != null ||
      _categoriaId != null ||
      _periodo != null;

  void _limparFiltros() {
    setState(() {
      _texto = '';
      _tipo = null;
      _categoriaId = null;
      _periodo = null;
      _chaveFiltro = UniqueKey();
    });
  }

  Future<void> _abrir(Widget tela) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));
    if (!mounted) return;
    _carregar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transações'),
        actions: [
          if (_temFiltroAtivo)
            IconButton(
              tooltip: 'Limpar filtros',
              icon: const Icon(Icons.filter_alt_off),
              onPressed: _limparFiltros,
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Nova transação',
        onPressed: () => _abrir(const FormularioTransacaoScreen()),
        child: const Icon(Icons.add),
      ),
      body: _construirCorpo(),
    );
  }

  Widget _construirCorpo() {
    if (_carregando && !_jaCarregou) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erro != null) {
      return EstadoVazio(
        icone: Icons.error_outline,
        titulo: 'Não foi possível carregar as transações',
        mensagem: _erro,
        textoAcao: 'Tentar novamente',
        onAcao: _carregar,
      );
    }
    if (_transacoes.isEmpty) {
      return EstadoVazio(
        icone: Icons.receipt_long,
        titulo: 'Nenhuma transação registrada',
        mensagem: 'Cadastre sua primeira receita ou despesa.',
        textoAcao: 'Nova transação',
        onAcao: () => _abrir(const FormularioTransacaoScreen()),
      );
    }

    final resultado = _resultado;
    final resumo = TransacaoService.calcularResumo(resultado);

    return RefreshIndicator(
      onRefresh: _carregar,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: FiltroBarra(
                  key: _chaveFiltro,
                  textoInicial: _texto,
                  categorias: _categorias,
                  tipo: _tipo,
                  categoriaId: _categoriaId,
                  periodo: _periodo,
                  criterio: _criterio,
                  crescente: _crescente,
                  onPesquisaAlterada: (texto) => setState(() => _texto = texto),
                  onTipoAlterado: (tipo) => setState(() {
                    _tipo = tipo;
                    _categoriaId = null;
                  }),
                  onCategoriaAlterada: (id) =>
                      setState(() => _categoriaId = id),
                  onPeriodoAlterado: (periodo) =>
                      setState(() => _periodo = periodo),
                  onOrdenacaoAlterada: (criterio, crescente) => setState(() {
                    _criterio = criterio;
                    _crescente = crescente;
                  }),
                ),
              ),
              SliverToBoxAdapter(
                child: _ResumoResultado(
                  quantidade: resultado.length,
                  saldo: resumo.saldo,
                ),
              ),
              if (resultado.isEmpty)
                SliverToBoxAdapter(
                  child: EstadoVazio(
                    icone: Icons.search_off,
                    titulo: 'Nenhuma transação encontrada',
                    mensagem: 'Ajuste a pesquisa ou os filtros.',
                    textoAcao: 'Limpar filtros',
                    onAcao: _limparFiltros,
                  ),
                )
              else
                SliverList.builder(
                  itemCount: resultado.length,
                  itemBuilder: (context, indice) {
                    final t = resultado[indice];
                    return TransacaoTile(
                      transacao: t,
                      categoria: _categoriasPorId[t.categoriaId],
                      onTap: () => _abrir(
                        DetalhesTransacaoScreen(transacaoId: t.id),
                      ),
                    );
                  },
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 88)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Linha com a contagem e o saldo do resultado filtrado.
class _ResumoResultado extends StatelessWidget {
  const _ResumoResultado({required this.quantidade, required this.saldo});

  final int quantidade;
  final double saldo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final rotulo = quantidade == 1 ? '1 transação' : '$quantidade transações';
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Constantes.espacamentoMedio,
        vertical: Constantes.espacamentoPequeno,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(rotulo, style: tema.textTheme.bodyMedium),
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                'Saldo: ${Formatadores.moeda(saldo)}',
                style: tema.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color:
                      saldo < 0 ? Constantes.corDespesa : Constantes.corReceita,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
