# Sobrevivir · perfil aislado por ID

## Fuente y límite

El [cotejo E3.2](cotejo-mercado.md#lote-1--mercado1png) identifica `mercado_01_f01_izquierda`: Sobrevivir, Acción de coste 4 y dos copias. La hoja original local `C:/Users/pbard/Pictures/Digitalizaciones/cartas_mercado/mercado.1.png` tiene SHA-256 `4988d13646fd6da47bf6241cb97a76dec6298741a9a043fbd1d92bce2d1644cc`, coincidente con E3.1. La copia identificada en E3.2 tenía otra huella; el propietario confirmó la procedencia entre PC y el contraste visual actual coincide con la lectura. No se afirma igualdad binaria. El original permanece fuera de Git. SRC-001 pp. 7, 10 y 16, SRC-002 «Metal tokens & atium» y «Action cards», y REG-014/021–023/035 rigen este ensayo. El descriptor es borrador y no acredita admisión ni distribución.

## Comportamiento y aceptación

La primaria asigna un peltre y cura hasta 3. Una segunda fuente distinta de peltre, asignada después a la misma instancia durante el turno, cura hasta 4 más. Cada pago consume su fuente aunque la salud ya esté en 40; el exceso de curación se pierde. La segunda activación exige que la primaria se haya aplicado, pero puede demorarse. Omitir la activación inicial no paga metal ni habilita el adicional. Usar Sobrevivir como peltre o estaño no cura y no genera Savant.

El perfil se limita a competitivo de dos plazas en el primer turno. Se permiten fichas de peltre disponibles y cartas propias de la mano compatibles como fuentes; cada fuente se usa una vez y las fichas respetan el límite de quema. Conserva el avance de misión heredado del ensayo. No incluye Riot, refresco, limpieza, otras cartas reales ni el candidato E3. La autoridad valida titular, instancia, orden, fuente, saldos y marcas antes de confirmar. Cada acción es atómica; restaurar conserva la frontera y reenviar devuelve el mismo recibo sin volver a curar ni consumir.

| Caso | Resultado |
| --- | --- |
| Salud 30, dos peltres distintos. | 33 tras primaria; 37 tras adicional. |
| Salud 38 o 40. | Máximo 40; el pago legal se consume aunque no aumente la salud. |
| Primaria omitida o adicional no activado. | Sin segundo efecto ni consumo adicional. |
| Como metal peltre o estaño. | Uso como metal sin curación. |
| Segunda fuente repetida, ajena, agotada o sin cupo; adicional previo o repetido. | Rechazo sin cambio de estado, revisión, RNG ni recibo. |

La prueba dirigida cubre además dos instancias sin compartir marcas, privacidad, restauración, reenvío y vínculo de fuente. El contrato de catálogo describe ambos recuadros; el orden y los dos pagos los impone el perfil cerrado por ID. No crea una gramática general para otras cartas.
