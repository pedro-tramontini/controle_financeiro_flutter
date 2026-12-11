import 'package:flutter/material.dart';

import '../models/lembrete.dart';
import '../models/transacao.dart';
import '../services/armazenamento_service.dart';
import '../services/lembrete_service.dart';
import '../services/notificacao_service.dart';
import '../services/transacao_service.dart';
import '../utils/constantes.dart';
import '../utils/formatadores.dart';
import '../utils/mensagens.dart';
import '../utils/validadores.dart';
import '../widgets/campo_texto_validado.dart';
import '../widgets/dialogo_confirmacao.dart';
import '../widgets/estado_vazio.dart';

/// Lembretes com notificações locais (recurso adicional).
class LembretesScreen extends StatefulWidget {
  const LembretesScreen({super.key});

  @override
  State<LembretesScreen> createState() => _LembretesScreenState();
}

class _LembretesScreenState extends State<LembretesScreen> {
  late final ArmazenamentoService _armazenamento = ArmazenamentoService();
  late final NotificacaoService _notificacoes = NotificacaoService();
  late final TransacaoService _transacaoService =
      TransacaoService(_armazenamento);
  late final LembreteService _lembreteService =
      LembreteService(_armazenamento, _notificacoes);

  bool _carregando = true;
  bool _processando = false;
  bool _permissaoNegada = false;
  String? _erro;
  List<Lembrete> _lembretes = [];
  List<Transacao> _transacoes = [];

  @override
  void initState() {
    super.initState();
    _carregar();
    _verificarPermissao();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final lembretes = await _lembreteService.listar();
      final transacoes = await _transacaoService.listar();
      if (!mounted) return;
      setState(() {
        _lembretes = lembretes;
        _transacoes = TransacaoService.ordenar(transacoes);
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

  Future<void> _verificarPermissao() async {
    if (_notificacoes.modoSimulacao) return;
    try {
      final liberada = await _notificacoes.solicitarPermissao();
      if (!mounted) return;
      setState(() => _permissaoNegada = !liberada);
    } catch (e) {
      if (!mounted) return;
      _mostrarMensagem(
        'Não foi possível pedir a permissão: ${Mensagens.deErro(e)}',
        erro: true,
      );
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

  String _mensagemAgendamento(Lembrete lembrete) {
    if (!lembrete.ativo) return 'Lembrete salvo (desativado).';
    if (!LembreteService.deveAgendar(lembrete)) {
      return 'Lembrete salvo, mas a data já passou: nada foi agendado.';
    }
    if (_notificacoes.modoSimulacao) {
      return 'Lembrete salvo (modo simulação: nada foi agendado).';
    }
    return 'Notificação agendada para '
        '${Formatadores.dataHora(lembrete.dataHora)}.';
  }

  /// Executa uma operação bloqueando operações concorrentes.
  Future<void> _executar(
    Future<void> Function() operacao, {
    required String Function() sucesso,
  }) async {
    if (_processando) return;
    setState(() => _processando = true);
    try {
      await operacao();
      if (!mounted) return;
      _mostrarMensagem(sucesso());
      await _carregar();
    } catch (e) {
      if (!mounted) return;
      _mostrarMensagem(Mensagens.deErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _processando = false);
    }
  }

  Future<void> _abrirDialogo([Lembrete? original]) async {
    if (_processando) return;
    // Pede a permissão ao criar o primeiro lembrete, caso tenha sido negada.
    if (_permissaoNegada) await _verificarPermissao();
    if (!mounted) return;

    final resultado = await showDialog<Lembrete>(
      context: context,
      builder: (_) => _DialogoLembrete(
        original: original,
        transacoes: _transacoes,
      ),
    );
    if (resultado == null || !mounted) return;

    await _executar(
      () => original == null
          ? _lembreteService.criar(resultado)
          : _lembreteService.atualizar(resultado),
      sucesso: () => _mensagemAgendamento(resultado),
    );
  }

  Future<void> _alternarAtivo(Lembrete lembrete, bool ativo) => _executar(
        () => _lembreteService.alternarAtivo(lembrete.id, ativo),
        sucesso: () => ativo
            ? _mensagemAgendamento(lembrete.copyWith(ativo: true))
            : 'Lembrete desativado: notificação cancelada.',
      );

  Future<void> _excluir(Lembrete lembrete) async {
    if (_processando) return;
    final confirmou = await DialogoConfirmacao.mostrar(
      context,
      titulo: 'Excluir lembrete',
      mensagem: 'Deseja excluir o lembrete "${lembrete.titulo}"? '
          'A notificação agendada será cancelada.',
    );
    if (!confirmou || !mounted) return;
    await _executar(
      () => _lembreteService.excluir(lembrete.id),
      sucesso: () => 'Lembrete excluído.',
    );
  }

  Future<void> _testarAgora() => _executar(
        () => _notificacoes.mostrarAgora(
          titulo: 'Teste de notificação',
          corpo: 'As notificações do ${Constantes.nomeApp} estão funcionando.',
        ),
        sucesso: () => _notificacoes.modoSimulacao
            ? 'Modo simulação: notificações só funcionam no Android.'
            : 'Notificação de teste enviada.',
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lembretes'),
        bottom: _processando
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Novo lembrete',
        onPressed: _carregando || _processando ? null : () => _abrirDialogo(),
        child: const Icon(Icons.add_alert),
      ),
      body: _construirCorpo(),
    );
  }

  Widget _construirCorpo() {
    if (_carregando && _lembretes.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erro != null) {
      return EstadoVazio(
        icone: Icons.error_outline,
        titulo: 'Não foi possível carregar os lembretes',
        mensagem: _erro,
        textoAcao: 'Tentar novamente',
        onAcao: _carregar,
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 88),
          children: [
            if (_notificacoes.modoSimulacao)
              const _Aviso(
                icone: Icons.info_outline,
                texto: 'Modo simulação: esta plataforma não suporta '
                    'notificações locais. Os lembretes são salvos, mas nada '
                    'é agendado. Use o app no Android.',
              )
            else if (_permissaoNegada)
              _Aviso(
                icone: Icons.notifications_off_outlined,
                texto: 'As notificações estão bloqueadas. Permita-as para '
                    'receber os lembretes.',
                textoAcao: 'Permitir',
                onAcao: _verificarPermissao,
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Constantes.espacamentoMedio,
                Constantes.espacamentoMedio,
                Constantes.espacamentoMedio,
                Constantes.espacamentoPequeno,
              ),
              child: OutlinedButton.icon(
                onPressed: _processando ? null : _testarAgora,
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('Testar notificação agora'),
              ),
            ),
            if (_lembretes.isEmpty)
              EstadoVazio(
                icone: Icons.alarm_off,
                titulo: 'Nenhum lembrete cadastrado',
                mensagem: 'Crie lembretes para contas a pagar ou para '
                    'registrar seus gastos.',
                textoAcao: 'Novo lembrete',
                onAcao: () => _abrirDialogo(),
              )
            else
              for (final l in _lembretes) _construirItem(l),
          ],
        ),
      ),
    );
  }

