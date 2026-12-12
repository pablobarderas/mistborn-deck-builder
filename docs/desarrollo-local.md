# Ejecutar el proyecto en Windows

## Primarias de Atium en aislamiento

Con Godot 4.7.2, ejecutar `powershell -NoProfile -ExecutionPolicy Bypass -File tools/godot.ps1 -Action test-atium-play`. La marca `E3_ATIUM_PLAY_OK` corresponde al [ensayo de tres Acciones](specs/011-competitivo-completo/atium-perfil-aislado.md). No las añade a la partida integrada ni requiere digitalizaciones.

## Fuentes y catálogo inicial E1

Desde la raíz Git, usar `tools/prepare-initial-sources.ps1 -SourceRoot 'RUTA/cartas_personajes'` para cotejar seis SHA-256 de SRC-004/005 y copiar los PNG a `evidencia_local/` ignorado. El script rechaza fuentes ausentes o distintas antes de copiar; no sobrescribe copias divergentes. Después, `tools/godot.ps1 -Action test-initial-content` valida el [borrador de 22 definiciones](../data/inicio_competitivo.json), sus fuentes y vínculos; `-Action test-initial-play` prueba el perfil competitivo aislado con contenido compuesto de ensayo. Requieren originales locales; un clon sin ellos falla deliberadamente en autoría. El primero no ejecuta habilidades; el segundo no admite el lote a producto ni cubre compra/limpieza. [Contrato E1](specs/008-preparacion-y-turnos/contenido-inicial-competitivo.md).

E2: desde el inicio, **Jugar partida local de prueba** abre una mesa competitiva en este equipo para 2–4 plazas. El pase de equipo tapa la mano hasta que la siguiente persona confirma su plaza. Usa el borrador E1 promovido solo en memoria, M5/M6/M7 elegidas por semilla y mercado ficticio; no es contenido admitido ni juego en red. `tools/godot.ps1 -Action test-local-competitive` verifica reglas, finales y autoridad; `-Action preview-local` recorre la pantalla con render gráfico y guarda capturas en `tmp/screenshots/e2-*.png`. [Contrato y evidencia](specs/010-primera-partida-local/verification.md).

El ensayo posterior de Trifulca se ejecuta con `tools/godot.ps1 -Action test-integrated-trifulca`. Añade una copia cotejada al perfil competitivo local de 2–4 plazas y comprueba su uso junto a las familias integradas anteriores; su [contrato](specs/011-competitivo-completo/integracion-trifulca.md) mantiene el descriptor en borrador y la admisión E3 abierta. Requiere las fuentes locales cotejadas de los perfiles heredados.

## Fuentes locales del mercado E3

