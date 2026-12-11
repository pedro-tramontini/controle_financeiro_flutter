import 'package:flutter/material.dart';

import '../models/categoria.dart';
import '../models/transacao.dart';
import '../services/armazenamento_service.dart';
import '../services/categoria_service.dart';
import '../services/transacao_service.dart';
import '../utils/constantes.dart';
import '../utils/mensagens.dart';
import '../widgets/estado_vazio.dart';
import '../widgets/resumo_card.dart';
import '../widgets/transacao_tile.dart';
import 'categorias_screen.dart';
import 'detalhes_transacao_screen.dart';
import 'formulario_transacao_screen.dart';
import 'lembretes_screen.dart';
import 'lista_transacoes_screen.dart';

/// Tela inicial: resumo geral, atalhos e últimas transações.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const int _quantidadeRecentes = 5;

  late final ArmazenamentoService _armazenamento = ArmazenamentoService();
  late final TransacaoService _transacaoService =
      TransacaoService(_armazenamento);
  late final CategoriaService _categoriaService =
      CategoriaService(_armazenamento, _transacaoService);

  bool _carregando = true;
  String? _erro;
  List<Transacao> _transacoes = [];
  Map<String, Categoria> _categoriasPorId = {};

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
        _categoriasPorId = {for (final c in categorias) c.id: c};
        _transacoes = transacoes;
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

  Future<void> _abrir(Widget tela) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));
    if (!mounted) return;
    _carregar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(Constantes.nomeApp),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _carregando ? null : _carregar,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrir(const FormularioTransacaoScreen()),
        icon: const Icon(Icons.add),
        label: const Text('Nova transação'),
      ),
      body: _construirCorpo(),
    );
  }

  Widget _construirCorpo() {
    if (_carregando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erro != null) {
      return EstadoVazio(
        icone: Icons.error_outline,
        titulo: 'Não foi possível carregar os dados',
        mensagem: _erro,
        textoAcao: 'Tentar novamente',
        onAcao: _carregar,
      );
    }

    final resumo = TransacaoService.calcularResumo(_transacoes);
    final recentes = TransacaoService.ordenar(_transacoes)
        .take(_quantidadeRecentes)
        .toList();
    final tema = Theme.of(context);

    return RefreshIndicator(
      onRefresh: _carregar,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              Constantes.espacamentoMedio,
              Constantes.espacamentoMedio,
              Constantes.espacamentoMedio,
              96, // espaço para o FAB
            ),
            children: [
              ResumoCard(
                titulo: 'Saldo',
                valor: resumo.saldo,
                cor: resumo.saldo < 0
                    ? Constantes.corDespesa
                    : Constantes.corPrimaria,
                icone: Icons.account_balance_wallet,
              ),
              const SizedBox(height: Constantes.espacamentoPequeno),
              Row(
                children: [
                  Expanded(
                    child: ResumoCard(
                      titulo: 'Receitas',
                      valor: resumo.receitas,
                      cor: Constantes.corReceita,
                      icone: Icons.trending_up,
                    ),
                  ),
                  const SizedBox(width: Constantes.espacamentoPequeno),
                  Expanded(
                    child: ResumoCard(
                      titulo: 'Despesas',
                      valor: resumo.despesas,
                      cor: Constantes.corDespesa,
                      icone: Icons.trending_down,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Constantes.espacamentoMedio),
              Wrap(
                spacing: Constantes.espacamentoPequeno,
                runSpacing: Constantes.espacamentoPequeno,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () => _abrir(const ListaTransacoesScreen()),
                    icon: const Icon(Icons.list_alt),
                    label: const Text('Transações'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _abrir(const CategoriasScreen()),
                    icon: const Icon(Icons.label_outline),
                    label: const Text('Categorias'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _abrir(const LembretesScreen()),
                    icon: const Icon(Icons.alarm),
                    label: const Text('Lembretes'),
                  ),
                ],
              ),
              const SizedBox(height: Constantes.espacamentoGrande),
              Text('Últimas transações', style: tema.textTheme.titleMedium),
              const SizedBox(height: Constantes.espacamentoPequeno),
              if (recentes.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: Constantes.espacamentoGrande,
                  ),
                  child: EstadoVazio(
                    icone: Icons.receipt_long,
                    titulo: 'Nenhuma transação registrada',
                    mensagem: 'Toque em "Nova transação" para começar.',
                  ),
                )
              else
                for (final t in recentes)
                  TransacaoTile(
                    transacao: t,
                    categoria: _categoriasPorId[t.categoriaId],
                    margemHorizontal: 0,
                    onTap: () => _abrir(
                      DetalhesTransacaoScreen(transacaoId: t.id),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
