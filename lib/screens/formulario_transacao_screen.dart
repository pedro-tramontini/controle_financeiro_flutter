import 'package:flutter/material.dart';

import '../models/categoria.dart';
import '../models/transacao.dart';
import '../services/armazenamento_service.dart';
import '../services/categoria_service.dart';
import '../services/transacao_service.dart';
import '../utils/constantes.dart';
import '../utils/formatadores.dart';
import '../utils/mensagens.dart';
import '../utils/validadores.dart';
import '../widgets/campo_texto_validado.dart';
import '../widgets/estado_vazio.dart';

/// Formulário de criação ou edição de transação.
/// Com [transacaoId] entra em modo edição. Retorna `true` ao salvar.
class FormularioTransacaoScreen extends StatefulWidget {
  const FormularioTransacaoScreen({super.key, this.transacaoId});

  final String? transacaoId;

  @override
  State<FormularioTransacaoScreen> createState() =>
      _FormularioTransacaoScreenState();
}

class _FormularioTransacaoScreenState extends State<FormularioTransacaoScreen> {
  late final ArmazenamentoService _armazenamento = ArmazenamentoService();
  late final TransacaoService _transacaoService =
      TransacaoService(_armazenamento);
  late final CategoriaService _categoriaService =
      CategoriaService(_armazenamento, _transacaoService);

  final _formKey = GlobalKey<FormState>();
  final _descricaoController = TextEditingController();
  final _valorController = TextEditingController();
  final _dataController = TextEditingController();
  final _observacaoController = TextEditingController();

  bool _carregando = true;
  bool _salvando = false;
  String? _erro;

  List<Categoria> _categorias = [];
  TipoTransacao _tipo = TipoTransacao.despesa;
  String? _categoriaId;
  DateTime _data = DateTime.now();

  bool get _editando => widget.transacaoId != null;

