# Ensayo aislado de decisión sobre la cima

## DECIMA-01 · Alcance y fuente

El [cotejo de Informador](cotejo-mercado.md) registra mirar la carta superior del mazo propio para eliminarla o dejarla en la cima. [REG-007](../../referencias/matriz-reglas.md) prohíbe consultar normalmente el mazo; [REG-070](../../referencias/matriz-reglas.md) recoge la omisión de eliminaciones según SRC-002, «Action cards». Este ensayo usa dos plazas y cartas ficticias; no ejecuta la carta ni la admite al producto.

Una acción de ensayo en `libre` abre una ventana para el titular cuando su mazo tiene cima. La ficha temporal identifica esa instancia solo ante él. La oferta cerrada usa los tokens `conservar` y `eliminar`, exactamente uno obligatorio. Conservar deja la instancia en la cima. Eliminar la mueve desde la última posición del mazo propio al final de `eliminadas`, zona pública. El mazo vacío cierra sin ventana, movimiento ni reciclado del descarte. Estos tokens y la obligatoriedad son controles del ensayo ficticio, no texto atribuido a la carta.

## DECIMA-02 · Autoridad y vistas

El contexto fija titular, turno, ocurrencia y huella del mazo ordenado. La autoridad recompone la oferta y obtiene el ID desde su estado; nunca acepta un ID del cliente. La restauración rechaza una cima, orden u oferta alterados. La respuesta exige actor, revisión, resolución, paso y token válidos. El cierre, el movimiento opcional y el recibo se confirman juntos. Eliminar conserva la instancia y su propietario, sin consumir RNG; un fallo posterior revierte la respuesta completa. Un reenvío idéntico devuelve el recibo, sin repetir el movimiento.

Durante la ventana, solo el titular ve la ficha de la cima. Las demás plazas ven el recuento del mazo y la existencia de una resolución, sin ficha ni opciones. Después de conservar, la ficha desaparece. Después de eliminar, la instancia aparece a todos en `eliminadas`, conforme a [REG-011](../../referencias/matriz-reglas.md). Ningún recibo ni error incluye la identidad oculta.

## DECIMA-03 · Aceptación

| Caso | Resultado |
| --- | --- |
| Mazo de una o varias cartas, incluidas dos de la misma definición; conservar. | La cima vista por el titular sigue en su posición. Zonas, instancias y RNG no cambian. |
| La misma preparación; eliminar. | Solo la última instancia pasa a `eliminadas`; se conservan propietario, orden restante y RNG. La vista ajena solo revela la instancia una vez pública. |
| Mazo vacío con descarte no vacío. | No hay ventana, revelación ni reciclado. |
| Restaurar la ventana y alterar cima, posición inferior, orden u oferta. | La primera responde igual; cada alteración se rechaza sin sustituir el estado activo. |
| Responder desde otra plaza, con revisión/paso/resolución/token erróneo o ambos tokens. | Rechazo atómico y sin revelar la cima en errores o recibos. |
| Reenviar respuesta aceptada, reiniciar ocurrencia o fallar después del traslado. | Recibo estable, inicio rechazado y reversión íntegra del segmento fallido. |

El ensayo debe superar su prueba dirigida y las regresiones de secuencias, estado, motor y consulta privada previa. La [admisión E3](lote-integracion.md) y la ejecución de la definición candidata siguen pendientes.
