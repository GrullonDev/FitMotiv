# AGENTS.md — FitMotiv (entrada automática para Codex)

Codex carga este archivo automáticamente. Antes de cualquier cambio, lee **completos** y cumple estos archivos
(orden de prioridad):

1. `CLAUDE.md` — política de ramas, PRs y merges (obligatoria para todos los agentes) y estándares de código.
2. `agents/CODEX.md` — guía de implementación de FitMotiv para Codex.
3. `agents/WORKFLOW.md` — flujo multiagente: worktrees, tarjetas de tarea, puerta de QA independiente y traspaso.

Resumen no negociable: trabaja en `codex/<nombre>` desde `develop`, en tu propio worktree; PR en borrador hacia
`develop` solo con autorización de @GrullonDev; nunca push a `main`/`develop`, nunca merge, nunca force-push.
