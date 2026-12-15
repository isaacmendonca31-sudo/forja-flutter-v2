import 'package:flutter/services.dart';

/// Vibração direta pelo Vibrator do Android (canal nativo no MainActivity).
///
/// O HapticFeedback do Flutter passa pelo "feedback ao toque" do sistema:
/// se ele estiver desligado ou no mínimo no aparelho, os pulsos somem sem
/// erro nenhum. Chamando o Vibrator direto, com amplitude máxima, o pulso
/// sai do mesmo jeito — é o que o fim do descanso precisa pra ser sentido
/// com o celular no bolso. Se o canal não existir (outra plataforma),
/// cai pro HapticFeedback comum.
class ForjaHaptics {
  static const _channel = MethodChannel('forja/haptics');

  /// Padrão de notificação importante: três pulsos longos em amplitude
  /// máxima. Fim do descanso e treino finalizado.
  static Future<void> forte() async {
    try {
      await _channel.invokeMethod('vibrar', {
        'tempos': [0, 400, 150, 400, 150, 650],
        'amplitudes': [0, 255, 0, 255, 0, 255],
      });
    } on MissingPluginException {
      await HapticFeedback.vibrate();
    } on PlatformException {
      await HapticFeedback.vibrate();
    }
  }

  /// Agenda a notificação de fim de descanso pro instante [fim], pra
  /// vibrar mesmo com o app fechado ou a tela bloqueada.
  static Future<void> agendarDescanso(DateTime fim) async {
    try {
      await _channel.invokeMethod('agendarDescanso', {
        'quando': fim.millisecondsSinceEpoch,
      });
    } on MissingPluginException {
      // Sem canal nativo, fica só a vibração em primeiro plano.
    } on PlatformException {
      // Idem.
    }
  }

  static Future<void> cancelarDescanso() async {
    try {
      await _channel.invokeMethod('cancelarDescanso');
    } on MissingPluginException {
      // Idem.
    } on PlatformException {
      // Idem.
    }
  }

  /// Um pulso curto e firme: série concluída.
  static Future<void> serie() async {
    try {
      await _channel.invokeMethod('vibrar', {
        'tempos': [0, 90],
        'amplitudes': [0, 255],
      });
    } on MissingPluginException {
      await HapticFeedback.heavyImpact();
    } on PlatformException {
      await HapticFeedback.heavyImpact();
    }
  }

  /// Fim do descanso segundo o sistema: 0 se foi pulado pela notificação.
  static Future<int> fimDescanso() async {
    try {
      final fim = await _channel.invokeMethod<int>('fimDescanso');
      return fim ?? 0;
    } catch (_) {
      return -1;
    }
  }
}
