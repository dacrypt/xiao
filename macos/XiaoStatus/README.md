# Xiao Estado — app de barra de menús para macOS

Una app pequeña que muestra en la barra de menús si el panel de Xiao
(`http://127.0.0.1:8120`) está respondiendo. Sin dependencias externas
(Swift + SwiftUI, macOS 13 o más nuevo).

## Qué hace

- **Ícono + texto** en la barra de menús, con tres estados que se distinguen por
  forma y texto, no solo por color: `✓ Xiao responde`, `⚠ Xiao no responde`,
  `… Comprobando…`.
- Usa `GET /api/health` (ligera, sin token) con tiempo límite de 3 s, cada 30 s
  y al abrir el menú. Un solo intento, sin reintentos.
- Dice el motivo cuando lo conoce: conexión rechazada, tiempo agotado, código HTTP
  inesperado o contenido inesperado.
- «Abrir el panel» lo abre en el navegador.
- Instrucciones de uso dentro de la app.
- **Órdenes recibidas:** el servicio no ofrece ese dato (ver `src/xiao/dashboard/server.py`:
  `/api/history` es el historial de limpiezas del robot, no de órdenes). La app lo dice
  y no muestra nada inventado. Propuesta para el futuro: un endpoint de solo lectura
  `GET /api/commands` con un anillo en memoria (hora, origen, acción, resultado; sin tokens
  ni datos personales). No está implementado.
- **Abrir al iniciar sesión** (`SMAppService.mainApp`): apagado de fábrica; solo se
  registra si la persona marca la casilla. El estado se lee de macOS cada vez. Afecta solo a
  esta app, no al servicio de Xiao.

## Lo que NO hace

- No inicia, detiene, reinicia, instala ni configura el servicio, y no toca los
  LaunchAgents (`com.xiao.web`, `com.xiao.matterbridge`).
- Solo lee: no envía órdenes al robot.
- Que el panel responda **no prueba** que el robot esté conectado; que no responda
  **no prueba** que el servicio esté apagado.

## Compilar y abrir

Requiere Xcode o las Command Line Tools (Swift 5.9+).

```bash
cd macos/XiaoStatus
swift test                    # pruebas de la lógica
./scripts/build-app.sh        # crea build/XiaoStatus.app (firma ad hoc local)
open build/XiaoStatus.app
```

## Quitar

Si activaste «Abrir al iniciar sesión», desmárcala primero en la app. Después sal
de la app y borra `build/XiaoStatus.app`. La app no deja otros archivos.

## Límites (app sin firmar con identidad)

La app se firma solo «ad hoc» en tu Mac. Por eso macOS puede mostrar avisos al
abrirla si la copias desde otro equipo, y el registro de «Abrir al iniciar sesión»
puede ser rechazado o quedar pendiente de aprobación en Ajustes del Sistema →
General → Ítems de inicio; la app muestra el estado real y el error si lo hay.
Compilándola tú mismo en tu Mac normalmente no hay estos avisos. No se
recomienda ni se necesita desactivar ninguna protección de macOS.
Solo mira `127.0.0.1:8120` (puerto fijo).

## Pruebas

- `Tests/XiaoHealthTests`: 200 válido, 200 con cuerpo inesperado, 4xx/5xx, conexión
  rechazada, tiempo agotado, textos (nunca «detenido»), distinción por forma.
- `tests/test_health_contract.py` (Python): fija el contrato de `/api/health`.
- Pendiente de comprobación manual en macOS: ver la lista en el mensaje de entrega / PR.
