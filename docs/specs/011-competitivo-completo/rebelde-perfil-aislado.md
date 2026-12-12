# Rebelde en activación aislada

## Contrato de la acción

[Modelo de Rebelde](registro-admision.md#rebelde) y [lote 8 cotejado](cotejo-mercado.md#lote-8--mercado8png). SRC-001 pp. 7–8 y 11, SRC-002 Errata 1/3, Player abilities & allies, Combat y Action cards, REG-014–019/025/026/047/069/070. Cinc usa el ID técnico `zinc`. El corte competitivo de 2–4 plazas observa la quema del titular registrada por la autoridad, independientemente de que la entrada de Rebelde sea anterior o posterior. El refresco por sí solo no cuenta.

El manejador de `activar_rebelde` recibe exclusivamente `instance_id` en la carga de GameEngine. El perfil se identifica por versión y SHA-256 del descriptor normalizado a LF. Solo el titular vivo y activo puede resolverlo en fase libre, con la instancia de Rebelde en su zona de juego, sin resolución pendiente y con al menos un cinc quemado este turno. La autoridad suma 2 a la reserva propia de combate y marca la instancia con el turno actual en `ability_uses`. No gasta metal, altera Target ni causa daño inmediato. No enviar la acción deja el beneficio sin usar. Otra quema del mismo turno no concede un segundo uso normal.

Las cargas inválidas, instancia ausente o privada, saldo insuficiente para sumar sin desbordar, condición incumplida y repetición con nuevo ID se rechazan sin mutación. El motor controla la revisión y los recibos de reenvío. Los rechazos semánticos de instancia tienen la misma respuesta. Una restauración desde estado de autoridad conserva los recibos y la marca del turno.

## Límites del ensayo

El registro de manejadores y los escenarios están solo en la prueba. El estado preparado usa una copia y cartas auxiliares ficticias. Los pasos de entrada, quema y cambio de turno son estímulos controlados del ensayo. No se ofrece carga de estado a un cliente ni se implementan esas otras acciones en el producto. Las fuentes posibles de cinc se reducen al contador de la autoridad. Aplicar Encender además de la activación normal, comprar con nivel II, resolver combate, integrar el mercado, probar finales, cooperativo, solitario y rival quedan pendientes. No se admite el catálogo ni la distribución.
