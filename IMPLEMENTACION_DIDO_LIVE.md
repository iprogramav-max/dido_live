# Dido Live — implementación maestra de voz y kiosco

## Estado de protección

- Rama de trabajo remota: `feature/dido-live-master-voice-kiosk`.
- Base confirmada: `respaldo/dido-live-ptt-integrado` en `8bc13e5d110e1ab1106af9720e46cac47f03a956`.
- Rama feature creada desde el respaldo. `main` y las ramas de respaldo permanecen intactas.
- No se ejecutaron migraciones Supabase ni se cambiaron dependencias.
- El worktree local compartido por el usuario contiene cambios de plugins generados. No se editaron ni limpiaron esos cambios.

## Fase 0 — protección e inventario

### Inventario

- `pubspec.yaml`: Flutter/Dart, `flutter_webrtc`, Supabase, permisos y almacenamiento seguro; no se cambiaron versiones ni dependencias.
- `lib/main.dart`: contiene estado de conexión WebRTC, pista local, señalización, PTT, selección de canales y ciclo de vida de pantalla.
- `android/app/src/main/AndroidManifest.xml`: manifiesta permiso de micrófono, notificaciones y foreground service con tipos `microphone|connectedDevice`.
- `RemoteVoiceService.kt`: notificación persistente y acciones PTT/desconexión; los eventos se envían a la Activity. El servicio no es propietario de la sesión WebRTC.
- `MainActivity.kt` y `VolumePttKeyState.kt`: interceptan volumen arriba cuando la Activity recibe eventos; el umbral anterior es 2500 ms. El código local `AudioRecord`/`AudioTrack` de intercom/calibración está expresamente fuera de alcance.
- Pruebas existentes: `test/widget_test.dart` y `android/app/src/test/kotlin/com/didolive/dido_live/LocalWalkieAudioTest.kt`.
- Existen migraciones de chat/voz y notas; se revisó el archivo de notas de voz, pero no se ejecutó ni alteró ninguna migración.
- iOS incluye descripción de permiso de micrófono; no se encontró integración PushToTalk nativa en los archivos revisados.

### Línea base ejecutada por el usuario

En `C:\Proyectos\dido_live_integracion`, el usuario informó que estaba en `feature/dido-live-master-voice-kiosk` con HEAD `d7637df778168de1f8dc1044e609fd0ee322a431` y remote `https://github.com/iprogramav-max/dido_live.git`.

Resultados reportados en ese commit:

- `flutter analyze`: **sin issues**.
- `flutter test`: **00:09 +9, todas las pruebas pasaron**.
- `flutter build apk --debug`: **APK generado correctamente** en `build\app\outputs\flutter-apk\app-debug.apk`.
- Avisos no bloqueantes: 34 dependencias tienen versiones más recientes fuera de las restricciones existentes; Flutter avisó sobre plugins que aplican Kotlin Gradle Plugin. No se actualizaron dependencias.
- Después de la compilación, Git reportó cambios en registrantes/plugins generados de Linux/macOS/Windows. Se preservan; no forman parte del cambio funcional ni deben descartarse automáticamente.

La prueba reportada posteriormente tras sincronizar el commit `0c6e79f` fue `flutter test`: **00:11 +16, todas las pruebas pasaron**. Aún se necesita `flutter analyze`, APK debug y Gradle tests con los cambios de Fase 1 para verificar el estado completo.

## Fase 1 — Voice Manager y seguridad

### Slice 1 publicado: núcleo de estado

Commit: `0c6e79f4884255394cda585cb00c72dde073c7dc`.

- `lib/voice/voice_manager.dart`: coordinador de estado para canal seleccionado, conexión, modo de recepción, disponibilidad de recepción, modo intercom local, primer plano y PTT. Incluye guardas de inicio, liberación idempotente y watchdog de duración máxima.
- `lib/voice/ptt_input.dart`: tipos de fuente PTT inicialmente definidos.
- `test/voice/voice_manager_test.dart`: pruebas de precondiciones, inicio repetido, liberación, cambio de canal, intercom, background, timeout y dispose.

**Límite deliberado:** todavía no conecta Voice Manager a la UI o a `RTCPeerConnection`. El estado WebRTC permanece temporalmente en `WalkieTalkieScreen`; no afirmar que la sesión ya está desacoplada de la pantalla.

### Slice 2 publicado: enrutamiento PTT

- `PttInputRouter` dirige fuentes disponibles a un único `VoiceManager`, permite un solo dueño de transmisión y hace que un UP/cancelación de una fuente no libere otra fuente activa.
- `releaseAll()` permite una liberación idempotente desde rutas de cancelación/lifecycle cuando se integre.
- `test/voice/ptt_input_test.dart` cubre dueño único, UP obsoleto, rechazo de inicio y liberación global.

**Umbral nativo de volumen:** permanece en 2500 ms en `MainActivity.kt` y `VolumePttKeyState.kt`. El ajuste a 2200 ms queda pendiente como cambio separado, junto con pruebas Kotlin. No afirmar que PTT por volumen ya opera a 2.2 segundos.

### Siguiente integración

1. El usuario debe ejecutar `flutter test`, `flutter analyze`, `flutter build apk --debug` y `gradlew.bat testDebugUnitTest` en el checkout actualizado, informando también `git status --porcelain=v1 --branch`.
2. Para ajustar el temporizador nativo, editar exclusivamente la constante del PTT remoto y `VolumePttKeyState`; actualizar/añadir una prueba Kotlin independiente del intercom local. No tocar las rutas nativas de `AudioRecord`/`AudioTrack`.
3. Migrar después, en pasos pequeños, el cableado de UI/voz al manager. Preservar selección de canales, notas de voz, chat y comportamiento actual; validar cada paso antes de mover a otro.

## Fases posteriores

- Fase 1 — integración restante: migrar de forma incremental posesión de transporte WebRTC, selección de canal, fuentes PTT, ciclo de vida e interrupciones. Mantener el intercom Bluetooth local sin cambios.
- Fase 2: privacidad y mensajes de voz canónicos; inspeccionar tablas, buckets y RLS antes de cualquier propuesta de esquema. No migrar sin autorización separada.
- Fase 3: segundo plano y notificaciones conforme a permisos y restricciones Android.
- Fase 4: perfiles personal/dedicado/tableta y diagnóstico real de capacidades.
- Fase 5: Dido Kiosk/DPC separado del motor de voz, solo en equipo de laboratorio debidamente aprovisionado.
- Fase 6: mediciones de volumen antes de cambiar DSP.
- Fase 7: evaluar PushToTalk nativo de iPadOS por separado.

## Reglas de publicación

- Trabajar únicamente en `feature/dido-live-master-voice-kiosk`.
- Publicar únicamente a esa rama, nunca a `main`.
- No eliminar ni sobrescribir respaldos.
- Hacer commits por slices/fases tras las pruebas disponibles y documentar resultados.
- Detener cualquier trabajo que requiera migraciones, cambios de credenciales/políticas o alteraciones del intercom Bluetooth local hasta autorización específica.
