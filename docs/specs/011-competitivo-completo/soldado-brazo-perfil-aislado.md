# Soldado y Brazo de peltre · dos Defensores reales aislados

## Fuente y alcance

El [cotejo E3.2](cotejo-mercado.md) identifica a Soldado (`mercado_05_f01_derecha`, Defensa 2, 1 combate al observar peltre) y Brazo de peltre (`mercado_02_f04_derecha`, Defensa 3, 2 combate al observar peltre). Se reutilizan sus [perfiles individuales](defensor-soldado-perfil-aislado.md) y [de Brazo](brazo-peltre-perfil-aislado.md), con SRC-001 pp. 9, 11 y 15–17, SRC-002 «Combat» y «Player abilities & allies», REG-025/026/036–041 y el [ensayo de varios Defensores](varios-defensores-perfil-aislado.md). Los descriptores siguen en borrador y sus fuentes físicas fuera de Git. Este perfil cerrado no admite cartas al producto ni acredita distribución.

## Resultado observable

- En competitivo 2–4, el mismo titular puede tener ambos aliados en juego. Cada uno protege al titular y a sus aliados no Defensores, aun sin peltre quemado; no protege al otro Defensor ni a otro propietario. Un atacante rival elige explícitamente cuál atacar primero. Paga 2 combate para Soldado o 3 para Brazo en una intención indivisible y lo traslada al descarte de su dueño. La protección persiste mientras quede cualquiera; luego el daño al titular puede asignarse conforme a Target.
- El peltre quemado por el titular habilita ambas habilidades, incluso si un aliado entra en juego después. El titular decide activar por separado Soldado para sumar 1 combate y Brazo para sumar 2, cada una como máximo una vez en ese turno. Una sola quema puede cumplir ambas condiciones; activar una no consume la observación de la otra. Se prueban ambos órdenes, omisión, insuficiencia y límite entero.
- Target ajeno no bloquea ataques explícitos a Defensores de otras plazas, pero sí el daño al portador protegido. Target propio con daño positivo y dos Defensores del mismo rival se rechaza atómicamente: las fuentes actuales no fijan el orden del reparto automático. Esto también rige si el atacante elige portar Target después de eliminar al portador anterior; esa transición exige asignar el remanente completo y no puede usar una asignación parcial para eludir la protección. Se permite daño cero y la derrota explícita previa que deje una sola protección.
- Cada intención exige actor, revisión, objetivo y carga cerrados. Rechazos conservan estado, RNG, revisión, recibos y comandos; reenvío y restauración mantienen las dos identidades y sus marcas. La vista ajena no revela manos, RNG ni recibos privados.

## Aceptación y límite

[SOLBRA-01–03](tasks.md#soldado-y-brazo-de-peltre--dos-defensores-reales-aislados). Prueba dirigida de identidades y fuentes locales, 2/3/4 plazas, orden de derrota y activación, límite de recursos, protección, Target, rechazo, privacidad, reenvío y restauración. Ejecutar regresiones afectadas y obtener revisión independiente. El perfil no ejecuta Esconderse, Nube de cobre, derrota directa, peltre de carta/Flaring/Atium, rival, interfaz, red, mercado integrado, admisión ni distribución.
