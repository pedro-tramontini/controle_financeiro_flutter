import 'dart:math';

import 'package:controle_financeiro/models/categoria.dart';
import 'package:controle_financeiro/models/lembrete.dart';
import 'package:controle_financeiro/models/transacao.dart';
import 'package:controle_financeiro/services/armazenamento_service.dart';
import 'package:controle_financeiro/services/categoria_service.dart';
import 'package:controle_financeiro/services/lembrete_service.dart';
import 'package:controle_financeiro/services/notificacao_service.dart';
import 'package:controle_financeiro/services/transacao_service.dart';
import 'package:controle_financeiro/utils/formatadores.dart';
import 'package:controle_financeiro/utils/validadores.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Substitui o plugin de notificações, registrando o que foi pedido.
class NotificacaoFalsa implements NotificacaoService {
  final Map<int, DateTime> agendadas = {};
  bool falharAoAgendar = false;

  @override
  bool get modoSimulacao => false;

  @override
  Future<void> agendar({
    required int id,
    required String titulo,
    required String corpo,
    required DateTime dataHora,
  }) async {
    if (falharAoAgendar) throw StateError('falha simulada');
    agendadas[id] = dataHora;
  }

  @override
  Future<void> cancelar(int id) async => agendadas.remove(id);

  @override
  Future<void> cancelarTodas() async => agendadas.clear();

  @override
  Future<void> inicializar() async {}

  @override
  Future<void> mostrarAgora({
    int id = 0,
    required String titulo,
    required String corpo,
  }) async {}

  @override
  Future<bool> solicitarPermissao() async => true;
}

