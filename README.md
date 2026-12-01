<div align="center">
  <h1>
    <img src="https://img.shields.io/badge/FitMotiv-Fitness%20App-purple?style=for-the-badge&logo=flutter&logoColor=white" alt="FitMotiv"/>
  </h1>
  
  <p>
    <strong>Desarrollado con <span style="color: #e74c3c;">♥</span> usando Flutter por <a href="https://github.com/GrullonDev">@GrullonDev</a></strong>
  </p>
  
  <p>FitMotiv es una aplicación Flutter moderna, elegante y personalizable para gestionar rutinas de ejercicio, nutrición y motivación diaria.</p>
</div>

---

<div style="background: linear-gradient(90deg, #667eea 0%, #764ba2 100%); padding: 20px; border-radius: 10px; margin: 20px 0;">
  <h2 style="color: white; margin: 0;">
    <span style="background: rgba(255,255,255,0.2); padding: 5px 10px; border-radius: 5px;">�</span>
    Tabla de Contenidos
  </h2>
</div>

<div style="background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); padding: 25px; border-radius: 12px; margin: 20px 0; box-shadow: 0 8px 32px rgba(102, 126, 234, 0.3);">
  
  <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 15px; color: white;">
    
    <div style="background: rgba(255,255,255,0.1); padding: 15px; border-radius: 8px; backdrop-filter: blur(10px);">
      <h4 style="margin: 0 0 10px 0; color: #f39c12; font-size: 16px; text-align: center;">🚀 Inicio Rápido</h4>
      <div style="font-size: 14px; line-height: 1.8;">
        <a href="#configuración-inicial" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px; transition: background-color 0.3s;">⚙️ Configuración Inicial</a>
        <a href="#inicio-rápido-desde-un-clone-limpio" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px;">🔗 Inicio rápido (app + backend)</a>
        <a href="#flavors-y-entornos" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px;">🏗️ Flavors y Entornos</a>
        <a href="#vs-code-setup" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px;">💻 VS Code Setup</a>
      </div>
    </div>

    <div style="background: rgba(255,255,255,0.1); padding: 15px; border-radius: 8px; backdrop-filter: blur(10px);">
      <h4 style="margin: 0 0 10px 0; color: #2ecc71; font-size: 16px; text-align: center;">📚 Información del Proyecto</h4>
      <div style="font-size: 14px; line-height: 1.8;">
        <a href="#características" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px;">✨ Características</a>
        <a href="#tecnologías" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px;">🛠️ Tecnologías</a>
        <a href="#arquitectura-y-estructura" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px;">🏛️ Arquitectura y Estructura</a>
        <a href="#instalación-y-ejecución" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px;">🚀 Instalación y Ejecución</a>
      </div>
    </div>

    <div style="background: rgba(255,255,255,0.1); padding: 15px; border-radius: 8px; backdrop-filter: blur(10px);">
      <h4 style="margin: 0 0 10px 0; color: #e74c3c; font-size: 16px; text-align: center;">� Herramientas y Scripts</h4>
      <div style="font-size: 14px; line-height: 1.8;">
        <a href="#scripts-de-build" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px;">📝 Scripts de Build</a>
        <a href="#variables-de-entorno" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px;">🔐 Variables de Entorno</a>
        <a href="#archivos-sensibles-gitignore" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px;">�️ Archivos Sensibles</a>
        <a href="#troubleshooting" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px;">🔧 Troubleshooting</a>
      </div>
    </div>

    <div style="background: rgba(255,255,255,0.1); padding: 15px; border-radius: 8px; backdrop-filter: blur(10px);">
      <h4 style="margin: 0 0 10px 0; color: #9b59b6; font-size: 16px; text-align: center;">🤝 Colaboración</h4>
      <div style="font-size: 14px; line-height: 1.8;">
        <a href="#contribuciones" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px;">🤝 Contribuciones</a>
        <a href="#licencia" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px;">📄 Licencia</a>
        <a href="#contacto-y-soporte" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px;">� Contacto y Soporte</a>
        <a href="#gracias" style="color: #ecf0f1; text-decoration: none; display: block; margin: 4px 0; padding: 3px 8px; border-radius: 4px;">🎉 ¡Gracias!</a>
      </div>
    </div>

  </div>

  <div style="margin-top: 20px; text-align: center; padding-top: 15px; border-top: 1px solid rgba(255,255,255,0.2);">
    <p style="color: #bdc3c7; margin: 0; font-size: 14px;">
      💡 <strong>Navegación rápida:</strong> Usa <code style="background: rgba(255,255,255,0.1); padding: 2px 6px; border-radius: 3px; color: #ecf0f1;">Ctrl+F</code> (o <code style="background: rgba(255,255,255,0.1); padding: 2px 6px; border-radius: 3px; color: #ecf0f1;">Cmd+F</code> en Mac) para buscar secciones específicas
    </p>
  </div>

</div>

---

