# Ensayo aislado de consulta privada de la cima

## MIRA-01 · Alcance y frontera

Dos plazas A y B usan un programa ficticio en un registro aislado. Durante `libre` de A, una intención de ensayo abre una ventana cuyo único destinatario es A. La autoridad consulta la última instancia del array del mazo personal de A: [CardCycle](../../../scripts/game/card_cycle.gd) roba esa posición con `pop_back()`. La ventana muestra a A la identidad de esa única instancia y solicita una confirmación con un token opaco. Confirmar no mueve, elimina ni reordena cartas y consume cero RNG. No se permite consultar un mazo ajeno, varias cartas ni repetir el inicio para la misma ocurrencia. Los límites y la confirmación son del ensayo, no del texto de Informador.

Con mazo vacío, el programa termina sin ventana ni identidad revelada. No recicla el descarte: [REG-010](../../referencias/matriz-reglas.md) reserva ese reciclado al robo. Un descarte no vacío no cambia este resultado. La consulta requiere únicamente un mazo con una carta o más; no añade un límite específico al tamaño del mazo porque la oferta tiene siempre un token. Se conservan los límites globales del estado. El contexto vincula `owner_id`, turno, ocurrencia y la huella de la lista ordenada de instancias del mazo. La autoridad fija la ocurrencia para este disparador y turno, sin aceptarla del cliente. El inicio rechaza un contexto o una zona incoherentes antes de confirmar la ventana.

El motivo de cobertura es [Informador](cotejo-mercado.md), que permite mirar la carta superior del mazo propio y después eliminarla o dejarla en la cima. [REG-007](../../referencias/matriz-reglas.md) prohíbe consultar el mazo normalmente; una definición que lo autorice necesita una revelación explícita. Este ensayo cubre solo la consulta. La decisión posterior de Informador y cualquier otra carta candidata requieren contrato y ejecución propios. La [matriz de cobertura](cobertura-mercado.md#evidencia-por-familia) mantiene esas rutas pendientes.

## MIRA-02 · Autoridad, vista y restauración

El registro reconstruye la oferta como `kind=eleccion`, destinatario A, `min=max=1` y un token ordinal sin ID. La huella se calcula sobre la lista ordenada completa, de modo que un cambio de cima o del resto del mazo, incluso sin cambiar el recuento, invalida la ventana persistida. [StateValidator](../../../scripts/game/state_validator.gd) y [SequenceResolver](../../../scripts/game/sequence_resolver.gd) vuelven a comprobar el vínculo y la oferta al cargar y responder. La autoridad obtiene la instancia desde el estado, nunca desde un ID enviado por el cliente. La respuesta valida actor, revisión, resolución, paso y token; el segmento cierra la ocurrencia una sola vez.

La [proyección](../../../scripts/game/game_projection.gd) necesita una excepción estricta para este programa y solo mientras su ventana esté pendiente: añadir al destinatario una ficha de solo lectura de la cima (`instance_id`, `definition_id`, `owner_id`) asociada al paso. Ninguna otra vista incluye esa ficha ni el contenido u orden del mazo. La lista ordinaria de zonas conserva únicamente el recuento del mazo para ambas plazas. El contexto, la huella, el ID de la instancia y el contenido de la ficha no se guardan en recibos públicos ni en errores. Una vez cerrada la ventana, la proyección vuelve a ocultar la identidad; un reenvío devuelve el recibo existente sin reabrirla.

La ventana es una frontera confirmada. Su snapshot de autoridad basta para restaurar la ficha de A; no se persiste una segunda copia del contenido observado. Un fallo al responder conserva esa frontera, su revisión, cierre anterior, zonas, RNG y recibos. Si un paso ficticio posterior falla dentro del segmento de respuesta, se revierte el segmento completo. La confirmación válida solo añade el cierre y recibo de secuencia: las cartas y sus órdenes son idénticos antes y después. [Contrato de secuencias](../008-preparacion-y-turnos/secuencia-reanudable.md#ejecución-pausas-y-cierre).

| Caso | Resultado esperado |
| --- | --- |
| Mazo de A con una carta; después con varias, incluidas dos de una misma definición. | A ve solo la última instancia del array durante la ventana; B ve el mismo recuento y ningún ID del mazo. La confirmación no cambia cartas ni RNG. |
| Mazo vacío y descarte propio no vacío. | El programa cierra sin ventana, no recicla el descarte y no muestra identidad alguna. |
| Dos snapshots con igual estado público y distinta cima privada. | Las vistas de B, los errores públicos y los recibos coinciden; solo la ficha temporal de A difiere. |
| Restaurar la ventana válida; alterar por separado la cima, una posición inferior, el orden o la oferta guardada. | La restauración válida muestra a A la misma ficha y permite el mismo cierre. Cada variante alterada se rechaza sin reemplazar el estado activo. |
| Responder como B, con revisión, resolución, paso o token inválido; intentar iniciar una consulta ajena o duplicada. | Rechazo sin revisión, recibo ni revelación nuevos. La ventana válida permanece disponible para A. |
| Reenviar la confirmación aceptada tras restaurar y enviar una nueva intención para esa ventana consumida. | El reenvío devuelve el recibo confirmado; el nuevo intento se rechaza sin volver a revelar ni cerrar. |
| Provocar un fallo después de la confirmación dentro del mismo segmento. | Se conserva la ventana anterior con su ficha, cartas, RNG, revisión y recibos. |

La [verificación](verification.md#ensayo-de-consulta-privada-de-la-cima-verificado) registra la prueba dirigida y las regresiones. Este contrato no admite Informador ni el catálogo E3 al producto; se aplican las puertas del [lote de integración](lote-integracion.md).
