# Brazo de peltre · perfil competitivo aislado

## Fuente y alcance

El [cotejo E3.2](cotejo-mercado.md#lote-2--mercado2png) identifica `mercado_02_f04_derecha`: aliado de una copia, coste 5 y Defensa 3; al quemar peltre concede 2 de combate y tiene Defensor permanente. El original local `C:/Users/pbard/Pictures/Digitalizaciones/cartas_mercado/mercado.2.png` tiene SHA-256 `cf6f1482eb2a5fb02e943b14ee23ce27762280b28eef80cb2804afd95286f0c0`. Permanece fuera de Git; su descriptor será borrador, sin admisión ni distribución.

SRC-001 pp. 9/11/15–17, SRC-002 «Combat», «Player abilities & allies» y FAQ de activación de aliados, REG-025/026/036–041 y los contratos [Soldado](defensor-soldado-perfil-aislado.md) y [varios Defensores](varios-defensores-perfil-aislado.md) rigen el ensayo. La fuente individual y el contraste de reglas se registran en [verificación](verification.md#brazo-de-peltre--perfil-aislado-de-defensor).

## Comportamiento observable

- Perfil cerrado competitivo 2–4 con un Brazo de peltre en mano o en juego, aliados ficticios y, en casos dirigidos, otro Defensor. La autoridad identifica instancias y zonas. No incorpora compra ni el candidato completo de E3.
- Jugar Brazo de peltre lo mueve de mano a juego. Desde entonces protege permanentemente a su titular y a sus aliados no Defensores frente a combate ordinario, aunque no se haya quemado peltre. Su propia Defensa 3 se paga en una intención; no acumula daño parcial. Sale al descarte de su propietario al ser derrotado.
- Su habilidad observa peltre ya quemado por su titular durante el turno, incluso antes de entrar en juego. Al activarla una sola vez concede 2 de combate; no quema otra ficha, no retira al aliado y no se repite por más peltre. Un nuevo turno de ensayo permite una nueva activación si se vuelve a cumplir la condición. El fixture solo incluye fichas ordinarias; peltre de carta, Flaring y Atium requieren ensayos posteriores.
- Entre varios Defensores de un mismo titular, el atacante elige la instancia que derrota mediante intención explícita. La protección conjunta continúa mientras permanezca alguno. La rama de Target propio que exigiría ordenar varios Defensores se rechaza hasta resolver ese contrato; no se decide un orden implícito.
- Las intenciones llevan actor, revisión, objetivo y carga cerrados. Rechazo: estado, RNG, revisión, recibos y comandos idénticos. Reenvío: mismo recibo sin repetición. Restauración: solo fuente de autoridad tipada, perfil y registro compatibles. Las vistas ajenas no revelan mano, RNG ni recibos privados.

## Aceptación y comprobaciones

[BRA-01–03](tasks.md#brazo-de-peltre--perfil-aislado-de-defensor). Verificar descriptor, fuente y cantidad; defensa sin peltre; activación antes/después de entrar, límite por turno y reinicio; protección por oponente, ataque a aliados y Target, varios Defensores cuando el orden es explícito; 2–4 plazas, rechazo, privacidad, restauración y reenvío. Ejecutar prueba dirigida, importación y regresiones afectadas; revisión independiente del diff. Esconderse, Nube de cobre, Riot, varias reacciones, otros orígenes de peltre, modos con rival, partida completa, interfaz, red, admisión y distribución permanecen fuera del fixture.