<div style="background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); padding: 20px; border-radius: 10px; margin: 20px 0;">
  <h2 style="color: white; margin: 0;">
    <span style="background: rgba(255,255,255,0.2); padding: 5px 10px; border-radius: 5px;">⚙️</span>
    Configuración Inicial
  </h2>
</div>

> **Monorepo:** la app Flutter está en la raíz y el backend Dart Frog en [`backend/`](backend/README.md), en **este mismo repositorio** (el antiguo repo `FitMotiv-Backend` ya no se usa). El backend escucha en el puerto **8080**.

### Inicio rápido (desde un clone limpio)

```bash
git clone https://github.com/GrullonDev/FitMotiv.git
cd FitMotiv
git checkout develop

./setup_env.sh          # fvm install, backend/.env (JWT_SECRET aleatorio), PostgreSQL 16, pub get
```

Luego, en dos terminales:

```bash
# Terminal 1 — backend en http://localhost:8080
cd backend
dart_frog dev                                # o: fvm dart pub global run dart_frog_cli:dart_frog dev
curl http://localhost:8080/api/v1/health     # al arrancar se aplican migraciones + seeds

# Terminal 2 — app
fvm flutter run          # ver "Ejecutar la app" más abajo (entry point / flavor)
```

### Setup manual paso a paso

#### 1. Toolchain (FVM)

La versión de Flutter está fijada en [`.fvmrc`](.fvmrc): **Flutter 3.50.0 → Dart 3.14.0**. El backend (`backend/pubspec.yaml`, `sdk: ^3.11.0`) usa el mismo Dart.

```bash
brew tap leoafarias/fvm && brew install fvm     # o: dart pub global activate fvm
fvm install                                     # instala la versión de .fvmrc
fvm flutter --version                           # Flutter 3.50.0 • Dart 3.14.0
fvm dart pub global activate dart_frog_cli 1.2.14  # CLI de Dart Frog (comando dart_frog), misma versión que la CI
```

> Ejecuta los comandos `fvm` **desde la raíz del repo**: fvm usa el `.fvmrc` del directorio actual.

#### 2. PostgreSQL 16 (Podman preferido, Docker compatible)

```bash
cp backend/.env.example backend/.env            # luego pon JWT_SECRET (ver paso 3)

# Opción A: compose (requiere un provider: podman-compose o docker-compose)
cd backend && podman compose up -d && cd ..     # o: docker compose up -d

# Opción B: helper (usa compose si existe; si no, `podman run`/`docker run` equivalente)
scripts/dev_db.sh up         # status | down | reset
```

`backend/docker-compose.yml` lee `backend/.env` para `DB_NAME`, `DB_USER`, `DB_PASSWORD` y `DB_PORT`, así que el contenedor y el backend siempre usan los mismos valores (BD `fitmotiv`, usuario `fitmotiv_user`, contraseña `fitmotiv_dev_password`, en `127.0.0.1:${DB_PORT}`, 5432 por defecto). Un valor vacío en `backend/.env` usa el mismo valor por defecto que el backend. Son credenciales solo para desarrollo local.
Si ya tienes otro PostgreSQL en el puerto 5432, pon `DB_PORT=55433` (u otro libre) en `backend/.env`, o en la primera instalación ejecuta `DB_PORT=55433 ./setup_env.sh`: el script escribe ese puerto en `backend/.env` y arranca PostgreSQL en él. Si `backend/.env` ya existe con otro `DB_PORT`, el script se detiene sin modificarlo.

> En macOS/Windows Podman necesita su VM: `podman machine init` (una vez) y `podman machine start`.
> `podman compose` delega en `podman-compose` o `docker-compose`; si no tienes ninguno, usa `scripts/dev_db.sh`.

#### 3. Variables del backend (`backend/.env`)

`JWT_SECRET` es **obligatorio** (mínimo 32 caracteres); `./setup_env.sh` lo genera por ti. A mano:

```bash
openssl rand -base64 64 | tr -d '\n'            # -> JWT_SECRET=
```

El servidor **no arranca** (`[FATAL]`, código de salida distinto de 0) si `JWT_SECRET` está vacío, es el placeholder antiguo o tiene menos de 32 caracteres.
Las variables `DB_*` vacías usan los valores locales por defecto (`fitmotiv` / `fitmotiv_user` / `fitmotiv_dev_password`), los mismos que usa `docker-compose.yml`. Son solo para desarrollo local.

Las variables reales del entorno tienen prioridad sobre `backend/.env` (así lo configura la CI). Lista completa en [`backend/.env.example`](backend/.env.example); detalles del backend (API, tests de integración con `TEST_DB_*`) en [`backend/README.md`](backend/README.md).