  @override
  void initState() {
    super.initState();
    _dataController.text = Formatadores.data(_data);
    _carregar();
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    _valorController.dispose();
    _dataController.dispose();
    _observacaoController.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final categorias = await _categoriaService.listar();
      Transacao? transacao;
      if (_editando) {
        transacao = await _transacaoService.buscarPorId(widget.transacaoId!);
        if (transacao == null) {
          throw StateError(
              'Transação não encontrada. Ela pode ter sido excluída.');
        }
      }
      if (!mounted) return;
      setState(() {
        _categorias = categorias;
        if (transacao != null) _preencher(transacao);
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

  void _preencher(Transacao t) {
    _tipo = t.tipo;
    _data = t.data;
    _descricaoController.text = t.descricao;
    _valorController.text = t.valor.toStringAsFixed(2).replaceAll('.', ',');
    _dataController.text = Formatadores.data(t.data);
    _observacaoController.text = t.observacao ?? '';
    // Se a categoria original não existe mais, o campo fica vazio.
    final existe =
        _categorias.any((c) => c.id == t.categoriaId && c.tipo == t.tipo);
    _categoriaId = existe ? t.categoriaId : null;
  }

  List<Categoria> get _categoriasDoTipo =>
      _categorias.where((c) => c.tipo == _tipo).toList();

  Future<void> _escolherData() async {
    final agora = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime(2000),
      lastDate: DateTime(agora.year + 5, 12, 31),
      helpText: 'Data da transação',
    );
    if (!mounted || escolhida == null) return;
    setState(() {
      _data = escolhida;
      _dataController.text = Formatadores.data(escolhida);
    });
  }

  Future<void> _salvar() async {
    if (_salvando) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final valor = Formatadores.paraValor(_valorController.text);
    final data = Formatadores.paraData(_dataController.text);
    if (valor == null || data == null || _categoriaId == null) return;

    final observacao = _observacaoController.text.trim();
    final transacao = Transacao(
      id: widget.transacaoId ?? '',
      descricao: _descricaoController.text.trim(),
      valor: valor,
      data: data,
      tipo: _tipo,
      categoriaId: _categoriaId!,
      observacao: observacao.isEmpty ? null : observacao,
    );

    setState(() => _salvando = true);
    final mensageiro = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);
    try {
      if (_editando) {
        await _transacaoService.atualizar(transacao);
      } else {
        await _transacaoService.criar(transacao);
      }
      if (!mounted) return;
      mensageiro
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _editando ? 'Transação atualizada.' : 'Transação cadastrada.',
            ),
          ),
        );
      navegador.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _salvando = false);
      mensageiro
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: Constantes.corDespesa,
            content: Text('Erro ao salvar: ${Mensagens.deErro(e)}'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_salvando,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_editando ? 'Editar transação' : 'Nova transação'),
        ),
        body: _construirCorpo(),
      ),
    );
  }

  Widget _construirCorpo() {
    if (_carregando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erro != null) {
      return EstadoVazio(
        icone: Icons.error_outline,
        titulo: 'Não foi possível abrir o formulário',
        mensagem: _erro,
        textoAcao: 'Tentar novamente',
        onAcao: _carregar,
      );
    }

    final categorias = _categoriasDoTipo;
    final habilitado = !_salvando;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Form(
          key: _formKey,
          // SingleChildScrollView (e não ListView) para que todos os campos
          // existam ao validar, mesmo os que estão fora da tela.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Constantes.espacamentoMedio),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<TipoTransacao>(
                  segments: const [
                    ButtonSegment(
                      value: TipoTransacao.receita,
                      label: Text('Receita'),
                      icon: Icon(Icons.trending_up),
                    ),
                    ButtonSegment(
                      value: TipoTransacao.despesa,
                      label: Text('Despesa'),
                      icon: Icon(Icons.trending_down),
                    ),
                  ],
                  selected: {_tipo},
                  onSelectionChanged: habilitado
                      ? (selecao) => setState(() {
                            _tipo = selecao.first;
                            _categoriaId = null;
                          })
                      : null,
                ),
                const SizedBox(height: Constantes.espacamentoMedio),
                CampoTextoValidado(
                  controller: _descricaoController,
                  rotulo: 'Descrição',
                  icone: Icons.description_outlined,
                  maxLength: 60,
                  enabled: habilitado,
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      Validadores.obrigatorio(v, campo: 'A descrição') ??
                      Validadores.tamanho(
                        v,
                        minimo: 2,
                        maximo: 60,
                        campo: 'A descrição',
                      ),
                ),
                const SizedBox(height: Constantes.espacamentoPequeno),
                CampoTextoValidado(
                  controller: _valorController,
                  rotulo: 'Valor (R\$)',
                  dica: 'Ex.: 1.234,50',
                  icone: Icons.attach_money,
                  enabled: habilitado,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.next,
                  validator: Validadores.valorPositivo,
                ),
                const SizedBox(height: Constantes.espacamentoMedio),
                CampoTextoValidado(
                  controller: _dataController,
                  rotulo: 'Data',
                  icone: Icons.calendar_today,
                  readOnly: true,
                  enabled: habilitado,
                  onTap: _escolherData,
                  validator: Validadores.dataValida,
                ),
                const SizedBox(height: Constantes.espacamentoMedio),
                DropdownButtonFormField<String>(
                  key: ValueKey(_tipo),
                  initialValue: _categoriaId,
                  isExpanded: true,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  decoration: InputDecoration(
                    labelText: 'Categoria',
                    prefixIcon: const Icon(Icons.label_outline),
                    helperText: categorias.isEmpty
                        ? 'Nenhuma categoria de ${_tipo.rotulo.toLowerCase()}. '
                            'Cadastre uma em Categorias.'
                        : null,
                  ),
                  items: [
                    for (final c in categorias)
                      DropdownMenuItem(
                        value: c.id,
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 6,
                              backgroundColor: Color(c.cor),
                            ),
                            const SizedBox(
                                width: Constantes.espacamentoPequeno),
                            Expanded(
                              child: Text(
                                c.nome,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  onChanged: habilitado
                      ? (id) => setState(() => _categoriaId = id)
                      : null,
                  validator: (id) =>
                      id == null ? 'Selecione uma categoria' : null,
                ),
                const SizedBox(height: Constantes.espacamentoMedio),
                CampoTextoValidado(
                  controller: _observacaoController,
                  rotulo: 'Observação (opcional)',
                  icone: Icons.notes,
                  maxLength: 200,
                  maxLines: 3,
                  enabled: habilitado,
                  validator: (v) => Validadores.tamanho(v,
                      maximo: 200, campo: 'A observação'),
                ),
                const SizedBox(height: Constantes.espacamentoMedio),
                FilledButton.icon(
                  onPressed: _salvando ? null : _salvar,
                  icon: _salvando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(_salvando ? 'Salvando...' : 'Salvar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
