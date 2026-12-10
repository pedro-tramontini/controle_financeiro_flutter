import 'package:flutter/material.dart';

import '../models/categoria.dart';
import '../models/transacao.dart';
import '../services/armazenamento_service.dart';
import '../services/categoria_service.dart';
import '../services/transacao_service.dart';
import '../utils/constantes.dart';
import '../utils/formatadores.dart';
import '../utils/mensagens.dart';
import '../widgets/dialogo_confirmacao.dart';
import '../widgets/estado_vazio.dart';
import 'formulario_transacao_screen.dart';

/// Detalhes de uma transação, com ações de editar e excluir.
class DetalhesTransacaoScreen extends StatefulWidget {
  const DetalhesTransacaoScreen({super.key, required this.transacaoId});

  final String transacaoId;

  @override
  State<DetalhesTransacaoScreen> createState() =>
      _DetalhesTransacaoScreenState();
}

class _DetalhesTransacaoScreenState extends State<DetalhesTransacaoScreen> {
  late final ArmazenamentoService _armazenamento = ArmazenamentoService();
  late final TransacaoService _transacaoService =
      TransacaoService(_armazenamento);
  late final CategoriaService _categoriaService =
      CategoriaService(_armazenamento, _transacaoService);

  bool _carregando = true;
  bool _excluindo = false;
  String? _erro;
  Transacao? _transacao;
  Categoria? _categoria;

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
      final transacao = await _transacaoService.buscarPorId(widget.transacaoId);
      if (transacao == null) {
        throw StateError(
            'Transação não encontrada. Ela pode ter sido excluída.');
      }
      final categoria =
          await _categoriaService.buscarPorId(transacao.categoriaId);
      if (!mounted) return;
      setState(() {
        _transacao = transacao;
        _categoria = categoria;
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

  Future<void> _editar() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            FormularioTransacaoScreen(transacaoId: widget.transacaoId),
      ),
    );
    if (!mounted) return;
    _carregar();
  }

  Future<void> _excluir() async {
    if (_excluindo) return;
    final confirmou = await DialogoConfirmacao.mostrar(
      context,
      titulo: 'Excluir transação',
      mensagem: 'Deseja excluir "${_transacao?.descricao}"? '
          'Esta ação não pode ser desfeita.',
    );
    if (!confirmou || !mounted) return;

    setState(() => _excluindo = true);
    // Capturados antes do await: após o pop o context deixa de ser válido.
    final mensageiro = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);
    try {
      await _transacaoService.excluir(widget.transacaoId);
      if (!mounted) return;
      navegador.pop(true);
      mensageiro
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Transação excluída.')),
        );
    } catch (e) {
      if (!mounted) return;
      setState(() => _excluindo = false);
      mensageiro
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: Constantes.corDespesa,
            content: Text('Erro ao excluir: ${Mensagens.deErro(e)}'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final podeAgir = _transacao != null && !_carregando && !_excluindo;
    return PopScope(
      canPop: !_excluindo,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detalhes'),
          actions: [
            IconButton(
              tooltip: 'Editar',
              icon: const Icon(Icons.edit),
              onPressed: podeAgir ? _editar : null,
            ),
            IconButton(
              tooltip: 'Excluir',
              icon: _excluindo
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.delete_outline),
              onPressed: podeAgir ? _excluir : null,
            ),
          ],
        ),
        body: _construirCorpo(),
      ),
    );
  }

  Widget _construirCorpo() {
    if (_carregando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erro != null || _transacao == null) {
      return EstadoVazio(
        icone: Icons.error_outline,
        titulo: 'Não foi possível carregar a transação',
        mensagem: _erro,
        textoAcao: 'Tentar novamente',
        onAcao: _carregar,
      );
    }

    final t = _transacao!;
    final ehReceita = t.tipo == TipoTransacao.receita;
    final cor = ehReceita ? Constantes.corReceita : Constantes.corDespesa;
    final tema = Theme.of(context);
    final observacao = t.observacao?.trim() ?? '';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          padding: const EdgeInsets.all(Constantes.espacamentoMedio),
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(Constantes.espacamentoGrande),
                child: Column(
                  children: [
                    Icon(
                      ehReceita ? Icons.trending_up : Icons.trending_down,
                      color: cor,
                      size: 40,
                    ),
                    const SizedBox(height: Constantes.espacamentoPequeno),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${ehReceita ? '+' : '-'} ${Formatadores.moeda(t.valor)}',
                        style: tema.textTheme.headlineMedium?.copyWith(
                          color: cor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(t.tipo.rotulo, style: tema.textTheme.bodyLarge),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Constantes.espacamentoMedio),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  _Linha(
                    icone: Icons.description_outlined,
                    rotulo: 'Descrição',
                    valor: t.descricao,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: CircleAvatar(
                      radius: 10,
                      backgroundColor: _categoria == null
                          ? Colors.grey
                          : Color(_categoria!.cor),
                    ),
                    title: const Text('Categoria'),
                    subtitle: Text(_categoria?.nome ?? 'Categoria removida'),
                  ),
                  const Divider(height: 1),
                  _Linha(
                    icone: Icons.calendar_today,
                    rotulo: 'Data',
                    valor: Formatadores.data(t.data),
                  ),
                  const Divider(height: 1),
                  _Linha(
                    icone: Icons.notes,
                    rotulo: 'Observação',
                    valor: observacao.isEmpty ? '—' : observacao,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha({
    required this.icone,
    required this.rotulo,
    required this.valor,
  });

  final IconData icone;
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icone),
      title: Text(rotulo),
      subtitle: Text(valor),
    );
  }
}