> `dart_frog dev` necesita una terminal interactiva (TTY) y usa el `dart` que haya en tu `PATH` (necesita Dart >= 3.11; la versión fijada es 3.14.0). Para usar el SDK fijado por fvm: `fvm dart pub global run dart_frog_cli:dart_frog dev`.
> Sin TTY (scripts/CI) usa el build: `./tool/build.sh && cd build && dart pub get && PORT=8080 dart bin/server.dart` (desde `backend/`). Usa siempre `./tool/build.sh` en lugar de `dart_frog build`: hace el mismo build pero elimina `build/.env` (que contendría `JWT_SECRET`) y excluye `.env` de `build/.dockerignore`. En producción pasa la configuración como variables de entorno.
>
> **Dirección y puerto:** prioridad *variable de entorno del proceso* > `backend/.env` > valor por defecto de Dart Frog (build: todas las interfaces, puerto 8080; `dart_frog dev`: `--hostname` / `--port`, 8080 por defecto). En `backend/.env.example`, `HOST` y `PORT` vienen comentados a propósito: un `PORT` en `.env` anularía `dart_frog dev --port`. `HOST` debe ser una IP o `localhost` (si no, el servidor termina con `[FATAL]`, código 255). `HOST=0.0.0.0` escucha **solo IPv4**; sin `HOST` escucha en todas las interfaces (IPv4 + IPv6).

#### 4. Migraciones y datos semilla

No hay un comando aparte: al **arrancar**, el hook `init` de `backend/main.dart` ejecuta `ensureInitialized()` (`backend/lib/server_init.dart`): valida la configuración (aborta con `[FATAL]` si falta `JWT_SECRET` o es inválido), conecta a PostgreSQL, aplica las migraciones pendientes (`backend/lib/core/database/migrator.dart`, tabla `_migrations`) y después los seeds idempotentes (`backend/lib/database/seeds/seed_data.dart`; solo insertan si la tabla está vacía).

```bash
cd backend
dart pub get
dart_frog dev                                   # http://localhost:8080
curl http://localhost:8080/api/v1/health        # {"success":true,"data":{"status":"healthy","database":"connected",...}}
curl http://localhost:8080/api/v1/quotes/random # 200 => migraciones + seeds aplicados
```

Para empezar con una BD limpia: `scripts/dev_db.sh reset` (**borra los datos locales**) y `scripts/dev_db.sh up`.

#### 5. Configuración de la app (URL del backend)

La app se configura en **tiempo de compilación** con `--dart-define`. No se empaqueta ningún `.env`: un clone limpio compila y pasa los tests sin copiar nada. La única fuente de verdad es `lib/core/config/app_config.dart`.

| define | Significado | Por defecto |
|---|---|---|
| `API_URL` | Origen del backend, p. ej. `http://192.168.1.20:8080` (la app llama a `<API_URL>/api/v1/...`; se ignora un `/` o `/api` final) | debug/profile: emulador Android `http://10.0.2.2:8080`; simulador iOS / macOS `http://localhost:8080`. **release: ninguno** (la app muestra una pantalla de "no configurado") |
| `APP_ENV` | `dev` / `prod` (etiqueta + logging por defecto) | `dev` en debug/profile, `prod` en release |
| `HTTP_LOG` | `true` registra solo `MÉTODO ruta -> status` (nunca cabeceras, cuerpos ni tokens); se ignora en release | `false` |

| Destino | Qué hacer |
|---|---|
| Emulador Android | nada: `http://10.0.2.2:8080` por defecto (el `localhost` del emulador es el propio emulador) |
| Simulador iOS / desktop | nada: `http://localhost:8080` por defecto |
| Dispositivo físico | `--dart-define=API_URL=http://<IP-LAN-de-tu-equipo>:8080` (sin `HOST`, el backend escucha en todas las interfaces; no uses `HOST=127.0.0.1`/`localhost`, y abre el puerto en el firewall si hace falta) |

Override opcional con fichero (las copias `.env.dev`/`.env.prod` están en `.gitignore`; la plantilla es `.env.example`, sin secretos):

```bash
cp .env.example .env.dev
fvm flutter run --dart-define-from-file=.env.dev
```

> Nunca pases secretos del servidor (JWT_SECRET, contraseñas de BD) a la app: todo `--dart-define` queda dentro del binario.

#### 6. Ejecutar la app

```bash
fvm flutter pub get
fvm flutter devices

fvm flutter run -d <emulador-o-simulador>       # dev por defecto (pubspec: default-flavor: dev)
fvm flutter run --dart-define=API_URL=http://192.168.1.20:8080 -d <dispositivo>   # dispositivo físico

# Release (API_URL obligatorio):
fvm flutter build apk --release --dart-define=API_URL=https://<host-prod> --dart-define=APP_ENV=prod
```

Test opcional contra la API real (registra un usuario desechable: usa solo una BD desechable):

```bash
FITMOTIV_API_URL=http://localhost:8080 fvm flutter test test/integration/api_smoke_test.dart
```

#### 7. Verificar como la CI

