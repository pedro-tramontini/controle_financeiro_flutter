import 'package:flutter/material.dart';

import '../models/categoria.dart';
import '../models/transacao.dart';
import '../services/transacao_service.dart' show OrdenacaoTransacao;
import '../utils/constantes.dart';
import '../utils/formatadores.dart';

/// Barra de pesquisa, filtros e ordenação da lista de transações.
///
/// Não guarda o estado dos filtros: recebe os valores atuais e avisa as
/// mudanças por callbacks. O único estado próprio é o controller da pesquisa.
class FiltroBarra extends StatefulWidget {
  const FiltroBarra({
    super.key,
    required this.categorias,
    required this.tipo,
    required this.categoriaId,
    required this.periodo,
    required this.criterio,
    required this.crescente,
    required this.onPesquisaAlterada,
    required this.onTipoAlterado,
    required this.onCategoriaAlterada,
    required this.onPeriodoAlterado,
    required this.onOrdenacaoAlterada,
    this.textoInicial = '',
  });

  final List<Categoria> categorias;
  final TipoTransacao? tipo;
  final String? categoriaId;
  final DateTimeRange? periodo;
  final OrdenacaoTransacao criterio;
  final bool crescente;

  /// Texto que a pesquisa exibe ao ser criada (preserva a busca ao recarregar).
  final String textoInicial;

  final ValueChanged<String> onPesquisaAlterada;
  final ValueChanged<TipoTransacao?> onTipoAlterado;
  final ValueChanged<String?> onCategoriaAlterada;
  final ValueChanged<DateTimeRange?> onPeriodoAlterado;
  final void Function(OrdenacaoTransacao criterio, bool crescente)
      onOrdenacaoAlterada;

  @override
  State<FiltroBarra> createState() => _FiltroBarraState();
}

class _FiltroBarraState extends State<FiltroBarra> {
  late final _pesquisaController =
      TextEditingController(text: widget.textoInicial);

  @override
  void dispose() {
    _pesquisaController.dispose();
    super.dispose();
  }

  List<Categoria> get _categoriasVisiveis => widget.tipo == null
      ? widget.categorias
      : widget.categorias.where((c) => c.tipo == widget.tipo).toList();

  Future<void> _escolherPeriodo() async {
    final agora = DateTime.now();
    final escolhido = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(agora.year + 5, 12, 31),
      initialDateRange: widget.periodo,
      helpText: 'Selecione o período',
      saveText: 'Aplicar',
    );
    if (!mounted || escolhido == null) return;
    widget.onPeriodoAlterado(escolhido);
  }

  void _limparPesquisa() {
    _pesquisaController.clear();
    widget.onPesquisaAlterada('');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Se a categoria selecionada não pertence às categorias visíveis,
    // o dropdown mostra "Todas" para não quebrar a asserção de valor.
    final categorias = _categoriasVisiveis;
    final categoriaValida = categorias.any((c) => c.id == widget.categoriaId)
        ? widget.categoriaId
        : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Constantes.espacamentoMedio,
        Constantes.espacamentoMedio,
        Constantes.espacamentoMedio,
        Constantes.espacamentoPequeno,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _pesquisaController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Pesquisar',
              hintText: 'Descrição ou observação',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              suffixIcon: _pesquisaController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpar pesquisa',
                      icon: const Icon(Icons.clear),
                      onPressed: _limparPesquisa,
                    ),
            ),
            onChanged: (texto) {
              setState(() {}); // atualiza o botão de limpar
              widget.onPesquisaAlterada(texto);
            },
          ),
          const SizedBox(height: Constantes.espacamentoPequeno),
          Wrap(
            spacing: Constantes.espacamentoPequeno,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: const Text('Todas'),
                selected: widget.tipo == null,
                onSelected: (_) => widget.onTipoAlterado(null),
              ),
              for (final tipo in TipoTransacao.values)
                ChoiceChip(
                  label: Text('${tipo.rotulo}s'),
                  selected: widget.tipo == tipo,
                  onSelected: (_) => widget.onTipoAlterado(tipo),
                ),
            ],
          ),
          const SizedBox(height: Constantes.espacamentoPequeno),
          DropdownButtonFormField<String?>(
            initialValue: categoriaValida,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Categoria',
              prefixIcon: Icon(Icons.label_outline),
              isDense: true,
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Todas as categorias'),
              ),
              for (final c in categorias)
                DropdownMenuItem<String?>(
                  value: c.id,
                  child: Row(
                    children: [
                      CircleAvatar(radius: 6, backgroundColor: Color(c.cor)),
                      const SizedBox(width: Constantes.espacamentoPequeno),
                      Expanded(
                        child: Text(c.nome, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
            ],
            onChanged: widget.onCategoriaAlterada,
          ),
          const SizedBox(height: Constantes.espacamentoPequeno),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<OrdenacaoTransacao>(
                  initialValue: widget.criterio,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Ordenar por',
                    prefixIcon: Icon(Icons.sort),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: OrdenacaoTransacao.data,
                      child: Text('Data'),
                    ),
                    DropdownMenuItem(
                      value: OrdenacaoTransacao.valor,
                      child: Text('Valor'),
                    ),
                  ],
                  onChanged: (criterio) {
                    if (criterio == null) return;
                    widget.onOrdenacaoAlterada(criterio, widget.crescente);
                  },
                ),
              ),
              IconButton(
                tooltip: widget.crescente ? 'Crescente' : 'Decrescente',
                icon: Icon(
                  widget.crescente ? Icons.arrow_upward : Icons.arrow_downward,
                ),
                onPressed: () => widget.onOrdenacaoAlterada(
                  widget.criterio,
                  !widget.crescente,
                ),
              ),
            ],
          ),
          const SizedBox(height: Constantes.espacamentoPequeno),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _escolherPeriodo,
                  icon: const Icon(Icons.date_range),
                  label: Text(
                    widget.periodo == null
                        ? 'Qualquer período'
                        : '${Formatadores.data(widget.periodo!.start)} a '
                            '${Formatadores.data(widget.periodo!.end)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (widget.periodo != null)
                IconButton(
                  tooltip: 'Limpar período',
                  icon: const Icon(Icons.clear),
                  onPressed: () => widget.onPeriodoAlterado(null),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
