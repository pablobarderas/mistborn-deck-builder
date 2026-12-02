# Asesinar en el corte competitivo local — contrato del ensayo

Estado: implementado en `integrated_asesinar_play.gd` y verificado funcionalmente según [la evidencia de integración](verification.md#integración-de-asesinar-en-el-corte-competitivo-local); revisión independiente final favorable. El descriptor y el contenido E3 siguen sin admisión.

## Fuente y alcance

El perfil añade la única copia cotejada de Asesinar (`mercado_02_f03_izquierda`) al [ensayo integrado de Esconderse](integracion-esconderse.md), que ya reúne E2, Soldado, Brazo y Sobrevivir. Sustituye una instancia ficticia `e2_mision` y conserva 82 cartas: 75 fixtures E2, dos Defensores, dos Sobrevivir, dos Esconderse y un Asesinar. El descriptor sigue en borrador; solo se promueve en memoria para el ensayo. Se fijan su identidad, huella normalizada, fuente y cantidad. El original local queda fuera de Git.

Rigen el [cotejo E3.2](cotejo-mercado.md#lote-2--mercado2png), el [perfil aislado](asesinar-perfil-aislado.md), SRC-001 pp. 9–10/15–16, SRC-002/FAQ «Action cards», «Combat» y «Player abilities & allies», REG-024/025/031/037/038/050/051/068–070 y [DEC-053/054/058](../../decisiones.md). El contrato no admite la carta al producto ni el catálogo E3.

## Rutas exigidas

| Ruta | Resultado del ensayo |
| --- | --- |
| Compra y ciclo | Asesinar cuesta 3, se compra al descarte, repone Mercado y pasa por descarte, mazo y mano antes de jugarse. La identidad del perfil impide cargar datos de otro ensayo. |
| Primaria | Desde la mano propia en fase libre, quemar un acero válido distinto de Asesinar aporta 3 de combate y mueve la Acción a juego. Empujar 1 puede omitirse; si se elige, elimina una instancia visible del Mercado y repone inmediatamente. Con mazo vacío se recicla Eliminadas, incluida la recién eliminada, sin crear instancias. Una elección inválida rechaza toda la acción. |
| Secundaria | Solo tras la primaria aplicada a la misma instancia en este turno, un segundo acero válido permite elegir un aliado en juego de otro jugador vivo y derrotarlo directamente. No consume combate. Mientras ese oponente tenga Defensores, solo son elegibles sus Defensores; la protección se calcula por oponente. |
| Esconderse | Una derrota directa elegible abre antes del traslado la misma decisión privada de usar una instancia de Esconderse desde la mano o pasar. Usarla descarta Esconderse y conserva al aliado; pasar lo mueve al descarte. Se mantiene la limitación del ensayo ante varios titulares elegibles, sin decidir prioridad ni revelar la mano en vistas admitidas. La derrota directa no reserva ni gasta combate. |
| Metal y refresco | Usar Asesinar como acero o hierro y descartarla para refrescar una ficha siguen las rutas generales; ninguno de esos usos ejecuta la Acción ni su secundaria. |
| Nivel II | La compra ejecuta la primaria sin quemar acero y después elimina la instancia, conforme a REG-031. Un `market_id` explícito elige Empujar entre las otras cartas visibles; `null` lo omite. La ruta existente retira la comprada, resuelve +3 y Empujar con reposición inmediata, elimina la comprada y repone el hueco de compra. Esta precedencia entre disparador y reposición de compra es una inferencia técnica conservada del corte, no una regla expresa de las fuentes. La comprada no participa en el reciclado de su propio Empujar; sí puede participar en el reciclado de la reposición final. |

## Autoridad, aceptación y límites

La autoridad valida actor, fase, instancia, origen, objetivo, mercado, revisión y decisión pendiente. Un fallo conserva estado, RNG, revisión, recibos y reservas. La restauración durante y después de la ventana y el reenvío del mismo comando no repiten pagos, eliminación, reposición ni derrota. Las vistas ajenas omiten la mano, las opciones privadas y los recibos de otro jugador. Los estados de otros perfiles y los descriptores alterados se rechazan.

La prueba dirigida cubrirá 2–4 plazas, compra y ciclo de Asesinar, Empujar omitido/elegido, reposición y reciclado, segunda quema obligatoria, dos Defensores y protección por oponente, Esconderse usada/omitida, nivel II, metal/refresco, victoria natural, restauración, reenvío y rechazos atómicos. Se repetirán las regresiones integradas y aisladas afectadas y se solicitará revisión independiente. El ensayo conserva las restricciones anteriores de Target propio automático y múltiples reactores. E3, admisión A1–A6, cooperativo, solitario, interfaz, red y distribución permanecen pendientes.
