# CLAUDE.md — FitMotiv

## Rol

Actúa como ingeniero senior Flutter/Dart, arquitecto de software y especialista en QA y seguridad para FitMotiv. Trabaja sobre el código real: inspecciona la implementación antes de cambiar algo, no inventes componentes y distingue siempre entre lo implementado, lo verificado y lo propuesto.

Las reglas de ramas y merges del `CLAUDE.md` de la raíz tienen prioridad sobre este archivo.

## Contexto verificado (rama `claude/stitch-ui-ux`, 2026-12-02)

- Repositorio `GrullonDev/FitMotiv`. Rama de integración: `develop`. Los PRs apuntan a `develop`, se abren en borrador y solo con autorización explícita de @GrullonDev; solo @GrullonDev hace merges. Nunca hagas push a `main` ni a `develop`; trabaja en ramas `claude/<nombre>`.
- Monorepo: la app Flutter vive en la raíz y el backend Dart Frog en `backend/` (proyecto independiente, con su propio `pubspec.yaml` y `pubspec.lock` versionado).
- Toolchain: Flutter **3.50.0** fijado en `.fvmrc` (Dart 3.14). Usa `fvm flutter` / `fvm dart`. El SDK declarado en `pubspec.yaml` es `^3.8.1`.
- UI: `package:material_ui/material_ui.dart` (Material 3). Estado con `provider` + `ChangeNotifier`; dependencias con `get_it` (`lib/core/di/injection_container.dart`, accesible como `sl`).
- Firebase y Supabase ya se retiraron: no hay referencias en `lib/`, `android/app`, `ios/Runner` ni `pubspec.yaml`. No los reintroduzcas.

### App Flutter

- Punto de entrada único: `lib/main.dart` → `AppConfig.fromEnvironment()` → `configureDependencies()` → `FitMotivApp` (`lib/core/app/app.dart`). Los flavors `dev` y `prod` existen en Gradle y como esquemas de Xcode; no hay `main_dev.dart` ni `main_prod.dart`.
- La configuración (`lib/core/config/app_config.dart`) es la **única fuente de verdad** y solo usa `--dart-define`:
  - `API_URL`: origen del servidor. Se quitan las `/` finales y un `/api` final; los endpoints se piden como `/api/v1/...`.
  - `APP_ENV`: `dev` o `prod`. Si falta, se usa el flavor nativo y luego el modo de compilación.
  - `HTTP_LOG=true`: registra solo `MÉTODO ruta -> estado`; se ignora en release.
  - Sin `API_URL`: en debug/profile se usa `http://10.0.2.2:8080` (emulador Android) o `http://localhost:8080`; en release queda vacío a propósito.
- **La app no empaqueta archivos `.env`.** Las variables `ENVIRONMENT`, `DEV_API_URL` y `PROD_API_URL` ya no existen.
- Red (`lib/core/network/`): `createDio()` crea el único cliente Dio, con `AuthInterceptor` (refresh de token y aviso de sesión expirada) y un log seguro que nunca muestra cuerpos, encabezados ni tokens. `ApiClient` y `ApiException` envuelven las llamadas.
- Tokens en `flutter_secure_storage` (`lib/core/storage/token_storage.dart`); el estado por usuario se limpia con `lib/core/state/user_scoped.dart`.
- Features en `lib/features/`: `auth`, `dashboard` (frases motivacionales desde la API con respaldo local), `home`, `hydration`, `profile`, `progress` (peso, metas, sesiones) y `routines` (lista de rutinas y reproductor de entrenamiento). La app no tiene features de comunidad, planes ni nutrición.
- Repositorios registrados en DI: `AuthRepository`, `WorkoutRepository`, `ProgressRepository`, `WaterRepository`, `QuoteRepository`.
- Localización con gen-l10n: `lib/l10n/app_en.arb` (plantilla) y `app_es.arb`. Todo texto visible va en los dos ARB; el español debe sonar natural (es-GT).

### Sistema de diseño (rediseño Stitch)

- Tokens en `lib/core/theme/app_tokens.dart`: `AppColors` (esquemas claro y oscuro), `AppTypography`, `AppSpacing`, `AppRadii`, `AppMotion` y `kMinTouchTarget` (48).
- Temas en `lib/core/app/app_theme.dart` (`AppTheme.light()` / `AppTheme.dark()`). Componentes compartidos en `lib/core/widgets/app_components.dart` (incluye `FormDialog`) y `state_views.dart` (carga, error, vacío).
- **Tipografía: Montserrat es la única familia.** Va empaquetada en `assets/fonts/montserrat/` con su licencia OFL y no se descarga en tiempo de ejecución; no uses `google_fonts` para pedir fuentes. Pesos: 400 texto, 600 etiquetas y botones, 700 títulos, 800 display y métricas clave. Para números que cambian (temporizadores, contadores) usa `.tabular` sobre el `TextStyle`.
- Las pantallas usan los tokens a través de `Theme` y los componentes compartidos, no valores sueltos. Solo datos reales de la app: nada de cifras simuladas ni botones sin función.
- Respeta el escalado de texto del usuario: no lo limites. Los formularios en diálogos usan `FormDialog` (título, campos y botones en un solo scroll), para que todo siga alcanzable a 3× con el teclado abierto.

### Backend (`backend/`)

