# Pruebas funcionales (F-1 a F-10)

Todas las pruebas se han hecho en **Sepolia** desde Remix + MetaMask con los contratos ya desplegados y verificados.

## Datos que se usan

| Nombre                                   | Address                                      |
| ---------------------------------------- | -------------------------------------------- |
| Cuenta A (owner)                         | `0x47fd2Aa9B2C4370Ab557265eAe26b2c581486c47` |
| Cuenta B (jugador "DinoSenior")          | `0x27c4fdfBed80a73Cb4A6605aFb20E4c3B4e24b88` |
| Cuenta C (no autorizada / baneada)       | `0x8984a2b5fba6A027EF05087bb99AafC642410aA5` |
| Cuenta D (solo para probar la whitelist) | `0x29a4c0134B0a1591eE4B76951aF36868e18C9dBd` |
| JoyfeToken                               | `0x9E6801410a5e364D1b056a7584568F989F5Ef286` |
| JoyfeWhitelist                           | `0xcD7AFb17E20DBEf9B973634e1fA80Fb74132273e` |
| JoyfeGame                                | `0xeB22FA5D974c0b8A9317663BE993B94ad95f0347` |

Cantidades (ETH y JOY tienen 18 decimales):

| Cantidad                       | Unidades minimas    |
| ------------------------------ | ------------------- |
| 0.001 ETH                      | 1000000000000000    |
| 0.002 ETH (umbral de retirada) | 2000000000000000    |
| 0.3 JOY                        | 300000000000000000  |
| 0.5 JOY                        | 500000000000000000  |
| 1 JOY                          | 1000000000000000000 |
| 2 JOY                          | 2000000000000000000 |

Las pruebas que tienen que fallar (F-1 y la segunda de F-4) se han enviado igualmente con "Send Transaction" para que quede la transaccion en la red con estado **Fail** y se vea el motivo.

## Resumen

| #   | Requisito | Prueba                                | Resultado esperado             |
| --- | --------- | ------------------------------------- | ------------------------------ |
| 1   | F-1       | C intenta mintear JOY                 | Fail, `NoAutorizado`           |
| 2   | F-2       | A permite a D en la whitelist         | `isAllowed(D)` = true          |
| 3   | F-2       | A banea a D en la whitelist           | `isBanned(D)` = true, estado 2 |
| 4   | F-3       | A da de alta a B desde JoyfeGame      | `isAllowed(B)` = true          |
| 5   | F-3       | A banea a C desde JoyfeGame           | `isBanned(C)` = true           |
| 6   | F-4       | B se registra como "DinoSenior"       | Evento `JugadorRegistrado`     |
| 7   | F-4       | C intenta registrarse                 | Fail, `JugadorBaneado`         |
| 8   | F-5       | B cambia 0.001 ETH por JOY            | B tiene 1 JOY                  |
| 9   | F-6       | A crea GatchetoPorra y GatchetoEscudo | `totalItems()` = 2             |
| 10  | F-6       | A desactiva GatchetoEscudo            | `activo` = false               |
| 11  | F-9       | B compra otros 0.001 ETH de JOY       | El ETH va solo a A             |
| 12  | F-7       | B hace approve de 2 JOY a JoyfeGame   | `allowance` = 2 JOY            |
| 13  | F-7       | B compra GatchetoPorra                | stock 10 → 9                   |
| 14  | F-8       | Consultar perfil e inventario de B    | "DinoSenior", 1 item, `[0]`    |
| 15  | F-10      | B sube de nivel                       | `nivel` = 2                    |

---

## F-1. Solo JoyfeGame puede crear JOY

**Que pide el enunciado:** el token solo lo puede mintear el contrato del juego.

**Que hago:** con la cuenta C llamo a `JoyfeToken.mintear(0x8984a2b5fba6A027EF05087bb99AafC642410aA5, 1000000000000000000)`.

**Que tiene que pasar:** la transaccion falla con el error `NoAutorizado(0x8984...0aA5)`.

