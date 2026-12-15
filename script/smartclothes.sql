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
