# Primer corte integrado de combate competitivo — contrato propuesto

## Objetivo y fuente

Este contrato prepara un ensayo **local** de 2–4 plazas en una sola autoridad: inicio y turnos de E2, junto con Soldado y Brazo de peltre como Defensores reales. Es una propuesta técnica para el siguiente cambio funcional, no una carta admitida ni el candidato completo de E3. [E2](../010-primera-partida-local/verification.md), el [perfil conjunto](soldado-brazo-perfil-aislado.md), la [auditoría de Target](verification.md#auditoría-de-transición-de-target-heredada), [SRC-001](../../referencias/README.md#src-001--reglamento-aportado-por-el-usuario) p. 16, [SRC-002](../../referencias/README.md#src-002--faq-y-erratas-del-editor) «Combat», REG-025/026/036–041 y el [lote E3](lote-integracion.md) son las referencias. La lectura y cantidad de ambos aliados constan en [E3.2](cotejo-mercado.md); sus descriptores siguen en borrador y no entran en distribución.

## Frontera del corte

- Usar una única instantánea de autoridad y un único motor de acciones. La preparación, compra, uso de metal, combate, Target, limpieza y restauración deben actuar sobre las mismas instancias y recursos. No enlazar dos perfiles aislados como si fueran una partida.
- Conservar E2 y los perfiles aislados como regresiones. Crear una identidad propia para el corte y fijar revisión de definiciones, manifiesto, reglas y versión de snapshot; rechazar cargas cruzadas sin migración aprobada. El contenido provisional E1 y el resto de mercado ficticio solo pueden existir como fixtures explícitos. Las dos cartas reales se referencian por sus IDs `mercado_05_f01_derecha` y `mercado_02_f04_derecha` y sus definiciones de ensayo, nunca por nombre visible ni texto de `efecto` ejecutado.
- La autoridad valida las intenciones. Cada plaza recibe su mano propia y el juego público; no se transmite el contenido de manos ajenas, RNG ni recibos de otras plazas. Una acción inválida conserva estado, revisión, RNG y recibos. Reenvíos devuelven el mismo recibo sin repetir efectos.
- El corte no habilita Nube, Esconderse, varios reactores, cartas ajenas del mercado, misión dependiente de Defensor ni red. Si una ruta no cubierta surge en el contenido de ensayo, la preparación se rechaza; no se omite silenciosamente.

La implementación no puede limitarse a ampliar el manifiesto de E2: [`LocalCompetitivePlay._closed_content()`](../../../scripts/game/local_competitive_play.gd) exige 82 entradas de mercado de sus cuatro fixtures y solo acciones de prueba. El perfil Soldado+Brazo usa otra preparación, otra identidad y un relevo de turno de ensayo. El primer cambio funcional debe resolver esas diferencias en un perfil nuevo o una extracción compartida que conserve las regresiones antiguas; no se declara elegida una de esas dos formas antes de implementarla.

## Resultado observable y casos

| Caso | Resultado exigido en el corte |
| --- | --- |
| Preparación y ciclo | 2, 3 y 4 plazas; las definiciones de Soldado/Brazo y sus copias se registran en el mismo catálogo/estado provisional; una carta adquirida pasa por descarte, robo, mano y juego conforme al ciclo, sin duplicar instancias. Un turno completo llega a limpieza y relevo. |
| Peltre | Toda quema de peltre permitida por el perfil E2 debe dejar la observación disponible: ficha, fulguración, carta como metal y Atium cuando correspondan al escenario. Cada aliado en juego puede activarse una vez por turno, incluso si entra después de quemar. Soldado suma 1 combate y Brazo 2. La omisión y la insuficiencia no conceden recursos. Probar cada origen alcanzable con el manifiesto provisional. |
| Protección y ataque | Cada Defensor protege al titular y aliados no Defensores del mismo titular. El atacante elige una instancia y paga Defensa 2 o 3. El otro Defensor permanece y sigue protegiendo. La derrota mueve solo la instancia elegida al descarte de su dueño; no altera su mano privada. |
| Target | Con 3–4 plazas, conserva relevo, daño por rama y retirada al quedar dos. Elegir al atacante como nuevo portador tras eliminar al anterior exige asignar la reserva completa. Si dos Defensores del mismo rival hacen ambiguo el reparto automático de Target propio, se rechaza sin fijar orden de casa. Ataques explícitos a Defensores no se bloquean por Target ajeno. |
| Fronteras de autoridad | Probar rechazo por acción fuera de turno, defensa impagable, aliado protegido, Target ambiguo, elección alterada y reenvío. Restaurar antes de combatir, tras derrota de un Defensor, tras cierre de combate y tras limpieza; comparar estado y vistas. |

Los casos de Target y Defensores aplican el [contrato conjunto](soldado-brazo-perfil-aislado.md). Las discrepancias de un escenario nuevo se registrarán contra SRC-001/002 antes de programar una interpretación. El robo personal hereda [DEC-032](../../decisiones.md#dec-032--desbloqueo-tardío-robo-personal-y-finales-del-rival); las demás dudas pendientes no se resuelven aquí.

## Plan de implementación y evidencia necesaria

1. Fijar primero el manifiesto provisional cerrado y la versión de perfil/snapshot, con rechazos de ID ausente, cantidad alterada, definición no cubierta y origen no autorizado. Vincular cada copia a sus IDs y fuentes cotejadas, sin incorporar PNG ni textos impresos al paquete.
2. Conectar las operaciones de juego, quema, activación y ataque de ambos Defensores al ciclo local sobre un único estado. Mantener el núcleo de autoridad de P07 y reutilizar las guardias probadas; retirar duplicación solo cuando las regresiones antiguas y nuevas confirmen el mismo comportamiento. No alterar silenciosamente el perfil E2 publicado.
3. Ejecutar una prueba integrada con preparación, adquisición, robo, entrada en juego, quema, activación, ataque, Target, limpieza y victoria por último superviviente en 2–4 plazas. Incluir rutas negativas y restauración en las fronteras de la tabla. Comparar proyecciones por plaza y probar reenvío tras restauración.
4. Pasar dirigidas, regresiones afectadas de estado/motor/E2/Soldado/Brazo/Soldado+Brazo y revisión independiente de código y fuentes. Documentar semilla, IDs, versión y resultados reales. Un perfil de ensayo aprobado no satisface A1–A6 del [lote E3](lote-integracion.md#pruebas-de-admisión-propuestas), ni la interfaz competitiva, la red, los demás modos o la distribución.

El primer cambio funcional termina solo cuando esa ruta integrada y sus comprobaciones pasan. Los demás IDs y familias continúan pendientes en el [cruce de mercado](cobertura-mercado.md). Esta secuencia es un plan propuesto; no acredita implementación ni adopta una arquitectura final antes de probarla.
