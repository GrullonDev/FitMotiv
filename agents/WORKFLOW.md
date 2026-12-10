# WORKFLOW.md — FitMotiv: flujo multiagente (Claude + Codex)

> Complementa —no reemplaza— `CLAUDE.md` (raíz), `agents/CLAUDE.md` y `agents/CODEX.md`. Prioridad:
> instrucciones explícitas de @GrullonDev > `CLAUDE.md` raíz (política de ramas, PRs y merges) > `agents/CLAUDE.md` y
> `agents/CODEX.md` > este archivo.

## Roles
| Rol | Agente |
|---|---|
| Orquestador, arquitectura, reparto de tareas, QA final | Claude Opus (sesión principal) |
| Implementación de features, fixes, docs y tests | Claude Sonnet (subagente `flutter-implementer`) |
| Implementación independiente, tareas complejas, análisis, code review | Codex CLI (`codex exec` / `codex review`) |
| QA independiente | `qa-reviewer` (Claude Opus, contexto limpio) o `codex review`; **nunca** quien implementó |

Regla cruzada: código de Claude → revisión de Codex; código de Codex → revisión de `qa-reviewer`.

## Ramas
`main` (producción) · `develop` (integración) · `claude/*` · `codex/*` · `feature/*` · `fix/*`.
`release/*` y `hotfix/*` los crea y gestiona solo @GrullonDev; los agentes nunca crean ramas desde `main` ni
abren PRs hacia `main`. PRs de agentes: siempre en borrador, hacia `develop` y solo con autorización explícita de
@GrullonDev. Los agentes **nunca** hacen merge, force-push, push a `main`/`develop` ni despliegues (ver `CLAUDE.md`).

## Trabajo en paralelo
- Un agente = una rama = un **git worktree** aislado: `agent-task <repo> <claude|codex> <slug>` lo crea en
  `~/Developer/.worktrees/FitMotiv/<agente>-<slug>` junto con su tarjeta de tarea (`.task.md`).
- La tarjeta define objetivo, **archivos que el agente posee**, criterios de aceptación, plan de pruebas y revisor QA.
  Sin criterios de aceptación no se empieza. Tras completar el alcance en la tarjeta, volver a ejecutar
  `agent-status <repo> --check-overlap` (la comprobación al crear la tarea solo ve el alcance de plantilla).
- Dos implementadores no editan los mismos archivos a la vez: `agent-status <repo> --check-overlap` avisa;
  el orquestador secuencia el trabajo. Archivos compartidos típicos: `lib/core/di/injection_container.dart`,
  `lib/l10n/*.arb`, `pubspec.yaml`, `backend/pubspec.yaml`, migraciones SQL.
- Servicios compartidos (VM de Podman y PostgreSQL de `backend/docker-compose.yml`, puerto del backend **8080**):
  los gestiona **solo el orquestador**. Los inicia una vez
  (`podman machine start && (cd backend && podman compose up -d)`) y los detiene cuando ya no queda ninguna tarea de
  backend activa (`(cd backend && podman compose down) && podman machine stop`). Los implementadores nunca ejecutan
  `compose down` ni `machine stop`. Solo una tarea a la vez puede cambiar el esquema o las migraciones de la base de datos.

## Puerta de QA (antes de **cada** commit, también los locales, y antes de cada PR)
1. Implementador: `fvm dart format --output=none --set-exit-if-changed lib test`, `fvm flutter analyze`, `fvm flutter test`
   (y si cambió `backend/`: `cd backend && dart format --output=none --set-exit-if-changed . && dart analyze && dart test`,
   como indican las guías de agentes).
2. Revisor independiente: verifica criterios de aceptación, arquitectura (data/domain/presentation),
   `provider` + `ChangeNotifier` + `get_it` (no introducir otra librería de estado), SQL parametrizado,
   `authMiddleware()`, paginación, estados de UI (carga/vacío/éxito/error), accesibilidad, ARB en/es.
3. Veredicto **APPROVED / CHANGES REQUIRED / BLOCKED** con comandos realmente ejecutados y el sha256 aprobado,
   registrado primero en la tarjeta de tarea (`<worktree>.task.md`, fuera del repositorio, para no alterar el parche
   revisado); después se copia a la descripción del PR y, en un commit posterior también revisado, a
   `docs/qa-report.md`. Solo lo APPROVED se publica.
4. Como exige `agents/CLAUDE.md`, antes de **cada commit** el revisor aprueba el parche exacto: revisa
   exactamente `git diff --cached` (modo «staged» de `qa-reviewer`, o `codex exec -s read-only` con esa instrucción;
   no `codex review --uncommitted`, que incluye cambios no preparados) y calcula él mismo el sha256 de ese diff
   (`git diff --cached | shasum -a 256`), que informa junto con el veredicto. El implementador comprueba que el hash coincide antes de hacer commit;
   si el parche cambia después de la aprobación, se repite la revisión.

## Commits y traspaso
- Conventional Commits (`feat(routines): …`, `fix(auth): …`, `test: …`, `docs: …`), cada agente solo sus cambios.
- Al terminar o pausar: completar la sección *Handoff* de la tarjeta (indicando «terminado» o «pausado») y añadir la
  entrada en `docs/agent-handoff.md` dentro de la misma rama del agente; la descripción del PR la resume.

## Recursos (Mac mini M6, 16 GB)
Máximo 2 procesos pesados a la vez (emulador, simulador, build release, contenedores). Al terminar, cada agente
cierra sus emuladores y, si usó Gradle y existe el wrapper generado por Flutter, ejecuta `(cd android && ./gradlew --stop)`.
La VM de Podman y PostgreSQL solo los detiene el orquestador (ver «Trabajo en paralelo»).
