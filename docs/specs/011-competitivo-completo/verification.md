# E3.1 — Verificación y traspaso

## Contrato de Lanzamonedas en el corte competitivo local

2026-12-03. Base publicada/local `f4ef0fa36a044fb8c981a6ba9e1e3d18155e7d13`, `main` limpia tras consultar GitHub. [Tarea](tasks.md#contrato-de-lanzamonedas-en-el-corte-competitivo-local) · [contrato](integracion-lanzamonedas.md). R2 documental por efecto persistente que observa aceros, Defensa 3, derrota directa con Defensores/Esconderse, nivel II y convivencia con Asesinar. Se fijó un perfil propuesto de 82 instancias con una Lanzamonedas cotejada y una menos de fixture E2; compra/ciclo, activaciones observadas, ventanas, guardias de contenido, restauración y pruebas futuras. La secundaria del descriptor sigue `pendiente` en catálogo v5: modelarla estructuralmente y verificarla es el primer paso antes del código integrado. No se modificaron código ni datos ni se ejecutó Godot; este cierre solo acredita el contrato.

`sdd_rules` (GPT-6.1 Sol, alto), solo lectura, contrastó SRC-001 pp. 7–11/15–20, SRC-002/FAQ oficial de enero 2025 consultada el 2026-12-03, SRC-005 hoja 1, REG-019/024–026/031/037/038/051/058 y DEC-031/053/054. Dictamen favorable del contrato; precisó que Fulgurar acero cuenta como una quema y refrescar no permite reutilizarla en el mismo turno, que un Aliado no es metal, y que Riot se excluye por su errata universal. `sdd_reviewer` (GPT-6.1 Sol, alto), solo lectura, detectó que las rutas heredadas aceptan solo Soldado/Brazo y pidió separar el efecto de Lanzamonedas de su papel como objetivo; corregido en el contrato. Dictamen final favorable, sin bloqueantes. Sin issue ni dispensa. Ocho documentos con enlaces locales comprobados, sin rutas inexistentes; `git diff --check` sin errores. E3, admisión, prioridad entre titulares, Target propio automático con Defensor, otros modos, red y distribución siguen abiertos. Siguiente paso: modelar la secundaria de Lanzamonedas en catálogo v5, con pruebas y revisión, antes de integrarla en la autoridad local.

## Integración de Asesinar en el corte competitivo local

2026-12-03. Base publicada/local `31549c3bb57e3d47746cf0dbcf2d3f5c40d8d523`, `main` limpia tras consultar GitHub. [Tarea](tasks.md#integración-de-asesinar-en-el-corte-competitivo-local) · [contrato](integracion-asesinar.md). R2 por compra y Empujar, dos aceros, derrota directa con ventana privada, RNG, restauración y final. El perfil `integrated_asesinar_play.gd` añade una copia cotejada de Asesinar al corte E2 + Soldado/Brazo + Sobrevivir + Esconderse, sustituyendo un fixture y conservando 82 instancias. Promueve el descriptor solo en memoria; `data/asesinar.json` sigue en borrador. Los hooks mínimos del perfil Esconderse permiten un segundo programa de reacción sin cambiar su resultado previo. El despachador añade la prueba dirigida. No hay admisión E3 ni interfaz remota.

Godot 4.7.2: focales de primaria/Empujar, secundaria, Defensores, Esconderse, metal, nivel II, reciclado, privacidad, identidades y rechazos **186 + 11 + 45** comprobaciones, código 0, sin `ERROR`/`SCRIPT ERROR` (`tmp/asesinar-dev-edges-final.log`, `tmp/asesinar-dev-direct-final.log`, `tmp/asesinar-dev-review-edges-final.log`). Recorridos naturales 2/3/4 plazas **541/465/735** comprobaciones, cada uno código 0 y marcador `E3_INTEGRATED_ASESINAR_OK` (`tmp/asesinar-dev-natural-final-{2,3,4}.log`): compra/ciclo y Empujar real con reposición, RNG, restauración/reenvío, reacción en ventana/cierre y victoria `winner_id=p1`, `reason=ultimo_superviviente`. Esconderse integrado **1944**, Asesinar aislado **711**, catálogo **1267**, estado **2075**, motor **102**, E2 **4081**, combate integrado **2415** y Sobrevivir integrado **1737** aprobados, código 0 y marcadores respectivos (`tmp/asesinar-dev-reg-*.log/.exit`); catálogo incluye dos fixtures negativos con errores de carga esperados.

`sdd_rules` (GPT-6.1 Sol, alto), solo lectura, contrastó SRC-001 pp. 7–10/15–20, SRC-002/FAQ actualizada enero 2025, SRC-005, REG-019/021/024/025/031/037/038/050/051/068–070 y DEC-031/053/054/058. Dictamen favorable del contrato competitivo; la precedencia entre disparador nivel II y reposición de compra es una inferencia técnica conservada y declarada, probada con reciclado; no acredita el escudo del Adversario en cooperativo/solitario. `sdd_reviewer` (GPT-6.1 Sol, alto), solo lectura, revisó código y pruebas sin bloqueantes; dictamen final favorable sobre la memoria, sin bloqueantes. Sin issue ni dispensa. Persisten prioridad entre titulares de Esconderse, rechazo de Target propio automático con Defensor, contenido E3, admisión, otros modos, red y distribución. Primer paso posterior propuesto: contratar la siguiente familia cotejada en el corte integrado, conservando las puertas de admisión.

## Modelo estructurado de Asesinar

2026-12-02. Base publicada/local `aa68522a484aa33d7a3b4efefac80cfc3853d727`, `main` limpia tras consultar GitHub. [Tarea](tasks.md#modelo-estructurado-de-asesinar-como-requisito-de-integración) · [contrato](../../contrato-catalogo-v1.md#habilidades-condiciones-y-efectos) · [decisión técnica](../../decisiones.md#dec-058--modelo-estructurado-de-asesinar). R2 por catálogo, orden de dos aceros, Empujar y derrota directa con Defensor/Esconderse. El borrador `data/asesinar.json` reemplaza las dos notas pendientes: primaria de acero con +3 combate y Empujar 1 opcional, adicional con un nuevo acero condicionado a primaria anterior y derrota directa de aliado rival protegido y reactivo. El validador v5 exige campos, contextos y referencias exactas; no ejecuta efectos ni promueve el descriptor al producto. Se actualizó y normalizó para LF/CRLF la huella del perfil aislado.

Godot 4.7.2: catálogo **1267** comprobaciones, código 0, marcador `P06_CATALOG_OK` (`tmp/asesinar-model-catalog-final.log`); el error de carga de un fixture negativo demasiado grande es esperado. Asesinar aislado **711**, código 0, marcador `E3_ASESINAR_OK` (`tmp/asesinar-model-isolated.log`). Regresiones Esconderse **503** y Brazo+Esconderse **1115**, ambas código 0, sin `ERROR`/`SCRIPT ERROR` (`tmp/asesinar-model-reg-*.log`). Pruebas adversas de operación fuera de contexto, campos ajenos, forma, objetivo, orden y referencia ausente/propia/futura. La ejecución integrada, compra/ciclo y ventana real quedan para la siguiente entrega; estas pruebas no las acreditan.

`sdd_rules` (GPT-6.1 Sol, alto), solo lectura, contrastó SRC-001/002/FAQ/005, REG-019/021/024/025/031/037/038/050/051/068–070 y DEC-053/054: primaria y secundaria exigen aceros distintos y orden, Empujar puede omitirse, la derrota directa no consume combate, y Esconderse es aplicable según DEC-054. La forma del contrato es una decisión técnica, no una regla adicional. `sdd_reviewer` (GPT-6.1 Sol, alto), solo lectura, emitió dictamen final favorable sobre código, descriptor, huella, contrato, DEC-058, pruebas y memoria; sin bloqueantes. Enlaces locales y diff comprobados. Sin issue ni dispensa de controles; la dispensa humana para continuar objetivos en este chat solo afecta la frontera de sesión. Sin medición de tokens/coste. Siguiente paso: integrar Asesinar por ID en la autoridad local existente, incluyendo compra, ciclo, Empujar, nivel II y derrota directa con Esconderse; E3, admisión, otros modos y distribución siguen pendientes.

## Implementación de Esconderse en el corte integrado

2026-12-02. Base publicada/local `411b2fca2592ebf9be062642371f79566d026124`, `main` limpia tras consultar GitHub. [Tarea](tasks.md#implementación-de-esconderse-en-el-corte-integrado) · [contrato](integracion-esconderse.md). R2 por ventana privada, combate, Target, identidad y restauración. El perfil local nuevo añade dos Esconderse cotejadas a E2 + Soldado/Brazo + Sobrevivir, manteniendo 82 copias y una autoridad. Promueve el descriptor solo en memoria; los datos siguen en borrador y no se admite el catálogo E3. La primaria cura hasta 3 con cobre, Savant concede 2 de combate al usar la carta como cobre/bronce, y la reacción permite salvar un Defensor ante ataque ordinario con combate gastado. La limpieza, el inicio y las misiones posteriores conservan el registro de secuencias cerrado.

Godot 4.7.2: dirigida completa **1933** comprobaciones, código 0, sin `ERROR`/`SCRIPT ERROR` (`tmp/hide-agent-final2.log`); 39 comprobaciones focales posteriores, código 0 (`tmp/hide-agent-guards-final.log`). Incluye compra y ciclo de carta/Defensor, reacción desde mano tras limpieza propia, elección de dos copias, omisión, reataque, privacidad, fuentes de cobre, salud 30/38/40, Savant cobre/bronce, refresco, nivel II, Target inicial/adquirido con Defensa 2/3 y remanente menor/igual/mayor, identidad ajena, rechazos atómicos, restauración/reenvío en ventana y cierre, misión tras la reacción y victoria natural en 2/3/4 plazas. Siete regresiones directas aprobadas, todas código 0: E2 **4081**, combate integrado **2415**, Sobrevivir integrado **1737**, Esconderse aislado **503**, estado **2075**, motor **102** y catálogo **1149** (`tmp/hide-reg-*.log`). El catálogo emite un error esperado al cargar un fixture negativo que supera el límite técnico; su marcador final es correcto.

El contraste de reglas `sdd_rules` (GPT-6.1 Sol, alto), solo lectura, detectó un rechazo excesivo de Target adquirido al comparar daño original con remanente; corregido y cubierto por la matriz focal. `sdd_reviewer` (GPT-6.1 Sol, alto), solo lectura, emitió dictamen final favorable sobre código, pruebas y documentación tras confirmar regresiones y memoria. Dos titulares elegibles siguen rechazados con inferencia de manos documentada; Target propio automático con Defensor que podría caer se rechaza sin depender de manos. Derrota directa, varios reactores sin filtración, modos restantes, remoto, admisión y distribución permanecen pendientes. Sin issue ni dispensa de controles; la dispensa humana de continuidad de varios objetivos en este chat solo afecta la frontera de sesión. Sin medición de tokens/coste. Siguiente paso: contratar e integrar otra familia cotejada en esta autoridad, conservando los límites de reacción y las puertas E3.

## Modelo estructurado de la reacción de Esconderse

2026-12-02. Base publicada/local `dfe960b71ebea665e50171b63924b41e707dc74a`, `main` limpia tras `fetch`. [Tarea](tasks.md#modelo-estructurado-de-la-reacción-de-esconderse) · [contrato](../../contrato-catalogo-v1.md#habilidades-condiciones-y-efectos) · [decisión técnica](../../decisiones.md#dec-057--operación-estructurada-de-reacción-a-derrota-de-aliado). R2 por catálogo y reglas. El validador v5 admite la pareja cerrada `derrota_aliado_pendiente`/`evitar_derrota` solo en una Acción con momento reacción, condición raíz y efecto único ligado al aliado del evento. Rechaza uso en otros tipos de carta, momentos, efectos mezclados y campos ajenos; no ejecuta la ventana ni lee notas como código. El descriptor borrador de Esconderse ahora declara primaria curar3, reacción y Savant cobre/bronce +2 ataque, sin promocionarlo al producto. Se actualizaron las huellas normalizadas de sus dos perfiles aislados; el perfil aislado simple ahora normaliza LF/CRLF.

Godot 4.7.2: `test-catalog` **1149** comprobaciones, código 0 (`tmp/esconderse-model-catalog.log`); sus dos errores de carga negativa son esperados. `test-esconderse` **503** y `test-brazo-esconderse` **1115**, código 0 (`tmp/esconderse-model-test-*.log`). Se inició adicionalmente `test-runtime-catalog`, ajeno a los archivos de ejecución afectados; no produjo resultado tras más de 12 minutos y se interrumpió, sin atribuirlo a un fallo del cambio (`tmp/esconderse-model-test-runtime-catalog.log`). No se usa como evidencia de aceptación ni de regresión aprobada. `sdd_rules` (GPT-6.1 Sol, alto), solo lectura, contrastó SRC-001/005, FAQ, REG-023/024/037/038/051 y DEC-054: condición legal antes de derrota, descarte propio fuera de turno, gasto ordinario conservado y derrota directa sin coste nuevo. `sdd_reviewer` (GPT-6.1 Sol, alto), solo lectura, revisó código, descriptor, huellas, pruebas y memoria y emitió dictamen final favorable para este alcance, sin bloqueantes. Enlaces locales, anclas y diff comprobados. Sin issue ni dispensa de controles; continúa la dispensa humana limitada de frontera de sesión. Sin medición de tokens/coste. Primer paso siguiente: implementar el perfil integrado de Esconderse sin asumir prioridad ni continuación automática de Target propio.

## Contrato de Esconderse en el corte integrado

2026-12-02. Base publicada/local `27acc5ee6c9154b7652a8f198d5afb00e16f60fb`, `main` limpia tras `fetch`. [Tarea](tasks.md#contrato-de-esconderse-en-el-corte-integrado) · [contrato](integracion-esconderse.md). R2 documental: define un perfil futuro con dos Esconderse junto a E2, Soldado, Brazo y Sobrevivir, manteniendo 82 copias y una autoridad. Contrata compra/ciclo, primaria cobre, Savant, reacción a derrota ordinaria, nivel II, identidad, privacidad y restauración. Separa los disparadores de derrota directa todavía ausentes, la prioridad de varios titulares y la continuación automática de Target propio; no añade código ni admite el mercado E3.

`sdd_rules` (GPT-6.1 Sol, alto), solo lectura, contrastó SRC-001/002/005, FAQ actual, REG y DEC-031/054. `sdd_reviewer` (GPT-6.1 Sol, alto), solo lectura, detectó cuatro límites omitidos: limpieza de mano, Defensor derrotado automáticamente por Target propio, inferencia de manos al rechazar múltiples titulares y condición/efecto `pendiente` de reacción. Se corrigieron junto con la hora de robo, y emitió dictamen documental final favorable. Enlaces locales, anclas, rutas y diff comprobados. No se ejecutó Godot porque esta entrega solo modifica documentos. Sin issue ni dispensa de controles; continúa la dispensa humana limitada de frontera de sesión registrada en tasks. No hay medición de tokens/coste. Primer paso siguiente: especificar la representación estructurada de la reacción, implementar y probar este perfil con los límites explícitos; E3, admisión y distribución permanecen abiertas.

## Implementación de Sobrevivir en el corte integrado

2026-12-02. Base publicada/local `2dfe00961f98b31872a8dd7a2029731e5d7805ef`, `main` con cambios locales propios tras `fetch`; [tarea](tasks.md#implementación-de-sobrevivir-en-el-corte-integrado) y [contrato](integracion-sobrevivir.md). El perfil nuevo conserva una sola autoridad E2 + Soldado/Brazo y sustituye dos fixtures por las dos copias cotejadas de Sobrevivir, promocionadas solo en memoria. Vincula las fuentes y descriptores a un hash normalizado fijo y mantiene en su identidad la dependencia heredada de Soldado/Brazo. No cambia el catálogo ni admite la carta al producto.

La dirigida Godot 4.7.2 `test-integrated-survive` pasó con **1736** comprobaciones, código 0, `E3_INTEGRATED_SURVIVE_OK`, sin `ERROR`/`SCRIPT ERROR` (`tmp/survive-final-full.log`). Tres partidas naturales 2–4 compraron Sobrevivir y Soldado, ciclaron las mismas instancias, llevaron salud a 30 por combate/Target, curaron 30→33→37 con dos pagos de peltre, activaron un Defensor, limpiaron y alcanzaron victoria en la misma autoridad. También cubren segundo ciclo de la misma copia, restauración/reenvío tras pagos, limpieza y final, y proyecciones por plaza. Casos técnicos separados cubren salud 38/40 con pagos, omisión, dos copias, uso como peltre/estaño y refresco, cuatro orígenes, cupo agotado frente a carta/fulguración, nivel II, identidad y catálogo/manifiesto adulterados. El caso de desbordamiento se corrigió tras la revisión: usa una clave String normalizada para cargar un contador en `MAX_INT` y comprueba el rechazo atómico del pago que lo superaría. Solo este caso técnico cambió después de la dirigida completa; la suite de bordes final pasó con **113** comprobaciones, código 0 y sin `ERROR`/`SCRIPT ERROR` (`tmp/survive-edges-overflow-final.log`).

Seis regresiones aprobadas, todas código 0: E2 **4081**, corte integrado previo **2415**, Sobrevivir aislado **157**, estado **2075**, motor **102** y catálogo **1112** (`tmp/survive-reg-*.log`). El error esperado del caso negativo del catálogo no es fallo de suite. Contraste independiente `sdd_rules` (GPT-6.1 Sol, alto), solo lectura: SRC-001 pp. 7–8/10–11/16–17, SRC-002/FAQ actual, REG-014/016/017/019/021–023/025/031/035 y DEC-031 coinciden con pagos, cupo, salud, combustible, aliados y nivel II. Sin desajustes nuevos; no reabre modo cooperativo ni rival. `sdd_reviewer` (GPT-6.1 Sol, alto) detectó dos P2, identidad por descriptor no fijado y falso positivo de desbordamiento por clave StringName. Ambos corregidos; tras revisar los logs finales, pagos, marcas, vistas, restauración, memoria y delta emitió dictamen favorable sin bloqueantes. Solo se retiraron mensajes de progreso del test tras los últimos logs; no cambió su comportamiento. Sin dispensa de controles. La dispensa humana de continuidad de varios objetivos en este chat se limita a la frontera de sesión y ya consta en tasks; no hay medición de tokens/coste. Siguiente paso: contratar otra familia cotejada para el mismo perfil; E3, admisión y distribución permanecen abiertas.

## Contrato de Sobrevivir en el corte integrado

2026-12-01. Base publicada/local `7c38a8e157e0bab54914e235b397f6dc0a74712d`, `main` limpia tras `fetch`. [Tarea](tasks.md#contrato-de-sobrevivir-en-el-corte-integrado) · [contrato](integracion-sobrevivir.md). R2 documental: define un perfil nuevo que conserva el corte previo, sustituye dos fixtures por las dos copias cotejadas de Sobrevivir y exige primaria/adicional con pagos distintos, salud máxima, combustible, nivel II, observación de Defensores y continuidad hasta victoria. Separa el manifiesto provisional de admisión y distribución E3; no cambia código, catálogo ni motor.

`sdd_reviewer` (GPT-6.1 Sol, alto), solo lectura, detectó un P2 de reglas: el texto inicial restringía por cupo también carta y fulguración, contrario a REG-014/016. Se corrigió para limitarlo a quema ordinaria de ficha/Atium y se añadió caso con cupo lleno. También se aclaró identidad nueva y ubicación de las dos copias entre mazo/mercado. Enlaces locales, anclas y diff comprobados; no se ejecutó Godot porque es solo contrato. Coordinador: especificación y memoria; un revisor independiente, ninguna dispensa de controles. Continúa la instrucción humana limitada de varios objetivos en este chat, registrada en tasks; tokens/coste no disponibles. Siguiente paso: implementar y probar el perfil Sobrevivir integrado antes de otra familia.

## Implementación del primer corte integrado de combate

2026-12-01. Base publicada/local `3ffbb2853d0020748196190586146786f837c44c`, `main` limpia tras `fetch`. [Tarea](tasks.md#implementación-del-primer-corte-integrado-de-combate) · [contrato](integracion-combate-competitivo.md). R2 por autoridad, combate, identidad y restauración. El perfil nuevo extiende E2 mediante hooks de identidad, validación cerrada de mercado y primaria de compra; conserva E2 sin cambio de resultado. Un solo `GameEngine` y un solo estado reciben los 80 fixtures de mercado E2 más una copia de Soldado y otra de Brazo, promocionadas exclusivamente en memoria. Se vinculan los descriptores y huellas físicas ya cotejados; la habilidad pendiente de Defensor se sustituye en la copia de prueba por `rasgos.escudos` y un resolutor cerrado. El original y los borradores no se distribuyen.

`IntegratedCombatPlay` añade juego/activación de aliado, ataque individual, compra con nivel II y combate sobre el mismo estado; traduce sus marcas de combate al relevo/limpieza E2. Una quema de peltre de ficha, fulguración, carta Acción/Entrenamiento o Atium permite observar una vez ambos aliados. REG-025 excluye los aliados como combustible. REG-031/DEC-031 permite la primaria del aliado al comprar con nivel II, sin quemar metal, y después eliminarlo. La corrección de la revisión retiró un incremento doble de peltre tras fulgurar; la suite exige exactamente una quema. El perfil tiene identidad propia; no carga snapshots E2 ni acepta catálogo alterado.

Godot 4.7.2: `test-integrated-combat` final **2415** comprobaciones, código 0, `E3_INTEGRATED_COMBAT_OK`, sin `ERROR`/`SCRIPT ERROR` (`tmp/integrated-combat-full-final.log`). Tres partidas 2–4 con semilla fijada recorren en un mismo registro preparación, compra de ambos aliados, descarte/robo/mano/juego, quema, activación +1/+2, ataque explícito a cada Defensor, limpieza, victoria por último superviviente y restauración tras fronteras y final. Casos dirigidos verifican cuatro orígenes de peltre, nivel II de ambos aliados, protección, Target propio, rechazo atómico, vistas, reenvío, identidad y contenido adulterado. Cinco regresiones en `tmp/integrated-combat-reg-*.log`: E2 **4081**, Soldado+Brazo **1074**, estado **2075**, motor **102** y catálogo **1112**, código 0; el error esperado del caso negativo del catálogo no es fallo de suite. Ningún código base cambió tras esas regresiones; solo cambió el perfil nuevo y sus pruebas. Los dos `.import` regenerados por Godot se restauraron tras comprobar que no tenían cambios de contenido.

Revisión independiente: `sdd_reviewer` detectó la doble quema y lagunas de cobertura, corregidas con prueba final posterior; dictamen final favorable, sin bloqueantes. `sdd_planner` dio segunda opinión de arquitectura sin editar; `sdd_developer` implementó hooks/perfil, pero alcanzó su límite de uso después de entregar el código y el coordinador completó corrección y pruebas. Coordinador único autor de fixtures/pruebas/memoria; un propietario por archivo, máximo un subagente activo durante la implementación, ninguna dispensa de controles. Tokens/coste no disponibles. El artefacto sigue siendo de ensayo: no cubre los otros 63 IDs, ventanas de reacción, UI, red, modos con rival, A1–A6 ni distribución. Siguiente paso: especificar y ejecutar la siguiente familia integrada de mercado sobre esta autoridad, sin promocionar el conjunto por este corte.

## Contrato del primer corte integrado de combate

2026-12-01. Base publicada/local `7c545114f741fd3844ad52a3a152b4c9f4336060`, `main` limpia tras `fetch`. [Tarea](tasks.md#contrato-del-primer-corte-integrado-de-combate) · [contrato](integracion-combate-competitivo.md). R2 documental por arquitectura de autoridad y reglas de combate. Se delimitó una ruta local E2 + Soldado/Brazo con estado único, fuentes de peltre alcanzables, protección, Target, ciclo y victoria por último superviviente 2–4. El contrato identifica que E2 rechaza un manifiesto con aliados reales y que los perfiles aislados no forman una partida integrada. No cambia código, datos ni admisión; la implementación es posterior.

`sdd_reviewer` (GPT-6.1 Sol, alto), solo lectura, detectó tres precisiones: DUD-006 ya estaba resuelta por DEC-032, faltaban orígenes de peltre y «final de prueba» era ambiguo. Se corrigieron y se revisó el delta. Enlaces locales y anclas del contrato comprobados; diff sin errores de formato. Sin pruebas Godot por ser solo contrato. Coordinador: especificación, comprobación y memoria; un revisor independiente, ninguna delegación de implementación ni dispensa de controles. La instrucción humana de continuar en este chat dispensa solo la frontera de una entrega por sesión, registrada en la tarea. Tokens/coste no disponibles. Siguiente paso: implementar el corte con perfil/versionado propios y pruebas 2–4, conservando E2 y las puertas A1–A6 abiertas.

## Auditoría de transición de Target heredada

2026-12-01. Base publicada/local `85eba0cb2421c61ea3276b904711a8ebc6315e86`, rama `main`, árbol inicial limpio tras `fetch`. [Tarea](tasks.md#auditoría-de-transición-de-target-heredada), R2. SRC-001 p. 16, SRC-002 «Combat», REG-040/041 y el contrato SOLBRA sustentan que, si el atacante toma Target tras eliminar al portador, la reserva asignada debe ser íntegra. No se introduce una decisión nueva.

La auditoría localizó cinco rutas ofensivas: Soldado, Brazo, Soldado+Brazo, E2 y Nube de cobre. Soldado+Brazo ya tenía la guardia. Se añadieron guardias a las otras cuatro y pruebas dirigidas para rechazar la asignación parcial con Target propio. Soldado y Brazo conservan el estado exportado tras el rechazo y prueban restauración; E2 prueba la guardia sobre un candidato sintético además de su partida completa; Nube prueba la ventana pública, el rechazo atómico, restauración y elección de otro portador. El caso de tres plazas conserva la retirada de Target al quedar dos supervivientes. No se modifican catálogo, reglas de otros efectos ni producto.

Godot 4.7.2, código 0 y sin `SCRIPT ERROR`: Soldado **573**, Brazo **688**, E2 **4081** y Nube **516** comprobaciones; regresiones Soldado+Brazo **1074**, Brazo+Esconderse **1115**, estado **2075** y motor **102**. Logs `tmp/target-audit-test-*.log`. Diff sin errores de formato. `sdd_reviewer` reprodujo un P1 adicional en Nube mediante la API pública antes de corregirlo (`tmp/review-target-nube.log`), revisó las cinco rutas y el delta posterior, y dictaminó favorable sujeto a ejecutar Nube; la dirigida final pasó. Coordinador en código/pruebas/memoria; un revisor independiente de solo lectura; ninguna dispensa. Cierre del alcance de auditoría, no de E3. Siguiente paso: conectar una familia ya verificada con el candidato E3 y comprobar la ruta integrada, manteniendo las puertas de admisión y distribución.

## Soldado y Brazo de peltre · dos Defensores reales aislados

2026-12-01. Base local y publicada `e30697ac820a9e5d3d7e349c636d5b33a4f201a1`, rama `main` limpia tras `fetch`. [SOLBRA-01–03](tasks.md#soldado-y-brazo-de-peltre--dos-defensores-reales-aislados) y [contrato](soldado-brazo-perfil-aislado.md), R2 por defensa, peltre compartido, Target, autoridad y restauración. SRC-001 pp. 9/11/15–17, SRC-002 «Combat» y «Player abilities & allies», SRC-005 hojas 2/5 y REG-025/026/036–041 contrastados por `sdd_rules` (GPT-6.1 Sol, alto). Las huellas locales coinciden con los contratos: Brazo `cf6f1482eb2a5fb02e943b14ee23ce27762280b28eef80cb2804afd95286f0c0`, Soldado `28ff8c3acbda27158525a162067c9384a2d81fd17e114be53e237044e9cb9573`. Ambos descriptores siguen en borrador y sus originales fuera de Git.

Se añadieron `scripts/game/soldado_brazo_{setup,rules,combat,play}.gd`, `tests/soldado_brazo_test.gd`, sus UID y `test-soldado-brazo` en `tools/godot.ps1`. Perfil cerrado 2–4: Defensores individuales 2/3 en cualquier orden, protección mientras quede alguno, y una quema de peltre que permite activar por separado +1/+2 una vez por turno. Target propio positivo con ambos Defensores se rechaza; no decide el orden de su reparto automático. Identidad de ambos descriptores normalizada para LF/CRLF. No se modificaron E2 ni los perfiles anteriores.

Godot 4.7.2: dirigida congelada **1074** comprobaciones, `E3_SOLDADO_BRAZO_OK`, código 0, sin `ERROR`/`SCRIPT ERROR`; hashes de scripts, test y despachador iguales antes/después (`tmp/solbra-frozen-{manifest,audit}.txt`, `tmp/solbra-frozen-directed.{log,exit}`). Cinco regresiones, todas código 0: estado **2075**, motor **102**, secuencias **512**, Soldado **561** y Brazo **675** (`tmp/solbra-test-*.log`), total **4999** comprobaciones. Se verificaron 2–4 plazas, identidades, activaciones, órdenes de derrota, Target, rechazo intacto, vistas, reenvío y restauración. Los dos `.import` regenerados por Godot se restauraron tras comprobar que solo diferían en representación local.

`sdd_reviewer` (GPT-6.1 Sol, alto) encontró un bloqueo P1 en la transición de Target tras eliminar al portador: una asignación parcial podía convertir al atacante en portador y eludir el remanente y la guardia de dos Defensores. Reproducción previa en `tmp/solbra-target-probe.log`. Se corrigió **solo en el perfil nuevo**: esa elección exige asignación total de la reserva; los casos 3/4/30 con ambos Defensores rechazan atómicamente y la ruta completa legal se prueba tras derrotarlos. El revisor contrastó el delta y los logs finales y dictaminó favorable, sin bloqueantes residuales. La misma ruta heredada en perfiles anteriores requiere auditoría separada antes de reutilizarlos en el candidato; esta entrega no acredita su corrección.

Cumplimiento: coordinador en contrato/integración/memoria/publicación; `sdd_developer` (GPT-6.1 Sol, medio) en código/pruebas; `sdd_rules` y `sdd_reviewer` en solo lectura. Tres delegaciones, máximo dos simultáneas, un propietario por archivo, ninguna dispensa. No hay medición de tokens/coste. Se reutilizaron los cinco logs para revisión, sin repetirlos tras cambios solo de etiquetas; la dirigida congelada posterior verificó los archivos finales. SOLBRA-01–03 satisfechos solo para el perfil aislado; E3 sigue abierta por integración, otros efectos, admisión y distribución. Primer paso siguiente: auditar la transición de Target heredada y corregir los perfiles afectados antes de reutilizar combate en el candidato, manteniendo las puertas de E3.

## Brazo de peltre y Esconderse · combate ordinario aislado

2026-12-01. Base publicada/local `1eefbb3d87051a9168593e38125f3b171e5bd6b4`, rama `main` limpia tras obtener GitHub. [BRAESC-01–03](tasks.md#brazo-de-peltre-y-esconderse--combate-ordinario-aislado) y [contrato](brazo-esconderse-perfil-aislado.md). Riesgo R2 por defensa, gasto, reacción privada, autoridad y restauración. `sdd_rules` contrastó SRC-001 pp. 9–10/15–16, SRC-002 «Combat» y «Player abilities & allies», SRC-005 hojas 2/3, REG-024/025/037–041/051 y DEC-054; confirmó que Esconderse puede salvar un aliado de otro titular fuera del turno del reactor. La secuencia de ventana es una inferencia técnica, sin nueva decisión de reglas.

Se añadieron `scripts/game/brazo_esconderse_{setup,rules,play}.gd`, `tests/brazo_esconderse_test.gd`, sus UID y la acción `test-brazo-esconderse` en `tools/godot.ps1`. El perfil reutiliza descriptores borrador ya cotejados con huellas normalizadas LF/CRLF; no agrega datos ni PNG. Reutiliza el combate de Brazo para validar objetivo y gastar Defensa 3; difiere el traslado mientras Esconderse ofrece una ventana privada. Uso descarta Esconderse y conserva Brazo/Defensor; omisión traslada Brazo al descarte propio. Solo hay un reactor. Los ataques explícitos admiten Target propio con varios Defensores; no se ejecuta reparto automático de daño. No altera E2 ni el candidato E3.

Godot 4.7.2: prueba dirigida final **1115** comprobaciones, código 0, marca `E3_BRAZO_ESCONDERSE_OK` en `tmp/brazo_esconderse/dirigida-final.log`; cinco regresiones con código 0: estado **2075**, motor **102**, secuencias **512**, Brazo **675** y Esconderse **503**, con logs homónimos en el mismo directorio. La dirigida incluye importación y comprueba 2–4 plazas, reactor dueño/tercero, gasto y segundo ataque, protección, Target, privacidad, tipos inválidos, rechazo intacto, reenvío, restauración y huellas locales. Tras corregir solo acentos de etiquetas se repitió la dirigida; las regresiones corresponden al mismo código funcional. `git diff --check` y enlaces locales correctos. Los dos `.import` regenerados por Godot se restauraron al contenido inicial, que estaba limpio.

El implementador y el primer revisor `sdd_reviewer` toparon con el límite de uso de GPT-6.1 Sol al finalizar sus turnos. Se conservaron los archivos y logs; la revisión independiente alternativa con un agente competente de la sesión comprobó código, diff y seis logs y dictaminó favorable sin bloqueantes. Señaló un BOM innecesario en `tools/godot.ps1` y una frase imprecisa de BRAESC-02: ambos se corrigieron, sin cambiar lógica. Coordinador: contrato, integración, comprobaciones, memoria y publicación; `sdd_developer`: código/pruebas; `sdd_rules`: fuentes; revisor alternativo: solo lectura. Máximo dos subagentes simultáneos, sin delegación secundaria, un propietario por archivo, ninguna dispensa. No hay medición de tokens/coste ni promesa de ahorro.

Traspaso: BRAESC-01–03 completos en alcance aislado; E3 sigue abierta por integración con el candidato, múltiples reactores, orden de reparto de Target propio entre varios Defensores, otros efectos, admisión y distribución. Primer paso siguiente: seleccionar otra interacción/familia pendiente de la matriz E3 o integrar una familia ya verificada con el candidato, manteniendo las puertas de admisión. La publicación de esta entrega se acredita por el commit que contiene esta entrada y su referencia remota verificada.

## Varios Defensores · combate ordinario aislado

2026-11-30. Base publicada/local `5642defd81de770ca3127f6b9588db1a7983bcac`, rama `main`, árbol inicial limpio. [DEF2-01–03](tasks.md#varios-defensores--combate-ordinario-aislado) y [contrato](varios-defensores-perfil-aislado.md), riesgo R2 por defensa, selección, Target, zonas y restauración. El perfil v1 de Soldado se conserva; v2 añade un segundo Defensor **ficticio** de defensa 3, sin admitir una carta real. La fuente del Soldado y `data/soldado.json` no cambiaron. No se modificó E2.

`sdd_rules` (GPT-6.1 Sol, alto) contrastó SRC-001 pp. 9/11/15–16, SRC-002 «Combat» y «Player abilities & allies», REG-025/037–040 y el cotejo E3.2. Confirmó selección del atacante y defensas individuales en ataques ordinarios; las fuentes no fijan el orden de varios Defensores durante las ramas automáticas de Target propio. El perfil rechaza esa combinación con daño positivo, incluso tras elegir al atacante como nuevo portador; permite daño cero. La reacción Nube de cobre reduce daño al jugador, mientras Esconderse corresponde a otra protección. No se atribuye una prioridad no documentada entre varios reactores.

Godot 4.7.2, archivos finales probados: `test-soldado` 561, `test-state` 2075, `test-engine` 102, `test-sequence` 512 y `test-local-competitive` 4078 comprobaciones; código 0 y sin `SCRIPT ERROR`/`ERROR` en los cinco logs. La prueba dirigida se repitió tras corregir solo comentarios y etiquetas con acentos: 561, código 0, sin errores. Logs, resultado y SHA-256 legibles en `tmp/def2-developer/`, ignorado por Git; otra copia puede reproducirlos mediante `tools/godot.ps1`. La primera ejecución dirigida con una expectativa incorrecta de visibilidad del descarte ajeno mostró `SCRIPT ERROR` aunque el proceso terminó con cero: se descartó, se corrigió la prueba/contrato y se ejecutó la serie final. Dos `.import` alterados por Godot solo en representación local se restauraron al contenido inicial; el árbol estaba limpio antes de las pruebas.

El ensayo cubre ambos órdenes de ataque, costes 2/3 exactos e insuficientes, protección hasta retirar ambos, Target ajeno y propio acotado, 2–4 plazas, rechazo atómico, reenvío, restauración v1/v2, vistas y adulteraciones. La proyección vigente muestra juego público, pero el descarte de otro jugador solo por recuento; su fidelidad a la mesa física requiere una revisión propia antes del producto. `sdd_reviewer` (GPT-6.1 Sol, alto) revisó diff, autoridad, pruebas, hashes, FAQ y REG: dictamen favorable sin defectos bloqueantes. No pudo releer directamente SRC-001 por falta de extractor local; utilizó la matriz y el contraste específico del especialista de reglas, sin atribuirse lectura directa. La corrección posterior fue solo texto de pruebas; se repitió la dirigida. Sin revisión visual de UI ni prueba de red, no aplicables a este perfil.

Cumplimiento: coordinador en contrato/integración/memoria, `sdd_developer` (GPT-6.1 Sol, medio) en cuatro archivos de código/pruebas, `sdd_rules` y `sdd_reviewer` de solo lectura; tres delegaciones, máximo dos simultáneas, un propietario por archivo y ninguna dispensa. Se reutilizaron cinco logs finales para la revisión, sin repetir regresiones por cambio textual. Tokens/coste no disponibles. DEF2-01–03 satisfechos solo para el ensayo aislado. E3 permanece abierta por Nube de cobre/Esconderse, orden de Target propio con varios Defensores, integración, admisión y distribución. Siguiente paso ejecutable: perfilar la reacción de Nube de cobre con cotejo individual de la hoja y una ventana de autoridad reanudable, sin afirmar política para múltiples reactores.

## Confirmación de procedencia entre PCs

2026-11-30. Base publicada/local `34ccf427fba548aa5bc20418314ed567b19afadc`, rama `main`, árbol inicial limpio tras `fetch`. [PROV-01–03](tasks.md#confirmación-de-procedencia-de-digitalizaciones-entre-pcs). El propietario confirmó desde el otro PC que «las digitalizaciones son las mismas». Se incorpora como vínculo humano de procedencia entre las copias. Para `mercado.6.png`, la copia identificada en E3.2 conserva SHA-256 `fc75c5b3335f988727091c25c0cebb518c9b651591c27dd3f2a6f9fcf81e7854` y la copia local actual, inspeccionada visualmente para Informador, conserva `2fbcd077c4a783288da6eadac6948a21b41990902f984f5ce2ca6c10893f4e96`. La declaración no convierte las huellas en iguales ni explica la diferencia de bytes.

El vínculo de procedencia de estas digitalizaciones deja de ser un bloqueo para preparar un perfil aislado de Informador con la huella actual. Siguen pendientes la definición final y su ejecución con el candidato E3, la distribución del material y las demás puertas de admisión. No se alteran escaneos, catálogo, motor ni el cotejo humano E3.2.

Revisión independiente final `sdd_reviewer` (GPT-6.1 Sol, alto): favorable, sin hallazgos. Contrastó la declaración humana, ambas huellas, los límites de procedencia y admisión, el diff y 718 enlaces locales, de los cuales 18 eran introducidos o modificados; evidencia local `tmp/review-prov/`. El coordinador comprobó 708 enlaces locales sin ausencias y diff sin errores de formato. Riesgo R2, PROV-01–03 satisfechos; coordinador autor y un revisor, sin dispensas. Se reutilizaron las huellas e inspección visual ya verificadas; no se repitieron pruebas funcionales no afectadas. Tokens/coste no disponibles. Siguiente paso: perfil aislado de Informador con la huella local actual, sin promoverlo al producto.

## Fuente local de Informador en este PC

2026-11-29. Base publicada/local `b1970d2`, rama `main`, árbol inicial limpio tras `fetch`. [FUENTE6-01–03](tasks.md#precisión-de-la-fuente-local-de-informador). El propietario recordó la ubicación `C:/Users/pbard/Pictures/Digitalizaciones`. Se enumeraron recursivamente sus 19 archivos de imagen: existe `cartas_mercado/mercado.6.png`, de 62.994.905 bytes, con SHA-256 `2fbcd077c4a783288da6eadac6948a21b41990902f984f5ce2ca6c10893f4e96`. Ningún archivo de imagen de esa carpeta coincide con la huella `fc75c5b3335f988727091c25c0cebb518c9b651591c27dd3f2a6f9fcf81e7854` de la [copia identificada en E3.2](#copia-identificada-para-e32). La ubicación del original local está resuelta. Los bytes distintos no prueban por sí mismos una diferencia de contenido ni su causa; el cotejo humano E3.2 se conserva.

La inspección de una miniatura temporal derivada del archivo actual, sin modificar el original, y el contraste independiente `sdd_rules` (GPT-6.1 Sol, alto) coinciden en la fila 4 izquierda: Informador, coste 3, defensa 2, latón, 1 de misión y mirar la carta superior del mazo propio para eliminarla o dejarla donde estaba. Coincide con [la ficha E3.2](cotejo-mercado.md#lote-6--mercado6png) y el [ID de inventario](mercado-inventario.json). La miniatura por sí sola no demuestra igualdad binaria ni procedencia; la [confirmación posterior del propietario](#confirmación-de-procedencia-entre-pcs) establece el vínculo humano entre digitalizaciones. La huella actual queda identificada para un futuro ensayo aislado; las puertas de admisión siguen pendientes.

Revisión independiente final `sdd_reviewer` (GPT-6.1 Sol, alto): favorable, sin hallazgos. Repitió la enumeración y las huellas de los 19 PNG; generó su propia miniatura desde el original y confirmó la lectura de Informador, sin extenderla a las otras siete cartas ni atribuir igualdad binaria o procedencia entre copias. Comprobó 13 enlaces introducidos o modificados y el diff; evidencia local `tmp/review-fuente6/`. El coordinador comprobó 685 enlaces locales de los documentos afectados, incluidas anclas, y diff sin errores de formato. Riesgo R2, FUENTE6-01–03 satisfechos; coordinador autor, `sdd_rules` para fuente/reglas y `sdd_reviewer` para revisión, dos delegaciones sin concurrencia, ninguna dispensa. Se reutilizó la primera revisión documental y se amplió solo la parte visual; no se duplicaron pruebas funcionales no aplicables. Tokens/coste no disponibles. No se alteraron fuentes, datos ni motor. La [confirmación posterior](#confirmación-de-procedencia-entre-pcs) resuelve el vínculo humano; el siguiente paso sigue siendo preparar el perfil aislado de Informador con la huella actual. No volver a pedir la ubicación.

## Trifulca · primer perfil por ID del mercado

2026-11-29. Base publicada/local `5365a504394b578a6d4ed31dec32b952e41b0f18`, rama `main`, árbol inicial limpio. [TRI-01–03](tasks.md#primer-perfil-por-id-del-mercado-trifulca) · [Contrato](trifulca-perfil-aislado.md). R2 por regla y estado; coordinador especifica, integra, prueba regresiones y cierra; `sdd_developer` implementa datos/código/pruebas sin tocar memoria; `sdd_rules` contrasta fuentes; `sdd_reviewer` revisa el diff final. Tres delegaciones previstas, nunca más de dos simultáneas. Sin issue ni dispensa.

La copia cotejada `mercado.5.png` está en `evidencia_local/src_005/e32/`, ignorada, con SHA-256 `28ff8c3acbda27158525a162067c9384a2d81fd17e114be53e237044e9cb9573`. El original no entra a Git. El borrador usa el ID estable y un marcador en lugar del texto impreso; el perfil aislado solo admite una copia de prueba verificada en memoria. La distribución y la admisión de E3 permanecen pendientes.

Contraste `sdd_rules` (GPT-6.1 Sol, alto): confirmó visualmente coste 4, una copia, pareja peltre/estaño, primaria y Savant de Trifulca. Precisó SRC-001 pp. 7/10, FAQ «Metal tokens & atium» y «Action cards»: usar carta como metal no consume cupo de fichas; Savant sin receptora y su omisión son válidos; refrescar no lo activa. El contrato incorporó estas precisiones y excluye observadores ajenos solo del ensayo.

Implementación: `data/trifulca.json` conserva `revision.estado=borrador` y un marcador en lugar del texto impreso. `TrifulcaPlay`/`Rules`/`Advance` forman un perfil aislado con identidad y fuente fijadas; no alteran Perseguir ni E2. Se probó promoción de copias solo en memoria y rechazo del borrador por el perfil. Godot 4.7.2: catálogo dirigido 20 comprobaciones, código 0; prueba funcional completa final 390, código 0 y sin `SCRIPT ERROR`. Prueba positiva de 2/3/4 plazas, primaria con ficha/potencia de carta, Savant con ambos metales y omisión; casos adversos de identidad, propiedad, origen, límites, desbordamiento, restauración, reenvío y vista privada. Logs `tmp/trifulca-catalog-final.log` y `tmp/trifulca-play-clean.log`. La ejecución completa previa tuvo tres fallos de fixture de cupo; el implementador corrigió solo esas referencias y reejecutó 60 comprobaciones dirigidas antes de la ejecución completa aprobada. Registro detallado en `tmp/trifulca-implementation-evidence.txt`.

Regresiones en serie sobre el árbol final del implementador: catálogo general 1112, Perseguir 393, secuencias 512, estado 2075 y motor 102; código 0 y sin `SCRIPT ERROR`. Logs `tmp/trifulca-reg-*.log`. El primer intento de Perseguir falló porque este PC carecía de la copia local exigida por su fixture; se repuso únicamente en `evidencia_local/src_005/mercado.3.png`, ignorada, desde el original histórico con SHA-256 `747a01d7ebbf69e8272c052c81a40beaa5ef67fff853c1c4e1e8c69b49a105cb`. El segundo intento pasó, sin cambiar código ni pruebas.

Revisión independiente final `sdd_reviewer` (GPT-6.1 Sol, alto): favorable, sin defectos bloqueantes ni mejoras necesarias para este alcance. Contrastó diff, fuente, autoridad, marcas/recibos, restauración y proyección; comprobación propia en Godot 4.7.2, 24 casos, código 0, sin `SCRIPT ERROR`, incluidos IDs renombrados y Savant→M8→eliminación→restauración/reenvío. Logs `tmp/review-trifulca.log` y `tmp/review_trifulca.gd`. No repitió las siete suites completas; examinó sus logs. Riesgo R2/AC satisfechos; tres delegaciones, implementador, reglas y revisor, máximo dos simultáneas. No se duplicaron las regresiones aprobadas tras el dictamen. Retrabajo: corrección del fixture de cupo y recuperación local ignorada de la fuente histórica para Perseguir; ambas comprobadas. La importación creó también dos UID faltantes del ensayo anterior de cima privada; se versionan como metadatos de los scripts existentes. Los dos `.import` de imágenes no contenían cambios de contenido y se limpiaron. Tokens/coste: no disponibles. Ninguna dispensa ni decisión duradera nueva. 707 enlaces locales de documentos afectados comprobados sin ausencias, incluidas anclas; diff sin errores de formato.

Traspaso histórico de Trifulca. E3 y las tres puertas del candidato siguen abiertas; faltan 63 IDs del mercado sin definición vinculada y las rutas integradas de los dos borradores. La nota superior precisa la ubicación y lectura de la hoja actual de Informador; la relación de procedencia con la copia E3.2 sigue pendiente. Continuar el lote de mercado por familias sin confundir perfiles aislados con producto.

## Ensayo de decisión sobre la cima

2026-11-29. Base publicada `785ac091b459aff8644c774a535efe70dc1b1416`, rama `main`; árbol previo limpio salvo registro temporal de recuperación creado en esta tarea y retirado antes del cierre. [DECIMA-01–03](tasks.md#ensayo-de-decisión-posterior-a-mirar-la-cima) · [Contrato](decision-cima-privada.md). R2 funcional, coordinador autor y probador; `sdd_reviewer` para revisión independiente. Sin issue ni dispensa.

Perfil ficticio aislado, versión de esquema 14. La consulta presenta solo a su titular dos tokens; conservar mantiene el mazo y eliminar mueve la instancia superior a `eliminadas`. El mazo vacío cierra sin reciclado. Ambas ramas se confirman atómicamente, con la ocurrencia consumida, reenvío estable y rollback tras fallo posterior. Informador y el candidato E3 no se cargan.

Godot 4.7.2: `tests/private_peek_decision_test.gd` 54 comprobaciones, código 0. Regresiones en serie: consulta anterior 43, secuencias 512, estado 2075, motor 102, ciclo 269 y ensayo integrado 230, todas con código 0 y sin `SCRIPT ERROR`. Logs locales `tmp/decision-*.log`. La prueba dirigida cubre dos vistas, conservar/eliminar, mazo vacío, restauración, alteraciones, respuestas ajenas o inválidas, reenvío y reversión.

Revisión independiente final `sdd_reviewer` (GPT-6.1 Sol, alto): favorable, sin hallazgos bloqueantes ni mejoras necesarias para este alcance. Contrastó el diff y las rutas de autoridad, validador y proyección; ejecutó además 20 comprobaciones propias con Godot 4.7.2 sobre mazo de una carta, ambas ramas, cierre, restauración y reenvío, código 0 y sin errores de script. Evidencia temporal `tmp/review_decision.gd` y `tmp/review-decision*.log`. No repitió las siete suites completas; revisó sus logs. Diff sin errores de formato; 598 enlaces locales de los documentos afectados comprobados sin ausencias, incluidas anclas. Cumplimiento R2 completo; ninguna dispensa. E3 conserva pendiente la ejecución con definiciones candidatas, la admisión y la distribución. Siguiente ruta: integrar esta familia con el candidato E3 cuando sus puertas estén satisfechas; continuar las otras familias pendientes del cruce de mercado.

## Ensayo de consulta privada de la cima verificado

2026-11-29. Base publicada `06a1b076e82fbd4d7690e7a85b191cd9589e75b7` tras avance lineal desde `d029fcdbe41eaaeeedcdf811b433b369282567f1`; árbol inicial limpio. [MIRA-01–03](tasks.md#ensayo-de-consulta-privada-de-la-cima) · [Contrato](consulta-cima-privada.md). R2 funcional; coordinador autor y responsable de pruebas, `sdd_reviewer` responsable de revisión independiente. Sin issue ni dispensa.

- MIRA-01. El perfil aislado vincula la lista ordenada del mazo propio y genera una ventana para la cima con una ocurrencia fija por turno. Con mazo vacío termina sin ventana ni reciclado. La confirmación no mueve cartas ni consume RNG. El perfil no admite Informador ni cartas candidatas.
- MIRA-02. La proyección entrega la ficha de la cima solo al destinatario mientras está pendiente el paso. La zona ordinaria conserva únicamente el recuento. El validador y el resolutor reconstruyen la oferta y rechazan alteraciones de cima, posiciones inferiores, orden u opciones guardadas. El reenvío devuelve el recibo y una nueva intención no repite la ocurrencia.
- MIRA-03. Godot 4.7.2 ejecutó `tests/private_peek_test.gd` con 43 comprobaciones, código 0. En serie, `test-sequence` (512), `test-state` (2075), `test-engine` (102) y `test-set-aside` (214) terminaron con código 0 y sin `SCRIPT ERROR`. Registros locales en `tmp/private-peek-test.log` y `tmp/mira-*.log`. La prueba dirigida cubre vistas de dos plazas, restauración, rechazos y reversión tras fallo posterior. Se comprobaron 595 enlaces locales de los documentos afectados, incluidas anclas, sin ausencias; diff sin errores de espacios.

Revisión independiente final `sdd_reviewer` (GPT-6.1 Sol, alto): favorable, sin hallazgos pendientes. Detectó y resolvió dentro de la tarea un cierre documental prematuro y una prueba de huella que alteraba la unicidad de instancias. Contrastó el delta final y reutilizó los mismos logs. Sin dispensa. No se repitieron las regresiones tras ampliar solo pruebas dirigidas y metadatos; la prueba dirigida final sí se ejecutó de nuevo. E3 conserva pendientes la decisión de eliminar o conservar de Informador, la ejecución con definiciones candidatas, admisión y distribución.

Traspaso. Siguiente ruta de zona: especificar y probar la elección posterior a mirar la cima para Informador con su fuente cotejada, conservando el perfil ficticio separado del candidato.

2026-11-24. Riesgo R2; [objetivo, aceptación, plan y responsables](tasks.md) registrados antes de editar. Rama `main`, HEAD/origin/main de partida `5cb60011410d855304a0c2616487cee92a91aada`, árbol limpio. El inventario de autoría en `docs/specs/` contiene 65 diseños y 82 copias con 17 duplicados, distribuidos en 40 acciones de color, 21 aliados y 4 Atium. Cada entrada tiene ID por localizador, fuente y huella SHA-256, y las tres puertas pendientes. Nueve escaneos siguen fuera de Git; el runtime no carga este JSON.

Comprobaciones: `python tools/market_inventory.py --source-root <carpeta-local>` y `python tests/market_inventory_test.py --source-root <carpeta-local>` correctos: 10 casos, incluidos IDs invariables al reordenar filas y rechazos de ID/cantidad/fuente/huella/estado/tipos alterados. En este PC, `<carpeta-local>` es `C:/Users/pbard/Pictures/Digitalizaciones/cartas_mercado`; los nueve archivos deben existir con sus huellas para reproducir la prueba. `python -m py_compile` correcto; 458 enlaces locales de documentos afectados comprobados sin ausencias; `git diff --cached --check` correcto. Revisión independiente `sdd_reviewer` Sol/high favorable tras corregir dos hallazgos P2: igualdad laxa entre tipos JSON y reasignación de IDs por orden de fila. El revisor contrastó independientemente las 65 filas, 82 copias, grupos 10/10/10/10/21/4 y nueve huellas; confirmó rechazo de fuente ausente y bytes cambiados, y ausencia de PNG versionados. No se modificó ni probó Godot: el registro no está conectado al runtime.

Cumplimiento: aceptación, fuentes, plan, pruebas adversas y revisión independiente realizados; ninguna dispensa. La fidelidad de caras, edición/idioma y revisión humana por componente, efectos, referencias y base de distribución permanecen pendientes. No se ha construido manifiesto, catálogo jugable ni paquete. E1 conserva su cotejo humano. Siguiente paso: cotejar individualmente las caras de mercado y del lote inicial con una persona, registrar los campos faltantes de T08.1b30 y agrupar después las familias de efectos para E3. No regenerar los IDs como números de fila ni promover por la huella sola.

## E3.2 — Preparación del cotejo

2026-11-26. Se recuperó el estado publicado de `main` en `741dfc8946083e45e141ecec89d54e8930d8ee29`, idéntico a HEAD y con árbol inicial limpio. El [primer lote](cotejo-mercado.md) coincide con el inventario en ID, fila, posición, nombre, tipo y cantidad: ocho diseños y doce copias declaradas. El verificador del inventario comprobó las nueve huellas locales y su suite pasó los diez casos. La ficha usa los datos del inventario y requiere el cotejo de caras y copias por el propietario. Godot queda fuera de esta preparación documental.

### Confirmación del primer lote

2026-11-27. El propietario confirmó la lectura de las ocho caras de `mercado.1.png`. Se conserva el [resumen confirmado](cotejo-mercado.md#lectura-confirmada) por posición física e ID del inventario. El propietario recordó que entregó las cantidades al digitalizar la caja. La [auditoría](../../referencias/auditoria-escaneos-2026-11-09.md#fuentes-y-método) conserva dicha declaración. La comparación por fuente, fila y posición dio 65 coincidencias de nombre, grupo y cantidad, con 17 diseños dobles, 82 copias totales y 12 correspondientes a la primera hoja.

Quedan pendientes el contraste de referencias, la lectura de las ocho hojas posteriores y la revisión independiente del registro completo. E3.2 continúa abierta según sus [criterios](tasks.md#e32--cotejo-humano-del-mercado), sin dispensa ni publicación. Siguiente hoja: `mercado.2.png`.

### Confirmación del segundo lote

2026-11-27. El propietario confirmó las ocho interpretaciones de `mercado.2.png`, incluido Encender. La [ficha](cotejo-mercado.md) coincide con el inventario en ocho IDs, títulos y nueve copias de este lote. Dos hojas confirmadas, 16 diseños y 21 copias conforme al recuento previo. E3.2 sigue abierta por las siete hojas restantes, el contraste de referencias y la revisión independiente final. Siguiente hoja: `mercado.3.png`.

### Confirmación del tercer lote

2026-11-27. El propietario confirmó las ocho interpretaciones de `mercado.3.png`. La [ficha](cotejo-mercado.md) coincide con el inventario en ocho IDs, títulos y once copias de este lote. Tres hojas confirmadas, 24 diseños y 32 copias conforme al recuento previo. E3.2 sigue abierta por seis hojas, el contraste de referencias y la revisión independiente final. Siguiente hoja: `mercado.4.png`.

### Confirmación del cuarto lote

2026-11-27. El propietario confirmó las ocho interpretaciones de `mercado.4.png`. La [ficha](cotejo-mercado.md) coincide con el inventario en ocho IDs, títulos y once copias de este lote. El acumulado de las cuatro hojas confirmadas es de 32 diseños y 43 copias conforme al recuento previo. E3.2 sigue abierta por cinco hojas, el contraste de referencias y la revisión independiente final. Siguiente hoja: `mercado.5.png`.

### Confirmación del quinto lote

2026-11-27. El propietario confirmó las ocho interpretaciones de `mercado.5.png` y ratificó expresamente la conversión de puntos sin gastar de Dominar. La [ficha](cotejo-mercado.md) coincide con el inventario en ocho IDs, títulos y nueve copias del lote. El acumulado es de 40 diseños y 52 copias. E3.2 sigue abierta por las cuatro hojas restantes, el contraste de referencias y la revisión independiente final. Siguiente hoja: `mercado.6.png`.

### Confirmación del sexto lote

2026-11-27. El propietario confirmó las ocho interpretaciones de `mercado.6.png`. La [ficha](cotejo-mercado.md) coincide con el inventario en IDs, títulos y diez copias del lote. El acumulado es de 48 diseños y 62 copias. E3.2 sigue abierta por tres hojas, el contraste de referencias y la revisión independiente final. Siguiente hoja: `mercado.7.png`.

### Confirmación del séptimo lote

2026-11-27. El propietario confirmó las ocho interpretaciones de `mercado.7.png`. La [ficha](cotejo-mercado.md) coincide con el inventario en IDs, títulos y ocho copias del lote. El acumulado es de 56 diseños y 70 copias. E3.2 sigue abierta por dos hojas, el contraste de referencias y la revisión independiente final. Siguiente hoja: `mercado8.png`.

### Confirmación del octavo lote

2026-11-27. El propietario confirmó las ocho interpretaciones de `mercado8.png`. La [ficha](cotejo-mercado.md) coincide con el inventario en IDs, títulos y diez copias del lote. El acumulado es de 64 diseños y 80 copias. E3.2 sigue abierta por la última hoja, el contraste de referencias y la revisión independiente final. Siguiente hoja: `mercado9.png`.

### Confirmación del noveno lote

2026-11-27. El propietario confirmó la interpretación de Tirón de hierro en `mercado9.png`. Se comprobó que la [ficha de los nueve lotes](cotejo-mercado.md) coincide con el inventario en los 65 identificadores, títulos y cantidades, con 82 copias. La confirmación del propietario cubre la lectura de las nueve hojas. E3.2 sigue abierta por el contraste de referencias con SRC-001/002 y la revisión independiente. Ninguna dispensa ni publicación.

### Contraste de fuentes y procedencia

2026-11-27. HEAD y referencia recién obtenida de GitHub coincidieron en `741dfc8946083e45e141ecec89d54e8930d8ee29`. Se contrastaron las familias del [registro](cotejo-mercado.md#contraste-de-referencias) con SRC-001 y SRC-002. El especialista de reglas corroboró el contraste y los [cuatro casos inicialmente abiertos](cotejo-mercado.md#casos-sin-respuesta-expresa).

En esta revalidación, el verificador de E3.1 rechazó la carpeta local. El cálculo individual dio huellas distintas de las declaradas para `mercado.1.png` a `mercado.4.png`, `mercado.6.png`, `mercado.7.png` y `mercado9.png`. Coinciden `mercado.5.png` y `mercado8.png`. La causa queda por determinar. Se conservan las huellas del inventario y el alcance de la lectura humana de las hojas presentadas. Para cerrar procedencia, recuperar los archivos correspondientes a las huellas originales o justificar y registrar una nueva fuente identificada con el cotejo que corresponda.

La revisión independiente confirmó la coincidencia de los 65 identificadores, títulos y cantidades (82 copias y 17 diseños dobles), la trazabilidad de los enlaces y los cuatro casos sin resolución oficial expresa. Reprodujo el fallo de huellas y mantiene la procedencia como condición de cierre. La comprobación local de las 65 filas, las referencias REG y el diff pasó. E3.2 permanece abierta, sin dispensa ni publicación.

### Decisión sobre Confrontación

2026-11-27. La respuesta afirmativa del propietario al caso 1 establece [DEC-051](../../decisiones.md#dec-051--confrontación-con-la-pila-de-eliminadas-vacía). Prueba futura de aceptación: con la pila de eliminadas vacía, uno a tres atiums asignados a Confrontación no terminan la partida. Con cuatro, al resolver la secundaria, gana la plaza en competitivo o el equipo en cooperativo/solitario. Tener cuatro atiums disponibles sigue siendo insuficiente. La revisión independiente del cambio documental fue favorable y las comprobaciones de enlaces y diff pasaron. Quedan tres casos abiertos y la procedencia local.

### Decisión sobre Perforar

2026-11-27. El propietario indicó que la secundaria queda sin efecto con una sola Acción elegible. [DEC-052](../../decisiones.md#dec-052--perforar-con-una-sola-acción-elegible). Prueba futura: tras resolver la primaria, llegar a la secundaria con una sola Acción de coste 6 o menos y comprobar que la secundaria no copia ninguna, incluso si el resto del Mercado contiene aliados o Acciones de coste superior. Los efectos de la primaria ya resueltos se conservan. Revisión independiente favorable y comprobaciones de enlaces y diff correctas. Quedan dos casos abiertos y la procedencia local.

### Decisión sobre Defensor

2026-11-27. El propietario confirmó que la restricción de objetivos impresa en Defensor se aplica a Asesinar y Lanzamonedas. [DEC-053](../../decisiones.md#dec-053--defensor-ante-asesinar-y-lanzamonedas). Prueba futura con cada carta: ante un oponente con dos Defensores y otro aliado, ambos Defensores son elegibles y el otro aliado está protegido. El aliado de un oponente distinto sin Defensores sigue siendo elegible. Revisión independiente favorable y comprobaciones de enlaces y diff correctas. Quedan Esconderse y la procedencia local.

### Decisión sobre Esconderse

2026-11-27. El propietario respondió afirmativamente al cuarto caso. [DEC-054](../../decisiones.md#dec-054--esconderse-ante-derrota-directa). Pruebas futuras: impedir una derrota directa por Asesinar y por Lanzamonedas sin alterar la reserva de combate, y salvar a un aliado de Vorágine mientras se resuelven las demás derrotas y el efecto de Mercado. Revisión independiente favorable, enlaces y diff correctos. Con esto quedan decididos los cuatro casos planteados. Se reprodujeron las mismas siete discrepancias de huella, por lo que E3.2 sigue abierta por procedencia.

### Copia identificada para E3.2

2026-11-27. El propietario confirmó que los archivos de este equipo son una copia de los mismos escaneos que trasladó del otro PC. Se identifica la copia local de `cartas_mercado` cotejada en E3.2 y se conservan las huellas históricas en el [inventario E3.1](mercado-inventario.json). Una copia del mismo escaneo puede tener bytes distintos. La declaración acredita su procedencia y la lectura cotejada, sin afirmar igualdad binaria ni atribuir todos los cambios a una causa concreta.

La orientación de varias hojas cambia. El giro de esta tabla es visual y se aplica a la hoja entera para recuperar la cuadrícula del inventario. Se comprobó la correspondencia por títulos. Las posiciones e IDs de E3.1 se conservan. La versión actual de la hoja 1 tiene una huella diferente de la observada en la primera revalidación. Se volvió a leer y conserva las ocho caras confirmadas, en la orientación que recoge la tabla.

| Hoja | SHA-256 de la copia local identificada | Giro para leer por posición del inventario |
| --- | --- | --- |
| `mercado.1.png` | `35c4713909ffc7c1eeae558c04db814bd63f3742237a9cd3a4ecb70d497d10fd` | 90° a la derecha |
| `mercado.2.png` | `6d8ce834869d676512bf0de32e55b86e63327f37969f781e88ab341a08c90187` | Sin giro |
| `mercado.3.png` | `5979a3e95f984a8c9f41480cc7651da83bd548b924c7d99087c935301eafb6a6` | 90° a la izquierda |
| `mercado.4.png` | `53de6a72823ea8d3213df78ef94e5a75d9b7ef10e41367c354ac639215cf44dc` | 90° a la izquierda |
| `mercado.5.png` | `28ff8c3acbda27158525a162067c9384a2d81fd17e114be53e237044e9cb9573` | Sin giro |
| `mercado.6.png` | `fc75c5b3335f988727091c25c0cebb518c9b651591c27dd3f2a6f9fcf81e7854` | 90° a la izquierda |
| `mercado.7.png` | `c97c955f6b0452dfdbdf47f914204a799699ba87780c9148013976597d4e449b` | 90° a la izquierda |
| `mercado8.png` | `a33a249dee3271fbd88c2426e7eea72053990ccf8658c33fa448e84c17b5ee1d` | Sin giro |
| `mercado9.png` | `e49ea83d8e35656d085b8f92901bdd23812c789e2d6abae4f1ef0e87c6015ce5` | Carta única |

La comprobación histórica de E3.1 sigue requiriendo las huellas de ese inventario. E3.2 usa el registro de esta copia para reproducir el cotejo. Los PNG siguen fuera del repositorio y del paquete. El alcance es documental y no acredita ejecución ni distribución.

Revisión independiente final favorable. Verificó las nueve huellas de la copia y los ocho títulos y localizadores de la hoja 1 tras corregir la orientación. Se comprobaron 65 IDs y 82 copias, enlaces y diff. E3.2 queda cerrada en alcance documental, con aceptación, fuentes, comprobaciones y revisión completas. Ninguna dispensa. Publicación documental según DEC-049.

## Verificación de la matriz técnica de efectos

La [matriz propuesta](familias-de-efectos.md) contiene seis familias y un caso positivo y adverso por familia. Se comprobó la correspondencia de las referencias al motor, resolutor y suites existentes, y el alcance de la autoridad por segmento. La finalización desde una secuencia y la persistencia de obligaciones entre turnos o fases requieren contrato propio antes de implementarse. Las pruebas descritas quedan propuestas para futuras entregas. Esta comprobación documental no ejecutó Godot.

Revisión independiente favorable tras delimitar las transiciones que el resolutor actual protege. Se comprobaron los enlaces, las seis filas y el diff. Los tres criterios de la tarea se completaron en alcance documental. Ninguna dispensa. Publicación según DEC-049.

## Intercambio de recursos

2026-11-27. [Operación](../../../scripts/game/turn_resource_exchange.gd) integrada en un programa ficticio de [secuencias](../../../tests/sequence_fixtures.gd). Se verificaron débito y crédito del mismo actor, un único avance de revisión, reenvío con el mismo recibo, saldo insuficiente, desbordamiento, límite entero exacto y entradas inválidas. En los rechazos del motor se comparó el snapshot completo; el éxito mantuvo el RNG y los datos de la otra plaza. El programa solo se registra en pruebas.

Godot 4.7.2: importación correcta, 269 comprobaciones de secuencias, 102 de motor y 2075 de estado, código 0. Revisión independiente favorable y diff y enlaces correctos. Ninguna dispensa. Publicación según DEC-049. Siguiente paso técnico propuesto: concretar el contrato de movimiento entre zonas y reutilizar las operaciones de ciclo existentes donde apliquen.

## Contrato de movimiento entre zonas

2026-11-27. [MOV-01–03](tasks.md#contrato-de-movimiento-entre-zonas) satisfechos en alcance documental. Se comprobó contra el código el orden de `CardCycle.discard`, las invariantes de zonas del validador, la validación de contexto del registro, el rechazo y reenvío del motor y la visibilidad de mano y descarte por plaza. Enlaces locales, anclas y control de espacios correctos.

R2. Una revisión independiente con el perfil `sdd_reviewer` (GPT-6.1 Sol, esfuerzo high) contrastó los criterios con las interfaces. Dictamen favorable. Se incorporó su precisión sobre el tipo `id` en el contexto ficticio para que el caso de instancia ausente alcance la operación. El mismo revisor verificó esa corrección en una segunda pasada acotada. Sin dispensa. Tokens por tarea no disponibles.

La entrega especifica un programa ficticio. Los casos funcionales quedan pendientes de implementación y Godot no se ejecutó para esta revisión documental. Al retomar, implementar el [traslado](movimiento-entre-zonas.md) y ejecutar MOV-03. E3 sigue abierta. Publicación del documento según DEC-049.

## Traslado de mano a descarte

2026-11-27. [MOV-01–03](movimiento-entre-zonas.md) aprobados en alcance de operación interna y [programas ficticios](../../../tests/sequence_fixtures.gd). [CardCycle](../../../scripts/game/card_cycle.gd) comparte validación y traslado con el descarte existente. La nueva entrada exige que toda la selección esté en la mano. Las pruebas comparan el candidato completo para el orden y los rechazos, y verifican recibo y cierre únicos, reversión del saldo y RNG, igualdad de errores públicos y privacidad de las vistas.

Godot 4.7.2. Importación correcta y suites `test-sequence` (294), `test-cycle` (269), `test-engine` (102) y `test-state` (2075), todos con código 0 y sin `SCRIPT ERROR`. El primer ensayo detectó claves `StringName` en el fixture. Se cambiaron por claves `String` y se repitió la ejecución. Registro local final en `%TEMP%/mistborn-mov-impl-recheck.txt`.

R2. Una revisión independiente por `sdd_reviewer` (GPT-6.1 Sol, esfuerzo high) contrastó contrato, código, corrección del fixture y evidencia. Dictamen favorable sin bloqueantes. Ninguna dispensa. Tokens por tarea no disponibles. Controles de espacios y enlaces correctos. Publicación según DEC-049.

El registro del programa pertenece a las pruebas. E3 sigue abierta. El siguiente contrato propuesto combina la selección privada de una instancia con la reanudación del traslado.

## Selección privada y reanudación del traslado

2026-11-27. SEL-01–03 comprobados en alcance documental. Se contrastaron el registro, la proyección, los controles de respuesta, la revalidación de la oferta al cargar y el traslado. El contrato utiliza tokens por posición, una huella privada de la mano y la transacción existente de respuesta. [Contrato](seleccion-privada.md).

Revisión R2 independiente favorable por `sdd_reviewer` (GPT-6.1 Sol, esfuerzo high), sin hallazgos pendientes ni dispensas. La revisión detectó que el ciclo validaba la mano modificada contra la oferta anterior y rechazaba la respuesta. Se corrigió el contrato para ejecutar el ciclo en una copia auxiliar y reintegrar solo las dos listas de cartas. El SHA-256 del contrato revisado es `d02e840f71868d3c57dffc7c00edd3b0feea5b74a2f37eebdb5b6563d35c3d4e`.

Godot 4.7.2 reprodujo el rechazo inicial y confirmó el adaptador mediante dos scripts temporales. Ambos terminaron con código 0. La variante corregida movió la instancia elegida, cerró en revisión 2 y preservó el RNG. La restauración dio el mismo snapshot y recibo. El reenvío devolvió el recibo existente. Scripts y logs locales en `tmp/review-sel-private/`, excluidos de la publicación. Enlaces, anclas y formato del cambio comprobados.

Quedan pendientes el programa versionado, la matriz completa SEL-03 y las regresiones de secuencias, ciclo, motor y estado. E3 sigue abierta. Publicación documental según DEC-049.

## Selección privada verificada en el motor

2026-11-27. SEL-01–03 cumplidos en el [registro ficticio](../../../tests/sequence_fixtures.gd) y las [pruebas de secuencias](../../../tests/sequence_test.gd). Dos copias de una definición se distinguen por posición, la vista ajena conserva solo los datos públicos y el motor reconstituye la oferta al restaurar y responder. Se probaron los límites 0/1/16/17, las respuestas inválidas y tres modificaciones de una pausa. Una respuesta aceptada conserva el recibo al reenviarla y produce el mismo snapshot tras restaurar.

El traslado reutiliza CardCycle en una copia auxiliar. Se comprobó la conservación del historial con zonas renombradas. Un observador en la variante de fallo confirmó que la carta ya estaba en descarte y que el paso posterior consumió RNG y modificó recursos antes de fallar. El motor conservó el snapshot pausado completo, incluidos el saldo y el RNG anteriores al intento y el efecto ya confirmado al abrir la ventana.

Godot 4.7.2. Importación correcta y cuatro suites con código 0. Secuencias 346, ciclo 269, motor 102 y estado 2075 comprobaciones. Logs locales en `tmp/e3-seleccion-privada/`. Revisión independiente favorable por `sdd_reviewer` (GPT-6.1 Sol, esfuerzo high), sin hallazgos ni dispensas. Se verificaron enlaces, formato y alcance de publicación.

El programa se registra en pruebas. E3 queda abierta. El siguiente paso técnico propuesto es definir el contrato de alternativas y efectos encadenados. Publicación de esta entrega según DEC-049.

## Contrato de alternativas y efectos encadenados

2026-11-27. ALT-01–03 comprobados en alcance documental. El [contrato](alternativas-y-encadenamiento.md) usa el ejecutor de una ventana existente para despachar dos alternativas ficticias y encadenar dos intercambios sobre el candidato de P07. El contraste del registro, el resolutor, la respuesta, la proyección y el validador confirma el encaje con una sola ventana y una confirmación por segmento. Se comprobaron los saldos de éxito, el desbordamiento del segundo intercambio y el reintento desde la pausa conservada.

R2. El coordinador redactó el contrato y verificó enlaces, anclas y formato. Un contraste por `sdd_rules` (GPT-6.1 Sol, high) verificó SRC-001 p. 17 y SRC-002, Action cards, y delimitó la elección y el orden a un programa ficticio sin inferir reglas de omisión, umbrales o modos. Una revisión independiente por `sdd_reviewer` (GPT-6.1 Sol, high) comprobó ALT-01–03 y detectó una imprecisión en el código de rechazo de identidades desconocidas. Se corrigió y la revisión final fue favorable, sin hallazgos pendientes. SHA-256 del contrato revisado: `cfa4259ce2070bf6008a3c84ccd28e26292b31dd722885c097804bda4f4e9ddf`. Dos delegaciones, ninguna dispensa. Tiempo y tokens por tarea no disponibles.

El cambio es documental. La matriz ALT-03, la importación y las regresiones de secuencias, motor y estado corresponden a la siguiente implementación ficticia. E3 sigue abierta. Publicación documental según DEC-049.

## Alternativas y efectos encadenados verificados

ALT-01–03 ejecutados desde las entradas de autoridad con un [registro aislado de pruebas](../../../tests/sequence_fixtures.gd) y la [suite de secuencias](../../../tests/sequence_test.gd). El programa `alternatives_v1` usa el catálogo de ensayo `test_alternatives_v1` como segunda frontera de compatibilidad. El motor base y los programas del registro anterior conservan sus versiones.

La plaza activa recibió la oferta ordenada y la otra recibió el bloqueo sin los tokens. La carga rechazó ofertas reordenadas o sustituidas, y ambas ramas produjeron exactamente el mismo snapshot y recibo tras restaurar una pausa válida. Los rechazos preservaron el snapshot completo. El desborde del segundo intercambio mantuvo la unidad confirmada al abrir la ventana y permitió elegir la otra rama. Cada confirmación añadió una revisión, un recibo y un cierre, sin consumir RNG. El reenvío devolvió el recibo previo.

Godot 4.7.2. Importación correcta. Secuencias 390, motor 102 y estado 2075 comprobaciones, con código 0 y sin errores de script en los logs de `tmp/e3-alternativas/`.

Revisión R2 por `sdd_reviewer` (GPT-6.1 Sol, high). El revisor pidió precisar el contrato de compatibilidad. Se fijó la identidad del catálogo en el constructor del ensayo, se aclaró el aislamiento del registro en ALT-02 y se añadió un caso de rechazo por versión del motor. Delta revisado favorablemente, sin hallazgos pendientes ni dispensas. Se reutilizó el contraste de SRC-001/002 del contrato. Comprobados los enlaces y el alcance de publicación.

E3 sigue abierta. El siguiente paso técnico propuesto es especificar el ensayo de efectos diferidos y reacciones. Publicación de esta entrega según DEC-049.

## Contrato de efectos diferidos y reacciones

2026-11-27. DIF-01–03 completados en alcance documental. El [contrato](efectos-diferidos-y-reacciones.md) fija una obligación privada que atraviesa limpieza e inicio, una reacción durante el turno de otra plaza y la liquidación en la misma confirmación que cierra la secuencia. Se contrastaron la forma cerrada del snapshot, el bloqueo por ventana, el vínculo de programa, la lista permitida de proyección y el orden de comprobación de recibos. Se comprobaron los enlaces nuevos, las anclas y el formato.

R2. `sdd_rules` (GPT-6.1 Sol, high) contrastó SRC-001 p. 10, REG-024, la sección «Player abilities & allies» de SRC-002 y DEC-054. La persistencia del ejemplo de la FAQ y el momento de descarte de una reacción real tienen alcance específico. `sdd_reviewer` (GPT-6.1 Sol, high) revisó DIF-01–03. Se añadieron la propagación del perfil a los consumidores del validador y el caso de desbordamiento de la primera operación en ambas ramas. Dictamen final favorable sobre el delta. Dos delegaciones y un seguimiento al mismo revisor, ninguna dispensa. SHA-256 del contrato revisado: `ea369de448f1bcd4cce0a1ab7579cee2a8b0898fabb19c1aa64729a6d486f649`.

La base recuperada fue `main` limpio, alineado con GitHub en `519d8b60df206ed4d6b8feff1f86b0b329eec8ef`. Esta entrega cambia únicamente documentación y se publica conforme a DEC-049. Comprobaciones y referencia remota en `tmp/e3-contrato-diferidos/` (ignorado por Git). La introducción documental conserva referencias históricas al mercado; la situación vigente de su cotejo consta en el estado y evidencia de E3.2.

E3 sigue abierta. Primer paso de implementación: introducir el perfil aislado y la validación de la obligación en la ruta de cambio de turno. Después, registrar la ventana y ejecutar DIF-03 con importación, `test-sequence`, `test-engine`, `test-state`, `test-start` y `test-cleanup`. Godot y los recorridos dinámicos quedan pendientes de esa implementación.

## Ensayo de efectos diferidos y reacciones verificado

2026-11-27. La autoridad del ensayo selecciona el catálogo ficticio y el registro en [el controlador local](../../../tests/deferred_reaction_engine.gd). El esquema 9 y el motor `e3-deferred-fixture-1/godot-4.7.2` se aplican exclusivamente a este perfil. El registro acompaña la validación del estado, la limpieza, el ciclo de cartas y el avance de inicio. El esquema normal sigue en 8. El ensayo queda fuera de las rutas de cartas, interfaz y red del producto.

| Criterio | Resultado observado |
| --- | --- |
| DIF-01 | El turno 1 admite una sola obligación. Se conserva en combate, limpieza, inicio y libre del turno 2. El despacho interno tiene su propia revisión y recibo. Se rechazan cambios de actor, fase, payload y prefijos reservados desde la entrada pública. La acción ordinaria espera al despacho. |
| DIF-02 | A puede activar o pasar y B conserva su turno. Ambas ramas dejan 3 recursos en B y sólo activar eleva la salud de A de 10 a 11. Las vistas muestran el bloqueo y reservan la oferta a A. La respuesta confirma juntos saldos, eliminación de la obligación y de la ventana, recibo y cierre único. El despacho y la respuesta conservan el RNG. |
| DIF-03 | Restauración en seis fronteras con comparación de snapshots completos, recibos y vistas por plaza. Los rechazos conservan el snapshot completo, incluidos los tres casos de desbordamiento. Se recuperan los recibos tras el cierre y se rechazan los reenvíos alterados, las cargas cruzadas y los campos incompatibles. |

Godot 4.7.2 estable. Importación correcta. `test-deferred` 185, `test-sequence` 390, `test-engine` 102, `test-state` 2075, `test-start` 199, `test-training` 295, `test-cycle` 269 y `test-cleanup` 561 comprobaciones, todas con salida 0. Evidencia local en `tmp/e3-diferidos/`, fuera de Git.

También pasaron `test-initial-play` (370), `test-local-competitive` (4078) y `test-integrated-missions` (5932). Las primeras ejecuciones de E1/E2 se detuvieron en la admisión por seis originales que faltaban en la carpeta local. Se localizaron y verificaron por SHA-256 con el preparador existente, se copiaron a la carpeta ignorada y ambas suites completas pasaron al repetirlas. La revisión independiente examinó las pruebas requeridas antes de estas ejecuciones adicionales.

R2 por esquema, autoridad y privacidad. El coordinador implementó, integró y ejecutó las pruebas. El perfil `sdd_reviewer` (GPT-6.1 Sol, high) revisó el cambio y la evidencia de las pruebas requeridas con dictamen favorable y sin hallazgos bloqueantes. Una delegación, ninguna dispensa. Se reutilizó el contraste de fuentes del contrato documental. Las puertas de reglas nuevas, interfaz, red y distribución de contenido quedan fuera del ensayo.

La base recuperada fue `main` limpio y alineado con GitHub en `5d53290e5f6a8f60d259617bbec5cd963f34dfa4`. Publicación conforme a DEC-049. E3 sigue abierta. El siguiente paso técnico propuesto es especificar la operación terminal ficticia y su ruta de autoridad conforme a la [matriz de efectos](familias-de-efectos.md).

## Contrato del ensayo de finalización

2026-11-27. FIN-01–03 completados en alcance documental. El [contrato](finalizacion.md) fija una ventana ficticia y la confirmación conjunta de avance, resultado terminal, cierre y recibo. Especifica los casos de restauración, reenvío, rechazo, reversión y carga cruzada. Se comprobó la coherencia con el motor, el validador, la proyección y la primitiva de llegada, además de rutas, anclas y formato del cambio.

R2. `sdd_rules` (GPT-6.1 Sol, high) contrastó SRC-001 pp. 17 y 19–20, REG-044/064, DEC-034 y la FAQ oficial, incluidos «Missions», «Action cards» y «Solo & Co-op mode». Confirmó el alcance del resultado `tres_misiones` y mantuvo pendientes las prioridades de las interacciones reales. `sdd_reviewer` (GPT-6.1 Sol, high) emitió dictamen favorable sobre FIN-01–03. Dos delegaciones y ninguna dispensa. SHA-256 del contrato revisado: `4dd7111fd305a0b02fffa497a20717e84e9303bb376f53b56fdb34862029ee2a`.

La base recuperada fue `main` limpio y alineado con GitHub en `d0a09b8ac9731bbd844f00c7f7344cab887af781`. Publicación documental conforme a DEC-049. Comprobaciones y referencia remota en `tmp/e3-contrato-finalizacion/`, fuera de Git. E3 sigue abierta. El primer paso de implementación es conectar el perfil aislado a la ruta de cierre de autoridad y después ejecutar FIN-03 en Godot.

## Ensayo de finalización

2026-11-27. Base recuperada en `main` limpio, alineado tras consultar GitHub en `0cce4a18b9380158917fd1c58839b2d4d35cc773`. Se conservó el esquema de estado y se usaron un catálogo y una versión de motor propios del ensayo. El perfil vive en `tests/`.

- FIN-01. La autoridad abre la elección privada sobre las posiciones 12/12/11. El paso confirma el token y el cierre reutiliza la primitiva de llegada. La tercera cima consume un punto, conserva premios previos y registra `tres_misiones`.
- FIN-02. La transacción confirma resultado, turno terminal, revisión, cierre y recibo. El cierre puede devolver un fallo antes de publicar la copia. El perfil valida el historial canónico de recibos junto a la ventana o el resultado, y rechaza la carga incoherente sin sustituir el estado previo.
- FIN-03. `test-finalization`, 159 comprobaciones en Godot 4.7.2, código 0. Incluye vistas por plaza, restauración inicial, en pausa y terminal, reenvíos, acciones posteriores, fallo inyectado tras el avance, mutaciones directas de resultado/fase/ciclo de vida y carga incompatible. Evidencia de ejecución en `tmp/e3-finalizacion/`, fuera de Git.

Pasaron la importación y las seis regresiones exigidas. Secuencias 390, diferidos 185, motor 102, estado 2075, avance de misiones 878 y misiones integradas 5932. La regresión adicional de partida competitiva local pasó 4078 comprobaciones.

El coordinador implementó y verificó. Una delegación a `sdd_reviewer` (GPT-6.1 Sol, high) detectó que borrar la ventana de una pausa dejaba un recibo de inicio restaurable. Se corrigió al exigir un recibo canónico por revisión, con el inicio y la respuesta ligados a las fronteras que confirman. El revisor comprobó el delta y emitió dictamen favorable sobre el código y FIN-03. El coordinador confirmó después el resultado satisfactorio de la regresión integrada que quedaba en ejecución. Contraste SRC-001/002 reutilizado del contrato. Ninguna dispensa. Tokens por tarea no disponibles.

La regresión adicional `test-perseguir-play` falla al admitir la fuente de ese perfil tanto en este árbol como en una copia limpia de la base. Falta el original local con la huella exigida. Las dos ejecuciones quedan en la carpeta de evidencia local.

Publicación conforme a DEC-049. Se comprobaron 569 enlaces locales de 10 documentos, las anclas nuevas, el alcance preparado y el formato del diff.

E3 sigue abierta. El siguiente paso propuesto es delimitar un primer lote de integración, trazar cada ruta a una operación verificada o a una excepción pendiente y definir las pruebas del lote. Siguen pendientes la ejecución del catálogo final y su admisión.

## Contrato del primer ensayo integrado

2026-11-28. Base publicada y local: `6b48927cf4ecea1896ac832603840df11e5017ab`, rama `main` con árbol limpio tras la recuperación. [Contrato](primer-ensayo-integrado.md) · [Tarea](tasks.md#contrato-del-primer-ensayo-integrado).

| Criterio | Evidencia documental |
| --- | --- |
| INT-E3-01 | Recorrido de dos plazas con valores iniciales, ramas conservar y donar, cambio de turno, reacción y cierre. Cada tramo enlaza su evidencia aislada. Las operaciones nuevas y sus puntos de composición quedan identificados. |
| INT-E3-02 | Matriz de opciones inválidas, plaza incorrecta, evento fuera de orden, desbordamiento, fallo terminal, restauración, instantáneas adulteradas, reenvío y vistas por plaza. Distingue la reversión de un segmento de las fronteras ya confirmadas. |
| INT-E3-03 | Plan de prueba dirigida, importación y cinco regresiones existentes. Se contrastó con las interfaces de estado, secuencia, intercambio, limpieza y cierre. Se comprobaron enlaces, anclas y formato. |

Revisión independiente favorable de `sdd_reviewer` (GPT-6.1 Sol, high) tras precisar los campos de saldo, el punto que consume la llegada y el formato terminal exigido por el validador. El revisor comprobó 15 enlaces del contrato. Ninguna dispensa. Los controles y la referencia de publicación se conservan en `tmp/e3-primer-ensayo-integrado/`, fuera de Git. Godot y el recorrido integrado quedan pendientes de la implementación.

Traspaso: contrato documental cerrado. E3 sigue abierta. Siguiente paso técnico: preparar el perfil ficticio versionado y el estado inicial del ensayo, y conectar la primera secuencia hasta la alternativa. La integración del catálogo necesita su propia entrega.

## Primer ensayo integrado verificado

2026-11-28. Base publicada y local b3fd5c03ed60249e2f6cf25c776365970b1e9bb9 en main, árbol limpio al recuperar. Riesgo R2 por composición de ventanas, persistencia y cierre atómico. [Contrato](primer-ensayo-integrado.md) · [Tarea](tasks.md#implementación-del-primer-ensayo-integrado).

| Criterio | Evidencia |
| --- | --- |
| INT-E3-01 | Dos plazas, tres fichas, dos ventanas de A y dos ramas. Donar registra la obligación, la limpieza la conserva y B canjea en su reacción. El cierre de autoridad liquida la obligación, consume el punto de llegada y confirma resultado y recibo en una revisión. |
| INT-E3-02 | Comparación del estado completo tras rechazos, desbordamiento y fallo terminal inyectado. Restauración de siete fronteras, replay de recibos y comparación de ambas vistas. Se rechazan cargas sin ventana u obligación, recibos terminales alterados y versiones ajenas. |
| INT-E3-03 | Perfil versionado, registro cerrado y lanzador local test-integrated-trial. El perfil valida las instantáneas reconstruyendo el recorrido determinista desde sus recibos y comparando el estado completo. El descarte, el intercambio, el canje y la limpieza reutilizan operaciones del motor. La transferencia entre plazas es propia del ensayo. |

Godot 4.7.2, importación y prueba dirigida correctas, con 230 comprobaciones. Se repitió la prueba dirigida al reutilizar las primitivas de descarte e intercambio sin cambios compartidos. Regresiones del contrato: secuencias 390, motor 102, estado 2075, diferidos 185 y finalización 159 comprobaciones. Logs locales en `tmp/godot/`. La primera ejecución dirigida detectó una colisión de nombre con la clase nativa Engine; se corrigió el alias en el script de prueba.

Coordinador para el recorrido, lanzador y verificación. Se delegaron los dos archivos de perfil y autoridad a `sdd_developer` (GPT-6.1 Sol, medium) por propiedad separable, y la revisión a `sdd_reviewer` (GPT-6.1 Sol, high). Godot se ejecutó desde un único responsable y las suites existentes se reutilizaron como evidencia. Implementación aislada en tests y su lanzador. Ninguna dispensa. Tiempo por tarea y consumo de tokens no disponibles.

Revisión independiente favorable para INT-E3-01–03, incluido el ajuste de reutilización de primitivas. Se contrastaron la carga, los recibos, la privacidad, la reversión, los logs y la sintaxis del lanzador. Once enlaces y anclas modificados comprobados sin errores. Publicación conforme a DEC-049.

Traspaso: perfil limitado al recorrido ficticio de dos plazas. E3 sigue abierta. El siguiente paso del plan es delimitar el lote de integración y sus pruebas de admisión. Quedan pendientes la admisión del mercado, las rutas de tres y cuatro plazas, la interfaz y la red.

## Delimitación del lote verificada

2026-11-28. [Tarea](tasks.md#delimitación-del-lote-de-integración-y-admisión) y [contrato](lote-integracion.md) contrastados con el estado publicado en `f7011a861ac6d45762c61f1058a1ae0a49970f72`. Rama `main` y árbol inicial limpio.

| Criterio | Evidencia documental |
| --- | --- |
| ADM-E3-01 | Perímetro vinculado a T08.1b31, revisión de las dependencias por componente y comprobación de 65 IDs únicos, 82 copias y 17 duplicados en el registro del mercado. |
| ADM-E3-02 | Seis pruebas propuestas que cubren inventario, procedencia, resolutores, identidad, restauración y paquete. Contraste con T08.1b30 y el manifiesto fijo del ensayo b29. |
| ADM-E3-03 | Recorridos de 2, 3 y 4 plazas con una identidad común, tres vías de cierre, restauración y vistas por plaza. Contraste con los límites de E2 y del primer ensayo integrado. |

R2 documental. El coordinador redactó el contrato, verificó inventario, enlaces y diff e integró el dictamen favorable de `sdd_reviewer` (GPT-6.1 Sol, high). El revisor sugirió precisar la vía de cierre de cuatro plazas y se asignó Confrontación. Ninguna dispensa. Tiempo y tokens por tarea no disponibles. Se reutilizó la evidencia de ensayos publicados. Esta entrega documental no construye el candidato ni ejecuta Godot, pruebas de admisión o revisión visual.

Traspaso: completar el registro de admisión por componente y contrastar las rutas alcanzables con sus resolutores y pruebas. Resolver las carencias antes de construir el candidato. E3 sigue abierta, con interfaz, ejecución del candidato y admisión pendientes.

## Registro de admisión verificado

2026-11-28. Rama principal limpia al recuperar `114ff0514eedb92b861eda86486154043ab63abf` de GitHub. [Tarea](tasks.md#registro-de-componentes-y-cobertura-de-e3) · [Registro](registro-admision.md).

| Criterio | Evidencia documental |
| --- | --- |
| REG-E3-01 | Ocho grupos del inventario cerrado. Cruce de 22 IDs de E1 y 8 de misiones con sus fuentes, huellas registradas, localizadores y estados. Los 65 IDs de mercado coinciden por cantidad con el cotejo y suman 82 copias; se comprobó el vínculo del borrador aislado. |
| REG-E3-02 | Ocho rutas cruzadas con código y evidencia de ensayo. Se comprobó la correspondencia de 11 acciones del lanzador con sus scripts. Se conserva el bloqueo de la última ejecución documentada del perfil aislado de mercado. |
| REG-E3-03 | Comprobados enlaces, anclas y diff. Los bloqueos de definición, pruebas y distribución se conservan explícitos. |

R2 documental. El coordinador preparó y comprobó el registro. `sdd_reviewer` (GPT-6.1 Sol, high) contrastó de forma independiente el inventario, el código, las pruebas referenciadas y el ajuste final. Dictamen favorable, ninguna dispensa. Tiempo y tokens por tarea no disponibles. Se reutilizaron resultados publicados; Godot y A1–A6 quedan sin ejecutar en esta entrega documental.

Traspaso: contrastar los cuatro registros de personaje E1 por ID y localizar sus carencias de admisión. El registro de E3 permite identificar dependencias, con candidato, interfaz y recorridos aún pendientes.

## Personajes E1 contrastados

2026-11-28. Base local y publicada `85a8b678f374a9ef489abf9c74a77beb004a05a4`, árbol inicial limpio. [Tarea](tasks.md#contraste-individual-de-personajes-e1) · [Registro](registro-admision.md#contraste-individual-de-personajes-e1).

| Criterio | Comprobación |
| --- | --- |
| PER-E3-01 | Cuatro IDs y cuatro localizadores exactos, una copia por ficha y 16 vínculos recíprocos únicos. SHA-256 de la hoja local coincidente con el catálogo de autoría y SRC-005. |
| PER-E3-02 | Tres descriptores por ficha. I y III tienen pruebas por ID en E1. II sigue pendiente en los cuatro borradores. E2 prueba cuatro firmas I y exige uso de II y III mediante aserciones globales. |
| PER-E3-03 | Pendientes por ID registrados para definición, ejecución y distribución. Datos de autoría intactos. Enlaces, anclas y diff comprobados. |

R2 documental. El coordinador comprobó datos, huella y código de pruebas. `sdd_reviewer` (GPT-6.1 Sol, high) contrastó el resultado y el ajuste de redacción de forma independiente. Dictamen favorable. Sin dispensa. No se repitió Godot: se reutilizó la evidencia publicada de E1 y E2. Tiempo y tokens por tarea no disponibles.

Traspaso: reunir el contraste de los 16 entrenamientos, Financiación y pista en una sola tarea documental de E1. La admisión del candidato E3 continúa pendiente.

## Entrenamientos, Financiación y pista E1 contrastados

2026-11-28. Base local y publicada `c9cfcc0c40cc7cf55a7db553a020c6e78988dfe3`, árbol inicial limpio. [Tarea](tasks.md#contraste-de-entrenamientos-financiación-y-pista-e1) · [Registro](registro-admision.md#contraste-de-entrenamientos-financiación-y-pista-e1).

| Criterio | Comprobación |
| --- | --- |
| INI-E3-01 | 16 IDs y localizadores de entrenamiento, con una copia y vínculo recíproco por ID. Financiación con 24 copias y pista con cuatro copias y 21 casillas. Cinco archivos locales con SHA-256 coincidente con autoría y SRC-004. |
| INI-E3-02 | Cruce con suites publicadas de catálogo, primarias, ciclo y avance. Se documentó el alcance del perfil fijo para la pista y las carencias de definición, ejecución y distribución. Los 18 IDs siguen en borrador. |
| INI-E3-03 | Revisión independiente favorable y comprobación de enlaces, anclas, alcance del diff y publicación conforme a DEC-049. |

R2 documental. El coordinador comprobó datos, fuentes y alcance de las suites. `sdd_reviewer` (GPT-6.1 Sol, high) reprodujo las comprobaciones de huellas y revisó los tres criterios sin hallazgos pendientes. Sin dispensa. Se reutilizó la evidencia publicada de Godot, sin nuevas ejecuciones ni pruebas del candidato. Tiempo y tokens por tarea no disponibles.

Traspaso: con los personajes, quedan contrastados los 22 IDs de E1. El siguiente paso propuesto agrupa los ocho registros de misión, sus referencias de autoría y la cobertura del perfil aislado. Sigue pendiente la admisión de E3.

## Ocho misiones contrastadas

2026-11-28. [Tarea](tasks.md#contraste-de-las-ocho-misiones) · [Registro por ID](registro-admision.md#contraste-de-las-ocho-misiones).

- MIS-E3-01. Ocho IDs únicos, una copia por ID y ocho localizadores contrastados. Se comprobaron las dos huellas de SRC-005 contra los archivos locales, las declaraciones de autoría y el registro de fuentes. El cotejo humano previo cubre las ocho lecturas por título.
- MIS-E3-02. El PDF local de SRC-001 coincide con su SHA-256 registrado. Se consultaron sus pp. 5, 14 y 17 y SRC-002, secciones «Missions», «Miscellaneous», «Action cards» y errata 2. Se cruzaron premios y dependencias con la suite aislada. Se reutilizó la evidencia publicada de `test-integrated-missions` de [T08.1b22](../008-preparacion-y-turnos/verification.md#t081b22--integración-de-misiones-m1m8), con 5932 comprobaciones. Se verificó en el código que esa suite usa las definiciones de misiones de autoría y componentes auxiliares ficticios. La suite integrada no se volvió a ejecutar para esta entrega documental.
- MIS-E3-03. `test-missions`, Godot 4.7.2, código 0 y 138 comprobaciones. La integración y la distribución del candidato siguen pendientes.

Revisión independiente `sdd_reviewer` (GPT-6.1 Sol, high) favorable. Contrastó cantidades, localizadores, huellas, cobertura, fronteras y enlaces. El mensaje de catálogo inválido en el registro de Godot corresponde al caso adverso previsto. Comprobación final de 568 enlaces locales en siete Markdown y del diff preparado, correcta. Sin dispensa. El contraste mantiene vigentes las decisiones registradas y la próxima propuesta es documentar recursos, pistas y marcadores restantes.

## Recursos y marcadores contrastados

2026-11-28. Base publicada y local `d285208b58f5ace6a2918fea82ab96b751e27a54`, con árbol inicialmente limpio. [Tarea](tasks.md#contraste-de-recursos-y-marcadores) · [Registro](registro-admision.md#contraste-de-recursos-y-marcadores).

- REC-E3-01. Se contrastaron las siete filas con SRC-001 pp. 3, 5, 7–8 y 12–17, SRC-004 para el panel, y SRC-002, errata 2 y secciones «Metal tokens & atium», «Combat» y «Miscellaneous». La huella SHA-256 de SRC-001 coincide con la registrada. Se distinguieron los recuentos físicos de los estados y suministros de partida.
- REC-E3-02. Se cruzó la representación de cada fila con preparación, validación, perfiles aislados, limpieza y E2. El registro identifica las dependencias del candidato y remite a A1–A3 y A6 para representación, ejecución y materiales.
- REC-E3-03. Godot 4.7.2, código 0 en las tres suites. `test-setup` 175 comprobaciones, `test-cleanup` 561 y `test-local-competitive` 4078. Los registros locales están en `tmp/e3-recursos/` y `tmp/godot/`. A1–A6 siguen pendientes para el candidato.

R2 documental. El coordinador cotejó fuentes, representaciones y pruebas y ejecutó las regresiones. Un `sdd_reviewer` (GPT-6.1 Sol, high) verificó de forma independiente REC-E3-01–03 y emitió dictamen favorable tras corregir una línea vacía al final de la tarea. Sin dispensa ni nuevas decisiones de reglas. Comprobación de enlaces locales y diff satisfactoria. Tiempo y tokens por tarea no disponibles.

Traspaso. Cruzar por ID el inventario de mercado con los resolutores y las pruebas existentes. E3 sigue abierta hasta verificar las rutas del mismo candidato en partidas de 2, 3 y 4 plazas y completar la evidencia de admisión.

## Retirada del prototipo ajeno a E3

El 2026-11-28 el propietario solicitó retirar la entrega `b345616855bce5f83f04c1e91074902e4024bdae` y continuar con el proyecto original. Se aplicó su inversión completa. El árbol coincide con `550fb98adbec88121485fcda2e23e33de15fbb0c` salvo la memoria de esta retirada. Se comprobó la ausencia de rutas y referencias al prototipo en los archivos del proyecto.

E3 conserva el estado y las pruebas del proyecto previo. La retirada no reescribe el historial de GitHub.

- `test`: 58 comprobaciones de arranque. Los ocho errores inducidos del catálogo son casos negativos esperados.
- `test-local-competitive`: 4078 comprobaciones del ensayo E2, con partidas y restauración.
- `test-integrated-trial`: 230 comprobaciones del ensayo E3.
- `preview`: captura real del menú restaurado `tmp/screenshots/main-screen.png`, inspeccionada sin acceso al prototipo retirado.

Todas las ejecuciones acabaron con código 0. Evidencia local en `tmp/godot/retirada-*.log`. Riesgo R2, coordinador como responsable de restauración y pruebas, un `sdd_reviewer` (GPT-6.1 Sol, alto) para la revisión independiente. Se reutilizaron los mismos logs y captura en la revisión. Sin issue, dispensas ni métricas de consumo.

Dictamen independiente favorable para RET-01 y RET-02, con comprobación del árbol restaurado, los enlaces, los logs y la captura del menú.

## Cobertura de efectos del mercado verificada

2026-11-28. Base local y publicada `4c917a89834beb015e0174f9c3f9eb572ef55d8f`, rama principal y árbol inicial limpio. [Criterios MER-E3-01–03](tasks.md#cobertura-de-efectos-del-mercado-por-id), R2 documental. Sin issue ni dispensa.

- MER-E3-01. Coinciden los 65 IDs únicos y las 82 copias del inventario, el cotejo E3.2 y la [matriz](cobertura-mercado.md). Todas las etiquetas pertenecen a las once familias declaradas.
- MER-E3-02. Se contrastó el alcance de las primitivas y de los perfiles de ensayo. Godot 4.7.2 completó `test-cycle` con 269 comprobaciones y `test-integrated-trial` con 230, ambas con código 0. La comprobación adicional `test-perseguir-play` volvió a rechazar la admisión de la fuente del perfil aislado. La hoja con la huella exacta exigida falta en el entorno. Se conserva la evidencia histórica y todas las rutas del candidato siguen pendientes. Registros locales en `tmp/e3-cobertura-mercado/`.
- MER-E3-03. Enlaces del cruce, invariantes documentales y diff verificados. Revisión independiente `sdd_reviewer` (GPT-6.1 Sol, alto), favorable tras corregir etiquetas omitidas, sobrantes y acentos. Sin hallazgos pendientes en la entrega documental.

Traspaso. Se propone delimitar un ensayo aislado de movimiento de descarte a cima con cartas ficticias, con selección, orden y comprobaciones adversas. Permanecen pendientes la ejecución con el candidato, la admisión y la distribución de E3.

## Fuente cotejada de Perseguir verificada

2026-11-28. Base local y publicada `e1e95e9c427da98d8aee566d752bbfd69236a608`, árbol limpio. [Criterios FPER-E3-01–03](tasks.md#fuente-cotejada-para-la-regresión-aislada-de-perseguir), R2, sin issue ni dispensa.

- FPER-E3-01. La tercera hoja que confirmó el propietario coincide con la [huella de E3.2](#copia-identificada-para-e32). La vinculación de ensayo usa la primera fila a la derecha después de girar la hoja 90° a la izquierda. El preparador y el perfil reconocen exclusivamente las dos huellas conocidas. La selección de E3.2 ocurre en memoria y el JSON de autoría conserva su fuente histórica y revisión de borrador.
- FPER-E3-02. Preparación inicial e idempotente correctas; un archivo ajeno se rechazó con código distinto de cero. El SHA-256 de la copia preparada coincide con el cotejo. La carpeta de evidencia está ignorada por Git y tiene marcador `.gdignore`. El archivo sigue fuera de la entrega.
- FPER-E3-03. Godot 4.7.2, código 0 en `test-perseguir` (20 comprobaciones), `test-perseguir-play` (393) y `test-integrated-trial` (230). La comparación con el fixture de la base confirmó que la entrada histórica es idéntica. Su digest local difiere del manifiesto por los finales de línea del fixture técnico `tests/funding_fixtures.gd` y coincide con él al calcular la huella de ese fixture con CRLF en memoria. La copia E3.2 tiene digest propio y se valida en el ensayo aislado. El constructor histórico conserva su requisito de la hoja original, ausente en este equipo. No se reconstruyó ese artefacto. Registros en `tmp/e3-fuente-perseguir/`.

Revisión independiente `sdd_reviewer` (GPT-6.1 Sol, alto) favorable para la recuperación aislada. Verificación de enlaces y diff completada. E3 conserva la admisión y la ejecución con candidato pendientes. Siguiente paso propuesto: delimitar el ensayo de movimiento de descarte a cima con cartas ficticias.

## Contrato de descarte a cima verificado

2026-11-28. Base local y publicada `c317b85466bcffc7595a2fae4cb4e5494bb96136`, árbol inicial limpio. [Tarea CIMA-01–03](tasks.md#contrato-del-ensayo-de-descarte-a-cima) · [Contrato](descarte-a-cima.md). Riesgo R2 documental, sin issue ni dispensa.

- CIMA-01. Se contrastaron la visibilidad y el reciclado con SRC-001 p. 6 y las aclaraciones de SRC-002, sección «Action cards». El orden y el límite de selección quedan definidos para el ensayo ficticio. El ejemplo de robo concuerda con `CardCycle.draw`.
- CIMA-02. Se comprobó que la secuencia permite una respuesta ordenada, una opción de omitir y el tratamiento interno de una oferta vacía. La proyección privada y la validación de restauración sirven de base para las pruebas previstas.
- CIMA-03. Se verificaron 572 enlaces locales y anclas aplicables, el alcance de los ocho Markdown preparados y `git diff --cached --check`. Godot queda pendiente para la implementación.

Revisión independiente de `sdd_reviewer` (GPT-6.1 Sol, alto) favorable para el contrato. Contrastó `CardCycle`, el registro y resolutor de secuencias, el validador de estado, el motor y las proyecciones. Se reutilizó la evidencia del coordinador para el cierre documental.

Traspaso. Implementar el programa en el registro de pruebas y ejecutar los casos dirigidos y las regresiones indicadas en el contrato. E3 mantiene pendientes la ejecución de las definiciones candidatas y la admisión.

## Ensayo de descarte a cima verificado

2026-11-28. Base local y publicada `79e2db832f04dad8911082b88a3c0979a76f95b9`, árbol inicial limpio. [Tarea CIMA-RUN-01–03](tasks.md#implementación-del-ensayo-de-descarte-a-cima) · [Contrato](descarte-a-cima.md). R2, sin issue ni dispensa.

- CIMA-RUN-01. El ciclo valida la selección completa antes de modificar las dos listas. El registro ficticio conecta una oferta privada, omisión y cierre automático sin candidatos. Se comprueba con el robo real el orden para una, dos y tres cartas, y el reciclado posterior con el mazo inicialmente vacío.
- CIMA-RUN-02. Los casos dirigidos verifican rechazo de respuestas e IDs inválidos, conservación de identidades y RNG, restauración de la pausa, reenvío e igualdad de vistas ajenas ante elecciones distintas. El fallo de un paso posterior observa el movimiento y modifica saldo y RNG dentro del candidato antes de la reversión. Un motor sin el registro ficticio rechaza el programa.
- CIMA-RUN-03. Godot 4.7.2 devolvió código 0 en las cinco suites ejecutadas en serie: `test-sequence` (459 comprobaciones), `test-cycle` (269), `test-engine` (102), `test-state` (2075) y `test-integrated-trial` (230). Registros locales en `tmp/e3-recursos/cima-serial-*.log`. Se comprobaron 579 enlaces locales y el alcance y formato del diff preparado.

Revisión independiente `sdd_reviewer` (GPT-6.1 Sol, alto) favorable para CIMA-RUN-01–03. Contrastó el ciclo, el registro ficticio, el motor y los casos adversos. La repetición en serie resuelve el hallazgo sobre la caché compartida de importación de Godot. Se reutilizó la evidencia del coordinador para comprobar el cierre.

Traspaso. Delimitar un ensayo ficticio de traslado de una instancia propia a eliminadas con comprobaciones de visibilidad. La ejecución de cartas candidatas, la admisión y la distribución de E3 permanecen pendientes.

## Contrato de traslado a eliminadas verificado

2026-11-28. Base local y publicada `e4cf96002846b8b0a28e7cb349bb77806850ed98`, árbol inicial limpio. [Tarea ELIM-01–03](tasks.md#contrato-del-ensayo-de-traslado-a-eliminadas) · [Contrato](traslado-a-eliminadas.md). R2 documental, sin issue ni dispensa.

- ELIM-01. Se contrastaron la zona común y la visibilidad con SRC-001 pp. 6 y 10, SRC-002 «Action cards» y REG-011/048. El validador y la prueba de estado respaldan conservar el propietario de la instancia trasladada. La selección queda delimitada al descarte en el ensayo ficticio.
- ELIM-02. Se contrastaron el registro de oferta, la autoridad y la proyección. El contrato fija la diferencia visible antes de confirmar, al publicar la carta y tras un fallo o reenvío.
- ELIM-03. Se comprobaron 588 enlaces locales y sus anclas aplicables, el alcance de los ocho Markdown preparados y `git diff --cached --check`. Los casos de Godot quedan para la implementación.

Revisión independiente `sdd_reviewer` (GPT-6.1 Sol, alto) favorable para ELIM-01–03. Contrastó fuentes, `GameProjection`, `StateValidator`, la prueba de estado existente y el registro de secuencias. Se reutilizó la evidencia del coordinador para el cierre documental.

Traspaso. Implementar el programa ficticio y ejecutar los casos dirigidos y las regresiones previstas. E3 conserva pendientes las rutas del candidato y las puertas de admisión y distribución.

## Ensayo de traslado a eliminadas verificado

2026-11-28. Base local y publicada `57b4df37bb7517706cb3b169ffa0115e8d6309e1`, árbol inicialmente limpio. [Tarea ELIM-RUN-01–03](tasks.md#implementación-del-ensayo-de-traslado-a-eliminadas) · [Contrato](traslado-a-eliminadas.md). R2, sin issue ni dispensa.

- ELIM-RUN-01. La operación identifica ambas zonas por tipo y titular, comprueba la pertenencia y confirma una única instancia al final de eliminadas. Conserva propietario, definición, estado individual, orden relativo y RNG. El registro ficticio reutiliza la oferta de descarte con máximo de una opción elegida.
- ELIM-RUN-02. Los casos dirigidos verifican privacidad de origen, visibilidad pública al confirmar, omisión, límites, restauración, reenvío y rechazos. Con distintas selecciones y el mismo recuento, la vista ajena cambia solo en el contenido público. Un fallo posterior observa el traslado, altera saldo y RNG en el candidato y deja intactos el snapshot y la vista pública confirmada.
- ELIM-RUN-03. Godot 4.7.2 devolvió código 0 en las cinco suites ejecutadas en serie. `test-sequence` registró 512 comprobaciones, `test-cycle` 269, `test-engine` 102, `test-state` 2075 y `test-integrated-trial` 230. Registros locales en `tmp/e3-recursos/elim-run-test-*.log`.

Revisión independiente `sdd_reviewer` (GPT-6.1 Sol, alto) favorable para ELIM-RUN-01–03. Contrastó ciclo, oferta, autoridad, proyección y pruebas, y verificó el alcance, el formato del diff preparado y los enlaces locales. Se reutilizó la evidencia del coordinador para el cierre.

Traspaso. Delimitar un ensayo ficticio para apartar temporalmente una instancia, con restitución y privacidad. E3 conserva pendientes las rutas del candidato y las puertas de admisión y distribución.

## Contrato de apartar y devolver verificado

2026-11-28. Base local y publicada `5939fa15a239607114323a6fbbbc072946eb6443`, árbol inicialmente limpio. [Tarea APAR-01–03](tasks.md#contrato-del-ensayo-de-apartar-y-devolver) · [Contrato](apartar-y-devolver.md). R2 documental, sin issue ni dispensa.

- APAR-01. Se contrastaron el cotejo de mercado, la FAQ «Player abilities & allies» y los tipos de zona existentes. El contrato deja la zona y la frontera de restitución dentro de un perfil ficticio. La zona es la única ubicación de la instancia; ambas vistas limitan su visibilidad al recuento.
- APAR-02. Se contrastaron el validador de estado, el registro de secuencias, la proyección y el recorrido de relevo con el ciclo. Se prevén pruebas del perfil, privacidad, restauración y reversión al reservar y devolver.
- APAR-03. Se comprobaron 603 enlaces locales y sus anclas aplicables, el alcance de los ocho Markdown preparados y `git diff --cached --check`. Las pruebas de Godot corresponden a la implementación.

Revisión independiente `sdd_reviewer` (GPT-6.1 Sol, alto) favorable para APAR-01–03. Contrastó estado, ciclo, proyección, restauración y cierre. Se reutilizó la evidencia del coordinador para comprobar el cierre documental.

Traspaso. Implementar el perfil aislado y ejecutar los casos dirigidos y las regresiones indicadas. E3 conserva pendientes las rutas del candidato, la admisión y la distribución.

## Ensayo de apartar y devolver verificado

2026-11-28. Base local y publicada `8de478a7e41d6fcca1108d7c5cb9a066ae894b7d`, árbol inicialmente limpio. [Tarea APAR-RUN-01–03](tasks.md#implementación-del-ensayo-de-apartar-y-devolver) · [Contrato](apartar-y-devolver.md). R2, sin issue ni dispensa.

- APAR-RUN-01. El registro ficticio declara `apartadas` como zona personal adicional y fija esquema, motor y catálogo propios. El validador aplica titularidad y ubicación única a la zona, y el perfil comprueba capacidad, turnos y cierres. Se verificó el rechazo cruzado y que ambas vistas reciben solo el recuento mientras la carta está apartada.
- APAR-RUN-02. La autoridad conserva la instancia al reservar, ejecuta dos relevos con limpieza e inicio y devuelve la carta al final de la mano en `libre` del turno 3. Los vínculos que el resolutor comprueba después del traslado usan la frontera y la ocurrencia, y el estado final valida ocupación y cierres juntos. Se reprodujeron snapshots y recibos desde todas las fronteras, vistas ajenas indistinguibles, reenvíos y fallo posterior a cada traslado con reversión completa.
- APAR-RUN-03. Godot 4.7.2 devolvió código 0 en ocho suites ejecutadas en serie. `test-set-aside` registró 214 comprobaciones, `test-sequence` 512, `test-cycle` 269, `test-state` 2075, `test-engine` 102, `test-start` 199, `test-cleanup` 561 y `test-deferred` 185. Registros en `tmp/e3-recursos/apar-run-test-*.log`. Se comprobó el alcance y formato del diff preparado y los enlaces locales.

Revisión independiente `sdd_reviewer` (GPT-6.1 Sol, alto) favorable para APAR-RUN-01–03. Contrastó la extensión de zonas, autoridad, privacidad, restauración y los casos adversos. Se reutilizó la evidencia del coordinador para el cierre.

Traspaso. Delimitar un ensayo ficticio de consulta privada de una zona oculta. E3 conserva pendientes las rutas del candidato, la admisión y la distribución.

## Informador · perfil aislado por ID

2026-11-30. Base publicada/local `913b3ac282bcae5b3dd146be4a65d3cc1c256854`, `main` limpio tras obtener GitHub. [INF-01–03](tasks.md#perfil-aislado-de-informador) y [contrato](informador-perfil-aislado.md). La fuente local `mercado.6.png` conserva SHA-256 `2fbcd077c4a783288da6eadac6948a21b41990902f984f5ce2ca6c10893f4e96`; se copió únicamente a `evidencia_local/src_005/actual/`, excluida de Git. El borrador v5 por ID se valida estructuralmente y no se cuenta entre cartas verificadas. Los dos efectos permanecen como descriptores pendientes del contrato v5; el perfil aislado ejecuta su semántica mediante código cerrado.

El contraste `sdd_rules` con SRC-001 pp. 6–8, 10–11 y 19, SRC-002 «Errata 1», «Errata 3», «Player abilities & allies» y «Action cards», y REG-025/026/069/070 confirmó que Informador observa latón ya quemado sin consumir metal nuevo, con una activación ordinaria por turno, y concede la misión antes de consultar la cima. Riot y la declaración de Atium quedan fuera de este perfil técnico. El cierre sin reciclado al estar vacío es inferencia documentada de SRC-001 p. 6, no una FAQ específica de Informador.

Godot 4.7.2: prueba dirigida `E3_INFORMADOR_OK` (96 comprobaciones); regresiones `P06_CATALOG_OK` (1112), `P08_SEQUENCE_OK` (512), `P07_STATE_OK` (2075), `P07_ENGINE_OK` (102), `E3_PEEK_DECISION_OK` (54) y `E3_PRIVATE_PEEK_OK` (43). Todas finalizaron con código 0 y sin `SCRIPT ERROR` ni fallos inesperados en los registros `tmp/informador/`; el catálogo emitió errores deliberados de casos negativos. La prueba dirigida cubre fuente/descriptor, privacidad, ambas elecciones, mazo vacío, autoridad, desbordamiento, reenvío, restauración, adulteración y reversión. La importación finalizó correctamente. El perfil limita deliberadamente su prueba a dos plazas, competitivo, primer turno; no acredita ejecución integrada ni otros modos.

Revisión independiente final `sdd_reviewer` (GPT-6.1 Sol, alto): favorable tras corregir alcance del contrato, reversión por segmento, recuento de borradores y redacción de errores esperados. Contrastó código, fuente, reglas, privacidad y memoria; 752 enlaces locales correctos y `diff --check` sin errores, evidencia `tmp/informador/review-links.log` y `review-diff-check.log`. El coordinador comprobó los archivos de la entrega y 637 enlaces relativos sin ausencias. Riesgo R2; `sdd_developer` propietario de archivos nuevos, coordinador de integración/documentos, `sdd_rules` para fuentes y reglas y revisor final, máximo dos subagentes concurrentes y un propietario por archivo. Ninguna dispensa. No se repitieron suites tras ajustes documentales. No hay estimación fiable de tokens o coste.

Traspaso: E3 sigue abierta; la integración con el candidato, ampliación del contrato de efectos de aliado, Riot, declaración de Atium, otros modos y distribución permanecen pendientes. Continuar con el siguiente ID/familia del mercado una vez cerrado este perfil.

## Infiltrarse · perfil aislado por ID

2026-11-30. Base local y publicada `3ddc5fdd1c9fe5433d782f38ffe04980b07da10d`, árbol inicialmente limpio. [INFIL-01–03](tasks.md#perfil-aislado-de-infiltrarse) y [contrato](infiltrarse-perfil-aislado.md). Riesgo R2 por dos pagos de bronce, autoridad y restauración. El original `mercado8.png` tiene SHA-256 `a33a249dee3271fbd88c2426e7eea72053990ccf8658c33fa448e84c17b5ee1d`, igual al inventario E3.2; su copia de prueba permanece excluida de Git. El descriptor v4 por ID permanece en `borrador` y fuera de E2 y del candidato E3.

`sdd_rules` (GPT-6.1 Sol, alto) contrastó SRC-001 pp. 7–8 y 10, SRC-002 «Action cards» y «Metal tokens & atium», el cotejo SRC-005 y REG-012–023/069–070. Confirmó que la primaria debe preceder al bronce adicional, que este puede llegar después durante el mismo turno y que la única ficha ordinaria de bronce no se reutiliza. La omisión sin pagar primaria no habilita el adicional; el ensayo no resuelve el caso de pagarla y declinar sus ganancias. Atium, Riot, otros modos y observadores quedan fuera del perfil.

El perfil aislado ejecuta dos intenciones versionadas: la primaria concede 2 combate y 2 monedas; el adicional, tras otra fuente distinta, concede 1 combate y 2 misión. El descriptor v4 no expresa la dependencia por sí mismo; el código cerrado por ID y los recibos/marcas la comprueban. La prueba dirigida `E3_INFILTRARSE_OK` pasó 141 comprobaciones con código 0, incluida fuente/descriptor, dos escalones separados por otra acción, uso como metal, privacidad, restauración, reenvío, omisiones, varias fuentes y rechazos. Las regresiones `test-sequence` (512), `test-state` (2075), `test-engine` (102) y `test-catalog` (1112) pasaron con código 0, sin `SCRIPT ERROR`; catálogo registra negativos deliberados. Logs `tmp/infiltrarse-verified.txt` y `tmp/infiltrarse-regression-*.txt`; resumen `tmp/infiltrarse-regressions.json`. La importación regeneró dos `.import` sin cambios de fuente; se restauraron al estado limpio previo, fuera de esta entrega.

Revisión independiente `sdd_reviewer` (GPT-6.1 Sol, alto) favorable, sin defectos funcionales bloqueantes. Contrastó fuente, descriptor, rutas, autoridad, restauración y pruebas; ejecutó además dos cartas como fuentes y restauración (`REVIEW_INFILTRARSE_CARDS_OK`, código 0; `tmp/review-infiltrarse-extra.log`). Se corrigieron sus tres observaciones documentales y comprobó el delta. El coordinador restauró dos `.import` generados por Godot, verificó JSON y el diff. Un implementador, un especialista de reglas y un revisor, máximo dos concurrentes; sin dispensa. Tokens/coste no disponibles.

Traspaso: INFIL-01–03 completados en alcance aislado. E3 conserva las tres puertas de admisión, la integración con candidato, las demás familias y modos, y la distribución. Siguiente lote: otro ID/familia del mercado con fuente disponible; no inferir admisión de este ensayo.

## Sobrevivir · perfil aislado por ID

2026-11-30. Base local/publicada `da4630cd018494f89a67ad6c53a9a652bcf8bb2a`, `main` inicialmente limpio. [SOB-01–03](tasks.md#perfil-aislado-de-sobrevivir) y [contrato](sobrevivir-perfil-aislado.md). Riesgo R2 por reglas, estado, fuente, autoridad y doble pago. El original local `mercado.1.png` y su copia ignorada `evidencia_local/src_005/actual/mercado.1.png` coinciden en SHA-256 `4988d13646fd6da47bf6241cb97a76dec6298741a9a043fbd1d92bce2d1644cc`, huella E3.1. E3.2 identificó otra copia binaria (`35c4713909ffc7c1eeae558c04db814bd63f3742237a9cd3a4ecb70d497d10fd`); el propietario confirmó la procedencia entre PC y `sdd_rules` cotejó visualmente el texto actual. Ningún PNG entra en Git. El descriptor por ID permanece en borrador.

`sdd_rules` (GPT-6.1 Sol, alto) contrastó SRC-001 pp. 7, 10 y 16, SRC-002 «Metal tokens & atium» y «Action cards», REG-014/021–023/035 y la hoja SRC-005. La primaria requiere peltre y cura hasta 3; el adicional requiere otro peltre después y cura hasta 4; la salud no supera 40, pero el metal se paga incluso sin curación efectiva. El uso como peltre o estaño no cura. Soldado se dejó pendiente: el combate E2 no modela Defensores ni aliados como objetivos.

Godot 4.7.2: `test-sobrevivir` terminó con `E3_SOBREVIVIR_OK`, 157 comprobaciones. `test-sequence` (512), `test-state` (2075), `test-engine` (102), `test-catalog` (1112) y `test-infiltrarse` (141) terminaron con código 0. Logs finales en `tmp/sobrevivir/*-final.log`; el catálogo emite errores deliberados en negativos, sin `SCRIPT ERROR` inesperado. La prueba dirigida cubre 30→33→37, 38/40, pago saturado, dos instancias, dos fuentes, omisión, uso como metal, autoridad, privacidad, restauración, reenvío y rechazos. Los `.import` regenerados por Godot se devolvieron al estado inicial; JSON y `diff --check` correctos. El revisor ejecutó 17 comprobaciones adversas adicionales en `tmp/sobrevivir/review_adversarial.log`, favorables.

Responsables: coordinador en contrato, integración, comprobaciones y memoria; `sdd_developer` (GPT-6.1 Sol, medio) en datos/código/pruebas nuevos y despachador; `sdd_rules` en contraste sin edición; `sdd_reviewer` (GPT-6.1 Sol, alto) en diff y evidencia sin edición. Hubo tres delegaciones, máximo dos simultáneas y un propietario por archivo; ninguna dispensa. El implementador corrigió una incompatibilidad inicial de descriptor antes de la prueba final; su turno terminó por límite de uso después de entregar código y prueba dirigida, y el coordinador completó las regresiones. Tokens/coste no disponibles. Revisión independiente final favorable, sin defectos funcionales bloqueantes; contrastó fuente, reglas, código, logs y delta documental, y verificó dos precisiones corregidas. UI, red, exportación y modos restantes no aplican al perfil aislado y siguen pendientes para E3–E6.

Traspaso. SOB-01–03 en alcance aislado; E3 conserva pendiente ejecución con el candidato, las otras familias, modos y las puertas de admisión/distribución. Próximo lote propuesto: Defensor y Soldado, con combate real contra aliados; requiere su propia especificación y pruebas.

## Defensor y Soldado · primer perfil aislado

2026-11-30. Base publicada/local `a0c1536b2ff4c33a89fdbd8f2fe0767568e9f61b`, rama `main` limpia tras obtener GitHub. [SOLD-01–03](tasks.md#primer-perfil-de-defensor-con-soldado) y [contrato](defensor-soldado-perfil-aislado.md). Riesgo R2 por protección de objetivos, Target, zonas, autoridad y final. `mercado.5.png` original y copia E3.2 local ignorada tienen SHA-256 `28ff8c3acbda27158525a162067c9384a2d81fd17e114be53e237044e9cb9573`. El descriptor por ID queda en borrador, fuera del arranque E2 y del candidato E3; ningún PNG entra en Git.

`sdd_rules` (GPT-6.1 Sol, alto) contrastó SRC-001 pp. 9/11/15–17 por extracción textual, SRC-002 «Combat», «Player abilities & allies» y «Errata 1», SRC-005 cotejada visualmente y REG-025/026/036–041/051. Soldado protege permanentemente sin pagar peltre; su activación observa peltre ya quemado y concede 1 combate una vez por turno. El ataque ordinario de defensa 2 no acumula daño parcial y lo traslada al descarte propio. Target permite gastar antes reserva común contra aliados; el reparto posterior por rival aplica la defensa solo a su titular. Cloud, Riot, más Defensores y derrota directa quedan fuera del perfil; DEC-053/054 conservan su propio alcance. El PDF se leyó como texto; no hubo renderizado visual local de esas páginas, sin ambigüedad detectada que altere el ensayo.

Godot 4.7.2: `test-soldado` terminó con `E3_SOLDADO_OK` (203 comprobaciones). `test-state` (2075), `test-engine` (102), `test-sequence` (512), `test-catalog` (1112) y `test-local-competitive` (4078) terminaron con código 0, sin `SCRIPT ERROR` inesperado. Logs y huellas de los archivos finales en `tmp/soldado/`. La primera ejecución E2 no llegó a los escenarios por faltar seis PNG ignorados de E1; el coordinador comprobó sus seis SHA-256 contra `data/inicio_competitivo.json`, repuso copias locales fuera de Git y repitió E2 satisfactoriamente. La observación de revisión sobre omitir el ataque con Target propio corrigió la guarda; la dirigida final cubre omisión con reserva positiva y rechazo de gasto parcial. Las regresiones ajenas a esa guarda se ejecutaron sobre los mismos otros archivos finales; E2 se completó después de la corrección.

El perfil nuevo prepara escenarios deterministas de 2–4 plazas, acepta solo acciones cerradas y restaura por reproducción desde una fuente de autoridad tipada. La prueba dirigida cubre activación antes/después de jugar Soldado, defensa sin activar, protección del titular y aliado, derrota y descarte, Target propio/ajeno, ramas 3/5, omisión, paso de Target tras pérdida efectiva de salud, final, rechazo atómico, reenvío, restauración y vista privada. El paso de turno del ensayo no equivale a limpieza completa ni a una partida E3. No se modificó E2.

Responsables: coordinador en contrato, comprobaciones y memoria; `sdd_developer` (GPT-6.1 Sol, medio) en datos/código/pruebas nuevos y despachador; `sdd_rules` en contraste sin edición; `sdd_reviewer` (GPT-6.1 Sol, alto) en revisión final sin edición. Tres delegaciones, máximo dos simultáneas, un propietario por archivo; sin dispensa. Un hallazgo funcional de revisión se corrigió y la prueba dirigida se amplió. El revisor ejecutó 23 comprobaciones independientes en `tmp/soldado/reviewer-probe.txt` (código 0), incluidas omisión con Target propio, decisión de paso restaurada y final; dictamen final favorable sin bloqueantes. Comprobó código, fuente, logs, huellas finales y delta documental. Tokens/coste no disponibles. No hay revisión visual de UI, prueba remota ni exportación aplicables a este perfil aislado.

Traspaso. SOLD-01–03 completados y publicados en alcance aislado; E3 mantiene abiertas la integración con candidato, múltiples Defensores, Cloud, otros modos y las puertas de admisión/distribución. Siguiente lote propuesto: completar esas interacciones de combate antes de admitir Soldado al producto.

## Nube de cobre · reacción aislada ante daño a jugador

2026-12-01. Base publicada `53ae7cd236d730a29b01873262b78295436e72bc`, `main` inicialmente limpio tras consultar GitHub. [NUBE-01–03](tasks.md#nube-de-cobre--reacción-aislada-ante-daño-a-jugador) y [contrato](nube-cobre-perfil-aislado.md). Perfil cerrado por ID, descriptor borrador de dos copias y fuente local `mercado.6.png` SHA-256 `2fbcd077c4a783288da6eadac6948a21b41990902f984f5ce2ca6c10893f4e96`, comprobada en ejecución. `sdd_rules` contrastó SRC-001 pp. 9–10/15–17, SRC-002 «Combat» y «Player abilities & allies», SRC-005 y REG-039/040/051. La ventana daño validado → reacción → salud es inferencia operativa documentada; una sola Nube reaccionable es límite del fixture, no regla general.

`data/nube_cobre.json`, `scripts/game/nube_cobre_{setup,rules,play}.gd`, `tests/nube_cobre_test.gd` y `tools/godot.ps1` añaden `test-nube-cobre`. Godot 4.7.2: dirigida final **507** comprobaciones, código 0 sin errores (`tmp/nube-directed-review-final.log`); regresiones de estado **2075**, motor **102**, secuencias **512**, catálogo **1112** y Soldado **561**, código 0 (`tmp/nube-regression-test-*.log` y `tmp/nube-regression-privacy-engine.log`). Los dos errores de catálogo corresponden a entradas negativas esperadas. Se comprobaron rechazo atómico, privacidad, restauración por reproducción, reenvío, Target propio/ajeno, eliminación y final; sin prueba de UI o red, fuera del alcance del perfil.

`sdd_reviewer` (GPT-6.1 Sol, alto) reprodujo una filtración inicial: las vistas ajenas publicaban el titular de la reacción pendiente y permitían deducir Nube en su mano (`tmp/review-nube-privacy.log`). Se corrigió para devolver resolución nula a los no reactores durante la ventana; reproducción independiente posterior favorable (`tmp/review-nube-privacy-fixed.log`). También se incluyó la opción de conservar Target en la vista y su prueba. Dictamen final favorable sin bloqueantes; revisó logs y delta, sin repetir todas las suites. `git diff --check` correcto. Riesgo R2, coordinador en contrato/integración/memoria, `sdd_developer` en código/datos/pruebas, `sdd_rules` y `sdd_reviewer` de solo lectura; máximo dos subagentes simultáneos, sin dispensas. No se tomó una decisión duradera nueva; la restricción de un reactor pertenece solo al ensayo.

Traspaso: NUBE-01–03 completos en alcance aislado; el commit que contiene este cierre identifica la entrega publicada según DEC-049. E3 permanece abierta por Esconderse, múltiples reactores, orden de varios Defensores con Target propio, otras familias, integración del candidato, admisión y distribución. Siguiente paso ejecutable: perfilar Esconderse ante derrota de aliado con fuente individual, DEC-054 y ventana de autoridad, sin inferir prioridad entre reacciones.
## Esconderse · reacción aislada ante derrota de aliado

2026-12-01. Base `1ff3c4ad1e20b8635ad6f40dc59596b13997efa3`, `main` limpia y referencia remota recién consultada en el mismo commit. [ESC-01–03](tasks.md#esconderse--reacción-aislada-ante-derrota-de-aliado) y [contrato](esconderse-perfil-aislado.md). Perfil cerrado por ID `mercado_03_f02_izquierda`, descriptor borrador de dos copias, coste 4 y fuente local `mercado.3.png` SHA-256 `747a01d7ebbf69e8272c052c81a40beaa5ef67fff853c1c4e1e8c69b49a105cb`. El original no entra en Git. La diferencia binaria con la copia E3.2 conserva la procedencia ya confirmada por el propietario; no acredita admisión ni distribución.

`sdd_rules` contrastó visualmente SRC-001 pp. 9/10/16, SRC-002 «Combat» y «Player abilities & allies», SRC-005 hoja 3, REG-024/025/037/038/051 y DEC-054. La reacción puede proteger un aliado propio o ajeno al reactor, fuera de su turno; el combate asignado no se recupera y puede haber otro ataque. DEC-054 respalda los disparadores cerrados Asesinar, Lanzamonedas y Vorágine. El orden de objetivos de Vorágine es técnico del fixture, con mazo de Mercado vacío; no se atribuye como prioridad general. Primaria, Savant, múltiples reactores, premio M2 y modos restantes no se ejecutan.

`data/esconderse.json`, `scripts/game/esconderse_{setup,rules,play}.gd`, `tests/esconderse_test.gd` y `tools/godot.ps1` añaden `test-esconderse`. Godot 4.7.2: dirigida final **503**, estado **2075**, motor **102**, secuencias **512**, catálogo **1112**, Soldado **561** y Nube de cobre **507** comprobaciones; todos terminaron con código 0, sin `SCRIPT ERROR`. Los dos mensajes `ERROR` de catálogo son fixtures negativos esperados. Logs `tmp/esconderse-regresiones.json`, `tmp/esconderse-final-serie.json`, `tmp/esconderse-correction-results.json` y archivos asociados. Tras corregir tres tildes literales del descriptor, la huella final de JSON es `edf0d752fa9aad7237fb046cb3d69cb4b1e2baf4f8c6e70c5f831b252d4f5441`; se repitieron dirigida y catálogo. La primera dirigida había detectado un fixture que pedía ocho puntos con reserva de siete y se corrigió esa expectativa antes de la serie final.

La dirigida cubre 2–4 plazas, aliado propio y ajeno al reactor, gasto y segundo ataque, dos Defensores, Target conservado, derrota directa sin combate, continuación de Vorágine y Mercado, omisión, rechazo atómico, privacidad, restauración y reenvío. `sdd_reviewer` comprobó el código, datos, fuentes, pruebas y logs; dictamen técnico final favorable sin bloqueantes. No hubo prueba visual de UI, red ni exportación: fuera del perfil aislado. Riesgo R2; coordinador en contrato/integración/memoria, `sdd_developer` (GPT-6.1 Sol, medio) en código/datos/pruebas, `sdd_rules` y `sdd_reviewer` (GPT-6.1 Sol, alto) de solo lectura; tres delegaciones, máximo dos simultáneas, un propietario por archivo, ninguna dispensa. Tokens/coste no disponibles. Se reutilizaron logs para revisión, sin repetir suites no afectadas por la corrección textual.

Traspaso: ESC-01–03 completos en alcance aislado; E3 sigue abierta por integración del candidato, varias reacciones, orden de Target propio con varios Defensores, otras familias, admisión y distribución. Siguiente paso ejecutable: perfilar Asesinar por ID y verificar su selección de objetivos con Defensores y la reacción de Esconderse, sin promover ninguna carta al producto.

## Asesinar · perfil aislado con Defensores y Esconderse

2026-12-01. Base publicada/local `108b2a1efcedf2915026fd1876a7f4972a3423c2`, `main` limpia tras consultar GitHub. [ASE-01–03](tasks.md#asesinar--perfil-aislado-con-defensores-y-esconderse) y [contrato](asesinar-perfil-aislado.md). Perfil cerrado por ID `mercado_02_f03_izquierda`, descriptor borrador de una copia y fuente local `mercado.2.png` SHA-256 `cf6f1482eb2a5fb02e943b14ee23ce27762280b28eef80cb2804afd95286f0c0`; original y copia de trabajo en `evidencia_local/` fuera de Git. `sdd_rules` contrastó SRC-001 pp. 9–10/15–16, SRC-002 «Action cards», «Combat», «Player abilities & allies» y «Miscellaneous», SRC-005, REG-021/022/024/025/037/038/050/051 y DEC-053/054. En cooperativo/solitario Asesinar retira un escudo de adversario según REG-058: pendiente fuera de este perfil.

`data/asesinar.json`, `scripts/game/asesinar_{setup,rules,play}.gd`, `tests/asesinar_test.gd`, sus UID y `tools/godot.ps1` añaden `test-asesinar`. La primaria paga acero, concede 3 de combate y permite Empujar u omitirlo; Empujar elimina, repone y recicla Eliminadas cuando se agota el mazo. La secundaria paga otro acero, elige un aliado de oponente con protección de Defensores por propietario y abre la ventana privada de Esconderse. No consume combate. El ensayo conserva autoridad, rechazo atómico, RNG, recibos y restauración en 2–4 plazas. La ventana anterior de Esconderse depende de sus propias definiciones: esta ruta aislada conserva su semántica sin modificar el perfil previo.

Godot 4.7.2: dirigida final **711**, estado **2075**, motor **102**, secuencias **512**, ciclo **269**, competitivo local **4078** y Esconderse **503** comprobaciones; siete suites, **8250** en total, código 0 sin `ERROR` ni `SCRIPT ERROR` en las ejecuciones finales. Importación incluida. Logs, marcadores y SHA-256 de los seis archivos probados en `tmp/asesinar/evidence-recycle.md`, `regressions-recycle.json` y `tested-files-recycle.json`, ignorados por Git. Catálogo y Soldado habían pasado antes de la corrección; esta solo afectó archivos del perfil Asesinar. Las pruebas finales cubren reciclado unitario y múltiple, RNG, reposición inmediata, rechazo, privacidad, restauración y reenvío. Los originales locales deben reponerse por huella en otro clon.

`sdd_reviewer` reprodujo un bloqueante inicial: Empujar rechazaba mazo agotado pese a SRC-002; evidencia `tmp/asesinar-review/market_exhaustion.log`. Se corrigió para reciclar la carta eliminada y la pila previa con el RNG de autoridad; la reproducción independiente posterior aceptó la acción (`market_exhaustion-corrected.log`). El revisor contrastó diff, fuentes, huellas y siete logs finales y dictaminó favorable sin bloqueantes. `git diff --check` y enlaces locales se comprobaron. Riesgo R2; coordinador en contrato/integración/memoria, `sdd_developer` (GPT-6.1 Sol, medio) en datos/código/pruebas/despachador, `sdd_rules` y `sdd_reviewer` (GPT-6.1 Sol, alto) sin edición. Tres delegaciones, máximo dos simultáneas, un propietario por archivo, ninguna dispensa. Tiempo, tokens y coste por tarea no disponibles. No hay decisión duradera nueva; se aplican DEC-053/054. Los dos `.import` regenerados por Godot se restauraron tras comprobar que el árbol estaba limpio al inicio.

Traspaso: ASE-01–03 completos solo en el perfil aislado. E3 sigue abierta por uso como metal de Asesinar, varios reactores, Target propio con varios Defensores, otras familias, modos con rival, integración del candidato, interfaz, red, admisión y distribución. Siguiente paso propuesto: Lanzamonedas por ID y su propia interacción con Defensores/Esconderse. No repetir el disparador ficticio de Asesinar como evidencia de producto ni inferir prioridad entre reacciones.

## Lanzamonedas · perfil aislado con Defensores y Esconderse

2026-12-01. Base publicada/local `3030dd6f280073269afda0116b21925b7d8184fc`, `main` limpia tras consultar GitHub. [LAN-01–03](tasks.md#lanzamonedas--perfil-aislado-con-defensores-y-esconderse) y [contrato](lanzamonedas-perfil-aislado.md). `mercado_01_f02_derecha` tiene una copia, coste 5 y Defensa 3 según SRC-005 hoja 1 y [cotejo E3.2](cotejo-mercado.md#lote-1--mercado1png). La fuente local SHA-256 `4988d13646fd6da47bf6241cb97a76dec6298741a9a043fbd1d92bce2d1644cc` difiere de la copia histórica E3.2; el propietario vinculó su procedencia. El original permanece fuera de Git y el descriptor es borrador. `sdd_rules` contrastó la carta visualmente, SRC-001 pp. 7–11/15–17, SRC-002 «Errata 1», «Combat», «Player abilities & allies», REG-024/025/026/037/038/051 y DEC-053/054. Como aliado, observa acero ya quemado aunque entre después; no consume metal propio. La primaria aporta 2 de combate, el adicional derrota directamente a un aliado rival protegido según DEC-053 y Esconderse puede impedirlo según DEC-054. El orden primaria→adicional es alcance de esta carta, no regla universal de aliados.

`data/lanzamonedas.json`, `scripts/game/lanzamonedas_{setup,rules,play}.gd`, `tests/lanzamonedas_test.gd`, sus UID y `tools/godot.ps1` añaden `test-lanzamonedas`. El contrato de catálogo v5 no expresa el umbral de dos repitiendo el mismo metal: la condición declarativa conserva `acero`, su efecto queda pendiente y la autoridad del perfil comprueba dos quemas por ID. No se interpreta el texto como código ni se admite el descriptor al producto. Las pruebas dirigidas finales de Godot 4.7.2 sumaron **885** comprobaciones; importación y regresiones de estado **2075**, motor **102**, secuencias **512**, catálogo **1112**, Soldado **561**, Asesinar **711** y Esconderse **503** terminaron con código 0 y sin errores de script no esperados. Importación, estado y motor se repitieron después del cambio de guardas; las otras cinco suites corresponden al código funcional previo y no fueron afectadas por esa corrección. Los dos mensajes `ERROR` de catálogo son casos negativos esperados. Logs en `tmp/lanzamonedas/`: `dirigida-revision.log`, `regresiones.txt`, `regresiones-revision.txt`, `lanzamonedas-review-probe-final.log`; artefactos ignorados, reproducibles con `tools/godot.ps1` y los scripts de prueba versionados.

`sdd_reviewer` reprodujo dos bloqueantes: `instance_id` entero causaba `SCRIPT ERROR` y podía confirmar una intención inválida con revisión/recibo/comando; `profile_id` o `preparation.match_id` mal tipados causaban error al restaurar. Se añadieron guardas de tipo y 232 comprobaciones de rechazo y recuperación. Su reproducción posterior pasó **102** comprobaciones, sin errores, y la revisión final de código/fuentes/pruebas fue favorable. `git diff --check` correcto; los `.import` regenerados fueron restaurados. Riesgo R2; coordinador en contrato/integración/memoria, `sdd_developer` (GPT-6.1 Sol, medio) en datos/código/pruebas, `sdd_rules` y `sdd_reviewer` (GPT-6.1 Sol, alto) sin edición. Tres delegaciones, máximo dos simultáneas, un propietario por archivo, ninguna dispensa; tiempo, tokens y coste no disponibles. Se reutilizaron suites previas cuando el delta no las afectaba, y el revisor hizo solo una prueba dirigida adicional. No se toma decisión duradera nueva; se aplican DEC-053/054. Interfaz, red y revisión visual no aplican a este perfil sin escena.

Traspaso: LAN-01–03 completos en alcance aislado; E3 sigue abierta por varios reactores, Target propio con varios Defensores, otras familias, integración del candidato, modos con rival, admisión y distribución. Siguiente paso propuesto: perfilar Brazo de peltre por ID, con fuente individual y contraste de su Defensor/observación de peltre. No inferir cobertura de producto desde este fixture, ni prioridad entre reacciones. Git de cierre: la publicación de esta entrega se acredita por el commit que contiene esta entrada y su referencia remota verificada.

## Brazo de peltre · perfil aislado de Defensor

2026-12-01. Base publicada/local `8784c1e12b7313051197cd730363d2881106733c`, `main` limpia tras consultar GitHub. [BRA-01–03](tasks.md#brazo-de-peltre--perfil-aislado-de-defensor) y [contrato](brazo-peltre-perfil-aislado.md). Riesgo R2 por regla de Defensor, combate, Target, autoridad y restauración. SRC-005 hoja 2, fila 4 derecha, identifica `mercado_02_f04_derecha`, una copia, coste 5, Defensa 3, 2 combate al quemar peltre y Defensor permanente. Original local `mercado.2.png` SHA-256 `cf6f1482eb2a5fb02e943b14ee23ce27762280b28eef80cb2804afd95286f0c0`, fuera de Git. `sdd_rules` contrastó visualmente la hoja, SRC-001 pp. 7–11/15–16/19, SRC-002 «Combat», «Player abilities & allies», «Errata 1» y FAQ de activación, REG-014–019/025/026/037–041. El aliado observa peltre del titular ya quemado antes o después de entrar; Defensor protege desde su entrada sin depender de metal. Peltre de carta/Flaring/Atium, Riot y el rival quedan fuera del fixture, sin atribuirles cobertura.

`data/brazo_peltre.json`, `scripts/game/brazo_peltre_{setup,rules,combat,play}.gd`, `tests/brazo_peltre_test.gd`, sus UID y `tools/godot.ps1` añaden `test-brazo-peltre`. El descriptor es borrador con texto reservado y sin imagen. El perfil cerrado valida la identidad por su contenido normalizado, sin que CRLF de un checkout Windows cambie su comportamiento. El Defensor protege sin metal; su activación observa peltre ya quemado por el titular y suma 2 combate una vez por turno. Con varios Defensores de ensayo, la elección para atacar un aliado es explícita; la rama ambigua de Target propio se rechaza.

Godot 4.7.2: dirigida final `E3_BRAZO_PELTRE_OK` con **675** comprobaciones tanto con JSON LF como con CRLF real, código 0 sin errores inesperados. Siete regresiones correctas: estado **2075**, motor **102**, secuencias **512**, catálogo **1112**, Soldado **561**, competitivo local E2 **4078** y Lanzamonedas **885**. Los dos mensajes de error del catálogo son negativos deliberados. El perfil cubre 2–4 plazas, activación antes/después de entrar, límite por turno, Defensa 3 sin daño parcial, Target, varios Defensores, protección, rechazo atómico con tipos inválidos, privacidad, reenvío, restauración y final. Logs y huellas finales en `tmp/brazo_peltre/`, ignorados por Git. Los dos `.import` regenerados se restauraron tras comprobar que estaban limpios al inicio.

`sdd_reviewer` detectó un bloqueante inicial: la huella calculada sobre LF exacto deshabilitaba el perfil tras un checkout CRLF en Windows. Se normalizaron saltos antes de calcular identidad e integridad y se ejecutó el descriptor real en ambas variantes; el revisor comprobó el delta y los logs finales, con dictamen favorable sin bloqueantes residuales. Reprodujo de forma independiente la dirigida anterior, **638** comprobaciones correctas; evidencia en `tmp/brazo-peltre-review/`. `git diff --check` sin problemas de formato. Riesgo R2; coordinador en contrato/integración/memoria, `sdd_developer` (GPT-6.1 Sol, medio) en datos/código/pruebas/despachador, `sdd_rules` y `sdd_reviewer` (GPT-6.1 Sol, alto) sin edición. Tres delegaciones, máximo dos simultáneas, un propietario por archivo, ninguna dispensa. Tiempo, tokens y coste por tarea no disponibles. No hay decisión duradera nueva; se aplican reglas y decisiones existentes. Sin escena nueva, revisión visual no aplicable.

Traspaso: BRA-01–03 completos solo en alcance aislado. E3 sigue abierta por reacciones, otros orígenes de peltre, Riot, orden de varios Defensores en Target propio, modos con rival, integración del candidato, admisión y distribución. Siguiente lote propuesto: Esconderse ante derrota de Brazo de peltre en combate ordinario, tras contrastar fuente y alcance. No atribuir cobertura de producto a este fixture. Git de cierre: la publicación de esta entrega se acredita por el commit que contiene esta entrada y su referencia remota verificada.
