import 'dart:math';

import '../models/lembrete.dart';
import '../utils/constantes.dart';
import '../utils/formatadores.dart';
import 'armazenamento_service.dart';
import 'notificacao_service.dart';

/// CRUD de lembretes, mantendo as notificações agendadas em sincronia.
///
/// Regras:
/// - criar ou ativar agenda; editar reagenda; desativar ou excluir cancela;
/// - lembrete com data passada é salvo, mas não é agendado;
/// - se o agendamento falhar, nada é salvo e o erro é propagado.
class LembreteService {
  LembreteService(this._armazenamento, this._notificacoes, {Random? aleatorio})
      : _aleatorio = aleatorio ?? Random();

  final ArmazenamentoService _armazenamento;
  final NotificacaoService _notificacoes;
  final Random _aleatorio;

  /// Maior id aceito pelo Android (inteiro de 32 bits com sinal).
  static const int _maiorIdNotificacao = 0x7FFFFFFF;

  /// Indica se o lembrete deve ter uma notificação agendada.
  static bool deveAgendar(Lembrete lembrete) =>
      lembrete.ativo && lembrete.dataHora.isAfter(DateTime.now());

  Future<List<Lembrete>> listar() async {
    final mapas = await _armazenamento.lerLista(Constantes.chaveLembretes);
    final lembretes = mapas.map(Lembrete.fromMap).toList();
    lembretes.sort((a, b) => a.dataHora.compareTo(b.dataHora));
    return lembretes;
  }

  Future<Lembrete?> buscarPorId(String id) async {
    final todos = await listar();
    for (final l in todos) {
      if (l.id == id) return l;
    }
    return null;
  }

  Future<Lembrete> criar(Lembrete lembrete) async {
    final todos = await listar();
    final novo = lembrete.copyWith(
      id: _gerarId(),
      notificacaoId: _gerarNotificacaoId(todos),
    );

    await _agendarSeNecessario(novo);
    try {
      todos.add(novo);
      await _salvar(todos);
    } catch (_) {
      await _notificacoes.cancelar(novo.notificacaoId);
      rethrow;
    }
    return novo;
  }

  Future<void> atualizar(Lembrete lembrete) async {
    final todos = await listar();
    final indice = todos.indexWhere((l) => l.id == lembrete.id);
    if (indice == -1) {
      throw StateError('Lembrete não encontrado');
    }
    final anterior = todos[indice];
    // O id da notificação pertence ao lembrete e não muda na edição.
    final atualizado = lembrete.copyWith(notificacaoId: anterior.notificacaoId);

    await _notificacoes.cancelar(anterior.notificacaoId);
    try {
      await _agendarSeNecessario(atualizado);
      todos[indice] = atualizado;
      await _salvar(todos);
    } catch (_) {
      // Tenta restaurar o agendamento anterior antes de propagar o erro.
      await _cancelarEReagendar(anterior);
      rethrow;
    }
  }

  Future<void> alternarAtivo(String id, bool ativo) async {
    final lembrete = await buscarPorId(id);
    if (lembrete == null) {
      throw StateError('Lembrete não encontrado');
    }
    await atualizar(lembrete.copyWith(ativo: ativo));
  }

  Future<void> excluir(String id) async {
    final todos = await listar();
    final indice = todos.indexWhere((l) => l.id == id);
    if (indice == -1) {
      throw StateError('Lembrete não encontrado');
    }
    final removido = todos.removeAt(indice);
    await _notificacoes.cancelar(removido.notificacaoId);
    await _salvar(todos);
  }

  Future<void> _agendarSeNecessario(Lembrete lembrete) async {
    if (!deveAgendar(lembrete)) return;
    await _notificacoes.agendar(
      id: lembrete.notificacaoId,
      titulo: lembrete.titulo,
      corpo: 'Lembrete de ${Formatadores.dataHora(lembrete.dataHora)}',
      dataHora: lembrete.dataHora,
    );
  }

  Future<void> _cancelarEReagendar(Lembrete lembrete) async {
    try {
      await _notificacoes.cancelar(lembrete.notificacaoId);
      await _agendarSeNecessario(lembrete);
    } catch (_) {
      // Melhor esforço: o erro original é o que importa para a tela.
    }
  }

  int _gerarNotificacaoId(List<Lembrete> existentes) {
    final usados = existentes.map((l) => l.notificacaoId).toSet()
      ..add(Constantes.idNotificacaoTeste);
    int candidato;
    do {
      candidato = _aleatorio.nextInt(_maiorIdNotificacao) + 1;
    } while (usados.contains(candidato));
    return candidato;
  }

  Future<void> _salvar(List<Lembrete> lembretes) => _armazenamento.gravarLista(
        Constantes.chaveLembretes,
        lembretes.map((l) => l.toMap()).toList(),
      );

  String _gerarId() => DateTime.now().microsecondsSinceEpoch.toString();
}
