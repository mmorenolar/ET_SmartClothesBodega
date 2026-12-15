DROP DATABASE IF EXISTS smartclothes;
CREATE DATABASE smartclothes CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

USE smartclothes;

CREATE TABLE tiendas (
    codigo      VARCHAR(20)  NOT NULL,
    nombre      VARCHAR(100) NOT NULL,
    direccion   VARCHAR(200) NOT NULL,
    posicion    INT          NOT NULL DEFAULT 0,
    PRIMARY KEY (codigo)
) ENGINE=InnoDB;

CREATE TABLE productos (
    sku         VARCHAR(30)  NOT NULL,
    tipo        ENUM('polera', 'pantalon', 'calzado', 'chaqueta') NOT NULL,
    nombre      VARCHAR(100) NOT NULL,
    foto        VARCHAR(255) NOT NULL,
    stock       INT UNSIGNED NOT NULL DEFAULT 0,
    talla       VARCHAR(10)  NOT NULL,
    color       VARCHAR(40)  NOT NULL,
    linea       ENUM('Dama', 'Hombre', 'Infantil') NOT NULL,
    posicion    INT          NOT NULL DEFAULT 0,
    PRIMARY KEY (sku)
) ENGINE=InnoDB;

CREATE TABLE pantalones (
    sku         VARCHAR(30)  NOT NULL,
    corte       ENUM('Slim', 'Regular', 'Skinny', 'Ancho') NOT NULL,
    PRIMARY KEY (sku),
    CONSTRAINT fk_pantalon_producto FOREIGN KEY (sku) REFERENCES productos (sku) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE calzados (
    sku         VARCHAR(30)  NOT NULL,
    estilo      ENUM('Deportivo', 'Casual', 'Formal') NOT NULL,
    PRIMARY KEY (sku),
    CONSTRAINT fk_calzado_producto FOREIGN KEY (sku) REFERENCES productos (sku) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE chaquetas (
    sku         VARCHAR(30)  NOT NULL,
    material    ENUM('Cuero sintético', 'Cuero', 'Mezclilla', 'Algodón', 'Poliéster', 'Lana') NOT NULL,
    PRIMARY KEY (sku),
    CONSTRAINT fk_chaqueta_producto FOREIGN KEY (sku) REFERENCES productos (sku) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE transportes (
    clave        VARCHAR(20)  NOT NULL,
    nombre       VARCHAR(60)  NOT NULL,
    capacidad    INT UNSIGNED NOT NULL,
    carga_minima INT UNSIGNED NOT NULL DEFAULT 1,
    PRIMARY KEY (clave)
) ENGINE=InnoDB;

CREATE TABLE ordenes_traslado (
    folio            VARCHAR(20) NOT NULL,
    fecha_despacho   DATE        NOT NULL,
    tienda_codigo    VARCHAR(20) NOT NULL,
    estado           ENUM('BORRADOR', 'CONFIRMADA', 'ANULADA') NOT NULL,
    transporte_clave VARCHAR(20) NULL,
    PRIMARY KEY (folio),
    CONSTRAINT fk_orden_tienda FOREIGN KEY (tienda_codigo) REFERENCES tiendas (codigo),
    CONSTRAINT fk_orden_transporte FOREIGN KEY (transporte_clave) REFERENCES transportes (clave)
) ENGINE=InnoDB;

CREATE TABLE detalle_traslado (
    folio       VARCHAR(20)  NOT NULL,
    sku         VARCHAR(30)  NOT NULL,
    cantidad    INT UNSIGNED NOT NULL,
    posicion    INT          NOT NULL DEFAULT 0,
    PRIMARY KEY (folio, sku),
    CONSTRAINT fk_detalle_orden FOREIGN KEY (folio) REFERENCES ordenes_traslado (folio) ON DELETE CASCADE,
    CONSTRAINT fk_detalle_producto FOREIGN KEY (sku) REFERENCES productos (sku)
) ENGINE=InnoDB;

CREATE TABLE mermas (
    folio       VARCHAR(20)  NOT NULL,
    fecha       DATE         NOT NULL,
    sku         VARCHAR(30)  NOT NULL,
    cantidad    INT UNSIGNED NOT NULL,
    motivo      ENUM('DANO', 'PERDIDA', 'FALLA_FABRICA') NOT NULL,
    observacion VARCHAR(500) NOT NULL,
    PRIMARY KEY (folio),
    CONSTRAINT fk_merma_producto FOREIGN KEY (sku) REFERENCES productos (sku)
) ENGINE=InnoDB;

CREATE TABLE folios (
    prefijo     VARCHAR(5)   NOT NULL,
    ultimo      INT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (prefijo)
) ENGINE=InnoDB;

INSERT INTO transportes (clave, nombre, capacidad, carga_minima) VALUES
    ('liviano', 'Camión 3/4 (liviano)', 300, 1),
    ('pesado', 'Camión pesado', 3000, 200);

INSERT INTO tiendas (codigo, nombre, direccion, posicion) VALUES
    ('T-CENTRO', 'Smart Clothes Centro', 'Ahumada 120, Santiago', 0),
    ('T-PROVI', 'Smart Clothes Providencia', 'Av. Providencia 2150, Providencia', 1),
    ('T-MAIPU', 'Smart Clothes Maipú', 'Av. Pajaritos 1800, Maipú', 2);

INSERT INTO productos (sku, tipo, nombre, foto, stock, talla, color, linea, posicion) VALUES
    ('POL-BAS-BL-M', 'polera', 'Polera Básica', 'fotos/polera-basica-blanca-dama.png', 420, 'M', 'Blanco', 'Dama', 0),
    ('POL-BAS-NE-L', 'polera', 'Polera Básica', 'fotos/polera-basica-negra-hombre.png', 310, 'L', 'Negro', 'Hombre', 1),
    ('POL-EST-RO-8', 'polera', 'Polera Estampada', 'fotos/polera-estampada-roja-infantil.png', 0, '8', 'Rojo', 'Infantil', 2),
    ('PAN-REG-AZ-40', 'pantalon', 'Jeans Regular', 'fotos/jeans-regular-azul-dama.png', 180, '40', 'Azul', 'Dama', 3),
    ('PAN-REG-BE-42', 'pantalon', 'Chino Regular', 'fotos/chino-regular-beige-hombre.png', 95, '42', 'Beige', 'Hombre', 4),
    ('PAN-ANC-NE-38', 'pantalon', 'Pantalón Ancho', 'fotos/pantalon-ancho-negro-dama.png', 12, '38', 'Negro', 'Dama', 5),
    ('CAL-DEP-BL-41', 'calzado', 'Zapatilla Runner', 'fotos/zapatilla-runner-blanca-hombre.png', 140, '41', 'Blanco', 'Hombre', 6),
    ('CAL-CAS-CA-30', 'calzado', 'Zapatilla Urbana', 'fotos/zapatilla-urbana-cafe-infantil.png', 60, '30', 'Café', 'Infantil', 7),
    ('CAL-FOR-NE-42', 'calzado', 'Zapato Oxford', 'fotos/zapato-oxford-negro-hombre.png', 8, '42', 'Negro', 'Hombre', 8),
    ('CHA-CUE-BU-M', 'chaqueta', 'Chaqueta Cuero Sintético', 'fotos/chaqueta-cuero-sintetico-burdeo-dama.png', 20, 'M', 'Burdeo', 'Dama', 9),
    ('CHA-MIL-NE-S', 'chaqueta', 'Chaqueta Militar', 'fotos/chaqueta-militar-negra-dama.png', 15, 'S', 'Negro', 'Dama', 10),
    ('POL-BOT-NE-S', 'polera', 'Polera Escote Bote', 'fotos/polera-escote-bote-negra-dama.png', 30, 'S', 'Negro', 'Dama', 11),
    ('POL-RIN-CR-L', 'polera', 'Polera Ringer', 'fotos/polera-ringer-crudo-hombre.png', 25, 'L', 'Crudo', 'Hombre', 12),
    ('POL-LIS-RS-6', 'polera', 'Camiseta Lisa', 'fotos/camiseta-lisa-rosada-infantil.png', 35, '6', 'Rosado', 'Infantil', 13);

INSERT INTO pantalones (sku, corte) VALUES
    ('PAN-REG-AZ-40', 'Regular'),
    ('PAN-REG-BE-42', 'Regular'),
    ('PAN-ANC-NE-38', 'Ancho');

INSERT INTO calzados (sku, estilo) VALUES
    ('CAL-DEP-BL-41', 'Deportivo'),
    ('CAL-CAS-CA-30', 'Casual'),
    ('CAL-FOR-NE-42', 'Formal');

INSERT INTO chaquetas (sku, material) VALUES
    ('CHA-CUE-BU-M', 'Cuero sintético'),
    ('CHA-MIL-NE-S', 'Lana');

INSERT INTO folios (prefijo, ultimo) VALUES
    ('OT', 0),
    ('ME', 0);
