# Defensor y Soldado · primer perfil aislado

## Fuente y alcance

[SRC-005 y el cotejo E3.2](cotejo-mercado.md#lote-5--mercado5png) identifican `mercado_05_f01_derecha`, Soldado: un aliado de coste 3, defensa 2, que concede 1 combate al quemar peltre y es Defensor permanente. `mercado.5.png` tiene SHA-256 `28ff8c3acbda27158525a162067c9384a2d81fd17e114be53e237044e9cb9573`, coincidente con la copia cotejada. El original y su copia de ensayo permanecen fuera de Git. El descriptor es borrador; no hay admisión ni permiso de distribución.

El contrato se basa en SRC-001 pp. 9, 11 y 15–17, SRC-002 «Combat», «Player abilities & allies» y «Errata 1», [REG-025/026/036–041](../../referencias/matriz-reglas.md) y [DEC-053](../../decisiones.md#dec-053--defensor-ante-asesinar-y-lanzamonedas). El contraste de reglas se limita a combate ordinario competitivo: DEC-053 rige derrota directa de cartas distintas y no se ejecuta en este perfil. Las erratas y FAQ expresas prevalecen sobre el reglamento.

## Comportamiento observable

El perfil de prueba admite 2, 3 o 4 plazas, un único Soldado físico en juego, aliados ficticios no Defensores y ninguna reacción Cloud. Soldado protege a su titular y a sus aliados no Defensores desde que entra en juego, aunque no se haya quemado peltre. Su propia defensa es 2. Un ataque dirigido a él requiere al menos 2 de combate en una sola intención: consume 2 y lo lleva de juego al descarte de su titular. Un intento con 1 no deja daño parcial. El atacante puede reservar combate sin gastarlo. La protección desaparece en cuanto Soldado sale de juego; no protege a otro rival ni a aliados con Defensor. Una instancia ajena o fuera de juego no concede protección.

La habilidad de peltre observa metal ya quemado por su titular, incluso antes de entrar Soldado. Una activación legal suma 1 a la reserva de combate una vez durante el turno propio. Quemar más peltre no repite la habilidad; el Defensor no se consume al activarla. El aliado permanece en juego entre turnos y no sirve como metal ni para refrescar una ficha. El perfil comprueba la marca por turno y la persistencia, sin afirmar que ejecute la limpieza completa del producto.

Con Target en otro jugador, los aliados de cualquier rival siguen siendo objetivos legales; el daño dirigido a jugador solo puede ir al portador y primero debe resolverse su Soldado. Si el activo porta Target, puede gastar combate previamente en aliados; después el resto se aplica íntegro a cada rival. Soldado descuenta su defensa solo de la rama de su titular; si la rama no alcanza 2, no queda daño parcial ni llega al jugador. Solo una pérdida efectiva de salud habilita el paso de Target después de resolver el daño; al eliminar al portador se conserva la elección del atacante para el siguiente portador y se retira Target cuando quedan dos jugadores. El final por único superviviente se confirma sin limpieza posterior. El perfil no automatiza elecciones entre varios Defensores de un mismo titular.

Cada intención tiene actor, revisión, objetivo y carga cerrados. La autoridad valida zona, titular, fase, recursos y Target antes de confirmar. Rechazo: estado, revisión, RNG y recibos idénticos. Reenvío: mismo recibo sin repetición. Restauración: solo un snapshot/perfil y registro compatibles, con marcas y conservación de instancias. Las vistas muestran a todos la presencia y derrota públicas de Soldado, pero no la mano de otra plaza ni datos privados en errores/recibos.

| Caso | Resultado esperado |
| --- | --- |
| Soldado en juego, sin peltre; ataque al titular o aliado no Defensor. | Bloqueo, aun sin activación de la habilidad. |
| Reserva 1 o 2 frente a defensa 2. | Con 1, rechazo sin daño; con 2, derrota y traslado inmediato al descarte propio. |
| Peltre quemado antes o después de entrar; segundo intento. | Un combate adicional; sin doble cobro. |
| Target ajeno, Soldado del portador. | Ataque a jugador bloqueado hasta derrotarlo; otros aliados siguen siendo atacables. |
| Target propio con reserva 7 y gasto previo 2; Soldado de un rival. | Quedan 5 por rival: 3 a su titular protegido y 5 al rival sin protector. |
| Daño absorbido íntegro por Soldado del portador. | No hay paso de Target por ese ataque. |
| Objetivo, actor, fuente, fase, revisión o snapshot adulterados. | Rechazo atómico sin información privada nueva. |

Las pruebas dirigidas deben cubrir 2/3/4 plazas, el final, restauración y reenvío. Las suites de estado, motor, secuencias, catálogo y E2 se eligen según las capas modificadas. El ensayo no ejecuta Cloud, Riot, ataques de derrota directa, otros Defensores, rival, interfaz ni una partida completa con el mercado E3. Estas rutas conservan sus propios contratos y puertas de calidad.
