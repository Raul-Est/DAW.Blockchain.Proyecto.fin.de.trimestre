# JoyfeGame

## Que es

Un juego simple, registra y gestiona jugadores, crea y vende item

## Contratos

### JoyfeToken

Es la moneda del juego, hereda de OpenZeppelin (ERC20)

### JoyfeWhitelist

Permite banear y desbanear por el propietario a los jugadores.

### JoyfeGame

Las funciones principales del juego.

## Como se comunican

El jugador interactua con JoyfeGame y usa interfaces para comunicarse con los otros dos contratos.

## Retirada automatica del ETH

Cuando se activa receive() se llama a comprobarUmbral() y si se alcanza se transfieren los ETH.

## Funcionalidad libre: subir de nivel

Los jugadores pueden subir de nivel. Cuando un jugador da permisos para que JoyfeGame le retire 1Joy de su cuenta.

## **Datos del despliegue**

Red testnet: Sepolia
EOA del despliegue (owner): 0x47fd2Aa9B2C4370Ab557265eAe26b2c581486c47

Umbral de retirada usado en el constructor: 2000000000000000 wei (0.002 ETH)

| Contrato       | Address                                    | Verificado (enlace)                                                                  |
| -------------- | ------------------------------------------ | ------------------------------------------------------------------------------------ |
| JoyfeToken     | 0x9E6801410a5e364D1b056a7584568F989F5Ef286 | https://sepolia.etherscan.io/address/0x9E6801410a5e364D1b056a7584568F989F5Ef286#code |
| JoyfeWhitelist | 0xcD7AFb17E20DBEf9B973634e1fA80Fb74132273e | https://sepolia.etherscan.io/address/0xcD7AFb17E20DBEf9B973634e1fA80Fb74132273e#code |
| JoyfeGame      | 0xeB22FA5D974c0b8A9317663BE993B94ad95f0347 | https://sepolia.etherscan.io/address/0xeB22FA5D974c0b8A9317663BE993B94ad95f0347#code |

| Requisito | Prueba realizada                                    | TX hash                                                            |
| --------- | --------------------------------------------------- | ------------------------------------------------------------------ |
| F-1       | Mint desde cuenta no autorizada (revierte)          | 0x43cf3122afe6516493fdc76dc9135f699b9b405e13300b5945b473af67967448 |
| F-2       | Permitir una direccion en JoyfeWhitelist            | 0xda899eac17d6b24f7238d6f0ed859a0bf9e07e5971f26efa206d4af700ecd985 |
| F-2       | Banear una direccion en JoyfeWhitelist              | 0x3f0126701810fec932161ab0762deb508970f8042896254e693b1e9f5f5c40ce |
| F-3       | permitirJugador desde JoyfeGame                     | 0x647187a0cea60af89be85da778b9e8a925e6a90dd0908014a5d21952d893c423 |
| F-3       | banearJugador desde JoyfeGame                       | 0x2cdfcc7beb0a98a1bd384c62de752fdee7154eb06ad0f4b64a15c4ca6d6db821 |
| F-4       | Registro del jugador "DinoSenior"                   | 0x12280b6838658e4c2fb15c4b46f1b2781237c1e544422f28968e7782aa4e0746 |
| F-4       | Registro rechazado de una cuenta baneada (revierte) | 0x41b9ee9b1be1335abb442719a012fd1b7b881efbd171f20b771cf2309f0bf2d8 |
| F-5       | Swap de 0.001 ETH por 1 JOY                         | 0xdec4abd99560fd0046118364bbc74507444b70df46f92091f47230299e9ced0f |
| F-6       | Crear item "GatchetoPorra"                          | 0xd7553dd6b3d5bc99c475d45cb83d530c08611329042bcc00f771efd291c7e328 |
| F-6       | Crear item "GatchetoEscudo"                         | 0xec9008dc603a3cf2c10a6e4da82abbd571d9a5c7e4ef080f49ff29ade13a881f |
| F-6       | Desactivar item 1 (GatchetoEscudo)                  | 0x83395c5ca933168db6a4a8e26d23029624a1d8944b98ac2c94a96696bdba1c07 |
| F-7       | approve de JOY a JoyfeGame                          | 0xa9f02bf3eebcb9d13b052486c72084a9abea5d214de71b89cf3e0144f1e02d9f |
| F-7       | Compra del item 0 (GatchetoPorra)                   | 0x2f335572396f860b851edcdb2bae86d655d8fd1a5803b8961933da880caabc10 |
| F-8       | Consulta de perfil e inventario (lectura, sin TX)   | -                                                                  |
| F-9       | Swap que supera el umbral y retira                  | 0x7feded074c939d53520e5c5e794b7f323ada66e7e3e90b66b8df5f657d6cbafe |
| F-10      | Subir de nivel pagando 1 JOY                        | 0xb08e72dfefb3e674dea16da187c3eabfa27efe341fdc035ab41b87c35293992a |

## Transacciones del despliegue

| Paso                                   | TX hash                                                            |
| -------------------------------------- | ------------------------------------------------------------------ |
| Creacion de JoyfeToken                 | 0x6e75727fdb72b39dda0ab7575b48e9408678c7fdd5e4926fef040c3a064d7f09 |
| Creacion de JoyfeWhitelist             | 0xb93346221e987aa0d8b20df309887afd25017a6fdc8a3e619cb35094a3997fe1 |
| Creacion de JoyfeGame                  | 0x50560a8a8e0e7c07854da3b1a82a92285b56b3dd4831d50d4c2966f868a902b2 |
| JoyfeToken.cambiarJuego(JoyfeGame)     | 0xb3d8937ccd1e589ddf999eff58de21e6007e5a8473b91624b740798085bb3785 |
| JoyfeWhitelist.cambiarJuego(JoyfeGame) | 0x51744e27a1b47a5ac0ad40849ea0ab7f1b49b6c2f088acca09f395478e22e7cc |
