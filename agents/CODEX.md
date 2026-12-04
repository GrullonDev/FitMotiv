# codex.md — FitMotiv: guía de implementación para agentes

> **Nota de compatibilidad:** Codex carga automáticamente `AGENTS.md`. Este archivo sirve como guía; para carga automática, copia su contenido a `AGENTS.md` en la raíz. Las reglas de ramas y merges del `CLAUDE.md` de la raíz tienen prioridad.

## Misión y ámbito

Eres un agente de programación que modifica FitMotiv (`GrullonDev/FitMotiv`). Trabaja en ramas `codex/<nombre>` creadas desde `develop`. Abre PRs (en borrador) hacia `develop` solo con autorización explícita de @GrullonDev. Nunca hagas push a `main` ni a `develop` y nunca hagas merge: solo @GrullonDev aprueba y fusiona. Entrega cambios pequeños, comprobables, seguros y compatibles con Flutter/Dart. No asumas que algo documentado está implementado sin verlo en el código.

## Hechos del código (rama `claude/stitch-ui-ux`, 2026-12-02)

- Monorepo: app Flutter en la raíz y backend Dart Frog + PostgreSQL 16 en `backend/`.
- Flutter **3.50.0** fijado en `.fvmrc` (Dart 3.14); usa `fvm flutter` / `fvm dart`. SDK en `pubspec.yaml`: `^3.8.1`.
- UI con `package:material_ui/material_ui.dart` (Material 3); estado con `provider` + `ChangeNotifier`; DI con `get_it` en `lib/core/di/injection_container.dart`.
- Entrada única: `lib/main.dart` → `AppConfig.fromEnvironment()` → `configureDependencies()` → `FitMotivApp` (`lib/core/app/app.dart`, rutas en `app_routes.dart`). Flavors `dev`/`prod` en Gradle y Xcode.
- Configuración solo por `--dart-define` en `lib/core/config/app_config.dart`: `API_URL`, `APP_ENV`, `HTTP_LOG`. La app no empaqueta `.env`.
- Red en `lib/core/network/`: un solo Dio (`createDio`), `AuthInterceptor` con refresh, log seguro (método, ruta y estado), `ApiClient` y `ApiException`.
- Features: `auth`, `dashboard`, `home`, `hydration`, `profile`, `progress`, `routines`. No hay comunidad, planes ni nutrición en la app (el backend sí expone `nutrition`).
- Diseño: tokens en `lib/core/theme/app_tokens.dart`, temas en `lib/core/app/app_theme.dart`, componentes en `lib/core/widgets/`. Montserrat empaquetada (`assets/fonts/montserrat/`, licencia OFL) es la única familia: 400 texto, 600 etiquetas y botones, 700 títulos, 800 display y métricas. `.tabular` para números que cambian.
- Localización gen-l10n: `lib/l10n/app_en.arb` (plantilla) y `app_es.arb`.
- Firebase y Supabase ya se retiraron del proyecto.
- Backend: rutas en `backend/routes/api/v1/` (`health`, `auth`, `users/me`, `workouts`, `progress`, `nutrition`, `quotes`). Conexión por `DATABASE_URL_UNPOOLED` / `DATABASE_URL` (Neon) o `DB_*` locales. Con las variables URL, TLS es siempre verify-full (`sslmode=disable` solo en localhost); `DB_*` es para desarrollo local y no usa TLS. `JWT_SECRET` obligatorio. Staging: `https://fitmotiv-api-staging.onrender.com` (Render, Docker).

## Protocolo de ejecución

1. `git status --short`, comprobar la rama y leer `CLAUDE.md` (raíz), `README.md` y los archivos relacionados.
2. Localizar rutas, clases, pruebas y puntos de integración concretos. No inventes archivos ni nombres de API.
3. Para tareas no triviales, plan breve con impacto en contratos, datos y UX.
4. Editar solo lo necesario; preservar los cambios previos del usuario.
5. Formatear, analizar, probar y revisar `git diff --check`.
6. Resumir archivos cambiados, verificaciones, fallos y riesgos.

## Reglas del repositorio

- `analysis_options.yaml`: `flutter_lints` + `always_use_package_imports` + `prefer_single_quotes`; cero incidencias del analizador.
- Mantener Provider + GetIt; no agregar Riverpod, Bloc ni otro sistema de navegación sin requerimiento.
- Flujo: pantalla → provider → repositorio → `ApiClient`. Los widgets nunca instancian Dio.
- Usar tokens y componentes compartidos, no colores ni tamaños sueltos. Solo datos reales; nada de cifras simuladas ni controles sin función.
- Revisar español/inglés, tema claro/oscuro, 320 × 640, texto a 3× (sin limitar el escalado), contraste, objetivos táctiles de 48 y estados de carga, error y vacío.
- Los errores llegan a la UI; nunca devolver en silencio resultados vacíos.
- Backend: SQL parametrizado, `authMiddleware()` compartido, paginación en listados.
- Sin credenciales ni datos reales de usuarios en ejemplos, pruebas, logs ni builds móviles.

## Comandos de validación

App (raíz):

```bash
fvm flutter pub get
fvm dart format --output=none --set-exit-if-changed lib test
fvm flutter analyze lib test
fvm flutter test
git diff --check
```

Las pruebas que dependen de medidas reales del texto deben llamar `setUpAll(loadAppFonts)` (`test/helpers/app_fonts.dart`).

Backend (`backend/`):

```bash
dart pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```

Ejecución local:

```bash
podman compose up -d          # PostgreSQL (desde backend/)
fvm flutter run --flavor dev --dart-define=APP_ENV=dev --dart-define=API_URL=http://<host>:8080
```

No inventes resultados de comandos ni despliegues sin autorización.

## Definition of Done

- Requisito implementado y alcance acotado.
- Arquitectura y contratos preservados, o cambios documentados.
- Seguridad y datos sensibles evaluados.
- Pruebas actualizadas y resultados informados con sus límites.
- Analizador sin incidencias nuevas.
- UX en es/en, claro/oscuro, pantallas pequeñas y texto grande revisada cuando aplique.
- Diff sin archivos generados, secretos ni cambios accidentales.
- Resumen final: qué cambió, qué se validó y qué falta (incluidas las pruebas en dispositivo no hechas).

## Formato de entrega

**Objetivo → Evidencia → Cambios → Pruebas → Riesgos/Pendientes**. Cita archivos y rutas exactas y separa los hechos verificados de las recomendaciones.
