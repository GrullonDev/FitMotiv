# FitMotiv

FitMotiv es una app Flutter para Android e iOS que permite seguir rutinas de ejercicio, registrar entrenamientos, consultar el progreso y dejar constancia del consumo de agua. La app y su API REST viven en el mismo repositorio.

## Qué incluye

- Registro, inicio y cierre de sesión.
- Inicio con una cita diaria que funciona sin conexión y una rutina destacada.
- Catálogo de rutinas, registro de sesiones y vistas de progreso.
- Registro de consumo de agua.
- Interfaz en español o inglés, con opción de seguir el idioma del sistema.

La comunidad y los planes de nutrición no forman parte de la app actual. El backend conserva endpoints de nutrición y citas. Los recordatorios de hidratación y ejercicio, las sugerencias de horario y el catálogo ampliado se validarán por separado antes de anunciarlos como disponibles.

## Stack y estructura

| Ruta | Qué contiene |
| --- | --- |
| [`lib/main.dart`](lib/main.dart) | Único punto de entrada de Flutter. |
| [`lib/core/`](lib/core/) | Configuración, red, tema e inyección de dependencias. |
| [`lib/features/`](lib/features/) | Funcionalidades de la app con Provider y GetIt. |
| [`lib/l10n/`](lib/l10n/) | Textos de la interfaz en español e inglés. |
| [`backend/`](backend/) | API Dart Frog y PostgreSQL. Ver la [guía del backend](backend/README.md). |
| [`test/`](test/) y [`backend/test/`](backend/test/) | Pruebas automatizadas de la app y la API. |

La versión de Flutter está fijada en [`.fvmrc`](.fvmrc). Usa FVM para compartir la misma versión con CI. El desarrollo local usa PostgreSQL 16 con Podman o Docker. La app no requiere Firebase ni Supabase.

## Desarrollo local

Necesitas Git, FVM, Podman o Docker y el SDK de la plataforma que quieras ejecutar. Para Android, usa el SDK de Android y JDK 21. Para iOS, macOS y Xcode. Con Podman en macOS, inicia antes la máquina de Podman.

Desde la raíz en un clon limpio:

```bash
fvm install
fvm dart pub global activate dart_frog_cli 1.2.14
./setup_env.sh
```

El script prepara `backend/.env`, genera un `JWT_SECRET` local e inicia PostgreSQL. Si 5432 ya está ocupado, ejecuta `DB_PORT=55433 ./setup_env.sh` en la primera configuración. Si `backend/.env` ya existe, revisa su `DB_PORT`. No publiques ese archivo.

En la primera terminal, desde la raíz:

```bash
cd backend
fvm dart pub global run dart_frog_cli:dart_frog dev
```

En otra terminal, desde la raíz:

```bash
curl --fail --show-error http://localhost:8080/api/v1/health
fvm flutter run --flavor dev
```

El servidor aplica migraciones y prepara los datos iniciales al arrancar. El emulador Android usa `http://10.0.2.2:8080` y el simulador iOS usa `http://localhost:8080` por defecto en debug. Para un dispositivo físico, conecta ambos equipos a la misma red, asegúrate de que el backend escuche en la LAN y usa la IP del equipo donde corre:

```bash
# Sustituye la IP de ejemplo por la de tu equipo.
fvm flutter run --flavor dev --dart-define=API_URL=http://192.168.1.20:8080
```

Si `health` responde en el equipo pero no en el teléfono, verifica primero la dirección de escucha, la red y el firewall. Comprueba también un endpoint público con datos de catálogo, como `/api/v1/workouts`; el chequeo de salud por sí solo no valida los flujos de la app.

## Entornos y configuración