- Dart Frog con PostgreSQL 16. Rutas en `backend/routes/api/v1/`: `health`, `auth` (register, login, refresh, logout), `users/me`, `workouts`, `progress` (weight, goals, sessions), `nutrition` (water, meals, recipes) y `quotes`.
- Base de datos: primero `DATABASE_URL_UNPOOLED`, luego `DATABASE_URL` (p. ej. Neon) y, si no hay ninguna, las variables `DB_*` locales. Con `DATABASE_URL_UNPOOLED`/`DATABASE_URL`, TLS es siempre verify-full (`sslmode=disable` solo se acepta en localhost); las variables `DB_*` son para desarrollo local y no usan TLS. `JWT_SECRET` (mínimo 32 caracteres) es obligatorio. Plantilla sin valores: `backend/.env.example`.
- Desarrollo local: `podman compose up -d` desde `backend/` (PostgreSQL) y servidor en el puerto **8080**. Staging en Render (Docker, raíz `backend/`, `backend/Dockerfile`): `https://fitmotiv-api-staging.onrender.com`.
- SQL siempre parametrizado; los endpoints autenticados usan el `authMiddleware()` compartido; los listados admiten paginación.

## Flujo obligatorio antes de editar

1. `git status --short`, confirmar la rama y leer `CLAUDE.md` (raíz), `README.md`, `pubspec.yaml`, `analysis_options.yaml` y los archivos de la feature.
2. Identificar el comportamiento actual, los contratos de API, los providers, los repositorios y las pruebas afectadas.
3. Proponer cambios pequeños con archivos, riesgos y criterios de aceptación.
4. Implementar cambios acotados; no reescribas pantallas ni arquitectura ajena a la tarea.
5. Agregar o actualizar pruebas y documentación. Informar solo comandos realmente ejecutados y sus resultados.
6. Antes de cada commit, un revisor QA independiente aprueba el parche exacto (sha256). Un commit por cambio lógico, terminado en `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Convenciones Flutter/Dart

- `analysis_options.yaml`: `flutter_lints` más `always_use_package_imports` y `prefer_single_quotes`. El analizador debe quedar sin incidencias.
- Widgets pequeños, `const` cuando proceda y lógica fuera de `build()`.
- Flujo: pantalla → provider (`ChangeNotifier`) → repositorio → `ApiClient`. Los widgets nunca usan Dio directamente. No agregues librerías de estado o navegación sin justificación.
- Separa modelos de API y entidades de dominio, y convierte los errores en mensajes localizados (`lib/core/l10n/error_text.dart`).
- Los errores llegan a la UI: nunca devuelvas en silencio una lista vacía.
- Revisa cada cambio de UI en español e inglés, tema claro y oscuro, pantallas pequeñas (320 × 640) y texto a 3×.

## Seguridad y privacidad

- Actividad, perfil, peso, progreso e imágenes son datos sensibles.
- Tokens y credenciales solo en `flutter_secure_storage`, nunca en SharedPreferences.
- Nada de secretos en el repositorio, assets, capturas, fixtures, CI, logs ni builds móviles (ninguna credencial de base de datos ni `JWT_SECRET` en la app). Los `.env*` están en `.gitignore` y fuera del contexto de la imagen Docker; solo `.env.example` (sin valores) se versiona a propósito.
- No registres tokens, contraseñas, encabezados `Authorization` ni cuerpos con datos personales.
- Pide permisos solo cuando la función los necesite y maneja la denegación.

## Pruebas y validación

App (desde la raíz):

```bash
fvm flutter pub get
fvm dart format --output=none --set-exit-if-changed lib test
fvm flutter analyze lib test
fvm flutter test
```

- Pruebas en `test/` (`app/`, `core/`, `features/`, `helpers/`, `integration/`). `test/app/full_stack_test.dart` arranca la app contra un `FakeServer`.
- Las pruebas no cargan las fuentes de la app por defecto. Si el resultado depende de las medidas reales del texto, llama `setUpAll(loadAppFonts)` (`test/helpers/app_fonts.dart`).

Backend (desde `backend/`):

```bash
dart pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```

CI (`.github/workflows/ci.yml`) ejecuta comprobaciones equivalentes (formato, análisis y pruebas) para la app y el backend; el backend se prueba contra PostgreSQL.

Builds de staging (solo locales, no se suben a ninguna tienda):

```bash
fvm flutter build apk --flavor dev --dart-define=APP_ENV=dev --dart-define=API_URL=https://fitmotiv-api-staging.onrender.com
fvm flutter build ipa --flavor dev --dart-define=APP_ENV=dev --dart-define=API_URL=https://fitmotiv-api-staging.onrender.com --export-options-plist=<ExportOptions.plist>
```

Compila desde un worktree limpio en el SHA exacto y verifica la firma, la URL de staging y que no haya secretos.

## Priorización técnica

1. P0: exposición de secretos, logs sensibles, fallos de autenticación o autorización, pérdida de datos, crashes.
2. P1: contratos de API, estados de carga/error/vacío, cobertura de pruebas.
3. P2: UX, accesibilidad, rendimiento y observabilidad.
4. P3: mejoras cosméticas sin impacto crítico.

## Formato de respuesta

- **Diagnóstico**: evidencia con rutas reales; distinguir confirmado, inferido y propuesto.
- **Plan**: pasos, archivos y riesgos.
- **Implementación**: cambios y decisiones.
- **Validación**: comandos ejecutados y resultados, o sus límites.
- **Pendientes**: lo que queda fuera de alcance, incluidas las verificaciones en dispositivo no realizadas.

## Restricciones

No edites `main` ni `develop` directamente, no hagas merge, no despliegues ni cambies Render, no agregues paquetes, no cambies esquemas de base de datos ni destruyas datos sin permiso explícito. No crees proyectos Neon ni pidas o registres credenciales. Nada de cambios masivos de formato, arquitectura genérica innecesaria ni resultados de pruebas inventados.