```bash
scripts/ci_local.sh                    # backend + flutter: pub get, format, analyze, test
scripts/ci_local.sh flutter            # solo la app
scripts/ci_local.sh all --smoke        # + build del backend, arranque y comprobación de migraciones/seeds (requiere BD)
scripts/ci_local.sh all --android      # + APK debug (flavor dev por defecto)
scripts/ci_local.sh all --ios          # + build de simulador iOS (macOS)

# tests de integración del backend (BORRAN el esquema public de esa BD: usa una BD desechable)
TEST_DB_HOST=127.0.0.1 TEST_DB_PORT=5432 TEST_DB_NAME=fitmotiv_it TEST_DB_USER=fitmotiv_user TEST_DB_PASSWORD=... scripts/ci_local.sh backend
```

La CI de GitHub Actions ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) ejecuta los mismos pasos:

- **backend**: Dart 3.14.0, contenedor `postgres:16`, `dart format`, `dart analyze`, `dart test` (con los tests de integración contra una BD desechable) y un *smoke test* del servidor compilado (`/api/v1/health`, endpoints con seeds y tabla `_migrations`).
- **flutter**: versión leída de `.fvmrc`, `dart format lib test`, `flutter analyze --no-fatal-infos lib test` y `flutter test`. El análisis se limita a `lib` y `test` porque la raíz también contiene `backend/`, cuyos paquetes no se resuelven en ese job. Errores y *warnings* hacen fallar la CI; los *infos* se muestran pero no la hacen fallar.
- **android**: `flutter build apk --debug` (flavor `dev` por `default-flavor`).
- **ios** (opcional, no bloquea): solo con *workflow_dispatch* (`ios=true`) o con la etiqueta `ci:ios` en un PR. **Hoy falla en un checkout limpio**: `ios/Runner.xcodeproj` referencia `ios/Runner/GoogleService-Info.plist` (configuración antigua de Firebase), que está en `.gitignore` y por tanto no existe en el runner. Está pendiente decidir si se elimina esa referencia o se aporta el fichero; `ios/` no se ha modificado.

---

## 🌟 Flavors y Entornos

Este proyecto soporta múltiples entornos con diferentes configuraciones:

### Configuraciones Disponibles:
- **Dev (Desarrollo)**: Conecta al backend local

### Comandos Rápidos:
```bash
# Desarrollo (backend local; flavor dev por defecto)
fvm flutter run

# Producción (API_URL obligatorio en release)
fvm flutter run --release --dart-define=API_URL=https://<host-prod> --dart-define=APP_ENV=prod
```

### Android Flavors:
`android/app/build.gradle.kts` define los flavors `dev` y `prod`; `pubspec.yaml` fija `default-flavor: dev`.
```bash
# APK de desarrollo
fvm flutter build apk --debug                      # equivale a --flavor dev

# APK de producción
fvm flutter build apk --release --flavor prod --dart-define=API_URL=https://<host-prod> --dart-define=APP_ENV=prod
```

---

## 🎯 VS Code Setup

### Configuraciones de Launch (F5):
1. **FitMotiv (Dev)** - Desarrollo con backend local

### Cómo usar:
1. Abre VS Code en el directorio del proyecto
2. Presiona **F5**
3. Selecciona la configuración deseada
4. ¡La app se ejecuta automáticamente!

### Tareas Disponibles (Ctrl+Shift+P → "Tasks: Run Task"):
- 🔧 Flutter: Run Development
- 🚀 Flutter: Run Production  
- 🤖 Build: Android APK (Dev/Prod)
- 🍎 Build: iOS (Dev/Prod)
- 📦 Flutter: Get Dependencies
- 🧹 Flutter: Clean Project
- 🔍 Flutter: Analyze
- 🧪 Flutter: Test

### Shortcuts Útiles:
| Acción | Shortcut | Descripción |
|--------|----------|-------------|
| Start Debugging | **F5** | Inicia con la configuración seleccionada |
| Run without Debugging | **Ctrl+F5** | Ejecuta sin debugger |
| Stop | **Shift+F5** | Detiene la ejecución |
| Hot Reload | **Ctrl+F5** (durante debug) | Recarga cambios |

---

---

## ✨ Características
- **Dashboard**: Saludo personalizado, progreso de peso, cita motivacional, workout del día y receta saludable.
- **Planes y Rutinas**: Gestión de planes de alimentación y vista de rutinas por categorías (All, Cardio, Strength, Flexibility).
- **Progreso**: Gráficas semanales, mensuales y anuales de métricas (peso, medidas, actividad) y metas.
- **Comunidad**: Feed social con publicaciones, likes, comentarios y navegación por pestañas.
- **Perfil**: Avatar, estado de membresía, metas personales y recompensas.
- **Configuraciones**: Preferencias de notificaciones, modo oscuro y sección de soporte.

---

## 🛠️ Tecnologías
- **Flutter** 3.50.0 (fijado en `.fvmrc`, gestión con **FVM**)
- **Dart** 3.14.0
- **Backend**: Dart Frog + PostgreSQL 16 (`backend/`)
- **State Management**: Provider + GetIt
- **Animaciones**: animate_do
- **Tipografía**: google_fonts (Poppins)
- **SVG**: flutter_svg
- **Gráficas**: percent_indicator
- **Environment**: flutter_dotenv
- **Architecture**: Clean Architecture + Feature-based

