# Trifulca · primer perfil por ID del mercado

## Fuente y límite

El [cotejo E3.2](cotejo-mercado.md#lote-5--mercado5png) confirma `mercado_05_f01_izquierda`, Trifulca, una copia, coste 4. La copia cotejada `mercado.5.png` tiene SHA-256 `28ff8c3acbda27158525a162067c9384a2d81fd17e114be53e237044e9cb9573`. El efecto confirmado es: al asignar peltre, 3 de combate y 2 monedas; al usar la carta como peltre o estaño, Savant da 2 de combate. SRC-001 pp. 7 y 10 describen uso de cartas como metal, activación y Savant; [SRC-002](../../referencias/README.md#src-002--faq-y-erratas-del-editor), secciones «Metal tokens & atium» y «Action cards», aclara el límite de fichas y la omisión. Los PNG quedan fuera de Git.

Es un perfil de ensayo separado, con un borrador de autoría por ID del inventario. No admite Trifulca al catálogo completo ni a la interfaz E2. Las tres puertas de [admisión](../008-preparacion-y-turnos/admision-contenido-final.md#registro-por-componente) siguen independientes; en particular, el cotejo y la prueba aislada no resuelven la distribución.

## Comportamiento y aceptación

La autoridad identifica la instancia y su propietario, el turno, la oportunidad de juego y la pareja de metales desde el estado. Una asignación de peltre a esta Acción aplica 3 de combate y después 2 monedas en la misma resolución; quemar peltre en otro lugar no la activa. Omitir su habilidad deja ambos recursos intactos. Usar la propia instancia como peltre o estaño sin carta receptora permite aplicar u omitir Savant como habilidad entera y suma 2 de combate si se aplica. Se declara un solo metal, no ambos. Esta ruta no consume el límite de fichas quemadas; descartar Trifulca para refrescar una ficha no activa Savant. En el perfil, cada oportunidad se consume una sola vez y el uso como metal excluye jugar esa misma instancia como Acción en ese turno. El perfil aislado no tiene observadores ni reacciones al metal; no establece que Savant los suprima en una partida completa. El cliente no decide el resultado ni las cantidades.

| Caso | Resultado exigido |
| --- | --- |
| Primaria de una instancia propia con peltre asignado. | Suma 3 de combate y 2 monedas; cierre y recibo únicos, sin RNG. |
| Savant con peltre y con estaño, en ensayos separados. | Suma 2 de combate por la propia carta usada como metal; no concede monedas ni la primaria. |
| Omitir, usar metal no indicado, instancia ajena, otra zona, turno ajeno o segunda oportunidad. | Rechazo o cierre sin efecto según el caso, sin mutación parcial ni información privada adicional. |
| Saldo próximo al máximo, respuesta/reenvío repetidos y restauración con identidad distinta. | Rechazo atómico ante desbordamiento o identidad ajena; recibo estable en reenvío válido. |

El registro por ID debe conservar el estado `borrador`; las pruebas verifican los descriptores exactos y la huella de la fuente local. Se ejecutan las regresiones pertinentes de catálogo, perfil de Perseguir, secuencias, estado y motor. El resultado de TRI-01–03 se registra en [verificación](verification.md#trifulca--primer-perfil-por-id-del-mercado).
