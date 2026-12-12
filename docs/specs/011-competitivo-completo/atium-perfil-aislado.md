# Ensayo aislado de las primarias de Atium

Ensayo implementado en E3 a partir del [modelo de autoría](verification.md#modelo-de-ruina-conservar-y-equilibrio-con-atium). Véanse [pruebas y alcance](verification.md#ejecución-aislada-de-atium). Ámbito competitivo local de dos a cuatro plazas, una fase libre de un turno, sin objetivos externos, reacciones ni observadores. Se comprueba la asignación directa a la primaria. El uso como comodín para otros metales, la quema sin receptora, el descarte para refrescar, la compra con nivel II, Confrontación y los finales requieren otros escenarios. No se restringen por ello las reglas generales.

## Fuentes y cantidades

[REG-012–023 y REG-069–070](../../referencias/matriz-reglas.md), SRC-001 pp. 7–10, [SRC-002](../../referencias/README.md#src-002--faq-y-erratas-del-editor) «Metal tokens & atium» y «Action cards», [cotejo E3.2](cotejo-mercado.md), DEC-024 y DEC-065. Una copia de coste 8 por diseño en el mercado. En el ensayo se coloca cada instancia necesaria en la mano de su titular, sin simular una compra.

| ID de receptora | Acción | Misión | Ataque |
| --- | --- | --- | --- |
| mercado_01_f03_izquierda | Equilibrio | 4 | 4 |
| mercado_02_f03_derecha | Conservar | 5 | 2 |
| mercado_08_f03_derecha | Ruina | 1 | 7 |

La omisión abarca la habilidad entera. Al activarse la primaria se resuelven sus dos operaciones en orden, primero misión y después ataque. Solo aumentan las reservas del actor. No se avanza ninguna misión, elige objetivo, causa daño ni altera el azar. La columna de ataque corresponde al combate disponible.

## Autoridad y transacción

La autoridad fija el perfil y el estado inicial. Vincula cada ID al descriptor exacto de DEC-065, incluidos símbolos, costes, cantidades, orden y procedencia por hoja y SHA-256. No basta con pasar la gramática v5. Se usan copias locales de ensayo, sin promover los archivos, exigir los escaneos en ejecución ni aceptar un catálogo aportado por el cliente.

La intención `jugar_accion_atium` conserva la envoltura del motor. El cuerpo contiene exclusivamente `instance_id` de la receptora, `aplicar` booleano y `origen`. Para aplicar, el origen contiene exactamente `tipo` (ficha o carta) e `id` de la fuente. Para omitir, es un diccionario vacío. No se aceptan cantidades, metal elegido, propietario, efectos ni resultados del cliente.

Validar actor activo no eliminado, partida en curso, fase libre sin resolución, revisión y propiedad. Exigir receptora de la tabla en su mano y sin uso previo. Comprobar antes de confirmar la capacidad de la zona de juego, el límite de cada contador y las dos reservas. Cualquier fallo descarta todo el candidato, incluso si solo desborda la segunda ganancia. Un rechazo no publica datos de otras manos ni crea recibo de éxito.

- **Omisión**. El protocolo digital sigue el [precedente de Perseguir](../008-preparacion-y-turnos/activacion-perseguir.md). Jugar solo la receptora de mano a juego y cerrar esa oportunidad. No asignar fuente, quemar, conceder recursos ni permitir reactivar la misma instancia en juego.
- **Ficha**. Seleccionar una ficha propia de Atium disponible por ID, dentro del cupo de fichas. Sin Flaring. Mover la receptora a juego, marcar la ficha usada sin agotarla y registrar una quema de Atium. El total `persistent.atium` sigue incluyendo la ficha usada. La limpieza de DEC-024 devuelve las usadas y descuenta ese mismo número. No adelantar la devolución a la activación.
- **Carta**. Seleccionar otra instancia de la tabla, propia, en mano y libre. Mover a juego primero la receptora y después la fuente, cerrar ambas y registrar una quema de Atium. La fuente paga incluso sin cupo de fichas disponible. No se toca ninguna ficha ni el saldo. No se concede la primaria de la fuente y ninguna de las tres tiene Savant.

En la limpieza posterior, receptora y combustible en juego siguen el descarte ordinario. La asignación de Atium a Atium registra una sola quema, sin metal ordinario sustituido. El cupo se calcula por fichas utilizadas en el perfil sin Flaring, nunca sumando las entradas de `burned`. El escenario inicial y los reenvíos deben impedir que una quema sin asignación o un saldo por sí solos activen la primaria.

Cada aceptación avanza una revisión y deja un recibo privado, con cierre por instancia vinculado a esa revisión. El reenvío exacto devuelve el mismo resultado sin ejecutar de nuevo. El mismo identificador con cuerpo distinto se rechaza. Si se permite restaurar, reconstruir desde el inicio fiable y contrastar el historial, los cierres, las zonas, los usos y las reservas. Rechazar cualquier divergencia o identidad de perfil distinta. Mantener el aislamiento de las proyecciones del motor.

## Matriz de aceptación para la implementación

| Caso | Evidencia exigida |
| --- | --- |
| A1 | Cada receptora con ficha propia, incluidas reservas iniciales positivas. Verificar los dos incrementos, quema única, saldo sin descontar, zonas, recibo y ausencia de efectos adicionales. |
| A2 | Las seis parejas ordenadas de cartas distintas con cupo de fichas consumido. Probar también pagar con carta y usar después una ficha disponible sobre la tercera carta. |
| A3 | Omitir cada diseño. Probar la omisión con fuente declarada, autoasignación, fuente ordinaria, inexistente, usada, ajena o fuera de mano, ficha sin cupo e intento de Flaring. Solo la omisión válida mueve carta. |
| A4 | Dos fichas diferentes con cupo suficiente y después insuficiente. No reutilizar la primera. Comprobar por regresión separada que la limpieza descuenta solo las usadas. |
| A5 | Dos, tres y cuatro plazas. Rechazar turno ajeno, eliminación, fase incorrecta, resolución pendiente, revisión obsoleta, instancia repetida y campos extra. Comparar estado, RNG y vistas privadas antes y después. |
| A6 | Máximo exacto y desbordamiento de cada reserva, quema o zona. Ningún pago parcial. Probar reenvíos, identidad de catálogo alterada y manipulación de recibo, saldo o cierre al restaurar si la restauración está habilitada. |

Regresiones mínimas del perfil, además de A1–A6, son catálogo, motor, limpieza de Atium y el perfil aislado de Trifulca. Ninguna prueba aislada acredita una partida integrada, distribución, transporte, cooperativo, solitario o rival.

## Ejecución local

El [manejador](../../../scripts/game/atium_action_rules.gd) usa el motor existente y exige una identidad propia. Las [pruebas](../../../tests/atium_play_test.gd) crean el estado inicial de confianza y registran solo esta intención. Las huellas de los JSON completos con saltos LF vinculan el perfil con los borradores y sus referencias a las hojas. Al cambiar una definición hay que volver a cotejarla antes de cambiar la huella y la identidad. No se cargan partidas guardadas ni se acepta restauración desde entradas externas. El ensayo termina dentro del turno. La limpieza se comprueba por separado en su regresión.
