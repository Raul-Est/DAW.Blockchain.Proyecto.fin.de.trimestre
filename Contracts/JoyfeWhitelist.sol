// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";

/// @title JoyfeWhitelist
/// @author Posadilla
/// @notice Lista de direcciones que pueden jugar y direcciones baneadas.
/// @dev La pueden modificar el owner y el contrato JoyfeGame.
contract JoyfeWhitelist is Ownable {
    /// @notice Estados posibles de una direccion.
    enum Estado {
        SinRegistrar,
        Permitida,
        Baneada
    }

    /// @notice Direccion del contrato JoyfeGame.
    address public juego;

    // Estado de cada direccion (por defecto SinRegistrar)
    mapping(address => Estado) private estados;

    /// @notice Se emite al permitir una direccion.
    event DireccionPermitida(address cuenta);

    /// @notice Se emite al banear una direccion.
    event DireccionBaneada(address cuenta);

    /// @notice Se emite cuando el owner quita el baneo.
    event DireccionDesbaneada(address cuenta);

    /// @notice Se emite cuando el owner cambia el contrato del juego.
    event JuegoCambiado(address juegoAnterior, address juegoNuevo);

    /// @notice Quien llama no es ni el owner ni el juego.
    error NoAutorizado(address cuenta);

    /// @notice La direccion esta baneada y no se puede permitir.
    error CuentaBaneada(address cuenta);

    /// @notice Se intenta desbanear una direccion que no esta baneada.
    error CuentaNoBaneada(address cuenta);

    /// @notice Se ha pasado la direccion cero.
    error DireccionNoValida();

    // Comprobamos que sea el owner o el contrato del juego
    modifier soloOwnerOJuego() {
        if (msg.sender != owner() && msg.sender != juego) {
            revert NoAutorizado(msg.sender);
        }
        _;
    }

    // Comprobamos que la direccion no sea la cero
    modifier direccionValida(address _cuenta) {
        if (_cuenta == address(0)) {
            revert DireccionNoValida();
        }
        _;
    }

    constructor() Ownable(msg.sender) {}

    /// @notice Guarda la direccion del contrato JoyfeGame.
    /// @param _nuevoJuego Direccion del contrato JoyfeGame.
    function cambiarJuego(
        address _nuevoJuego
    ) external onlyOwner direccionValida(_nuevoJuego) {
        address anterior = juego;
        juego = _nuevoJuego;

        emit JuegoCambiado(anterior, _nuevoJuego);
    }

    /// @notice Permite jugar a una direccion.
    /// @dev Si esta baneada revierte: primero hay que desbanearla.
    /// @param _cuenta Direccion que se quiere permitir.
    function permitir(
        address _cuenta
    ) external soloOwnerOJuego direccionValida(_cuenta) {
        if (estados[_cuenta] == Estado.Baneada) {
            revert CuentaBaneada(_cuenta);
        }

        estados[_cuenta] = Estado.Permitida;

        emit DireccionPermitida(_cuenta);
    }

    /// @notice Banea una direccion.
    /// @param _cuenta Direccion que se quiere banear.
    function banear(
        address _cuenta
    ) external soloOwnerOJuego direccionValida(_cuenta) {
        estados[_cuenta] = Estado.Baneada;

        emit DireccionBaneada(_cuenta);
    }

    /// @notice Quita el baneo. La direccion vuelve a quedar sin registrar.
    /// @dev Solo lo puede hacer el owner, el juego no.
    /// @param _cuenta Direccion que se quiere desbanear.
    function desbanear(address _cuenta) external onlyOwner {
        if (estados[_cuenta] != Estado.Baneada) {
            revert CuentaNoBaneada(_cuenta);
        }

        estados[_cuenta] = Estado.SinRegistrar;

        emit DireccionDesbaneada(_cuenta);
    }

    /// @notice Dice si una direccion esta permitida.
    /// @param _cuenta Direccion a consultar.
    /// @return true si esta permitida.
    function isAllowed(address _cuenta) external view returns (bool) {
        return estados[_cuenta] == Estado.Permitida;
    }

    /// @notice Dice si una direccion esta baneada.
    /// @param _cuenta Direccion a consultar.
    /// @return true si esta baneada.
    function isBanned(address _cuenta) external view returns (bool) {
        return estados[_cuenta] == Estado.Baneada;
    }

    /// @notice Devuelve el estado de una direccion (0, 1 o 2).
    /// @param _cuenta Direccion a consultar.
    /// @return Estado de la direccion.
    function verEstado(address _cuenta) external view returns (Estado) {
        return estados[_cuenta];
    }
}