Transacao _transacao({
  String descricao = 'Mercado',
  double valor = 100,
  DateTime? data,
  TipoTransacao tipo = TipoTransacao.despesa,
  String categoriaId = 'cat_alimentacao',
  String? observacao,
}) =>
    Transacao(
      id: '',
      descricao: descricao,
      valor: valor,
      data: data ?? DateTime(2026, 5, 10),
      tipo: tipo,
      categoriaId: categoriaId,
      observacao: observacao,
    );

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  late ArmazenamentoService armazenamento;
  late TransacaoService transacoes;
  late CategoriaService categorias;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    armazenamento = ArmazenamentoService();
    transacoes = TransacaoService(armazenamento);
    categorias = CategoriaService(armazenamento, transacoes);
  });

  group('Validadores e formatadores', () {
    test('valorPositivo bloqueia vazio, texto e zero', () {
      expect(Validadores.valorPositivo(''), isNotNull);
      expect(Validadores.valorPositivo('abc'), isNotNull);
      expect(Validadores.valorPositivo('0'), isNotNull);
      expect(Validadores.valorPositivo('-5'), isNotNull);
      expect(Validadores.valorPositivo('1.234,50'), isNull);
    });

    test('paraValor aceita formato brasileiro e ponto decimal', () {
      expect(Formatadores.paraValor('1.234,50'), 1234.5);
      expect(Formatadores.paraValor('12.5'), 12.5);
      expect(Formatadores.paraValor(r'R$ 10,00'), 10);
    });

    test('dataValida rejeita data inexistente', () {
      expect(Validadores.dataValida('31/02/2026'), isNotNull);
      expect(Validadores.dataValida('10/05/2026'), isNull);
      expect(Validadores.dataValida(''), isNotNull);
    });

    test('tamanho respeita mínimo e máximo', () {
      expect(Validadores.tamanho('a', minimo: 2), isNotNull);
      expect(Validadores.tamanho('abc', minimo: 2, maximo: 3), isNull);
      expect(Validadores.tamanho('abcd', maximo: 3), isNotNull);
    });
  });

  group('TransacaoService', () {
    test('CRUD completo persiste os dados', () async {
      final criada = await transacoes.criar(_transacao());
      expect(criada.id, isNotEmpty);
      expect(await transacoes.listar(), hasLength(1));

      await transacoes.atualizar(criada.copyWith(descricao: 'Feira'));
      expect((await transacoes.buscarPorId(criada.id))?.descricao, 'Feira');

      // Uma nova instância lê o que foi gravado.
      final outra = TransacaoService(ArmazenamentoService());
      expect(await outra.listar(), hasLength(1));

      await transacoes.excluir(criada.id);
      expect(await transacoes.listar(), isEmpty);
    });

    test('atualizar e excluir id inexistente lançam StateError', () async {
      expect(
        () => transacoes.atualizar(_transacao().copyWith(id: 'x')),
        throwsStateError,
      );
      expect(() => transacoes.excluir('x'), throwsStateError);
    });

    test('filtrar, pesquisar, ordenar e calcular resumo', () {
      final lista = [
        _transacao(
            descricao: 'Salário',
            valor: 3000,
            tipo: TipoTransacao.receita,
            categoriaId: 'cat_salario',
            data: DateTime(2026, 5, 1)),
        _transacao(
            descricao: 'Aluguel',
            valor: 1200,
            categoriaId: 'cat_moradia',
            data: DateTime(2026, 5, 5)),
        _transacao(
            descricao: 'Mercado',
            valor: 300,
            observacao: 'feira do mês',
            data: DateTime(2026, 5, 31, 18)),
      ];

      expect(TransacaoService.filtrar(lista, tipo: TipoTransacao.despesa),
          hasLength(2));
      expect(TransacaoService.filtrar(lista, categoriaId: 'cat_moradia'),
          hasLength(1));
      // Período inclusivo: o último dia conta inteiro.
      expect(
        TransacaoService.filtrar(lista,
            inicio: DateTime(2026, 5, 5), fim: DateTime(2026, 5, 31)),
        hasLength(2),
      );

      expect(TransacaoService.pesquisar(lista, 'FEIRA').single.descricao,
          'Mercado');

      final porValor = TransacaoService.ordenar(lista,
          criterio: OrdenacaoTransacao.valor, crescente: true);
      expect(porValor.map((t) => t.valor), [300, 1200, 3000]);

      final resumo = TransacaoService.calcularResumo(lista);
      expect(resumo.receitas, 3000);
      expect(resumo.despesas, 1500);
      expect(resumo.saldo, 1500);
    });
  });

  group('CategoriaService', () {
    test('cria as categorias padrão na primeira execução', () async {
      expect(await categorias.listar(), hasLength(8));
    });

    test('não permite nome repetido no mesmo tipo', () async {
      expect(
        () => categorias.criar(const Categoria(
            id: '', nome: 'lazer', tipo: TipoTransacao.despesa, cor: 0)),
        throwsStateError,
      );
      // O mesmo nome em outro tipo é permitido.
      await categorias.criar(const Categoria(
          id: '', nome: 'Lazer', tipo: TipoTransacao.receita, cor: 0));
      expect(await categorias.listar(), hasLength(9));
    });

    test('não exclui categoria em uso', () async {
      await transacoes.criar(_transacao(categoriaId: 'cat_lazer'));
      expect(() => categorias.excluir('cat_lazer'),
          throwsA(isA<CategoriaEmUsoException>()));
      await categorias.excluir('cat_saude');
      expect(await categorias.buscarPorId('cat_saude'), isNull);
    });
  });

  group('LembreteService', () {
    late NotificacaoFalsa notificacoes;
    late LembreteService lembretes;

    Lembrete novo({DateTime? dataHora}) => Lembrete(
          id: '',
          titulo: 'Pagar luz',
          dataHora: dataHora ?? DateTime.now().add(const Duration(hours: 1)),
          notificacaoId: 0,
        );

    setUp(() {
      notificacoes = NotificacaoFalsa();
      lembretes =
          LembreteService(armazenamento, notificacoes, aleatorio: Random(42));
    });

    test('criar agenda com notificacaoId único', () async {
      final a = await lembretes.criar(novo());
      final b = await lembretes.criar(novo());
      expect(a.notificacaoId, isNot(b.notificacaoId));
      expect(a.notificacaoId, inInclusiveRange(1, 0x7FFFFFFF));
      expect(notificacoes.agendadas.keys,
          containsAll([a.notificacaoId, b.notificacaoId]));
    });

    test('data passada é salva, mas não agenda', () async {
      final passado = await lembretes.criar(
          novo(dataHora: DateTime.now().subtract(const Duration(days: 1))));
      expect(await lembretes.listar(), hasLength(1));
      expect(
          notificacoes.agendadas.containsKey(passado.notificacaoId), isFalse);
    });

    test('desativar cancela, ativar reagenda, editar reagenda', () async {
      final l = await lembretes.criar(novo());
      await lembretes.alternarAtivo(l.id, false);
      expect(notificacoes.agendadas, isEmpty);

      await lembretes.alternarAtivo(l.id, true);
      expect(notificacoes.agendadas, contains(l.notificacaoId));

      final novaData = DateTime.now().add(const Duration(days: 2));
      await lembretes.atualizar(l.copyWith(dataHora: novaData));
      expect(notificacoes.agendadas[l.notificacaoId], novaData);
    });

    test('excluir cancela a notificação', () async {
      final l = await lembretes.criar(novo());
      await lembretes.excluir(l.id);
      expect(await lembretes.listar(), isEmpty);
      expect(notificacoes.agendadas, isEmpty);
    });

    test('falha no agendamento é propagada e nada é salvo', () async {
      notificacoes.falharAoAgendar = true;
      await expectLater(lembretes.criar(novo()), throwsStateError);
      expect(await lembretes.listar(), isEmpty);
    });

    test('lista ordenada por data', () async {
      await lembretes
          .criar(novo(dataHora: DateTime.now().add(const Duration(days: 3))));
      await lembretes
          .criar(novo(dataHora: DateTime.now().add(const Duration(days: 1))));
      final lista = await lembretes.listar();
      expect(lista.first.dataHora.isBefore(lista.last.dataHora), isTrue);
    });
  });
}