---

## 🏗️ Arquitectura y Estructura

### Clean Architecture con organización por features:

```
lib/
├── main.dart                 # Punto de entrada principal
├── main_dev.dart            # Entrada para desarrollo
├── main_prod.dart           # Entrada para producción  
├── main_common.dart         # Código común compartido
├── app.dart                 # Configuración de MaterialApp y rutas
├── core/
│   ├── config/              # Configuración de entornos (AppConfig)
│   └── di/                  # Inyección de dependencias (GetIt)
├── constants/               # Colores y estilos de texto
├── models/                  # Entidades y sample_data
├── features/                # Organización por características
│   ├── auth/
│   │   ├── domain/         # Entities, UseCases
│   │   └── presentation/   # Screens, Widgets
│   ├── dashboard/
│   ├── plans/
│   ├── routines/
│   ├── progress/
│   ├── community/
│   └── profile_settings/
├── screens/                 # Pantallas legacy (compatibilidad)
└── widgets/                 # Componentes reutilizables
```

### Arquitectura de Configuración:
```
AppConfig (Singleton)
├── AppFlavor (enum: dev/prod)
├── Environment URLs (.env)
├── Timeout configurations
└── Logging settings
```

---

## 🚀 Instalación y Ejecución

Ver **[Configuración Inicial](#configuración-inicial)** arriba: es la única guía de instalación mantenida (FVM con la versión de `.fvmrc`, PostgreSQL con Podman/Docker, `backend/.env`, migraciones/seeds, backend en `:8080` y app en emulador/simulador).

### Requisitos
- **FVM** (Flutter Version Manager); instala la versión fijada en `.fvmrc` (**Flutter 3.50.0 / Dart 3.14.0**)
- **Podman** (preferido) o **Docker** para PostgreSQL 16
- **Dart Frog CLI** 1.2.14 (la versión de la CI): `fvm dart pub global activate dart_frog_cli 1.2.14`
- Android: Android SDK + JDK 21 + un emulador (AVD). iOS: macOS + Xcode + simulador.

---

## 🛠️ Scripts de Build y Utilidades

El proyecto incluye scripts automatizados para facilitar el desarrollo y mejorar la seguridad:

### 🔧 **Hacer ejecutables (solo la primera vez):**
```bash
chmod +x build_scripts.sh
chmod +x setup_env.sh
chmod +x check_security.sh
```

### 🚀 **Scripts de Build:**
```bash
# Ver ayuda
./build_scripts.sh help

# Ejecutar aplicación
./build_scripts.sh run-dev      # Desarrollo
./build_scripts.sh run-prod     # Producción

# Compilar APKs (Android)
./build_scripts.sh dev-android  # APK debug
./build_scripts.sh prod-android # APK release

# Compilar iOS
./build_scripts.sh dev-ios      # iOS debug
./build_scripts.sh prod-ios     # iOS release

# Utilidades
./build_scripts.sh install     # Instalar dependencias
./build_scripts.sh clean       # Limpiar proyecto
```

### 🔐 **Script de Verificación de Seguridad:**
```bash
# Verificar antes de hacer commit
./check_security.sh

# Funciones del script:
# ✅ Detecta archivos sensibles en staging
# ✅ Verifica .gitignore
# ✅ Revisa configuración git
# ✅ Compara .env con .env.example
# ✅ Escanea histórico reciente
```

### <span style="color: #9b59b6;">�</span> **Script de Configuración Inicial:**
```bash
# Configura todo automáticamente
./setup_env.sh
```

### <span style="color: #e74c3c;">🔐</span> **Script de Protección GitHub:**
```bash
# Configura protección de ramas en GitHub
./scripts/setup_github_protection.sh

# Funciones del script:
# 🔒 Guía para proteger rama main (solo @GrullonDev)
# 🤝 Configurar rama develop (colaboradores)
# 📋 Crear archivo CODEOWNERS
# 🎯 Configurar develop como rama por defecto
```

### 💡 **Flujo Recomendado:**
```bash
# 1. Configurar entorno (solo una vez)
./setup_env.sh

# 2. Antes de cada commit
./check_security.sh
git add .
git commit -m "feat: nueva funcionalidad"

# 3. Para development
./build_scripts.sh run-dev
```

---

## 🔐 Variables de Entorno

| Dónde | Lo usa | Plantilla | Contiene secretos |
|---|---|---|---|
| `backend/.env` | Servidor Dart Frog + `backend/docker-compose.yml` | `backend/.env.example` (solo placeholders) | **Sí** (`JWT_SECRET`, `DB_PASSWORD`); está en `.gitignore`, nunca se sube |
| `--dart-define` (`API_URL`, `APP_ENV`, `HTTP_LOG`) | App Flutter | `.env.example` (para `--dart-define-from-file`) | **No**: queda dentro del binario de la app |

Variables del backend más importantes (lista completa en `backend/.env.example`):

| Variable | Descripción |
|---|---|
| `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD` | Conexión a PostgreSQL (también las usa `docker-compose.yml`; `DB_PORT` es el puerto del host) |
| `JWT_SECRET` | **Obligatorio**, mínimo 32 caracteres: `openssl rand -base64 64 \| tr -d '\n'` |
| `PORT` | Puerto (prioridad: entorno del proceso > `backend/.env` > Dart Frog: 8080 o `dart_frog dev --port`). Comentado en `.env.example` para no anular `--port` |
| `HOST` | Dirección de escucha: una IP o `localhost` (otro valor = `[FATAL]`, código 255). Sin definir = todas las interfaces; `0.0.0.0` = solo IPv4. Misma prioridad que `PORT` |
| `TEST_DB_*` | Solo para los tests de integración del backend (BD desechable; ver `backend/README.md`) |

### Agregar nuevas variables:
1. Agrégala a `backend/.env.example` (con un placeholder) o, si es de la app, a `.env.example` y a `lib/core/config/app_config.dart`
2. Agrégala a tu configuración local
3. Si la CI la necesita, añádela en `.github/workflows/ci.yml` (solo valores de prueba)

---

## 🚫 Archivos Sensibles (GitIgnore)

El proyecto utiliza un `.gitignore` avanzado que excluye automáticamente archivos sensibles y temporales:

### 🔐 **Variables de Entorno y Configuración:**
- `.env`, `.env.*`, `*.env` - Variables de entorno
- `firebase_options.dart` - Configuración Firebase generada
- `local.properties` - Configuraciones locales de Android

### 🔥 **Firebase y Servicios Cloud:**
- `/ios/Runner/GoogleService-Info.plist`
- `/android/app/google-services.json`
- `/ios/firebase_app_id_file.json`

### 🔑 **Claves y Certificados:**
**iOS:**
- `*.p12`, `*.p8`, `*.mobileprovision`, `*.cer`
- `AuthKey_*.p8` - Claves de autenticación Apple

**Android:**
- `*.jks`, `*.keystore`, `key.properties`
- `upload-keystore.jks`, `release-keystore.jks`

### 🏗️ **Build Artifacts:**
- `/build/`, `**/build/` - Archivos compilados
- `/android/app/debug`, `/android/app/release`
- DerivedData/, xcuserdata/ - Archivos Xcode

### 💻 **Configuraciones de IDEs:**
- `.vscode/settings.json`, `.vscode/launch.json` (personales)
- `.idea/`, `*.iml` - Android Studio/IntelliJ
- `xcuserdata/` - Configuraciones Xcode

### 🖥️ **Archivos del Sistema:**
- `.DS_Store`, `Thumbs.db` - Cache del sistema
- `*.log`, `logs/` - Archivos de registro
- `*.tmp`, `.cache/` - Archivos temporales

### 📱 **Testing y Performance:**
- `coverage/`, `*.lcov` - Reports de cobertura
- `*.trace`, `*.profile` - Archivos de profiling
- `crash_logs/`, `*.crash` - Reports de crash

### ⚠️ **CRÍTICO - Nunca Subir:**
- 🚫 **Archivos `.env`** con URLs y claves API
- 🚫 **Certificados y keystores** para firma
- 🚫 **Configuraciones Firebase** con credenciales
- 🚫 **Logs** que puedan contener datos sensibles
- 🚫 **Archivos de crash** con información del sistema

### ✅ **Buenas Prácticas:**
- ✅ Usa `.env.example` como plantilla
- ✅ Documenta nuevas exclusiones en el `.gitignore`
- ✅ Revisa `git status` antes de cada commit
- ✅ Configura alerts para archivos sensibles

---

## 🆘 Troubleshooting

### Problemas Comunes:

#### `No file or variants found for asset: .env.dev`
Tu `pubspec.yaml` es de una versión anterior que todavía declara `.env.dev`/`.env.prod` como assets. Actualiza la rama (el cliente actual usa `--dart-define`), o crea las copias locales: `cp .env.example .env.dev && cp .env.example .env.prod`.

#### El backend termina con `[FATAL]` al arrancar
Configuración inválida: `JWT_SECRET` vacío, placeholder o con menos de 32 caracteres, enteros mal formados, o BD inaccesible. Revisa `backend/.env`.

#### "Failed host lookup" / "Connection refused" desde la app
1. Comprueba el backend: `curl http://localhost:8080/api/v1/health`
2. Emulador Android: la URL debe ser `http://10.0.2.2:8080` (no `localhost`), que es el valor por defecto en debug
3. Dispositivo físico: `--dart-define=API_URL=http://<IP-LAN>:8080` y verifica el firewall

#### El backend responde 503 en `/api/v1/health`
503 significa BD no disponible o, bajo carga, *timeout* del pool o de la consulta (reintentable). Si persiste, PostgreSQL no está accesible o las credenciales no coinciden: `scripts/dev_db.sh status` y revisa `DB_*` en `backend/.env`.
PostgreSQL fija usuario y contraseña en el **primer** arranque del volumen: si cambiaste `DB_USER`/`DB_PASSWORD` después, vuelve a los valores originales en `backend/.env` o recrea el volumen con `scripts/dev_db.sh reset` (**borra los datos locales**).

#### `port 5432 already in use` al iniciar PostgreSQL
Otro PostgreSQL usa el 5432: pon `DB_PORT=55433` en `backend/.env` y vuelve a ejecutar `scripts/dev_db.sh up`.

#### `podman compose`: "looking up compose provider failed"
Podman no trae compose: instala `podman-compose` o `docker-compose`, o usa `scripts/dev_db.sh up` (no lo necesita).

#### `Failed to decode data using encoding 'utf-8'` con rutas `._algo.dart`
Ocurre si el repo está en un disco exFAT/SMB en macOS (ficheros AppleDouble `._*`). `scripts/ci_local.sh` los limpia; a mano: `find . -name '._*' -not -path './.git/*' -delete`.
En esos discos el build de Android puede fallar con `.../._drawable-v21' is not a directory` (macOS los crea durante el build): clona el repo en un disco APFS para compilar Android.

#### "The Xcode project does not define custom schemes"
`ios/Runner.xcodeproj` define los esquemas `dev`, `prod` y `Runner`, y `pubspec.yaml` fija `default-flavor: dev`. Si Xcode no encuentra el esquema, pasa `--flavor dev` explícitamente.

#### Errores de dependencias:
```bash
fvm flutter clean && fvm flutter pub get
# o: ./build_scripts.sh clean
```

#### Problemas con FVM:
```bash
fvm install            # reinstala la versión de .fvmrc (3.50.0)
fvm flutter doctor
```

### Comandos de Diagnóstico:
```bash
fvm flutter doctor
scripts/ci_local.sh
scripts/dev_db.sh status
curl http://localhost:8080/api/v1/health
```

---

<div align="center" style="margin: 30px 0;">
  <a href="#📋-tabla-de-contenidos" style="background: linear-gradient(135deg, #f1c40f 0%, #f39c12 100%); color: white; padding: 8px 16px; border-radius: 20px; text-decoration: none; font-size: 14px; box-shadow: 0 2px 10px rgba(241, 196, 15, 0.3);">
    ⬆️ Volver al Índice
  </a>
</div>

<div style="background: linear-gradient(135deg, #3498db 0%, #2980b9 100%); padding: 20px; border-radius: 10px; margin: 20px 0;">
  <h2 style="color: white; margin: 0;">
    <span style="background: rgba(255,255,255,0.2); padding: 5px 10px; border-radius: 5px;">🤝</span>
    Contribuciones
  </h2>
</div>

<div style="background: #f8f9fa; border-left: 4px solid #3498db; padding: 15px; margin: 15px 0; border-radius: 5px;">
  <strong>📋 Para Desarrolladores Nuevos:</strong>
  <p>Todas las contribuciones deben realizarse creando una rama desde <code>develop</code>. La rama <code>main</code> está protegida y solo el maintainer del proyecto puede hacer merge hacia ella.</p>
</div>

### <span style="color: #3498db;">🚀</span> ¿Cómo contribuir?

1. **Dale ⭐ al proyecto** si te parece útil
2. **Fork** el repositorio
3. **Clona** tu fork y configura el entorno:
   ```bash
   git clone https://github.com/tu-usuario/FitMotiv.git
   cd FitMotiv
   ./setup_env.sh
   ```
4. **Cambia a la rama develop** (IMPORTANTE):
   ```bash
   git checkout develop
   git pull origin develop
   ```
5. **Crea una rama** para tu feature desde develop:
   ```bash
   git checkout -b feature/nueva-funcionalidad
   ```
6. **Desarrolla** tu funcionalidad:
   - Sigue la arquitectura existente
   - Agrega tests si es posible
   - Mantén el código limpio y documentado
7. **Prueba** tu código antes de commitear:
   ```bash
   scripts/ci_local.sh
   ./check_security.sh
   ./build_scripts.sh run-dev
   ```
8. **Commitea** con mensajes claros siguiendo [Conventional Commits](https://www.conventionalcommits.org/):
   ```bash
   git add .
   git commit -m "feat: agrega nueva funcionalidad X"
   ```
9. **Push** a tu rama:
   ```bash
   git push origin feature/nueva-funcionalidad
   ```
10. **Abre un Pull Request** hacia la rama `develop` describiendo:
    - ¿Qué cambiaste?
    - ¿Por qué lo cambiaste?
    - ¿Cómo probaste los cambios?
    - ¿Incluiste tests?

<div style="background: #fff3cd; border: 1px solid #ffeaa7; padding: 15px; border-radius: 5px; margin: 15px 0;">
  <strong>⚠️ Importante:</strong>
  <ul>
    <li>Siempre crea ramas desde <code>develop</code>, nunca desde <code>main</code></li>
    <li>Los PRs deben apuntar a <code>develop</code>, no a <code>main</code></li>
    <li>Ejecuta <code>./check_security.sh</code> antes de cada commit</li>
    <li>Mantén tu rama actualizada con <code>develop</code> frecuentemente</li>
  </ul>
</div>

### Guías de Contribución:

#### Estructura de commits:
- `feat:` Nueva funcionalidad
- `fix:` Corrección de bugs
- `docs:` Documentación
- `style:` Cambios de formato
- `refactor:` Refactorización
- `test:` Tests
- `chore:` Tareas de mantenimiento

#### Antes de enviar PR:
- [ ] `scripts/ci_local.sh` pasa (format, analyze y tests de app y backend)
- [ ] La app funciona en dev y prod
- [ ] Has probado en iOS y Android (si es posible)
- [ ] La documentación está actualizada
- [ ] No hay archivos sensibles en el commit

### ¿Necesitas ayuda?
- 🐛 **Bugs**: Crea un issue describiendo el problema
- 💡 **Ideas**: Abre un issue con la etiqueta "enhancement"
- ❓ **Preguntas**: Usa las discussions del repositorio

¡Gracias por contribuir! 🙏

---

## 📝 Licencia

Este proyecto está bajo licencia **MIT**. 

### ¿Qué significa esto?
- ✅ Puedes usar el código comercialmente
- ✅ Puedes modificar el código
- ✅ Puedes distribuir el código
- ✅ Puedes usar el código privadamente
- ❗ Debes incluir el aviso de copyright
- ❗ Debes incluir el texto de la licencia

Consulta el archivo `LICENSE` para más detalles.

---

## 📞 Contacto y Soporte

### Desarrollador Principal:
- **GitHub**: [@GrullonDev](https://github.com/GrullonDev)
- **Proyecto**: [FitMotiv](https://github.com/GrullonDev/FitMotiv)

### Enlaces Relacionados:
- 🔗 **Backend**: [`backend/`](backend/README.md) (Dart Frog, en este repositorio)
- 📱 **App Store**: *Próximamente*
- 🤖 **Google Play**: *Próximamente*

### Soporte:
- 🐛 **Issues**: [GitHub Issues](https://github.com/GrullonDev/FitMotiv/issues)
- 💬 **Discussions**: [GitHub Discussions](https://github.com/GrullonDev/FitMotiv/discussions)

---

<div align="center" style="margin: 20px 0;">
  <a href="#📋-tabla-de-contenidos" style="background: linear-gradient(135deg, #95a5a6 0%, #7f8c8d 100%); color: white; padding: 8px 16px; border-radius: 20px; text-decoration: none; font-size: 14px; box-shadow: 0 2px 10px rgba(149, 165, 166, 0.3);">
    ⬆️ Índice
  </a>
</div>

## 🎉 ¡Gracias!

**FitMotiv** es un proyecto que busca ayudar a las personas a mantenerse activas y saludables. Tu contribución hace la diferencia.

### Próximas características:
- [ ] Integración con wearables
- [ ] Modo offline
- [ ] Notificaciones push
- [ ] Gamificación avanzada
- [ ] Integración con redes sociales

### Tecnologías futuras:
- [ ] GraphQL
- [ ] Real-time notifications
- [ ] AI-powered recommendations
- [ ] Advanced analytics

**<span style="color: #3498db;">¡Únete al desarrollo y ayúdanos a hacer FitMotiv aún mejor!</span>** <span style="color: #e74c3c;">💪</span>

---

<div align="center" style="background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); padding: 30px; border-radius: 15px; margin: 30px 0;">
  <h3 style="color: white; margin: 0;">
    <span style="color: #f39c12;">🏆</span> Desarrollado con <span style="color: #e74c3c;">♥</span> usando Flutter
  </h3>
  <p style="color: #ecf0f1; margin: 10px 0;">
    <strong>Por <a href="https://github.com/GrullonDev" style="color: #3498db; text-decoration: none;">@GrullonDev</a></strong>
  </p>
  <div style="margin-top: 20px;">
    <a href="https://github.com/GrullonDev" style="color: #ecf0f1; margin: 0 10px; text-decoration: none;">
      <span style="background: rgba(255,255,255,0.1); padding: 8px 12px; border-radius: 20px;">
        🐙 GitHub
      </span>
    </a>
    <a href="https://flutter.dev" style="color: #ecf0f1; margin: 0 10px; text-decoration: none;">
      <span style="background: rgba(255,255,255,0.1); padding: 8px 12px; border-radius: 20px;">
        💙 Flutter
      </span>
    </a>
  </div>
</div>

<div align="center" style="margin: 20px 0;">
  <a href="#📋-tabla-de-contenidos" style="background: linear-gradient(135deg, #3498db 0%, #2980b9 100%); color: white; padding: 12px 24px; border-radius: 25px; text-decoration: none; font-weight: bold; box-shadow: 0 4px 15px rgba(52, 152, 219, 0.3); transition: all 0.3s ease;">
    ⬆️ Volver al Índice
  </a>
</div>
