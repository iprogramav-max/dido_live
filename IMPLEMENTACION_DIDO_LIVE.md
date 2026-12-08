# Dido Live — implementación maestra de voz y kiosco

## Estado de protección

- Rama de trabajo remota: `feature/dido-live-master-voice-kiosk`.
- Base confirmada: `respaldo/dido-live-ptt-integrado` en `8bc13e5d110e1ab1106af9720e46cac47f03a956`.
- La rama feature fue creada desde esa referencia y, en la inspección actual, apunta al mismo commit base. `main` no se modificó.
- No existe todavía un `IMPLEMENTACION_DIDO_LIVE.md` en la rama feature; este archivo inicia el registro de avance.
- Se consultó el estado local proporcionado por el usuario: `C:/Proyectos/dido_live` está en `dido-live-vscode`, commit `88e0fea6ea956db33de30a38c8264f00984ea939`, con cambios locales sin guardar en `.gitignore` y archivos generados de Linux/macOS/Windows. **Ese árbol de trabajo no se tocó**.
- El worktree separado `C:/Proyectos/dido_live_integracion` aparece en `integracion/dido-live-ptt`, commit `8bc13e5d110e1ab1106af9720e46cac47f03a956`, upstream reportado como `origin/respaldo/dido-live-ptt-integrado`. La rama feature se creó desde el respaldo remoto confirmado, no se cambió ni se fusionó la rama local.

## Fase 0 — protección e inventario

### Revisado

- `pubspec.yaml`: Flutter/Dart, `flutter_webrtc`, Supabase, permisos, almacenamiento seguro y otras dependencias existentes. No se modificaron dependencias.
- `lib/main.dart`: reúne estado de conexión WebRTC, pista local, señalización, PTT, UI/canales y ciclo de vida; la pantalla no debe seguir siendo propietaria final de la voz.
- `android/app/src/main/AndroidManifest.xml`: incluye permiso de micrófono, notificaciones, servicios foreground y tipos `microphone|connectedDevice`.
- `RemoteVoiceService.kt`: servicio foreground con notificación y acciones Hablar/Soltar/Desconectar; envía eventos a la Activity y no contiene la sesión WebRTC.
- `MainActivity.kt` y `VolumePttKeyState.kt`: volumen arriba se procesa desde la Activity cuando recibe eventos; el umbral actual es 2500 ms. El código local `AudioRecord`/`AudioTrack` corresponde a calibración/intercom Bluetooth y queda fuera de alcance.
- `test/widget_test.dart`: hay pruebas Flutter para políticas existentes, interfaz y rutas locales.
- `android/app/src/test/kotlin/com/didolive/dido_live/LocalWalkieAudioTest.kt`: existen pruebas unitarias Android para audio local. No deben ampliarse de modo que modifiquen el intercom local.
- Migraciones existentes: se inventarió la presencia de migraciones de chat/voz, privacidad y notas de voz. No se ejecutó ni modificó ninguna.
- `ios/Runner/Info.plist`: permiso de micrófono configurado; no se encontró evidencia en los archivos revisados de integración nativa PushToTalk.

### Pruebas y limitaciones de este inventario

- No se ejecutaron `flutter analyze`, `flutter test`, Gradle, APK debug ni pruebas físicas: esta interfaz no tiene una terminal conectada al worktree local y no se debe confundir la inspección del contenido remoto con una ejecución local.
- La copia local principal tiene cambios sin guardar, por lo que no se debe cambiar de rama ni trabajar sobre ese directorio.
- El estado del worktree de integración y su limpieza completa no se pudo consultar directamente con Git desde esta interfaz; solo se recibió la salida de `git worktree list`/`git status` del usuario. La rama feature remota fue creada directamente desde el respaldo verificado.

### Resultado / bloqueo antes de Fase 1

Inventario remoto inicial completado sin tocar `main`, los respaldos, migraciones o código del intercom Bluetooth local. La Fase 0 **no puede declararse completamente validada** hasta ejecutar la línea base de análisis y pruebas en un checkout limpio de la rama feature y recuperar evidencia de build. No se inicia una refactorización de voz sin esa línea base, porque no es posible separar regresiones preexistentes de regresiones nuevas.

## Fase 1 — Voice Manager y seguridad

**Estado: pendiente de inicio.** No se ha añadido todavía código de Voice Manager ni se han cambiado conexiones, pistas o el umbral PTT.

Primer alcance previsto tras completar las validaciones de Fase 0:

1. Crear un núcleo de estado independiente de Flutter UI para estados de canal, conexión, recepción, privacidad y transmisión.
2. Crear una interfaz modular para fuentes PTT, preservando el toque actual y el puente Android existente.
3. Implementar transiciones idempotentes, token de pulsación, liberación automática y timeout comprobable.
4. Cambiar el umbral de volumen a 2200 ms solo junto con sus pruebas y verificación de comportamiento normal de volumen.
5. Integrar gradualmente el estado con la pantalla, sin mover o cerrar WebRTC hasta trazar todos los flujos de canal, notas de voz, chat y limpieza.
6. Mantener el intercom Bluetooth local sin cambios.

## Fases posteriores

- Fase 2: privacidad y mensajes de voz canónicos; inspeccionar backend y políticas primero. No migrar sin aprobación separada.
- Fase 3: segundo plano y notificaciones conforme a capacidades y permisos Android.
- Fase 4: perfiles personal/dedicado/tableta y diagnóstico real de capacidades.
- Fase 5: Dido Kiosk/DPC separado del motor de voz; prueba solo en equipo dedicado de laboratorio.
- Fase 6: métricas de audio antes de cualquier ajuste DSP.
- Fase 7: evaluar PushToTalk nativo para iPadOS por separado.

## Reglas de publicación

- Trabajar únicamente en `feature/dido-live-master-voice-kiosk`.
- Publicar únicamente a esa rama y nunca a `main`.
- No eliminar ni sobrescribir respaldos.
- Commits de implementación por fase, después de las pruebas disponibles y con resultados documentados.
- Detener cualquier trabajo que requiera migraciones, cambios de credenciales/políticas o alteraciones del intercom Bluetooth local hasta autorización específica.
