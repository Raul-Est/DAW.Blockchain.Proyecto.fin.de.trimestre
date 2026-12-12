// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";

/// @title IJoyfeToken
/// @notice Funciones de JoyfeToken que usa el juego.
interface IJoyfeToken {
    function mintear(address _para, uint256 _cantidad) external;

    function transferFrom(
        address _desde,
        address _para,
        uint256 _cantidad
    ) external returns (bool);
}

/// @title IJoyfeWhitelist
/// @notice Funciones de JoyfeWhitelist que usa el juego.
interface IJoyfeWhitelist {
    function permitir(address _cuenta) external;

    function banear(address _cuenta) external;

    function isAllowed(address _cuenta) external view returns (bool);

    function isBanned(address _cuenta) external view returns (bool);
}

/// @title JoyfeGame
/// @author Posadilla
/// @notice Punto de entrada del juego: jugadores, compra de JOY con ETH,
/// catalogo de items y subida de nivel.
/// @dev Llama a JoyfeWhitelist para saber quien puede jugar y a JoyfeToken
/// para mintear y cobrar JOY. El ETH se manda solo al owner al llegar al umbral.
contract JoyfeGame is Ownable {
    /// @notice Datos de un jugador. Solo un apodo, nada de datos personales.
    struct Jugador {
        string apodo; // "alias" es palabra reservada en Solidity
        uint256 fechaAlta; // timestamp del registro
        uint256 itemsComprados;
        uint256 nivel; // empieza en 1
        bool registrado;
    }

    /// @notice Datos de un item del catalogo.
    struct Item {
        string nombre;
        uint256 precio; // en unidades minimas de JOY (18 decimales)
        uint256 stock;
        bool activo;
    }

    /// @notice JOY que se reciben por cada ETH (1 ETH = 1000 JOY).
    uint256 public constant TIPO_CAMBIO = 1000;

    /// @notice Lo que cuesta subir un nivel: 1 JOY.
    uint256 public constant PRECIO_NIVEL = 1e18;

    /// @notice Contrato del token JOY.
    IJoyfeToken public immutable token;

    /// @notice Contrato de la whitelist.
    IJoyfeWhitelist public immutable whitelist;

    /// @notice Saldo en wei a partir del cual el ETH se manda al owner.
    uint256 public immutable umbralRetirada;

    // Jugadores por direccion
    mapping(address => Jugador) private jugadores;

    // Ids de los items que tiene cada jugador
    mapping(address => uint256[]) private inventarios;

    // Catalogo de items (el id es la posicion en el array)
    Item[] private catalogo;

    /// @notice Se emite cuando un jugador se registra.
    event JugadorRegistrado(address indexed jugador, string apodo);

    /// @notice Se emite cuando un jugador cambia ETH por JOY.
    event JoyComprado(
        address indexed jugador,
        uint256 ethPagado,
        uint256 joyRecibido
    );

    /// @notice Se emite al crear un item.
    event ItemCreado(uint256 indexed id, string nombre, uint256 precio);

    /// @notice Se emite al activar o desactivar un item.
    event ItemActualizado(uint256 indexed id, bool activo);

    /// @notice Se emite cuando un jugador compra un item.
    event ItemComprado(address indexed jugador, uint256 indexed id);

    /// @notice Se emite cuando el ETH se manda al owner.
    event FondosRetirados(address owner, uint256 cantidad);

    /// @notice Se emite cuando un jugador sube de nivel.
    event NivelSubido(address indexed jugador, uint256 nuevoNivel);

    /// @notice La direccion esta baneada.
    error JugadorBaneado(address jugador);

    /// @notice La direccion no esta en la whitelist.
    error JugadorNoPermitido(address jugador);

    /// @notice La direccion ya tiene perfil.
    error YaRegistrado(address jugador);

    /// @notice La direccion no tiene perfil.
    error NoRegistrado(address jugador);

    /// @notice El apodo esta vacio.
    error ApodoVacio();

    /// @notice No se ha mandado ETH.
    error SinEth();

    /// @notice El item no existe.
    error ItemNoExiste(uint256 id);

    /// @notice El item esta desactivado.
    error ItemNoActivo(uint256 id);

    /// @notice No queda stock del item.
    error SinStock(uint256 id);

    /// @notice El cobro de JOY ha fallado.
    error PagoFallido();

    /// @notice No se ha podido mandar el ETH al owner.
    error RetiradaFallida();

    /// @notice La direccion pasada no es un contrato.
    error NoEsContrato(address direccion);

    // Comprobamos que el jugador este registrado y no este baneado
    modifier soloJugadorRegistrado() {
        if (whitelist.isBanned(msg.sender)) {
            revert JugadorBaneado(msg.sender);
        }
        if (jugadores[msg.sender].registrado == false) {
            revert NoRegistrado(msg.sender);
        }
        _;
    }

    // Comprobamos que el item exista
    modifier itemExiste(uint256 _id) {
        if (_id >= catalogo.length) {
            revert ItemNoExiste(_id);
        }
        _;
    }

    /// @param _token Direccion de JoyfeToken.
    /// @param _whitelist Direccion de JoyfeWhitelist.
    /// @param _umbralRetirada Umbral en wei (en pruebas algo pequeno, en produccion 10 ETH).
    constructor(
        address _token,
        address _whitelist,
        uint256 _umbralRetirada
    ) Ownable(msg.sender) {
        if (_token.code.length == 0) {
            revert NoEsContrato(_token);
        }
        if (_whitelist.code.length == 0) {
            revert NoEsContrato(_whitelist);
        }

        token = IJoyfeToken(_token);
        whitelist = IJoyfeWhitelist(_whitelist);
        umbralRetirada = _umbralRetirada;
    }

    /// @notice Si alguien manda ETH directamente tambien se revisa el umbral.
    receive() external payable {
        _comprobarUmbral();
    }

    // ========== ADMINISTRACION (owner) ==========

    /// @notice Da de alta a un jugador en la whitelist.
    /// @param _jugador Direccion del jugador.
    function permitirJugador(address _jugador) external onlyOwner {
        whitelist.permitir(_jugador);
    }

    /// @notice Banea a un jugador en la whitelist.
    /// @param _jugador Direccion del jugador.
    function banearJugador(address _jugador) external onlyOwner {
        whitelist.banear(_jugador);
    }

    /// @notice Crea un item nuevo en el catalogo. Nace activo.
    /// @param _nombre Nombre del item.
    /// @param _precio Precio en unidades minimas de JOY.
    /// @param _stock Unidades disponibles.
    function crearItem(
        string calldata _nombre,
        uint256 _precio,
        uint256 _stock
    ) external onlyOwner {
        uint256 id = catalogo.length;

        catalogo.push(
            Item({nombre: _nombre, precio: _precio, stock: _stock, activo: true})
        );

        emit ItemCreado(id, _nombre, _precio);
    }

    /// @notice Activa o desactiva un item.
    /// @param _id Id del item.
    /// @param _activo true para activarlo, false para desactivarlo.
    function cambiarEstadoItem(
        uint256 _id,
        bool _activo
    ) external onlyOwner itemExiste(_id) {
        catalogo[_id].activo = _activo;

        emit ItemActualizado(_id, _activo);
    }

    // ========== JUGADORES ==========

    /// @notice El jugador se registra con un apodo.
    /// @dev Tiene que estar permitido en la whitelist y no estar baneado.
    /// @param _apodo Apodo del jugador.
    function registrarse(string calldata _apodo) external {
        if (whitelist.isBanned(msg.sender)) {
            revert JugadorBaneado(msg.sender);
        }
        if (whitelist.isAllowed(msg.sender) == false) {
            revert JugadorNoPermitido(msg.sender);
        }
        if (jugadores[msg.sender].registrado) {
            revert YaRegistrado(msg.sender);
        }
        if (bytes(_apodo).length == 0) {
            revert ApodoVacio();
        }

        jugadores[msg.sender] = Jugador({
            apodo: _apodo,
            fechaAlta: block.timestamp,
            itemsComprados: 0,
            nivel: 1,
            registrado: true
        });

        emit JugadorRegistrado(msg.sender, _apodo);
    }

    /// @notice Cambia ETH por JOY con el tipo de cambio fijo.
    /// @dev Despues de mintear se mira si hay que mandar el ETH al owner.
    function comprarJoy() external payable soloJugadorRegistrado {
        if (msg.value == 0) {
            revert SinEth();
        }

        // Los dos tienen 18 decimales, asi que basta con multiplicar
        uint256 cantidadJoy = msg.value * TIPO_CAMBIO;
        token.mintear(msg.sender, cantidadJoy);

        emit JoyComprado(msg.sender, msg.value, cantidadJoy);

        _comprobarUmbral();
    }

    /// @notice Compra un item pagando con JOY.
    /// @dev Antes hay que hacer approve en JoyfeToken a favor de este contrato.
    /// @param _id Id del item.
    function comprarItem(
        uint256 _id
    ) external soloJugadorRegistrado itemExiste(_id) {
        Item storage item = catalogo[_id];

        if (item.activo == false) {
            revert ItemNoActivo(_id);
        }
        if (item.stock == 0) {
            revert SinStock(_id);
        }

        item.stock--;
        jugadores[msg.sender].itemsComprados++;
        inventarios[msg.sender].push(_id);

        // Los JOY van del jugador al owner
        bool pagado = token.transferFrom(msg.sender, owner(), item.precio);
        if (pagado == false) {
            revert PagoFallido();
        }

        emit ItemComprado(msg.sender, _id);
    }

    /// @notice Funcionalidad libre: subir de nivel pagando PRECIO_NIVEL JOY.
    /// @dev Tambien necesita approve previo.
    function subirNivel() external soloJugadorRegistrado {
        jugadores[msg.sender].nivel++;

        bool pagado = token.transferFrom(msg.sender, owner(), PRECIO_NIVEL);
        if (pagado == false) {
            revert PagoFallido();
        }

        emit NivelSubido(msg.sender, jugadores[msg.sender].nivel);
    }

    // ========== CONSULTAS ==========

    /// @notice Devuelve el perfil de un jugador.
    /// @param _jugador Direccion del jugador.
    /// @return Struct con los datos del jugador.
    function verJugador(
        address _jugador
    ) external view returns (Jugador memory) {
        if (jugadores[_jugador].registrado == false) {
            revert NoRegistrado(_jugador);
        }
        return jugadores[_jugador];
    }

    /// @notice Devuelve los ids de los items que tiene un jugador.
    /// @param _jugador Direccion del jugador.
    /// @return Lista de ids (se repiten si compra el mismo item varias veces).
    function verInventario(
        address _jugador
    ) external view returns (uint256[] memory) {
        return inventarios[_jugador];
    }

    /// @notice Devuelve un item del catalogo.
    /// @param _id Id del item.
    /// @return Struct con los datos del item.
    function verItem(
        uint256 _id
    ) external view itemExiste(_id) returns (Item memory) {
        return catalogo[_id];
    }

    /// @notice Numero de items que hay en el catalogo.
    /// @return Total de items.
    function totalItems() external view returns (uint256) {
        return catalogo.length;
    }

    // ========== PRIVADAS ==========

    // Si el saldo llega al umbral mandamos todo el ETH al owner
    function _comprobarUmbral() private {
        uint256 saldo = address(this).balance;

        if (saldo >= umbralRetirada) {
            (bool enviado, ) = payable(owner()).call{value: saldo}("");
            if (enviado == false) {
                revert RetiradaFallida();
            }

            emit FondosRetirados(owner(), saldo);
        }
    }
}
