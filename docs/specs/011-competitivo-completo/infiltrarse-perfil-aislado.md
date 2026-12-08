# Infiltrarse · perfil aislado por ID

## Fuente y límite

El cotejo confirmado [E3.2](cotejo-mercado.md#lote-8--mercado8png) identifica `mercado_08_f04_izquierda`: Infiltrarse, Acción de coste 3 y una copia. La hoja original `C:/Users/pbard/Pictures/Digitalizaciones/cartas_mercado/mercado8.png` tiene SHA-256 `a33a249dee3271fbd88c2426e7eea72053990ccf8658c33fa448e84c17b5ee1d`, igual al inventario. Queda fuera de Git. SRC-001 pp. 7 y 10 y SRC-002 rigen asignación de metales, habilidades opcionales y límites de fichas. El descriptor será un borrador de prueba, sin admisión ni distribución.

## Comportamiento y aceptación

La lectura española confirmada es: bronce, 2 de combate y 2 monedas; bronce adicional, 1 de combate y 2 de misión; como metal, cobre o bronce. El segundo escalón exige el primero y una segunda fuente distinta de bronce asignada a la misma instancia. Puede activarse después durante el mismo turno, mediante otra intención. La autoridad calcula los recursos; la intención declara la fuente y el escalón. El ensayo permite omitir la activación entera sin asignar metal; después de pagar la primaria no ofrece una elección separada para declinar sus ganancias. Una sola fuente no satisface ambos. Usar esta carta como metal no activa su primaria y no genera Savant.

El ensayo se limita a competitivo de dos plazas durante el primer turno, sin Riot, Atium ni limpieza, y sin observadores de quema ni otras cartas de mercado activas. Conserva las misiones heredadas del perfil de prueba. Una fuente puede ser la única ficha ordinaria de bronce del jugador o una carta propia de la mano utilizable como bronce, según las mismas reglas del perfil de Trifulca. El perfil rechaza un estado con varias fichas ordinarias de bronce para la misma plaza. Las fichas se sujetan al límite de quema; cada carta fuente se usa una vez. Los saldos y marcas se validan antes de confirmar. El resultado es atómico, restaurable, y el reenvío confirmado conserva recibo y recursos. Un intento ajeno, fuera de turno, con instancia o fuente alterada, fuente repetida, saldo desbordado o uso repetido se rechaza sin cambio parcial.

| Caso | Resultado |
| --- | --- |
| Primer bronce aplicado. | +2 combate y +2 monedas. |
| Dos bronces distintos aplicados. | +3 combate, +2 monedas y +2 misión en total. |
| Activación entera omitida sin metal. | Sin recursos; no habilita el adicional. |
| Segundo escalón no activado. | Solo recursos del primero; no consume segunda fuente. |
| Carta usada como cobre o bronce. | Solo uso como metal, sin primaria ni Savant. |
| Fuente inválida, repetida, ajena o indisponible; segundo uso o desbordamiento. | Rechazo atómico. |

La prueba debe verificar identidad del descriptor y la fuente, casos positivos y adversos, restauración, reenvío y regresiones afectadas. El candidato E3 y las otras configuraciones conservan sus puertas propias.

El [modelo v5](../../contrato-catalogo-v1.md#habilidades-condiciones-y-efectos) expresa en la adicional `metal_asignado=bronce` y `primaria_aplicada=principal_bronce` mediante conjunción directa. El perfil cerrado por ID sigue imponiendo las marcas, los pagos y la fuente distinta mediante estado y recibos; el descriptor no ejecuta esas reglas ni constituye una gramática general para otros diseños.
