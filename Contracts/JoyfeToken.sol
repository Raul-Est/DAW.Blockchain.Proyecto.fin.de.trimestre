// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/// @title JoyfeToken
/// @author Posadilla
/// @notice Moneda del juego JoyfeGame (JOY, 18 decimales).
/// @dev Solo la direccion guardada en "juego" puede crear tokens nuevos.
contract JoyfeToken is ERC20, Ownable {
    /// @notice Direccion del contrato JoyfeGame, la unica que puede mintear.
    address public juego;

    /// @notice Se emite cuando el owner cambia la direccion autorizada.
    event JuegoCambiado(address juegoAnterior, address juegoNuevo);

    /// @notice Alguien que no es el juego ha intentado mintear.
    error NoAutorizado(address cuenta);

    /// @notice Se ha pasado la direccion cero.
    error DireccionNoValida();

    // Comprobamos que quien llama es el contrato del juego
    modifier soloJuego() {
        if (msg.sender != juego) {
            revert NoAutorizado(msg.sender);
        }
        _;
    }

    /// @dev El que despliega el contrato queda como owner.
    constructor() ERC20("Joyfe Token", "JOY") Ownable(msg.sender) {}

    /// @notice Cambia la direccion que puede mintear (normalmente JoyfeGame).
    /// @param _nuevoJuego Direccion del contrato JoyfeGame.
    function cambiarJuego(address _nuevoJuego) external onlyOwner {
        if (_nuevoJuego == address(0)) {
            revert DireccionNoValida();
        }

        address anterior = juego;
        juego = _nuevoJuego;

        emit JuegoCambiado(anterior, _nuevoJuego);
    }

    /// @notice Crea tokens nuevos y se los da a una cuenta.
    /// @param _para Cuenta que recibe los tokens.
    /// @param _cantidad Cantidad en unidades minimas (con 18 decimales).
    function mintear(address _para, uint256 _cantidad) external soloJuego {
        _mint(_para, _cantidad);
    }
}
