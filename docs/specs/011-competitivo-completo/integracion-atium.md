# Integración competitiva de Equilibrio, Conservar y Ruina

Contrato para un perfil local de ensayo de dos a cuatro plazas. La [activación aislada](atium-perfil-aislado.md) está verificada. La integración de este documento aún no se ha implementado.

## Preparación

Partir del [perfil de Mataneblinos](integracion-mataneblinos.md). Sustituir tres entradas de `e2_mision` (de 10 a 7) por una copia de cada diseño de la tabla. El mazo conserva 82 cartas, 65 ficticias y 17 cotejadas. Este recuento pertenece al ensayo. El [cruce de borradores](registro-admision.md#cruce-de-borradores-del-mercado) cubre un conjunto distinto.

| ID de mercado | Acción | Misión | Ataque |
| --- | --- | --- | --- |
| mercado_01_f03_izquierda | Equilibrio | 4 | 4 |
| mercado_02_f03_derecha | Conservar | 5 | 2 |
| mercado_08_f03_derecha | Ruina | 1 | 7 |

Coste 8 por carta. Conservar los descriptores de DEC-065 y compartir las entradas de fuente de Sobrevivir, Asesinar e Infiltrarse respectivamente. Comprobar coincidencia íntegra de fuente antes de reutilizarla. Fijar identidad nueva para el catálogo, manifiesto, reglas e historial. Promoción solo en memoria de ensayo. No cambiar el catálogo ni los estados admitidos por perfiles anteriores.

## Compra y activación

- **Compra ordinaria**. Seleccionar una instancia visible en la fase libre. Cobrar ocho monedas, llevar al descarte del comprador y reponer inmediatamente según el servicio de mercado. La compra por sí sola no concede reservas ni registra quema.
- **Nivel II**. Exigir desbloqueo y disponibilidad del uso común del turno. Pagar las mismas ocho monedas y resolver la primaria completa sin asignar metal. Marcar el uso, eliminar la comprada después de resolver y reponer el hueco. Mantener el orden técnico de DEC-059. Si al reponer hay que reciclar Eliminadas, la comprada ya puede estar entre ellas. No exigir que siga en Eliminadas tras la reposición. Esta ruta no mueve cartas de mano, consume fichas, incrementa quemas ni habilita por sí misma nivel III. Una compra ordinaria sigue siendo posible tras consumir el nivel II.
- **Desde la mano**. Conservar las elecciones de [A1–A6](atium-perfil-aislado.md#matriz-de-aceptación-para-la-implementación). La omisión cierra solo la receptora. Para aplicar, pagar con ficha disponible o con otra Acción de Atium propia distinta en mano. Mover las cartas usadas a juego y registrar una sola quema de Atium. Una fuente no se reutiliza ni cobra su propia primaria. No admitir rutas genéricas de juego que eludan la asignación. El perfil integrado usa sus propias marcas de consumo e historial, sin importar la identidad aislada.
- **Reservas**. Sumar primero misión y después ataque según la tabla, sin causar daño, avanzar misiones, gastar las ganancias ni cambiar Target. Cualquier uso posterior de esas reservas requiere una acción válida. Respetar Defensores, reacciones, empates y finales vigentes, incluida la victoria inmediata por tercera misión de DEC-034.

## Observación y comodines

| Origen y uso | Resultado exigido |
| --- | --- |
| Ficha de Atium para una primaria de Atium | Una quema de Atium y un uso de ficha. Nunca fulgurar Atium. Sin segundo registro del mismo metal. |
| Carta de Atium para otra Acción de Atium | Una quema de Atium sin consumir cupo de fichas. Sin Savant. |
| Ficha de Atium como metal ordinario | Mantener el registro de Atium y del metal sustituido. Un solo uso de ficha. Ningún otro metal. |
| Carta de Atium como metal ordinario | El uso comodín es legal. Queda por precisar la observación adicional de Atium. Hasta resolver DUD-012, dejar esta ruta fuera del ensayo con rechazo atómico explícitamente documentado. |
| Quema sin receptora como Atium | Si se usa la ruta de quema libre del perfil, registrar Atium una vez, sin conceder una primaria por esa quema ni por su historial. Comprobar ficha y carta por separado. |
| Carta de Atium para refrescar | Elegir una ficha ordinaria propia agotada. Descartar desde la mano, quitar el agotamiento y conservar el indicador de uso del turno. Sin quema, Savant, observación nueva ni primaria. |

El cupo cuenta fichas ordinariamente quemadas, excluidas las fulguradas y las cartas. No sumarlo desde los contadores de observación. En limpieza retirar solo las fichas de Atium usadas y descontar el mismo número del saldo (DEC-024). Llevar al descarte ordinario las Acciones en juego y limpiar sus marcas. Conservar las fichas no usadas.

Aplicar las condiciones de cada observador existente de forma separada. Una quema previa del turno puede habilitar un Aliado que entra más tarde y un nivel I o III recién desbloqueado (DEC-032). No activar automáticamente ni repetir la habilidad. Considerar el desbloqueo posterior incluso si al quemar la carta aún no había un observador de Atium disponible. Por eso [DUD-012](../../referencias/dudas.md) no se sortea comprobando solo las opciones visibles en ese instante.

## Aceptación de la entrega funcional

| Caso | Prueba exigida |
| --- | --- |
| I1 | Preparar 2/3/4 plazas. Contar las 82 instancias, seis visibles y una de cada diseño en el conjunto. Rechazar fuentes, cantidades, efectos e identidades alteradas. Mantener cerrados los perfiles anteriores. |
| I2 | Cada diseño con compra normal, reposición, ciclo hasta mano, activación con ficha y limpieza. Cubrir saldo 7 y 8, instancia no visible, compra repetida y mazo agotado con reciclado. |
| I3 | Cada diseño con nivel II, incluidas cero fichas y cupo agotado. Contrastar ganancias, eliminación y reposición. Rechazar nivel no desbloqueado, uso común ya gastado y desbordamiento de la segunda reserva sin perder pago, uso o carta. |
| I4 | Las seis parejas dirigidas de cartas, omisión por diseño y quema libre. Trasladar las garantías de A1–A6 al perfil integrado. Impedir reutilización y rutas alternativas de juego sin pago. |
| I5 | Probar las observaciones de la tabla, desbloqueo tardío, refresco con y sin uso previo y exclusión provisional de la carta como sustituta ordinaria. Un observador sin el metal requerido sigue inactivo. |
| I6 | Reenvío exacto y alterado, revisión obsoleta, turno ajeno, privacidad y recuperación por historial tras compra, activación y limpieza. Rechazar manipulación de recibo, saldo, marcas, zonas o RNG y carga sobre autoridad ocupada. |
| I7 | Partidas naturales de 2/3/4 plazas hasta victoria, sin editar el estado. Documentar semillas, compradores, usos reales, turnos y plazas pasivas. Separar casos dirigidos de los alcanzados naturalmente. Regresiones del perfil de Mataneblinos, activación aislada y servicios compartidos afectados. |

## Trazabilidad y límites

[Reglas](../../referencias/matriz-reglas.md) REG-003/009/012–023/026/030–031/042, SRC-001 pp. 5, 7–11, 13, 15–17, [SRC-002](../../referencias/README.md#src-002--faq-y-erratas-del-editor) «Metal tokens & atium», «Action cards» y «Player abilities & allies», SRC-005 [E3.2](cotejo-mercado.md) y [decisiones](../../decisiones.md) DEC-024/031/032/034/059/065. El ensayo no resuelve DUD-011, Confrontación, prioridad entre reactores ni continuación automática con Target propio. La integración no acredita admisión, red, distribución, cooperativo ni solitario con rival.