El [auxiliar de preparación](../tools/prepare_market_sources.py) comprueba las seis hojas que necesitan los dieciséis borradores del [cruce de mercado](specs/011-competitivo-completo/registro-admision.md#cruce-de-borradores-del-mercado). Usar Python 3 con biblioteca estándar desde la raíz. Para comprobar un equipo ya preparado, ejecutar `python -B tools/prepare_market_sources.py`. No escribe por defecto. Un error de huella, carpeta o acceso produce salida distinta de cero. Si falta el marcador, el resumen lo indica.

Para preparar otro equipo, utilizar carpetas con los PNG extraídos directamente dentro de ellas, sin cambiar nombres ni orientación. Sustituir la ruta de ejemplo por la carpeta propia. Se puede repetir `--source-root` para buscar variantes en varias carpetas.

```powershell
python -B tools/prepare_market_sources.py --source-root 'C:\ruta\cartas_mercado'
python -B tools/prepare_market_sources.py --source-root 'C:\ruta\cartas_mercado' --apply
python -B tools/prepare_market_sources.py
```

Antes de copiar, comprobar que el primer informe encuentra todas las hojas. Al terminar deben quedar cero pendientes y el marcador presente. En este equipo se recuperaron las hojas 1, 2, 3 y 6 de una copia local archivada. Algunas imágenes de igual nombre tienen otras huellas. Se admite solo el SHA-256 declarado por cada descriptor y el inventario E3.1. Los perfiles con fuentes alternativas mantienen sus propios procedimientos.

Con `--apply` se crea `evidencia_local/.gdignore` antes de las imágenes y se conservan los destinos existentes. Usar carpetas ordinarias sin enlaces ni puntos de reanálisis y un destino NTFS con enlaces físicos. Se copia a un temporal independiente en el destino y se comprueba su huella antes de crear el nombre final sin sobrescribir. Si hay un error de escritura pueden quedar hojas anteriores ya verificadas. Repetir el diagnóstico antes de reintentar. No editar las carpetas durante la preparación, no añadirlas a Git y no distribuir los originales. El auxiliar no abre archivos comprimidos, no descarga imágenes y no prepara E1 ni misiones.

La [regresión sintética](../tests/prepare_market_sources_test.py) se ejecuta con `python -B tests/prepare_market_sources_test.py -v`. La validación en Godot sigue siendo independiente mediante `-Action test-catalog`.

## Mataneblinos en el ensayo competitivo integrado

Con las fuentes locales de E1, misiones y [mercado](#fuentes-locales-del-mercado-e3) preparadas, ejecutar `powershell -NoProfile -ExecutionPolicy Bypass -File tools/godot.ps1 -Action test-integrated-mataneblinos`. La prueba requiere `E3_INTEGRATED_MATANEBLINOS_OK`, salida 0 y ausencia de errores en `tmp/godot/test-integrated-mataneblinos.log`.

Los [casos técnicos](../tests/integrated_mataneblinos_technical.gd) preparan ambas copias, junto a Soldado y Brazo de peltre o con distintos propietarios. Las [partidas naturales](../tests/integrated_mataneblinos_test.gd) usan el ciclo de turnos de Rebelde, con las dos copias visibles en el mercado inicial. La compra con nivel II de Mataneblinos sigue fuera del ensayo por [DUD-011](referencias/dudas.md). Ver [contrato y límites](specs/011-competitivo-completo/integracion-mataneblinos.md).

## Rebelde en el ensayo competitivo integrado

Con las fuentes de E1, misiones y [mercado](#fuentes-locales-del-mercado-e3) preparadas, ejecutar `powershell -NoProfile -ExecutionPolicy Bypass -File tools/godot.ps1 -Action test-integrated-rebelde`. La prueba requiere una copia de Rebelde junto al contenido de Trifulca. Usa 82 instancias de mercado con 70 ficticias. Las marcas `REB_TECHNICAL` y `REB_ROUTE` informan de escenarios sintéticos y recorridos naturales por separado. El éxito completo requiere `E3_INTEGRATED_REBELDE_OK` y salida 0 sin errores.

La [prueba de partida](../tests/integrated_rebelde_test.gd) usa semillas fijas para preparar M5/M6/M7 y exponer la copia. La [batería técnica](../tests/integrated_rebelde_technical.gd) usa otra identidad y una preparación reproducible para comprobar reacciones, restauración y límites de reserva. No usar esos estados como partidas reales. Ver el [contrato](specs/011-competitivo-completo/integracion-rebelde.md) para las interacciones incluidas y pendientes.

## Catálogo de ejecución del ensayo Perseguir

Para repetir las comprobaciones del catálogo local, ejecutar las acciones del lanzador en este orden. La primera crea `tmp/runtime_catalog/` y los artefactos que necesitan las demás. Si falla, resolver la causa antes de seguir.

1. `-Action build-runtime-catalog` construye la muestra de autoría con los originales locales preparados.
2. `-Action test-runtime-authoring` comprueba la reproducibilidad y el rechazo de alteraciones.
3. `-Action test-runtime-catalog` valida la lectura de la muestra de ejecución.

El ensayo usa [funding_fixtures.gd](../tests/funding_fixtures.gd) como fuente técnica ficticia. La huella que fija su manifiesto se calculó con finales CRLF. [La regla de extracción](../.gitattributes) conserva ese formato únicamente para este archivo. Si una copia de trabajo anterior aún lo tiene en LF, comprobar que el contenido coincide con la versión publicada y restaurar solo sus finales de línea a CRLF. No cambiar las huellas del manifiesto para admitir otra variante.

## Activación aislada de Rebelde

Con Godot 4.7.2, ejecutar `powershell -NoProfile -ExecutionPolicy Bypass -File tools/godot.ps1 -Action test-rebelde`. La marca `E3_REBELDE_OK` valida el [ensayo de activación](specs/011-competitivo-completo/rebelde-perfil-aislado.md) sobre GameEngine en competitivo 2–4 con descriptor fijado por huella y escenarios sintéticos. La prueba del original local se ejecuta por separado con Godot y `--headless --path . --script res://tests/rebelde_catalog_test.gd`. Compra, combate, Encender y ejecución integrada siguen pendientes.

## Fuente local de Perseguir (T08.1b25)

Desde la raíz Git, preparar una de las dos copias identificadas de SRC-005 con `powershell -NoProfile -ExecutionPolicy Bypass -File tools/prepare-perseguir-source.ps1 -SourceFile 'RUTA/mercado.3.png'`. El script comprueba SHA-256 antes y después de copiarla. El original se guarda en `evidencia_local/src_005/mercado.3.png` y la copia cotejada en `evidencia_local/src_005/e32/mercado.3.png`. Ambas rutas quedan fuera de Git y de la importación de Godot.

Ejecutar `-Action test-perseguir` para validar el [borrador](../data/perseguir.json) y `-Action test-perseguir-play` para comprobar el perfil aislado. Si la copia E3.2 está preparada, estas pruebas la vinculan en memoria. Para localizar la carta en esa hoja, girarla 90° a la izquierda y buscar la primera fila a la derecha. El constructor del catálogo de ejecución histórico sigue requiriendo el original fijado por su manifiesto. [Identificación E3.2](specs/011-competitivo-completo/verification.md#copia-identificada-para-e32).

## Elecciones M8 (T08.1b16)

`powershell -NoProfile -ExecutionPolicy Bypass -File tools/godot.ps1 -Action test-m8` importa y ejecuta `tests/m8_test.gd`; exige código cero, `P08_M8_OK` y ausencia de ERROR/SCRIPT ERROR. Resultado local: 512 comprobaciones M8 y 8.418 en las quince suites del contrato, revisión independiente favorable; [evidencia](specs/008-preparacion-y-turnos/verification.md#t081b16--implementación-de-elecciones-y-eliminación-m8). No hay interfaz ni partida auténtica que abrir con esta acción. [Contrato y escenarios M8-01–08](specs/008-preparacion-y-turnos/elecciones-m8.md). El perfil selecciona M5/M7/M8 y usa fixtures para el resto del contenido/reservas. Snapshot 5/motor `p08-m8-choices-1/godot-4.7.2`, incompatible con 4 sin migración explícita. Las secciones inferiores conservan versiones históricas.

## Entorno fijado

- Godot **4.7.2 estable**, versión estándar con GDScript, registrada en `.godot-version`.
- Renderizador Compatibility; pantalla de referencia 1280×800, ventana mínima provisional 1024×640. No son todavía los requisitos finales de hardware o accesibilidad.
- PowerShell de Windows para el lanzador. No se necesitan paquetes de Python/Node ni un framework de tests.

La ubicación portátil prevista es `.tools/godot/`, excluida de Git y presente en este PC al verificar T08.2f el 2026-11-10. Un clon no incluye el motor: descargar la [versión oficial](https://godotengine.org/download/archive/4.7.2-stable/), descomprimir allí los ejecutables estándar de Windows x86_64 o indicar su ruta con `-GodotPath`. El lanzador rechaza una versión distinta; no sustituirla silenciosamente por una más reciente.

## Comandos

Desde la raíz del repositorio (la carpeta que contiene project.godot):

```powershell
# Ejecutar la pantalla inicial.
powershell -NoProfile -ExecutionPolicy Bypass -File tools/godot.ps1 -Action run

# Abrir el editor; F6 ejecuta la escena seleccionada y F5 el proyecto.
powershell -NoProfile -ExecutionPolicy Bypass -File tools/godot.ps1 -Action editor

# Importar y comprobar arranque, carga, errores y recuperación.
powershell -NoProfile -ExecutionPolicy Bypass -File tools/godot.ps1 -Action test

# Renderizar una captura y salir mediante el botón de la escena.
powershell -NoProfile -ExecutionPolicy Bypass -File tools/godot.ps1 -Action preview
```

`-ExecutionPolicy Bypass` solo afecta a ese proceso; no cambia la política global del equipo. También se puede abrir project.godot directamente desde Godot 4.7.2.

Si el ejecutable está en otra ubicación, añadir por ejemplo `-GodotPath 'D:/Herramientas/Godot_v4.7.2-stable_win64_console.exe'` o definir `GODOT_BIN` para la sesión. Preferir el ejecutable `_console.exe` para conservar los diagnósticos.

## Qué debe verse

Pantalla en español con dos cartas identificadas como ejemplos, sus nombres y cifras, el estado de carga, Comprobar catálogo y Salir. Las ilustraciones de las cartas todavía no existen; la vista muestra un sustituto. El botón de comprobación recarga el archivo original y no duplica tarjetas.

Las cifras y descripciones de esos ejemplos no son un catálogo oficial ni ejecutan efectos. La pantalla no ofrece todavía una partida o una sala funcional.

## Pruebas y diagnóstico

`-Action test-cycle` importa el proyecto y ejecuta `tests/card_cycle_test.gd`; exige `P08_CYCLE_OK`, código 0 y ausencia de errores de script. Cubre T08.2a: robo/reciclado personal, descarte, limpieza de cartas y composición transaccional con contenido ficticio en siete configuraciones. No ejecuta turnos completos, efectos ni el mazo rival. Como el resto de acciones, admite `-GodotPath`.

La acción `test` importa primero el proyecto y ejecuta `tests/startup_test.gd` sin interfaz gráfica. Debe finalizar con `P03_STARTUP_OK` y código 0. Se prueban archivo ausente, JSON inválido, raíz incorrecta, entrada no objeto, IDs ausentes/no textuales/vacíos/duplicados y recuperación de la pantalla. Los ocho mensajes `ERROR` precedidos por `FALLO ESPERADO` forman parte de esos casos negativos; una comprobación fallida produce código distinto de cero.

La captura requiere sesión gráfica y renderizador; queda en `tmp/screenshots/main-screen.png`. Logs por acción en `tmp/godot/`. Los archivos de entrada de las pruebas quedan en `tmp/test-fixtures/`. El lanzador crea `tmp/.gdignore` para no importar esos intermedios como recursos del juego.

Godot crea sus datos normales de aplicación en el perfil de Windows. En herramientas restringidas puede requerir permiso de ejecución para escribir ahí. En T08.2f, redirigir APPDATA a una carpeta temporal no resolvió `Safe save failed` durante importación; las pruebas finales usaron ejecución fuera del sandbox con el perfil normal, sin cambiar ajustes globales. El lanzador rechaza errores de importación o de script incluso con salida nativa cero y contempla la conversión de stderr a ErrorRecord en Windows PowerShell.

Para revisar una copia limpia, copiar solo `.godot-version`, project.godot y las carpetas scripts, scenes, assets, data, tests y tools a una carpeta nueva sin `.godot/`; ejecutar `test` allí indicando la ruta absoluta del motor con `-GodotPath`.

La evidencia concreta de esta fase está en [SPEC-003](specs/003-arranque-godot/verification.md). La distribución de un ejecutable a los amigos corresponde a P18.

## Ensayo de conexión de P04

Desde el inicio, pulsar **Probar conexión**. También se puede abrir directamente con `-Action network`; `-Action test-network` ejecuta el ensayo con procesos independientes y `-Action preview-network` captura la interfaz. Usan el mismo lanzador y versión de motor.

Pasos para dos ventanas y futura prueba entre redes: [guía de conexión](prueba-de-conexion.md). La prueba local no acredita conectividad externa ni recuperación de partida.

## Maqueta del tablero de P05

**Ver tablero** desde el inicio o `-Action board` en el lanzador. `-Action preview-board` ejecuta la verificación visual con Godot, guarda seis capturas y debe terminar con `P05_BOARD_OK`. Requiere sesión gráfica; no usa red. [Diseño, controles y resoluciones](diseno-visual.md).

## Contrato del catálogo de P06

`-Action test-catalog` ejecuta comprobaciones de estructura, referencias, revisión, recursos y recuperación, con marca P06_CATALOG_OK. Dos fallos de carga se anuncian como esperados; un SCRIPT ERROR siempre hace fallar el lanzador, aunque Godot devuelva código cero. Logs en tmp/godot/test-catalog.log. [Contrato](contrato-catalogo-v1.md) y [captura por lotes](captura-de-cartas.md).

## Estado estructural de P07

`-Action test-state` importa y ejecuta tests/game_state_test.gd: exige P07_STATE_OK y rechaza ERROR/SCRIPT ERROR incluso con código 0. Actualmente son 2.004 comprobaciones tras T08.2f (1.725 al cierre local de P07) sobre fixtures ficticios: siete configuraciones, referencias/zonas, rival, resoluciones pendientes, copias profundas y entradas malformadas. Un WARNING anunciado corresponde al rechazo esperado de un snapshot. No ejecuta reglas ni acciones, no abre una partida y no prueba privacidad de clientes. Logs en tmp/godot/test-state.log; contrato y evidencia en [SPEC-007](specs/007-estado-y-acciones/verification.md).

En este equipo (2026-10-28) el motor está en Descargas y se indica mediante -GodotPath; no se presupone que .tools/godot exista en todos los clones. La ruta local exacta se conserva solo en la evidencia, no se incrusta en el lanzador.

## Núcleo de acciones de P07

`-Action test-engine` importa y ejecuta `tests/game_engine_test.gd`, exige `P07_ENGINE_OK` y rechaza ERROR/SCRIPT ERROR. Son 102 comprobaciones con manejadores ficticios: transacción atómica, revisiones, RNG reproducible, recibos, reintentos, resolución pausada, vistas propias/ajenas y entradas inválidas. Los WARNING provienen de candidatos rechazados esperadamente. No hay aún acciones de cartas reales ni interfaz de partida. Evidencia y límites en [SPEC-007](specs/007-estado-y-acciones/verification.md).

## Preparación estructural de P08

`-Action test-setup` importa y ejecuta `tests/game_setup_test.gd`, exige `P08_SETUP_OK` y rechaza ERROR/SCRIPT ERROR. Son 147 comprobaciones en Godot 4.7.2 sobre siete configuraciones, manifiestos, existencias, reparto, orden, bonificaciones y rival. El fixture marca definiciones ficticias como verificadas solo para aislar el contrato técnico; el catálogo real sigue sin una definición verificada. No hay pantalla ni prueba manual asociada a P08 todavía. [Evidencia y límites](specs/008-preparacion-y-turnos/verification.md).

### Limpieza interna de turno (T08.2b)

`-Action test-cleanup` ejecuta `tests/turn_cleanup_test.gd` y exige la marca `P08_CLEANUP_OK`. Es una API interna con fixtures ficticios; no ofrece un turno jugable. Parte de una fase limpieza autorizada y comprueba cierre atómico, guardias y entrega a inicio/rival. T08.2c añade devolución de Atium usado; los efectos aún no modelados siguen bloqueados. [Contrato y evidencia](specs/008-preparacion-y-turnos/verification.md#t082b--cierre-interno-de-limpieza).

### Secuencias reanudables (T08.2f)

`-Action test-sequence` ejecuta `tests/sequence_test.gd` y exige `P08_SEQUENCE_OK`, código 0 y ausencia de errores de script. Comprueba registro cerrado, pausa/carga/respuesta, rollback, RNG, cierres únicos, reintentos, proyecciones y límites con programas ficticios. El estado usa esquema 2/motor `p08-sequence-1/godot-4.7.2`; rechaza snapshots previos sin migración. No implementa cartas oficiales ni un turno jugable. Resultados y comandos finales en [evidencia T08.2f](specs/008-preparacion-y-turnos/verification.md#t082f--implementación-de-secuencias-reanudables).

`-Action test-deferred` ejecuta DIF-01–03 y exige `E3_DEFERRED_OK`. Comprueba persistencia entre turnos, restauración, privacidad y cierre atómico con dos plazas y catálogo ficticio. [Evidencia](specs/011-competitivo-completo/verification.md#ensayo-de-efectos-diferidos-y-reacciones-verificado).

`-Action test-finalization` ejecuta FIN-03 y exige `E3_FINALIZATION_OK`. Comprueba el cierre atómico, la restauración y el rechazo de acciones posteriores con dos plazas y catálogo ficticio. [Evidencia](specs/011-competitivo-completo/verification.md#ensayo-de-finalización).

`-Action test-integrated-trial` ejecuta INT-E3-01–03 y exige `E3_INTEGRATED_OK`. Verifica el recorrido ficticio integrado, casos adversos, restauración y privacidad. [Evidencia](specs/011-competitivo-completo/verification.md#primer-ensayo-integrado-verificado).

### Primer efecto de carta (T08.2h)

`-Action test-funding` ejecuta `tests/funding_play_test.gd`, exige `P08_FUNDING_OK` y rechaza ERROR/SCRIPT ERROR incluso con código 0. Comprueba juego Funding con aplicar/omitir, perfil completo, rechazos, recibos/carga, límites y privacidad en competitivo 2–4. El fixture sitúa `libre` expresamente; no ejecuta entrenamiento ni turno completo. Su versión original fue `p08-funding-1/godot-4.7.2`. La versión vigente figura en el apartado de inicio competitivo. [Evidencia y límites](specs/008-preparacion-y-turnos/verification.md#t082h--implementación-de-funding).

### Avance de entrenamiento competitivo

`-Action test-training` importa y ejecuta `tests/training_advance_test.gd`, exige `P08_TRAINING_OK` y rechaza errores de Godot. Recorre la pista competitiva de 2 a 4 plazas, comprueba los límites, niveles y Atium, y verifica el rechazo atómico y la conservación de cierres Funding. Usa un perfil técnico aislado y un fixture. [Evidencia T08.1b2](specs/008-preparacion-y-turnos/verification.md#t081b2--operación-interna-de-avance-competitivo).

En este PC el ejecutable estándar se comprobó en `C:/Users/pablo/Downloads/godot/Godot_v4.7.2-stable_win64_console.exe`. Si falta `.tools/godot/`, indicar la ruta local con `-GodotPath`.

### Inicio competitivo aislado

`-Action test-start` ejecuta `tests/competitive_start_test.gd` y exige `P08_START_OK`. Cubre los escenarios INI-01–05 del [contrato de inicio](specs/008-preparacion-y-turnos/inicio-competitivo.md) con contenido de prueba. La versión de motor de los snapshots es `p08-start-1/godot-4.7.2`, con esquema 2. Las versiones anteriores requieren una migración explícita para ser admitidas.

### Catálogo de misiones

La carga de arranque usa `data/cartas.json`. Para comprobar aparte las ocho misiones españolas con Godot 4.7.2, usa la carpeta de SRC-005 que contiene los dos PNG originales.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/prepare-mission-sources.ps1 -SourceDirectory 'C:/Users/pablo/Documents/Digitalizaciones/Digitalizaciones/cartas_personajes/misiones'
powershell -NoProfile -ExecutionPolicy Bypass -File tools/godot.ps1 -Action test-missions
```

El preparador comprueba ambas huellas, conserva las copias idénticas y señala los destinos discordantes. Las copias de `evidencia_local/` quedan fuera de Git y de la importación de recursos. `test-missions` carga explícitamente `data/misiones.json` y contrasta cada premio, localizador y fuente. [Contrato y alcance](specs/008-preparacion-y-turnos/catalogo-misiones.md).

### Avance automático de misiones (T08.1b12)

`-Action test-mission-advance` ejecuta `tests/mission_advance_test.gd` y exige `P08_MISSION_ADVANCE_OK`, código 0 y ausencia de errores de script. Requiere las fuentes locales de misiones preparadas mediante el comando del apartado anterior. Usa las definiciones reales M5/M6/M7 y componentes/reservas netas ficticios de autoridad; verifica gasto, primeros, premios, rollback, recibos, restauración y victoria antes de premios. Su versión original fue `p08-missions-1/godot-4.7.2`, esquema 3; T08.1b14 actualiza el motor compartido a esquema 4. No abre UI ni un turno completo de producto. [Evidencia y límites](specs/008-preparacion-y-turnos/verification.md#t081b12--resolutor-automático-de-misiones-m5m6m7).

### Permanentes de misión (T08.1b14)

`-Action test-permanents` importa y ejecuta `tests/permanents_test.gd`, exige `P08_PERMANENTS_OK` y rechaza ERROR/SCRIPT ERROR aunque el proceso termine con cero. Usa el mismo lote local de fuentes de misiones, perfil M3/M4/M7, pista/componentes y reservas ficticias. Comprueba llegadas, inicio único con M3, mano nueva 5/6 con M4, rechazos atómicos, recibos, carga, finales y privacidad. Snapshot 4/motor `p08-permanents-1/godot-4.7.2`, sin migración implícita desde esquema 3. Los estados de limpieza proceden de una fuente fixture fiable; no prueban combate, Target, transición desde libre ni una partida completa. [Resultados y revisión](specs/008-preparacion-y-turnos/verification.md#t081b14--implementación-de-permanentes-m3m4).

### Refresco y capacidad de M1 (T08.1b18)

`-Action test-m1` importa y ejecuta `tests/m1_test.gd`, exige `P08_M1_OK` y rechaza ERROR/SCRIPT ERROR incluso con código 0. Preparar antes las fuentes SRC-005 según el apartado de catálogo de misiones. Usa las ocho misiones reales completas y un perfil aislado M1/M5/M7 con componentes/reservas inertes ficticios. Comprueba selección obligatoria, vacío automático, cima directa, capacidad base+bonus, carga de elecciones, privacidad, límites, duplicados y rollback en competitivo 2/3/4. La validación repetida de los originales físicos puede hacer que la suite tarde varios minutos sin imprimir resultados intermedios.

El esquema de esa entrega era **6**, motor `p08-m1-refresh-1/godot-4.7.2`, sin migración implícita desde snapshot 5; T08.1b20 actualiza el esquema compartido a 7. Las versiones de apartados anteriores describen sus entregas originales. No habilita quema, activación, inicio, limpieza, UI ni red de producto. [Contrato](specs/008-preparacion-y-turnos/elecciones-m1.md) y [resultado de ejecución/revisión](specs/008-preparacion-y-turnos/verification.md#t081b18--implementación-de-premios-m1).

### Objetivos y premios M2 (T08.1b20)

`-Action test-m2` importa y ejecuta `tests/m2_test.gd`, exige `P08_M2_OK` y rechaza ERROR/SCRIPT ERROR incluso con código 0. Preparar antes SRC-005 como en catálogo de misiones. Perfil cerrado M2/M5/M7 para competitivo 2–4, aliados inertes fixture: selección obligatoria propia/rival, vacío automático, traslado al descarte del propietario, permanente/inicio interno, restauración, privacidad y presupuestos. Las validaciones repetidas de las fuentes físicas pueden tardar varios minutos sin salida intermedia.

Esquema de esa entrega **7**, motor `p08-m2-defeat-1/godot-4.7.2`, sin migración desde 6. El inicio es una entrada de autoridad; no hay turno completo, limpieza, quema, cartas ni UI/red de producto. Defender, Cloud y otros textos de aliados siguen pendientes de catálogo/contrato e implementación. [Contrato](specs/008-preparacion-y-turnos/elecciones-m2.md) y [evidencia](specs/008-preparacion-y-turnos/verification.md#t081b20--implementación-de-objetivos-y-premios-m2).

### Integración de misiones M1–M8 (T08.1b22)

`-Action test-integrated-missions` importa y ejecuta `tests/integrated_missions_test.gd`; exige `P08_INTEGRATED_MISSIONS_OK`, código 0 y ausencia de ERROR/SCRIPT ERROR. Preparar SRC-005 como en catálogo de misiones. La suite usa catálogo real de misiones y demás componentes/reservas inertes fixture: admisión de 56 subconjuntos en 2/3/4 plazas, casillas/primeros/posteriores, elecciones combinadas, permanentes, inicio/cierre internos, RNG, restauración, privacidad y límites. Las validaciones de huellas de los originales físicos pueden tardar varios minutos sin salida intermedia.

Esquema compartido **8**, motor `p08-integrated-missions-1/godot-4.7.2`, sin migración implícita desde 7. El servicio no prepara una partida de producto ni expone cartas, combate, entrada pública a limpieza, UI o red. Defender/Cloud y modos con rival mantienen sus puertas. [Contrato](specs/008-preparacion-y-turnos/integracion-misiones.md) y [evidencia](specs/008-preparacion-y-turnos/verification.md#t081b22--integración-de-misiones-m1m8).
