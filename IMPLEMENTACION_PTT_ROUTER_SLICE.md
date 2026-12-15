# Actualización acotada — seguridad del enrutamiento PTT

Rama: `feature/dido-live-master-voice-kiosk`.

## Cambio implementado

- `lib/voice/ptt_input.dart`: el enrutador observa el estado de `VoiceManager` y libera su propietario de entrada cuando el manager detiene la transmisión por watchdog o por una invalidación de ciclo de vida. Esto evita que una pulsación cuyo evento de liberación se perdió deje bloqueada la siguiente pulsación deliberada.
- `test/voice/ptt_input_test.dart`: agrega cobertura para expiración del watchdog y salida/regreso a segundo plano; actualiza la limpieza de listeners.

## Alcance y trabajo pendiente

Este commit es un slice de seguridad, **no completa** la solicitud amplia de privacidad, canales, mensajes pendientes, notificaciones configurables ni ecualizador. La documentación existente señala que la integración de `VoiceManager` con UI/WebRTC aún es incremental. Por tanto, este cambio de router no demuestra que la sesión de audio real se libere al bloquear la pantalla.

Queda pendiente conectar de forma verificada los eventos nativos de bloqueo/ciclo de vida, callbacks de WebRTC/foco/conexión, el PTT físico y táctil a un único gestor; completar persistencia/notificaciones de voz; y evaluar/implementar DSP real por ruta, sin simular un ecualizador que no procese el sonido. No se hicieron cambios de Supabase, autenticación, dependencias ni intercom Bluetooth.

## Verificación

Las pruebas añadidas son pruebas automatizadas de Dart, pero no se pudieron ejecutar desde esta sesión: el acceso disponible permite consultar y escribir archivos en GitHub, no ejecutar `flutter test`, `flutter analyze`, Gradle ni pruebas físicas Android. El estado de ejecución debe verificarse en el checkout actualizado antes de considerar validada la protección.
