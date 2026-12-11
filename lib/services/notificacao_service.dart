import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_dados;
import 'package:timezone/timezone.dart' as tz;

import '../utils/constantes.dart';

/// Único ponto do app que conhece o pacote `flutter_local_notifications`.
///
/// Fora do Android (Flutter Web, desktop) fica em **modo simulação**:
/// nenhum método acessa o plugin, então o app abre sem erro no Chrome.
/// É um singleton para que a inicialização feita no `main` valha para as telas.
class NotificacaoService {
  NotificacaoService._();

  static final NotificacaoService _instancia = NotificacaoService._();

  factory NotificacaoService() => _instancia;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _inicializado = false;

  /// `true` quando a plataforma não suporta notificações locais.
  bool get modoSimulacao =>
      kIsWeb || defaultTargetPlatform != TargetPlatform.android;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  NotificationDetails get _detalhes => const NotificationDetails(
        android: AndroidNotificationDetails(
          Constantes.canalNotificacaoId,
          Constantes.canalNotificacaoNome,
          channelDescription: Constantes.canalNotificacaoDescricao,
          importance: Importance.high,
          priority: Priority.high,
        ),
      );

  /// Inicializa o plugin, os fusos horários e o canal de notificação.
  Future<void> inicializar() async {
    if (modoSimulacao || _inicializado) return;

    tz_dados.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(Constantes.fusoHorarioPadrao));

    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );

    await _android?.createNotificationChannel(
      const AndroidNotificationChannel(
        Constantes.canalNotificacaoId,
        Constantes.canalNotificacaoNome,
        description: Constantes.canalNotificacaoDescricao,
        importance: Importance.high,
      ),
    );
    _inicializado = true;
  }

  /// Pede a permissão `POST_NOTIFICATIONS` (Android 13+) e, se o sistema
  /// ainda não permitir, a de alarme exato.
  /// Retorna `true` se as notificações estiverem liberadas.
  Future<bool> solicitarPermissao() async {
    if (modoSimulacao) return false;
    await inicializar();
    final android = _android;
    if (android == null) return false;

    final notificacoes =
        await android.requestNotificationsPermission() ?? false;
    final exato = await android.canScheduleExactNotifications() ?? false;
    if (!exato) {
      await android.requestExactAlarmsPermission();
    }
    return notificacoes;
  }

  /// Agenda uma notificação. Recusa datas que não estejam no futuro.
  Future<void> agendar({
    required int id,
    required String titulo,
    required String corpo,
    required DateTime dataHora,
  }) async {
    if (!dataHora.isAfter(DateTime.now())) {
      throw StateError('Não é possível agendar um lembrete no passado.');
    }
    if (modoSimulacao) return;
    await inicializar();

    // Sem permissão de alarme exato, agenda em modo inexato
    // (o Android pode atrasar alguns minutos) em vez de falhar.
    final exato = await _android?.canScheduleExactNotifications() ?? false;

    await _plugin.zonedSchedule(
      id,
      titulo,
      corpo,
      // O instante é preservado: só a representação muda de fuso.
      tz.TZDateTime.from(dataHora, tz.local),
      _detalhes,
      // Obrigatório na v17 do plugin (removido nas versões mais novas).
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      androidScheduleMode: exato
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> cancelar(int id) async {
    if (modoSimulacao) return;
    await inicializar();
    await _plugin.cancel(id);
  }

  Future<void> cancelarTodas() async {
    if (modoSimulacao) return;
    await inicializar();
    await _plugin.cancelAll();
  }

  /// Modo de teste imediato: mostra uma notificação na hora.
  Future<void> mostrarAgora({
    int id = Constantes.idNotificacaoTeste,
    required String titulo,
    required String corpo,
  }) async {
    if (modoSimulacao) return;
    await inicializar();
    await _plugin.show(id, titulo, corpo, _detalhes);
  }
}
