# Cobertura de efectos del mercado por ID

El [cotejo E3.2](cotejo-mercado.md) reúne la lectura confirmada y las referencias de reglas. Esta tabla clasifica sus rutas competitivas con los IDs del [inventario](mercado-inventario.json). Las familias describen qué comprobar en cada diseño. La compra ordinaria, la admisión y la distribución son requisitos transversales del [lote de integración](lote-integracion.md).

## Evidencia por familia

| Familia | Evidencia reutilizable y límite |
| --- | --- |
| Recursos | El [intercambio](verification.md#intercambio-de-recursos) prueba débito y crédito fijos con reversión. Faltan las ganancias con sus límites, los valores calculados y la conversión de una reserva completa con el candidato. |
| Metales | E2 verifica activación y asignación con contenido de ensayo. El [perfil aislado](../008-preparacion-y-turnos/verification.md#t081b27--gramática-y-perfil-aislado-de-perseguir) prueba primaria, uso como metal y Savant de una carta. Faltan umbrales, activaciones adicionales, refresco y capacidad de fichas con el mercado integrado. |
| Aliados | El [perfil de misiones](../008-preparacion-y-turnos/verification.md#t081b22--integración-de-misiones-m1m8) usa aliados inertes y prueba interacciones propias de las misiones. [Informador](verification.md#informador--perfil-aislado-por-id) prueba una activación en juego con latón ya quemado, solo en un perfil técnico. Faltan colocación y activación integradas de aliados del mercado, permanentes, Encender y sus interacciones con la derrota. |
| Zonas | [Ciclo personal](../008-preparacion-y-turnos/verification.md#t082a--ciclo-personal-de-cartas), [mano a descarte](verification.md#traslado-de-mano-a-descarte), [descarte a cima](verification.md#ensayo-de-descarte-a-cima-verificado), [descarte a eliminadas](verification.md#ensayo-de-traslado-a-eliminadas-verificado), [apartar y devolver](verification.md#ensayo-de-apartar-y-devolver-verificado), [consulta privada](verification.md#ensayo-de-consulta-privada-de-la-cima-verificado) y [decisión sobre la cima](verification.md#ensayo-de-decisión-sobre-la-cima) prueban operaciones ficticias de zonas. Quedan pendientes las demás zonas de origen de eliminación y las rutas con definiciones candidatas. |
| Selección | Los ensayos prueban elegir [una carta propia de la mano](verification.md#selección-privada-verificada-en-el-motor), [de cero a tres del descarte propio](verification.md#ensayo-de-descarte-a-cima-verificado) con orden de robo y [una opcional del descarte propio](verification.md#ensayo-de-traslado-a-eliminadas-verificado) con destino público. Faltan las ofertas, rangos, órdenes, destinos visibles y selección de terceros de las definiciones candidatas. |
| Secuencia | El [ensayo de alternativas](verification.md#alternativas-y-efectos-encadenados-verificados) prueba dos ramas y reversión. Faltan las combinaciones de cada ID y la invocación de primarias desde otras cartas. |
| Reacción | Los [ensayos diferido](verification.md#ensayo-de-efectos-diferidos-y-reacciones-verificado) e [integrado](verification.md#primer-ensayo-integrado-verificado) prueban persistencia, relevo, ventana privada y liquidación ficticios. Faltan los disparadores, las ventanas y los cambios de daño, derrota, robo o misión que correspondan. |
| Pistas | Los ensayos [de inicio](registro-admision.md#contraste-de-entrenamientos-financiación-y-pista-e1) y [misiones](registro-admision.md#contraste-de-las-ocho-misiones) prueban avance y premios en perfiles aislados. Faltan integración, comparaciones de marcadores y generación o modificación de puntos por cada ruta asignada. |
| Mercado | [E2](../010-primera-partida-local/verification.md) prueba la compra en un mercado ficticio. Faltan ofertas especiales, eliminación y reposición, acceso a eliminadas y adquisición a destinos distintos. |
| Combate | [E2](../010-primera-partida-local/verification.md) prueba combate y Target en su perfil. Faltan los efectos de derrota, Defensor, prevención y reacciones con el candidato. Los puntos de combate por sí solos se clasifican en Recursos. |
| Final | [FIN](verification.md#ensayo-de-finalización) prueba el cierre atómico de una secuencia ficticia. Falta el recorrido completo de la vía de victoria del ID indicado. |

En la tabla, **Pistas** abarca entrenamiento y misión. **Mercado** identifica interacciones especiales con la oferta o la pila de eliminadas. **Selección** incluye objetivos y alternativas, incluso cuando su eventual ventana sea pública. **Secuencia** identifica bifurcaciones, invocaciones o varios pasos cuyo orden o dependencia necesita verificación; las ganancias simultáneas se agrupan en Recursos. **Metales** incluye la activación, la asignación con umbrales y el uso como metal. Los aliados con una ruta de activación por metal llevan ambas familias.

## Cruce de los 65 diseños

Todas las filas tienen ejecución con el candidato pendiente. Los ensayos aislados ligados a un ID se indican en sus filas. La [regresión de Perseguir](verification.md#fuente-cotejada-de-perseguir-verificada) se recuperó con la copia cotejada; [Trifulca](verification.md#trifulca--primer-perfil-por-id-del-mercado) usa la hoja 5 identificada en E3.2; [Informador](verification.md#informador--perfil-aislado-por-id) usa la hoja 6 local actual, de procedencia confirmada por el propietario. El resto remite a las pruebas reutilizables por familia de arriba.

| ID | Copias | Familias | Ensayo por ID |
| --- | ---: | --- | --- |
| `mercado_01_f01_izquierda` | 2 | Recursos, Metales | [Sobrevivir aislado](verification.md#sobrevivir--perfil-aislado-por-id); candidato pendiente |
| `mercado_01_f01_derecha` | 2 | Recursos, Metales, Zonas, Selección, Secuencia | Pendiente |
| `mercado_01_f02_izquierda` | 2 | Metales, Selección, Secuencia, Mercado | Pendiente |
| `mercado_01_f02_derecha` | 1 | Recursos, Metales, Aliados, Selección, Combate | Pendiente |
| `mercado_01_f03_izquierda` | 1 | Recursos, Metales, Pistas | Pendiente |
| `mercado_01_f03_derecha` | 1 | Metales, Aliados, Selección, Secuencia, Mercado | Pendiente |
| `mercado_01_f04_izquierda` | 2 | Recursos, Metales, Selección, Secuencia, Mercado | Pendiente |
| `mercado_01_f04_derecha` | 1 | Aliados, Zonas, Reacción | Pendiente |
| `mercado_02_f01_izquierda` | 1 | Metales, Aliados | Pendiente |
| `mercado_02_f01_derecha` | 1 | Recursos, Metales, Secuencia, Mercado, Combate | Pendiente |
| `mercado_02_f02_izquierda` | 1 | Recursos, Metales, Aliados, Selección, Secuencia | Pendiente |
| `mercado_02_f02_derecha` | 1 | Recursos, Metales, Aliados, Reacción, Combate | Pendiente |
| `mercado_02_f03_izquierda` | 1 | Recursos, Metales, Selección, Secuencia, Mercado, Combate | Pendiente |
| `mercado_02_f03_derecha` | 1 | Recursos, Metales, Pistas | Pendiente |
| `mercado_02_f04_izquierda` | 2 | Recursos, Metales, Aliados, Selección, Secuencia | Pendiente |
| `mercado_02_f04_derecha` | 1 | Recursos, Metales, Aliados, Combate | Pendiente |
| `mercado_03_f01_izquierda` | 1 | Recursos, Metales | Pendiente |
| `mercado_03_f01_derecha` | 1 | Recursos, Metales, Pistas | [Perfil aislado](../008-preparacion-y-turnos/verification.md#t081b27--gramática-y-perfil-aislado-de-perseguir) |
| `mercado_03_f02_izquierda` | 2 | Recursos, Metales, Zonas, Selección, Reacción, Combate | Pendiente |
| `mercado_03_f02_derecha` | 1 | Metales, Zonas, Selección, Secuencia, Pistas | Pendiente |
| `mercado_03_f03_izquierda` | 2 | Recursos, Metales, Zonas, Selección, Secuencia, Pistas | Pendiente |
| `mercado_03_f03_derecha` | 2 | Recursos, Metales, Selección, Secuencia, Pistas | Pendiente |
| `mercado_03_f04_izquierda` | 1 | Recursos, Metales, Aliados, Pistas | Pendiente |
| `mercado_03_f04_derecha` | 1 | Recursos, Metales, Aliados, Zonas, Selección, Secuencia | Pendiente |
| `mercado_04_f01_izquierda` | 1 | Recursos, Metales | Pendiente |
| `mercado_04_f01_derecha` | 2 | Recursos, Metales, Zonas, Selección, Secuencia, Reacción, Pistas | Pendiente |
| `mercado_04_f02_izquierda` | 2 | Recursos, Metales | Pendiente |
| `mercado_04_f02_derecha` | 1 | Recursos, Metales, Selección, Secuencia | Pendiente |
| `mercado_04_f03_izquierda` | 1 | Recursos, Metales, Aliados, Pistas | Pendiente |
| `mercado_04_f03_derecha` | 1 | Recursos, Metales, Zonas, Selección, Secuencia, Mercado | Pendiente |
| `mercado_04_f04_izquierda` | 2 | Recursos, Metales, Zonas, Selección, Secuencia, Pistas | Pendiente |
| `mercado_04_f04_derecha` | 1 | Recursos, Metales, Selección, Secuencia, Pistas | Pendiente |
| `mercado_05_f01_izquierda` | 1 | Recursos, Metales | [Perfil aislado](verification.md#trifulca--primer-perfil-por-id-del-mercado) |
| `mercado_05_f01_derecha` | 1 | Recursos, Metales, Aliados, Combate | [Soldado/Defensor aislado](verification.md#defensor-y-soldado--primer-perfil-aislado); candidato pendiente |
| `mercado_05_f02_izquierda` | 1 | Recursos, Metales, Zonas, Selección, Secuencia | Pendiente |
| `mercado_05_f02_derecha` | 1 | Recursos, Metales, Zonas, Selección, Secuencia, Pistas | Pendiente |
| `mercado_05_f03_izquierda` | 1 | Recursos, Metales, Zonas, Selección, Reacción, Pistas | Pendiente |
| `mercado_05_f03_derecha` | 1 | Recursos, Metales, Aliados, Zonas, Secuencia | Pendiente |
| `mercado_05_f04_izquierda` | 1 | Metales, Aliados, Zonas, Selección, Secuencia, Reacción | Pendiente |
| `mercado_05_f04_derecha` | 2 | Recursos, Metales, Selección, Secuencia, Pistas, Mercado | Pendiente |
| `mercado_06_f01_izquierda` | 2 | Recursos, Metales, Zonas, Selección, Secuencia, Reacción, Pistas, Combate | Pendiente |
| `mercado_06_f01_derecha` | 1 | Recursos, Metales, Selección, Secuencia, Pistas, Mercado | Pendiente |
| `mercado_06_f02_izquierda` | 1 | Recursos, Metales, Zonas, Secuencia, Pistas | Pendiente |
| `mercado_06_f02_derecha` | 2 | Recursos, Metales, Pistas | Pendiente |
| `mercado_06_f03_izquierda` | 1 | Metales, Aliados, Selección, Secuencia, Mercado | Pendiente |
| `mercado_06_f03_derecha` | 1 | Metales, Selección, Secuencia, Mercado, Final | Pendiente |
| `mercado_06_f04_izquierda` | 1 | Recursos, Metales, Aliados, Zonas, Selección, Secuencia, Pistas | [Informador aislado](verification.md#informador--perfil-aislado-por-id); candidato pendiente |
| `mercado_06_f04_derecha` | 1 | Recursos, Metales, Zonas, Selección, Secuencia | Pendiente |
| `mercado_07_f01_izquierda` | 1 | Recursos, Metales, Zonas, Pistas | Pendiente |
| `mercado_07_f01_derecha` | 1 | Recursos, Metales, Zonas, Selección, Secuencia, Reacción, Pistas, Combate | Pendiente |
| `mercado_07_f02_izquierda` | 1 | Recursos, Metales, Zonas | Pendiente |
| `mercado_07_f02_derecha` | 1 | Recursos, Metales, Zonas, Selección, Reacción, Pistas, Combate | Pendiente |
| `mercado_07_f03_izquierda` | 1 | Recursos, Metales, Zonas, Secuencia, Pistas | Pendiente |
| `mercado_07_f03_derecha` | 1 | Recursos, Metales, Aliados, Zonas, Selección, Secuencia, Mercado | Pendiente |
| `mercado_07_f04_izquierda` | 1 | Recursos, Metales, Aliados, Zonas, Selección, Secuencia | Pendiente |
| `mercado_07_f04_derecha` | 1 | Recursos, Metales | Pendiente |
| `mercado_08_f01_izquierda` | 1 | Recursos, Metales, Aliados | Pendiente |
| `mercado_08_f01_derecha` | 1 | Metales, Zonas, Selección, Secuencia, Mercado | Pendiente |
| `mercado_08_f02_izquierda` | 1 | Recursos, Metales, Aliados, Zonas, Selección, Secuencia, Pistas | Pendiente |
| `mercado_08_f02_derecha` | 2 | Aliados, Combate | Pendiente |
| `mercado_08_f03_izquierda` | 1 | Recursos, Metales, Aliados | Pendiente |
| `mercado_08_f03_derecha` | 1 | Recursos, Metales, Pistas | Pendiente |
| `mercado_08_f04_izquierda` | 1 | Recursos, Metales, Pistas | [Infiltrarse aislado](verification.md#infiltrarse--perfil-aislado-por-id); candidato pendiente |
| `mercado_08_f04_derecha` | 2 | Recursos, Metales, Aliados, Selección, Secuencia | Pendiente |
| `mercado_09_f01_única` | 2 | Recursos, Metales, Zonas, Selección, Secuencia | Pendiente |
