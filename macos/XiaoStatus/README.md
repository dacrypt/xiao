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
open build/XiaoStatus.app      # probarla sin instalarla
```

## Instalar

Para que «Abrir al iniciar sesión» sirva, la app tiene que estar en `/Applications` o en
`~/Applications`: macOS recuerda la ubicación de la app, y `build/` se borra en cada
compilación. Sal de la app si está abierta, arrastra `build/XiaoStatus.app` a Aplicaciones
y ábrela desde allí. Fuera de esas carpetas la app funciona, pero no deja activar esa opción.

Instalar la app no activa nada: la casilla viene apagada.

## Quitar

Si activaste «Abrir al iniciar sesión», desmárcala primero en la app. Después sal
de la app y bórrala de Aplicaciones. La app no deja otros archivos.

## Abrir al iniciar sesión: qué esperar

- **«Desactivado» la primera vez es lo normal.** macOS contesta `SMAppService.Status.notFound`
  cuando la app nunca se ha registrado (en su registro: `record not found`). No indica que la copia
  esté mal; la app lo muestra como desactivado.
- Al marcar la casilla, macOS puede avisar o pedir tu aprobación en Ajustes del Sistema → General →
  Ítems de inicio. La app vuelve a leer el estado y dice si macOS no guardó el cambio.
- La firma por defecto es «ad hoc», sin identidad de desarrollador, y cambia con cada compilación.
  Si reemplazas la app por otra compilación, comprueba la casilla: macOS puede pedir aprobarla de
  nuevo. Con una identidad propia: `CODESIGN_IDENTITY="…" ./scripts/build-app.sh`.
- Copiada desde otro equipo, macOS puede mostrar avisos al abrirla. No se recomienda ni se necesita
  desactivar ninguna protección.

Solo mira `127.0.0.1:8120` (puerto fijo).

## Pruebas

- `Tests/XiaoHealthTests`: 200 válido, 200 con cuerpo inesperado, 4xx/5xx, conexión
  rechazada, tiempo agotado, textos (nunca «detenido»), distinción por forma.
- `LoginItemTests`: nunca registrada = desactivada y utilizable, fuera de Aplicaciones no se activa,
  aviso si macOS no guarda el cambio. No registran nada en el sistema.
- `tests/test_health_contract.py` (Python): fija el contrato de `/api/health`.
- Comprobación manual en macOS: marcar y desmarcar la casilla desde Aplicaciones, y cerrar e iniciar sesión.
