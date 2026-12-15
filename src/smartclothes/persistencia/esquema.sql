-- =============================================================
-- Smart Clothes — Base de datos de la bodega principal (MySQL / MariaDB)
-- Modelo normalizado hasta Tercera Forma Normal (3FN).
--
-- El programa crea todo esto solo la primera vez que se conecta.
-- El script completo con datos de ejemplo está en script/smartclothes.sql.
-- =============================================================

CREATE DATABASE IF NOT EXISTS smartclothes CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE smartclothes;

-- Tiendas que reciben los traslados.
CREATE TABLE IF NOT EXISTS tiendas (
    codigo      VARCHAR(20)  NOT NULL,
    nombre      VARCHAR(100) NOT NULL,
    direccion   VARCHAR(200) NOT NULL,
    posicion    INT          NOT NULL DEFAULT 0,
    PRIMARY KEY (codigo)
) ENGINE=InnoDB;

-- Clase padre Producto: datos que tienen todas las prendas.
-- El estado (Disponible / Agotado) no se guarda porque se calcula a partir del stock.
CREATE TABLE IF NOT EXISTS productos (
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

-- Clases hijas: cada una guarda solo su atributo especial (relación 1 a 1 con productos).
-- La Polera no tiene atributo especial, por eso no necesita tabla propia.
CREATE TABLE IF NOT EXISTS pantalones (
    sku         VARCHAR(30)  NOT NULL,
    corte       ENUM('Slim', 'Regular', 'Skinny', 'Ancho') NOT NULL,
    PRIMARY KEY (sku),
    CONSTRAINT fk_pantalon_producto FOREIGN KEY (sku) REFERENCES productos (sku) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS calzados (
    sku         VARCHAR(30)  NOT NULL,
    estilo      ENUM('Deportivo', 'Casual', 'Formal') NOT NULL,
    PRIMARY KEY (sku),
    CONSTRAINT fk_calzado_producto FOREIGN KEY (sku) REFERENCES productos (sku) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS chaquetas (
    sku         VARCHAR(30)  NOT NULL,
    material    ENUM('Cuero sintético', 'Cuero', 'Mezclilla', 'Algodón', 'Poliéster', 'Lana') NOT NULL,
    PRIMARY KEY (sku),
    CONSTRAINT fk_chaqueta_producto FOREIGN KEY (sku) REFERENCES productos (sku) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Camiones de la empresa (clases CamionLiviano y CamionPesado).
CREATE TABLE IF NOT EXISTS transportes (
    clave        VARCHAR(20)  NOT NULL,
    nombre       VARCHAR(60)  NOT NULL,
    capacidad    INT UNSIGNED NOT NULL,
    carga_minima INT UNSIGNED NOT NULL DEFAULT 1,
    PRIMARY KEY (clave)
) ENGINE=InnoDB;

INSERT INTO transportes (clave, nombre, capacidad, carga_minima) VALUES
    ('liviano', 'Camión 3/4 (liviano)', 300, 1),
    ('pesado', 'Camión pesado', 3000, 200)
ON DUPLICATE KEY UPDATE nombre = VALUES(nombre), capacidad = VALUES(capacidad), carga_minima = VALUES(carga_minima);

-- Encabezado de cada Orden de Traslado. El camión se asigna al confirmar.
-- Las unidades despachadas no se guardan: son la suma de detalle_traslado.cantidad.
CREATE TABLE IF NOT EXISTS ordenes_traslado (
    folio            VARCHAR(20) NOT NULL,
    fecha_despacho   DATE        NOT NULL,
    tienda_codigo    VARCHAR(20) NOT NULL,
    estado           ENUM('BORRADOR', 'CONFIRMADA', 'ANULADA') NOT NULL,
    transporte_clave VARCHAR(20) NULL,
    PRIMARY KEY (folio),
    CONSTRAINT fk_orden_tienda FOREIGN KEY (tienda_codigo) REFERENCES tiendas (codigo),
    CONSTRAINT fk_orden_transporte FOREIGN KEY (transporte_clave) REFERENCES transportes (clave)
) ENGINE=InnoDB;

-- Productos de cada orden (relación muchos a muchos entre órdenes y productos).
-- Nombre, talla y color se obtienen de productos con un JOIN: no se repiten aquí.
CREATE TABLE IF NOT EXISTS detalle_traslado (
    folio       VARCHAR(20)  NOT NULL,
    sku         VARCHAR(30)  NOT NULL,
    cantidad    INT UNSIGNED NOT NULL,
    posicion    INT          NOT NULL DEFAULT 0,
    PRIMARY KEY (folio, sku),
    CONSTRAINT fk_detalle_orden FOREIGN KEY (folio) REFERENCES ordenes_traslado (folio) ON DELETE CASCADE,
    CONSTRAINT fk_detalle_producto FOREIGN KEY (sku) REFERENCES productos (sku)
) ENGINE=InnoDB;

-- Bajas por daño, pérdida o falla de fábrica.
CREATE TABLE IF NOT EXISTS mermas (
    folio       VARCHAR(20)  NOT NULL,
    fecha       DATE         NOT NULL,
    sku         VARCHAR(30)  NOT NULL,
    cantidad    INT UNSIGNED NOT NULL,
    motivo      ENUM('DANO', 'PERDIDA', 'FALLA_FABRICA') NOT NULL,
    observacion VARCHAR(500) NOT NULL,
    PRIMARY KEY (folio),
    CONSTRAINT fk_merma_producto FOREIGN KEY (sku) REFERENCES productos (sku)
) ENGINE=InnoDB;

-- Último número usado por cada tipo de folio (OT = traslados, ME = mermas).
CREATE TABLE IF NOT EXISTS folios (
    prefijo     VARCHAR(5)   NOT NULL,
    ultimo      INT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (prefijo)
) ENGINE=InnoDB;
