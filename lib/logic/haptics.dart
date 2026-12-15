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
}