**Que demuestra:** el modificador `soloJuego` de JoyfeToken compara `msg.sender` con la variable `juego`. Como C no es el contrato JoyfeGame, revierte. Nadie puede crear JOY gratis, solo se consiguen pagando ETH en `comprarJoy()`.

Antes de enviarla, Remix ya avisa de que va a revertir. El dato que devuelve, `0xa2d11767` + la address de C, es el selector del error `NoAutorizado(address)` (los 4 primeros bytes de `keccak256("NoAutorizado(address)")`) seguido de la cuenta que lo ha intentado:

![F-01 aviso de Remix](Evidencias/F-01_mint_no_autorizado_remix.png)

Resultado en Etherscan: **Fail with Custom Error 'NoAutorizado(cuenta=0x8984a2b5fba6A027EF05087bb99AafC642410aA5)'**.

TX: [`0x43cf3122afe6516493fdc76dc9135f699b9b405e13300b5945b473af67967448`](https://sepolia.etherscan.io/tx/0x43cf3122afe6516493fdc76dc9135f699b9b405e13300b5945b473af67967448)

![F-01](Evidencias/F-01_mint_no_autorizado.png)

---

## F-2. Whitelist: permitir y banear

**Que pide el enunciado:** una lista con estados (enum) donde el owner o el juego pueden permitir y banear, y consultas `isAllowed` / `isBanned`.

### Permitir

**Que hago:** con la cuenta A llamo a `JoyfeWhitelist.permitir(D)` y despues consulto `isAllowed(D)`.

**Que tiene que pasar:** `isAllowed(D)` devuelve `true`. Se emite `DireccionPermitida`.

Resultado: `isAllowed(D)` = `true`, `verEstado(D)` = `1` (Permitida).

TX: [`0xda899eac17d6b24f7238d6f0ed859a0bf9e07e5971f26efa206d4af700ecd985`](https://sepolia.etherscan.io/tx/0xda899eac17d6b24f7238d6f0ed859a0bf9e07e5971f26efa206d4af700ecd985)

![F-02 permitir (consola de Remix)](Evidencias/F-02_whitelist_permitir_consola.png)

![F-02 permitir](Evidencias/F-02_whitelist_permitir.png)

### Banear

**Que hago:** con la cuenta A llamo a `JoyfeWhitelist.banear(D)` y despues consulto `isBanned(D)` y `verEstado(D)`.

**Que tiene que pasar:** `isBanned(D)` devuelve `true` y `verEstado(D)` devuelve `2` (Baneada). Se emite `DireccionBaneada`.

**Que demuestra:** el enum `Estado { SinRegistrar, Permitida, Baneada }` guarda en que situacion esta cada direccion (0, 1, 2). El owner puede cambiarlo directamente en la whitelist gracias al modificador `soloOwnerOJuego`.

Resultado: `isBanned(D)` = `true`, `isAllowed(D)` = `false`, `verEstado(D)` = `2` (Baneada).

TX: [`0x3f0126701810fec932161ab0762deb508970f8042896254e693b1e9f5f5c40ce`](https://sepolia.etherscan.io/tx/0x3f0126701810fec932161ab0762deb508970f8042896254e693b1e9f5f5c40ce)

![F-02 banear](Evidencias/F-02_whitelist_banear.png)

---

## F-3. Alta y baneo desde JoyfeGame

**Que pide el enunciado:** el owner da de alta y banea jugadores a traves del juego.

### Alta

**Que hago:** con la cuenta A llamo a `JoyfeGame.permitirJugador(0x27c4fdfBed80a73Cb4A6605aFb20E4c3B4e24b88)` y en la whitelist consulto `isAllowed(B)`.

**Que tiene que pasar:** `isAllowed(B)` = `true`.

Resultado: `isAllowed(B)` = `true`, `verEstado(B)` = `1`. La transaccion va a JoyfeGame, pero el evento `DireccionPermitida` lo emite JoyfeWhitelist (pestaña Logs).

TX: [`0x647187a0cea60af89be85da778b9e8a925e6a90dd0908014a5d21952d893c423`](https://sepolia.etherscan.io/tx/0x647187a0cea60af89be85da778b9e8a925e6a90dd0908014a5d21952d893c423)

![F-03 alta](Evidencias/F-03_alta_desde_game.png)

### Baneo

**Que hago:** con la cuenta A llamo a `JoyfeGame.banearJugador(0x8984a2b5fba6A027EF05087bb99AafC642410aA5)` y en la whitelist consulto `isBanned(C)`.

**Que tiene que pasar:** `isBanned(C)` = `true`.

**Que demuestra:** JoyfeGame llama a JoyfeWhitelist a traves de la interfaz `IJoyfeWhitelist`. La whitelist acepta la llamada porque `msg.sender` es JoyfeGame, que es la direccion guardada en `juego` (se puso con `cambiarJuego` en el despliegue). Es la comunicacion entre contratos.

Resultado: `isBanned(C)` = `true`, `verEstado(C)` = `2`. El evento `DireccionBaneada` lo emite JoyfeWhitelist.

TX: [`0x2cdfcc7beb0a98a1bd384c62de752fdee7154eb06ad0f4b64a15c4ca6d6db821`](https://sepolia.etherscan.io/tx/0x2cdfcc7beb0a98a1bd384c62de752fdee7154eb06ad0f4b64a15c4ca6d6db821)

![F-03 baneo](Evidencias/F-03_baneo_desde_game.png)

---

## F-4. Registro de jugadores

**Que pide el enunciado:** un jugador permitido se registra con un alias. Uno baneado no puede.

### Registro correcto

**Que hago:** con la cuenta B llamo a `JoyfeGame.registrarse("DinoSenior")`.

**Que tiene que pasar:** la transaccion sale bien y se emite `JugadorRegistrado(B, "DinoSenior")`.

Resultado: `verJugador(B)` devuelve apodo `DinoSenior`, fechaAlta `1797105804` (12-12-2026 20:03:24 UTC), itemsComprados `0`, nivel `1`, registrado `true`. En el Input Data de Etherscan el apodo aparece en hexadecimal: `44696e6f53656e696f72` = "DinoSenior" (10 bytes).

TX: [`0x12280b6838658e4c2fb15c4b46f1b2781237c1e544422f28968e7782aa4e0746`](https://sepolia.etherscan.io/tx/0x12280b6838658e4c2fb15c4b46f1b2781237c1e544422f28968e7782aa4e0746)

![F-04 registro](Evidencias/F-04_registro_jugador.png)

### Registro rechazado

**Que hago:** con la cuenta C llamo a `JoyfeGame.registrarse("HombreMalo")`.

**Que tiene que pasar:** falla con `JugadorBaneado(0x8984...0aA5)`.

**Que demuestra:** `registrarse` pregunta a la whitelist antes de crear el perfil. Primero mira si esta baneado, despues si esta permitido, despues si ya estaba registrado y por ultimo que el apodo no este vacio. El perfil guarda apodo, fecha de alta, items comprados y nivel (empieza en 1). El campo se llama `apodo` porque `alias` es palabra reservada en Solidity.

Remix ya avisa antes de enviarla. El dato que devuelve empieza por `0x6bd416d5`, que es el selector de `JugadorBaneado(address)`, seguido de la address de C:

![F-04 aviso de Remix](Evidencias/F-04_registro_rechazado_remix.png)

Resultado en Etherscan: **Fail with Custom Error 'JugadorBaneado(jugador=0x8984a2b5fba6A027EF05087bb99AafC642410aA5)'**. El apodo enviado era "HombreMalo" (`486f6d6272654d616c6f` en el Input Data).

TX: [`0x41b9ee9b1be1335abb442719a012fd1b7b881efbd171f20b771cf2309f0bf2d8`](https://sepolia.etherscan.io/tx/0x41b9ee9b1be1335abb442719a012fd1b7b881efbd171f20b771cf2309f0bf2d8)

![F-04 rechazado](Evidencias/F-04_registro_rechazado.png)

---

## F-5. Swap de ETH a JOY

**Que pide el enunciado:** comprar JOY con ETH a un tipo de cambio fijo.

**Que hago:** con la cuenta B llamo a `JoyfeGame.comprarJoy()` mandando 0.001 ETH. Despues consulto `JoyfeToken.balanceOf(B)`.

La llamada se hizo desde la pestaña _Write Contract_ de Etherscan (campo `payableAmount` = 0.001), porque desde Remix el valor no se enviaba y el contrato revertia con `SinEth()`. Eso tambien sirve de prueba de que la comprobacion `msg.value == 0` funciona.

**Que tiene que pasar:** B recibe `1000000000000000000` (1 JOY). Se emite `JoyComprado`.

**Que demuestra:** el tipo de cambio es `TIPO_CAMBIO = 1000` (1 ETH = 1000 JOY). Como ETH y JOY tienen 18 decimales, basta con `msg.value * TIPO_CAMBIO`. JoyfeGame llama a `token.mintear`, y el token lo acepta porque quien llama es el juego (lo contrario de F-1). Con este primer swap el contrato se queda con 0.001 ETH, que no llega al umbral.

Resultado: `balanceOf(B)` = `1000000000000000000` (1 JOY), `totalSupply()` = 1 JOY y JoyfeGame se queda con 0.001 ETH (no llega al umbral).

TX: [`0xdec4abd99560fd0046118364bbc74507444b70df46f92091f47230299e9ced0f`](https://sepolia.etherscan.io/tx/0xdec4abd99560fd0046118364bbc74507444b70df46f92091f47230299e9ced0f)

![F-05](Evidencias/F-05_swap.png)

---

## F-6. Catalogo de items

**Que pide el enunciado:** el owner crea items con precio y stock y puede activarlos o desactivarlos.

### Crear items

**Que hago:** con la cuenta A llamo a:

- `crearItem("GatchetoPorra", 500000000000000000, 10)` → item 0, 0.5 JOY, 10 unidades
- `crearItem("GatchetoEscudo", 300000000000000000, 5)` → item 1, 0.3 JOY, 5 unidades

Despues consulto `totalItems()`.

**Que tiene que pasar:** `totalItems()` = 2. Se emite `ItemCreado` en cada uno.

Resultado: `totalItems()` = 2.

| id  | nombre         | precio  | stock | activo |
| --- | -------------- | ------- | ----- | ------ |
| 0   | GatchetoPorra  | 0.5 JOY | 10    | true   |
| 1   | GatchetoEscudo | 0.3 JOY | 5     | true   |

TX GatchetoPorra: [`0xd7553dd6b3d5bc99c475d45cb83d530c08611329042bcc00f771efd291c7e328`](https://sepolia.etherscan.io/tx/0xd7553dd6b3d5bc99c475d45cb83d530c08611329042bcc00f771efd291c7e328) (\*)

TX GatchetoEscudo: [`0xec9008dc603a3cf2c10a6e4da82abbd571d9a5c7e4ef080f49ff29ade13a881f`](https://sepolia.etherscan.io/tx/0xec9008dc603a3cf2c10a6e4da82abbd571d9a5c7e4ef080f49ff29ade13a881f)

(\*) Esta se mando con la "Proteccion adicional" de MetaMask activada, por eso Etherscan la muestra como `redeemDelegations` hacia el DelegationManager de MetaMask. La llamada a `crearItem` va dentro: en la pestaña Logs aparece el evento `ItemCreado(0, "GatchetoPorra", 500000000000000000)` emitido por JoyfeGame.

![F-06 crear GatchetoPorra](Evidencias/F-06_crear_item.png)

![F-06 crear GatchetoEscudo](Evidencias/F-06_crear_item_escudo.png)

### Desactivar un item

**Que hago:** con la cuenta A llamo a `cambiarEstadoItem(1, false)` y consulto `verItem(1)`.

**Que tiene que pasar:** GatchetoEscudo sale con `activo = false`. Se emite `ItemActualizado(1, false)`.

**Que demuestra:** el catalogo es un array de structs `Item` y el id es la posicion en el array. Un item desactivado no se puede comprar (`comprarItem` revierte con `ItemNoActivo`), pero sigue existiendo.

Resultado: `verItem(1)` devuelve GatchetoEscudo, 0.3 JOY, stock 5, `activo = false`.

TX: [`0x83395c5ca933168db6a4a8e26d23029624a1d8944b98ac2c94a96696bdba1c07`](https://sepolia.etherscan.io/tx/0x83395c5ca933168db6a4a8e26d23029624a1d8944b98ac2c94a96696bdba1c07)

![F-06 desactivar](Evidencias/F-06_desactivar_item.png)

---

## F-9. Retirada automatica al llegar al umbral

**Que pide el enunciado:** cuando el contrato acumula cierta cantidad de ETH se manda solo al owner, sin oraculos.

**Que hago:** con la cuenta B vuelvo a llamar a `comprarJoy()` con VALUE = 1 finney.

**Que tiene que pasar:** el saldo de JoyfeGame llega a 0.002 ETH, que es el umbral, y se manda entero a la cuenta A en la misma transaccion. En Etherscan se ve en la pestaña **Internal Txns** (JoyfeGame → A, 0.002 ETH) y en **Logs** (evento `FondosRetirados`). El saldo de JoyfeGame vuelve a 0.

**Que demuestra:** no hace falta un oraculo ni un proceso externo porque el contrato solo recibe ETH en dos sitios, `comprarJoy()` y `receive()`, y en los dos se llama a `_comprobarUmbral()`. Esa funcion mira `address(this).balance` y, si llega al umbral, lo manda con `call` al owner. En las pruebas el umbral es 0.002 ETH. En produccion seria 10 ETH (`10000000000000000000`).

Resultado: en una sola transaccion pasan tres cosas, que Etherscan muestra en _Token Transfers_:

1. B → JoyfeGame: 0.001 ETH (el pago del swap).
2. 0x000…000 → B: 1 JOY (el mint).
3. JoyfeGame → A (owner): **0.002 ETH** (la retirada automatica).

Despues de la transaccion JoyfeGame tiene 0 ETH, B tiene 2 JOY y en los Logs aparece `FondosRetirados(owner, 2000000000000000)`.

TX: [`0x7feded074c939d53520e5c5e794b7f323ada66e7e3e90b66b8df5f657d6cbafe`](https://sepolia.etherscan.io/tx/0x7feded074c939d53520e5c5e794b7f323ada66e7e3e90b66b8df5f657d6cbafe)

![F-09](Evidencias/F-09_retirada_automatica.png)

---

## F-7. Comprar un item con JOY (approve + transferFrom)

**Que pide el enunciado:** el jugador compra items pagando con JOY.

### Approve

**Que hago:** con la cuenta B llamo a `JoyfeToken.approve(0xeB22FA5D974c0b8A9317663BE993B94ad95f0347, 2000000000000000000)`.

**Que tiene que pasar:** `allowance(B, JoyfeGame)` = 2 JOY. Se emite `Approval`.

Resultado: Etherscan lo resume como "Approve 2 JOY for Trade on 0xeB22FA5D..." y `allowance(B, JoyfeGame)` = 2 JOY.

TX: [`0xa9f02bf3eebcb9d13b052486c72084a9abea5d214de71b89cf3e0144f1e02d9f`](https://sepolia.etherscan.io/tx/0xa9f02bf3eebcb9d13b052486c72084a9abea5d214de71b89cf3e0144f1e02d9f)

![F-07 approve](Evidencias/F-07_approve.png)

### Compra

**Que hago:** con la cuenta B llamo a `JoyfeGame.comprarItem(0)` y consulto `verItem(0)`.

**Que tiene que pasar:** el stock de GatchetoPorra pasa de 10 a 9, B paga 0.5 JOY que van a la cuenta A y se emite `ItemComprado(B, 0)`.

**Que demuestra:** JoyfeGame no puede coger los JOY de B sin permiso. Con `approve` B autoriza al juego a gastar hasta 2 JOY, y el juego cobra con `transferFrom(B, owner, precio)`. Antes de cobrar se comprueba que el item existe, esta activo y tiene stock.

Resultado: `verItem(0)` devuelve GatchetoPorra con stock 9, B pasa de 2 a 1.5 JOY, A recibe 0.5 JOY y la allowance que queda es 1.5 JOY.

TX: [`0x2f335572396f860b851edcdb2bae86d655d8fd1a5803b8961933da880caabc10`](https://sepolia.etherscan.io/tx/0x2f335572396f860b851edcdb2bae86d655d8fd1a5803b8961933da880caabc10)

![F-07 compra](Evidencias/F-07_compra_item.png)

---

## F-8. Consultas: perfil e inventario

**Que pide el enunciado:** consultar el perfil y los items de un jugador.

**Que hago:** llamo a `verJugador(0x27c4fdfBed80a73Cb4A6605aFb20E4c3B4e24b88)` y `verInventario(0x27c4fdfBed80a73Cb4A6605aFb20E4c3B4e24b88)`.

**Que tiene que pasar:** apodo "DinoSenior", fecha de alta, `itemsComprados` = 1, nivel 1, registrado true. El inventario es `[0]` (GatchetoPorra).

**Que demuestra:** son funciones `view`, solo leen y no cuestan gas ni generan transaccion. Por eso no hay hash.

Resultado:

- `verJugador(B)` → `DinoSenior, 1797105804, 1, 1, true` (apodo, fechaAlta, itemsComprados, nivel, registrado).
- `verInventario(B)` → `[0]` (GatchetoPorra).

En la consola de Remix las dos aparecen como **CALL**, no como transaccion: no tienen hash, no gastan gas y no emiten logs.

TX: no tiene (lectura)

![F-08 verJugador](Evidencias/F-08_perfil_inventario.png)

![F-08 verJugador en consola](Evidencias/F-08_perfil_consola.png)

![F-08 verInventario](Evidencias/F-08_inventario.png)

![F-08 verInventario en consola](Evidencias/F-08_inventario_consola.png)

---

## F-10. Funcionalidad libre: subir de nivel

**Que pide el enunciado:** una funcionalidad elegida por el alumno.

**Que hago:** con la cuenta B llamo a `JoyfeGame.subirNivel()` y consulto `verJugador(B)`.

**Que tiene que pasar:** el nivel pasa de 1 a 2, B paga 1 JOY a la cuenta A y se emite `NivelSubido(B, 2)`.

**Que demuestra:** le da otro uso al token. Ademas de comprar items, el JOY sirve para progresar en el juego. Cuesta `PRECIO_NIVEL = 1 JOY` y usa el mismo `approve` de antes (despues de comprar GatchetoPorra a B le quedan 1.5 JOY de allowance).

Resultado: Etherscan lo resume como "Transfer 1 JOY to 0x47fd2Aa9...". `verJugador(B)` devuelve nivel 2. B se queda con 0.5 JOY y 0.5 de allowance, y A tiene 1.5 JOY (0.5 del item + 1 del nivel).

TX: [`0xb08e72dfefb3e674dea16da187c3eabfa27efe341fdc035ab41b87c35293992a`](https://sepolia.etherscan.io/tx/0xb08e72dfefb3e674dea16da187c3eabfa27efe341fdc035ab41b87c35293992a)

![F-10](Evidencias/F-10_subir_nivel.png)
