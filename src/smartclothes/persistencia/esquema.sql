-- =============================================================
-- Smart Clothes — Base de datos de la bodega principal (MySQL / MariaDB)
--
-- El programa crea todo esto solo la primera vez que se conecta.
-- También se puede importar a mano en phpMyAdmin (pestaña Importar).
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

-- Prendas de la bodega. Una sola tabla para la clase padre Producto y sus hijas:
-- la columna "tipo" indica la clase (pantalon, calzado, polera, chaqueta) y cada
-- atributo especial queda en su columna (vacía para las prendas que no lo usan).
CREATE TABLE IF NOT EXISTS productos (
    sku         VARCHAR(30)  NOT NULL,
    tipo        VARCHAR(20)  NOT NULL,
    nombre      VARCHAR(100) NOT NULL,
    foto        VARCHAR(255) NOT NULL,
    stock       INT UNSIGNED NOT NULL DEFAULT 0,
    talla       VARCHAR(10)  NOT NULL,
    color       VARCHAR(40)  NOT NULL,
    linea       ENUM('Dama', 'Hombre', 'Infantil') NOT NULL,
    estado      ENUM('DISPONIBLE', 'AGOTADO') NOT NULL,
    corte       VARCHAR(20)  NULL,   -- solo Pantalón
    estilo      VARCHAR(20)  NULL,   -- solo Calzado
    material    VARCHAR(30)  NULL,   -- solo Chaqueta
    posicion    INT          NOT NULL DEFAULT 0,
    PRIMARY KEY (sku)
) ENGINE=InnoDB;

-- Encabezado de cada Orden de Traslado. El despacho queda guardado al confirmar.
CREATE TABLE IF NOT EXISTS ordenes_traslado (
    folio                VARCHAR(20) NOT NULL,
    fecha_despacho       DATE        NOT NULL,
    tienda_codigo        VARCHAR(20) NOT NULL,
    estado               ENUM('BORRADOR', 'CONFIRMADA', 'ANULADA') NOT NULL,
    transporte           VARCHAR(20)  NULL,
    transporte_nombre    VARCHAR(60)  NULL,
    unidades_despachadas INT UNSIGNED NULL,
    capacidad_camion     INT UNSIGNED NULL,
    PRIMARY KEY (folio),
    CONSTRAINT fk_orden_tienda FOREIGN KEY (tienda_codigo) REFERENCES tiendas (codigo)
) ENGINE=InnoDB;

-- Líneas de cada orden. Copian los datos de la prenda al momento de agregarla,
-- así el comprobante no cambia si después se edita la ficha.
CREATE TABLE IF NOT EXISTS detalle_traslado (
    id          INT          NOT NULL AUTO_INCREMENT,
    folio       VARCHAR(20)  NOT NULL,
    sku         VARCHAR(30)  NOT NULL,
    nombre      VARCHAR(100) NOT NULL,
    foto        VARCHAR(255) NOT NULL,
    talla       VARCHAR(10)  NOT NULL,
    color       VARCHAR(40)  NOT NULL,
    cantidad    INT UNSIGNED NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_detalle_orden FOREIGN KEY (folio) REFERENCES ordenes_traslado (folio) ON DELETE CASCADE,
    CONSTRAINT fk_detalle_producto FOREIGN KEY (sku) REFERENCES productos (sku)
) ENGINE=InnoDB;

-- Bajas por daño, pérdida o falla de fábrica.
CREATE TABLE IF NOT EXISTS mermas (
    folio       VARCHAR(20)  NOT NULL,
    fecha       DATE         NOT NULL,
    sku         VARCHAR(30)  NOT NULL,
    nombre      VARCHAR(100) NOT NULL,
    talla       VARCHAR(10)  NOT NULL,
    color       VARCHAR(40)  NOT NULL,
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
