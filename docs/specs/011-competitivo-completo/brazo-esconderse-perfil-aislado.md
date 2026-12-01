# Brazo de peltre y Esconderse · combate ordinario aislado

## Fuentes y límite

Este ensayo combina los perfiles ya cotejados de [Brazo de peltre](brazo-peltre-perfil-aislado.md) y [Esconderse](esconderse-perfil-aislado.md), con SRC-001 pp. 9–10/15–16, SRC-002 «Combat» y «Player abilities & allies», SRC-005 hojas 2 y 3, REG-024/025/037–041/051 y [DEC-054](../../decisiones.md#dec-054--esconderse-ante-derrota-directa). Las dos cartas conservan sus IDs y fuentes locales. La combinación es un perfil cerrado de prueba, sin promoción al catálogo de producto, escaneos en Git ni permiso de distribución.

## Resultado observable

- En competitivo 2–4, Brazo de peltre en juego protege como Defensor sin requerir peltre. Un atacante rival puede elegirlo y pagar exactamente su Defensa 3 con combate disponible. No hay daño parcial al aliado.
- Tras validar y gastar ese combate, antes de mover Brazo al descarte, la autoridad ofrece una sola reacción privada al titular vivo de Esconderse, distinto del activo y con la carta en mano. Al usarla, Esconderse pasa a su descarte y Brazo queda en juego, con su protección vigente. Al pasar, Brazo va al descarte de su propietario. El combate pagado no se devuelve. Un ataque posterior al Brazo salvado requiere combate nuevo.
- La reacción puede proceder del propietario de Brazo o de otra plaza elegible: Esconderse evita la derrota de **un aliado en juego**, sin restringirlo por propietario. Su identidad no se revela a las plazas ajenas antes del uso. Una sola carta/reactor evita inferir un orden entre varias reacciones; no se abre una prioridad general.
- Las intenciones llevan actor, revisión, objetivo y carga cerrados. Rechazo conserva estado, RNG, revisión, recibos y comandos. Reenvío conserva un único recibo. La restauración reproduce la ventana y el resultado desde una fuente de autoridad tipada. Los ataques explícitos contra un Defensor son válidos con cualquier portador de Target; el fixture no reparte automáticamente daño de Target propio entre varios Defensores de un rival, cuya ordenación sigue pendiente.

## Aceptación

[BRAESC-01–03](tasks.md#brazo-de-peltre-y-esconderse--combate-ordinario-aislado). Probar uso, omisión, segundo ataque y protección; ataques sin combate o contra aliado protegido; 2–4 plazas y reactor propietario/tercero; actor, carta, objetivo, ventana y revisión inválidos; vistas por plaza, restauración antes/después, reenvío e invariantes de rechazo. Ejecutar Godot y regresiones afectadas, revisar el diff independientemente. No atribuir el resultado a E3 completo, Nube de cobre, varios reactores, otros modos, interfaz, red, admisión ni distribución.