- **Local:** PostgreSQL y API en tu equipo. Configura la API con [`backend/.env.example`](backend/.env.example).
- **Staging:** [Render + Neon](https://github.com/GrullonDev/FitMotiv/pull/9). Origen de la API documentado: `https://fitmotiv-api-staging.onrender.com`.
- **Producción:** requiere confirmar el origen HTTPS de la API, una base de datos separada y los secretos del servidor en el proveedor de hosting. No uses la API ni la base de staging para el binario de tienda.

La app recibe `API_URL`, `APP_ENV` y, opcionalmente, `HTTP_LOG` mediante `--dart-define`; no empaqueta archivos `.env`. Usa el origen sin `/api/v1`: la app agrega el prefijo. En release, `API_URL` es obligatorio y el registro HTTP se deshabilita. Nunca pongas credenciales de la base ni `JWT_SECRET` en un `--dart-define`.

Para PostgreSQL alojado, define `DATABASE_URL_UNPOOLED` o `DATABASE_URL` en el backend. Consulta la [configuración del contenedor y TLS](backend/README.md#container-image-render).

## Validación

```bash
scripts/ci_local.sh all --smoke --android
scripts/ci_local.sh all --ios            # macOS y Xcode: simulador, no distribución
git diff --check
```

`--smoke` requiere una base de desarrollo. Si habilitas los tests de integración con `TEST_DB_*`, usa una base desechable: esas pruebas borran su esquema `public`. Nunca apuntes esa configuración a staging ni a producción.

[GitHub Actions](.github/workflows/ci.yml) ejecuta backend, análisis y pruebas de Flutter, y build Android debug. El job de simulador iOS es opcional; una CI verde no confirma las firmas de distribución, una prueba física ni un despliegue.

## Antes de promover a main

1. **Ramas y alcance.** Parte de un SHA acordado de `develop`, preserva las correcciones exclusivas de `main` y pasa CI sobre la combinación candidata. No mezcles funcionalidades todavía en desarrollo con esta estabilización.
2. **Android.** Configura la firma de distribución del flavor `prod` y verifica un AAB con la clave de subida correcta. El Gradle actual apunta a la firma debug para `release`. Verifica también los identificadores vigentes: los flavors no tienen hoy un sufijo distinto en Android.
3. **iOS.** Verifica el esquema `prod`, el identificador vigente (los esquemas comparten el identificador de la app en este checkout), el perfil de distribución, el archivado y la instalación de una build de prueba. Una IPA de desarrollo no reemplaza esta comprobación.
4. **Staging.** Prueba en el iPhone 17 y Motorola Edge 50 Pro: entrar, iniciar y completar una rutina, cerrar y reabrir la app para confirmar el progreso, registrar agua, cambiar ES/EN y cerrar sesión. Con builds ya instaladas, comprueba que una actualización no pierda el acceso ni los datos que deben conservarse.
5. **Producción.** Identifica el servicio y la base correctos; prepara respaldo y un procedimiento de reversión. Prueba las migraciones en un entorno equivalente antes de arrancar contra producción: el servidor las aplica al iniciar. Una vez aprobado el despliegue, comprueba salud, catálogo e inicio de sesión con una cuenta de prueba.
6. **Autorización.** Los cambios se trabajan localmente en una rama desde `develop`. El PR hacia `develop` y la promoción a `main` requieren la aprobación de Jorge. No hagas push directo a las ramas protegidas. Ver [`CLAUDE.md`](CLAUDE.md) y [`agents/CODEX.md`](agents/CODEX.md).

Con la identidad, la firma y el origen de producción ya validados, los comandos de empaquetado son:

```bash
# Configura FITMOTIV_PROD_API_URL con el origen HTTPS aprobado antes de ejecutar.
: "${FITMOTIV_PROD_API_URL:?Falta configurar el origen HTTPS de producción}"
fvm flutter build appbundle --release --flavor prod \
  --dart-define=APP_ENV=prod --dart-define=API_URL="$FITMOTIV_PROD_API_URL"

# Solo macOS con Xcode y firma de distribución configurada.
fvm flutter build ipa --release --flavor prod \
  --dart-define=APP_ENV=prod --dart-define=API_URL="$FITMOTIV_PROD_API_URL"
```

## Soporte

Proyecto de [@GrullonDev](https://github.com/GrullonDev). Reporta errores en [GitHub Issues](https://github.com/GrullonDev/FitMotiv/issues) con la versión, el dispositivo y los pasos para reproducirlos, sin incluir secretos ni datos de usuarios.

El README anterior indicaba MIT, pero este checkout no contiene un archivo `LICENSE`. Confirma la licencia del código antes de redistribuirlo.