  Widget _construirItem(Lembrete lembrete) {
    final vencido = !lembrete.dataHora.isAfter(DateTime.now());
    Transacao? vinculada;
    for (final t in _transacoes) {
      if (t.id == lembrete.transacaoId) vinculada = t;
    }
    final detalhes = [
      Formatadores.dataHora(lembrete.dataHora),
      if (vencido) 'Vencido',
      if (lembrete.transacaoId != null)
        vinculada == null
            ? 'Transação removida'
            : 'Transação: ${vinculada.descricao}',
    ].join(' • ');

    final cor = !lembrete.ativo || vencido
        ? Theme.of(context).colorScheme.outline
        : Constantes.corPrimaria;

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: Constantes.espacamentoMedio,
        vertical: 4,
      ),
      child: ListTile(
        onTap: _processando ? null : () => _abrirDialogo(lembrete),
        leading: Icon(
          lembrete.ativo ? Icons.alarm_on : Icons.alarm_off,
          color: cor,
        ),
        title: Text(
          lembrete.titulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(detalhes, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
              value: lembrete.ativo,
              onChanged: _processando
                  ? null
                  : (ativo) => _alternarAtivo(lembrete, ativo),
            ),
            PopupMenuButton<String>(
              tooltip: 'Mais opções',
              enabled: !_processando,
              onSelected: (opcao) => opcao == 'editar'
                  ? _abrirDialogo(lembrete)
                  : _excluir(lembrete),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'editar', child: Text('Editar')),
                PopupMenuItem(value: 'excluir', child: Text('Excluir')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Faixa de aviso no topo da lista.
class _Aviso extends StatelessWidget {
  const _Aviso({
    required this.icone,
    required this.texto,
    this.textoAcao,
    this.onAcao,
  });

  final IconData icone;
  final String texto;
  final String? textoAcao;
  final VoidCallback? onAcao;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(
        Constantes.espacamentoMedio,
        Constantes.espacamentoMedio,
        Constantes.espacamentoMedio,
        0,
      ),
      color: esquema.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(Constantes.espacamentoMedio),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, color: esquema.onSecondaryContainer),
            const SizedBox(width: Constantes.espacamentoMedio),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    texto,
                    style: TextStyle(color: esquema.onSecondaryContainer),
                  ),
                  if (textoAcao != null && onAcao != null)
                    TextButton(onPressed: onAcao, child: Text(textoAcao!)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Formulário de lembrete. Retorna o lembrete preenchido ou `null`.
class _DialogoLembrete extends StatefulWidget {
  const _DialogoLembrete({this.original, required this.transacoes});

  final Lembrete? original;
  final List<Transacao> transacoes;

  @override
  State<_DialogoLembrete> createState() => _DialogoLembreteState();
}

class _DialogoLembreteState extends State<_DialogoLembrete> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _tituloController =
      TextEditingController(text: widget.original?.titulo ?? '');
  final _dataController = TextEditingController();
  final _horaController = TextEditingController();

  late DateTime _data;
  late TimeOfDay _hora;
  String? _transacaoId;

  bool get _editando => widget.original != null;

  @override
  void initState() {
    super.initState();
    // Novo lembrete começa daqui a 2 minutos, prático para demonstrar.
    final inicial = widget.original?.dataHora ??
        DateTime.now().add(const Duration(minutes: 2));
    _data = DateTime(inicial.year, inicial.month, inicial.day);
    _hora = TimeOfDay(hour: inicial.hour, minute: inicial.minute);
    final vinculo = widget.original?.transacaoId;
    _transacaoId =
        widget.transacoes.any((t) => t.id == vinculo) ? vinculo : null;
    _atualizarTextos();
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _dataController.dispose();
    _horaController.dispose();
    super.dispose();
  }

  DateTime get _dataHora =>
      DateTime(_data.year, _data.month, _data.day, _hora.hour, _hora.minute);

  void _atualizarTextos() {
    _dataController.text = Formatadores.data(_data);
    _horaController.text = '${_hora.hour.toString().padLeft(2, '0')}:'
        '${_hora.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _escolherData() async {
    final hoje = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data.isBefore(hoje) ? hoje : _data,
      firstDate: DateTime(hoje.year, hoje.month, hoje.day),
      lastDate: DateTime(hoje.year + 5, 12, 31),
      helpText: 'Data do lembrete',
    );
    if (!mounted || escolhida == null) return;
    setState(() {
      _data = escolhida;
      _atualizarTextos();
    });
    _formKey.currentState?.validate();
  }

  Future<void> _escolherHora() async {
    final escolhida = await showTimePicker(
      context: context,
      initialTime: _hora,
      helpText: 'Hora do lembrete',
    );
    if (!mounted || escolhida == null) return;
    setState(() {
      _hora = escolhida;
      _atualizarTextos();
    });
    _formKey.currentState?.validate();
  }

  String? _validarFuturo(String? _) {
    if (!_dataHora.isAfter(DateTime.now())) {
      return 'Escolha uma data e hora futuras';
    }
    return null;
  }

  void _confirmar() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final original = widget.original;
    final titulo = _tituloController.text.trim();
    Navigator.of(context).pop(
      original == null
          ? Lembrete(
              id: '',
              titulo: titulo,
              dataHora: _dataHora,
              notificacaoId: 0, // gerado pelo serviço
              transacaoId: _transacaoId,
            )
          : original.copyWith(
              titulo: titulo,
              dataHora: _dataHora,
              transacaoId: _transacaoId,
              removerVinculo: _transacaoId == null,
              ativo: true, // salvar uma edição reativa o lembrete
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_editando ? 'Editar lembrete' : 'Novo lembrete'),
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
                  controller: _tituloController,
                  rotulo: 'Título',
                  dica: 'Ex.: Pagar a conta de luz',
                  maxLength: 60,
                  validator: (v) =>
                      Validadores.obrigatorio(v, campo: 'O título') ??
                      Validadores.tamanho(
                        v,
                        minimo: 2,
                        maximo: 60,
                        campo: 'O título',
                      ),
                ),
                const SizedBox(height: Constantes.espacamentoPequeno),
                CampoTextoValidado(
                  controller: _dataController,
                  rotulo: 'Data',
                  icone: Icons.calendar_today,
                  readOnly: true,
                  onTap: _escolherData,
                  validator: Validadores.dataValida,
                ),
                const SizedBox(height: Constantes.espacamentoMedio),
                CampoTextoValidado(
                  controller: _horaController,
                  rotulo: 'Hora',
                  icone: Icons.access_time,
                  readOnly: true,
                  onTap: _escolherHora,
                  validator: _validarFuturo,
                ),
                const SizedBox(height: Constantes.espacamentoMedio),
                DropdownButtonFormField<String?>(
                  initialValue: _transacaoId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Transação vinculada (opcional)',
                    prefixIcon: Icon(Icons.link),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Nenhuma'),
                    ),
                    for (final t in widget.transacoes)
                      DropdownMenuItem<String?>(
                        value: t.id,
                        child: Text(
                          '${t.descricao} (${Formatadores.data(t.data)})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (id) => setState(() => _transacaoId = id),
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
