# Rebelde en el corte competitivo local

## Alcance e identidad

Contrato para un ensayo en la misma autoridad local de 2–4 plazas que [Trifulca](integracion-trifulca.md). El [borrador](../../../data/rebelde.json) está cotejado en [E3.2, lote 8](cotejo-mercado.md#lote-8--mercado8png). Rebelde es un Aliado de coste 3, Defensa 2, sin Defensor. Una copia de `mercado_08_f03_izquierda` sustituye una `e2_mision` ficticia, que baja de 13 a 12. Se conservan 82 instancias de mercado, con 70 ficticias y 12 cotejadas. Además de Rebelde, se incluyen Soldado, Brazo de peltre, Lanzamonedas, Informador, dos Sobrevivir, dos Esconderse, Asesinar, Infiltrarse y Trifulca. Perseguir y Nube de cobre no forman parte del manifiesto.

El perfil tendrá identidad propia ligada a la del anterior y al contenido de Rebelde normalizado a LF. Validar descriptor completo, ID, cantidad, fuente y revisión antes de preparar o restaurar. La hoja 8 ya aparece con Infiltrarse. Compartir la fuente solo si coincide íntegramente, sin duplicar registros. La promoción de ensayo será en memoria. Rechazar cruces con perfiles anteriores, cartas faltantes o adicionales y estados ajenos o manipulados. Mantener el borrador en disco y los perfiles anteriores cerrados a sus propios manifiestos.

## Criterios funcionales

| Caso | Resultado exigido |
| --- | --- |
| Compra normal | En fase libre, pagar 3 monedas por la instancia visible y reponer el hueco según la disponibilidad del mazo. La carta se adquiere en descarte y puede pasar por mazo y mano. No entra automáticamente en juego ni concede combate por comprar. |
| Entrada y permanencia | Desde la mano propia trasladar la instancia a juego. Persiste entre turnos hasta su derrota. No sirve de metal ni para refrescar una ficha. No concede protección a otros aliados ni a su titular. |
| Activación voluntaria | Con Rebelde en juego y al menos una quema propia de cinc del turno, el titular activo puede ganar 2 de combate en fase libre. No hay pago adicional ni víctima inmediata. Es indiferente el orden de entrada y quema. No activar conserva la reserva. Otro cinc no repite el uso normal. Reiniciar la oportunidad al cambiar de turno sin heredar quemas anteriores. |
| Orígenes del cinc | Acreditar quema por ficha, carta como metal, fulguración y Atium declarado como cinc cuando sean legales. Respetar los cupos y marcas de cada origen. La propia Rebelde no es un origen. Ni refrescar ni quemar latón como otro miembro de la pareja cuentan como cinc. Peltre y estaño de Trifulca tampoco lo satisfacen. |
| Nivel II | Al comprar con la habilidad común desbloqueada y disponible, pagar 3, aplicar inmediatamente la primaria gratis para ganar 2 de combate sin quemar metal ni activar observadores, eliminar la adquirida y reponer según el orden técnico vigente. No dejar a Rebelde en juego, marcar uso ordinario ni abrir reacción de derrota. Consumir solo el uso común de nivel II del turno. Omitir nivel II conserva la compra normal. |
| Ataque explícito | Un rival puede elegir a Rebelde sin depender del portador de Target si ningún Defensor de su dueño lo impide. Con 1 de combate se rechaza sin pago ni daño acumulado. Con 2 o más pagar 2 y llevarla al descarte de su dueño salvo reacción. El sobrante permanece disponible. No se pasa Target por esta derrota. |
| Derrota directa | Las adicionales de Asesinar y Lanzamonedas pueden elegir a Rebelde cuando sea un objetivo legal. Respetar sus costes, condiciones, usos y Defensores. No cobrar Defensa como combate ni exigir Target. |
| Esconderse | Reutilizar la [ventana privada](integracion-esconderse.md) ante las tres derrotas anteriores. Salvar descarta Esconderse, conserva a Rebelde en juego con sus marcas y mantiene pagos y usos. Puede repetirse el ataque ordinario con reserva suficiente. Pasar o carecer de reacción deja que se complete la derrota. No consumir otra vez recursos al reanudar la ventana. |
| Autoridad | Rechazar intentos fuera de turno o fase, zona, titular o ID incorrectos, fuente o ganancia aportada por cliente, uso repetido, saldo insuficiente, desbordamiento y revisión obsoleta. Sin cambios en estado, RNG, recibos ni revisión ante rechazo. Mantener proyecciones privadas y reenvío idempotente antes y después de restaurar. |

## Integración y verificación

El [manejador aislado](../../../scripts/game/rebelde_rules.gd) exige su propia identidad. Compartir el cálculo ordinario sin aceptar esa identidad en la partida integrada. El [perfil de Informador](../../../scripts/game/integrated_informador_play.gd) restringe aliados en la selección, pago y validación de secuencias. Ampliar también los vínculos de ataque, Asesinar y Lanzamonedas y la reserva de Defensa durante Esconderse. Conservar la elección de cima exclusiva de Informador y no confundir sus costes iguales con habilidades idénticas.

Probar primero los límites y los rechazos sobre escenarios dirigidos, incluidas manos privadas ajenas frente a IDs inexistentes, desbordamiento al activar o comprar y una reacción restaurada para cada causa. Comprobar el manifiesto y sus alteraciones antes de cargar. Como recorridos naturales, jugar una partida por cada tamaño de mesa desde preparación hasta victoria, sin editar el estado. Exigir compra y ciclo de la copia, entrada, quema y activación legal, limpieza con permanencia, nuevo turno propio y cierre verificable. Registrar semillas, acciones reproducibles, reenvíos y saldos. Separar claramente qué ocurre en los recorridos y qué se demuestra con escenarios dirigidos. Repetir las regresiones de los perfiles comunes afectados y la activación aislada.

## Fuentes y pendientes

SRC-001 pp. 6–11, 13 y 15–17, [SRC-002](https://www.brotherwisegames.com/mistborn-deckbuilding-game-faq) Errata 1/3, Metal tokens & atium, Player abilities & allies, Action cards y Combat, SRC-005 de personajes y mercado. [REG](../../referencias/matriz-reglas.md) 008–009, 014–019, 024–026, 031, 036–042, 047, 051, 054 y 069–071. [DEC](../../decisiones.md) 031, 053–056 y 059. DEC-053/054 son decisiones humanas de adaptación. La selección de perfiles y el orden técnico de reposición son decisiones de ensayo.

Se mantienen pendientes Encender como uso adicional, prioridad entre varios titulares de Esconderse, continuación automática con Target propio ante un Defensor y admisión final. En cooperativo no se ataca a compañeros. Solitario y cooperativo requieren resolver al rival obligatorio y sus condiciones de final. El contrato competitivo no acredita esos modos, red, interfaz, catálogo completo ni distribución.

## Aplicación técnica

El [perfil](../../../scripts/game/integrated_rebelde_play.gd) deriva de Trifulca. La [preparación de prueba](../../../tests/integrated_rebelde_fixtures.gd) conserva la fuente ya aportada por Infiltrarse. El ID de catálogo de ejecución se deriva del catálogo, el manifiesto y los descriptores de la cadena de perfiles. Se distingue del ensayo aislado. Los vínculos estáticos de reacción reconocen el nuevo tipo junto a Informador solo en la familia de perfiles de Rebelde. La autoridad comprueba la identidad entera al cargar y actuar. La rama de activación comprueba primero forma y propiedad con el mismo rechazo para las demás instancias.

El [manejador compartido](../../../scripts/game/rebelde_rules.gd) conserva el control de perfil en la entrada aislada. El cálculo común exige una partida competitiva en curso, fase libre del titular, sin resolución pendiente, instancia propia en juego y saldo admisible. La primaria de nivel II usa la ruta de compra heredada y añade la reserva sin llamar al manejador ordinario.
