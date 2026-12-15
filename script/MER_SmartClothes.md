# Smart Clothes — Modelo Entidad-Relación

Base de datos `smartclothes` (MySQL / MariaDB, probada en XAMPP). El script que crea sus tablas es [`smartclothes.sql`](smartclothes.sql). Al abrirse, el programa carga los camiones y los datos de ejemplo.

![MER Smart Clothes](MER_SmartClothes.png)

## Entidades y relaciones

| Relación | Cardinalidad | Cómo se implementa |
| --- | --- | --- |
| Una tienda recibe muchas órdenes de traslado | 1 : N | `ordenes_traslado.tienda_codigo` → `tiendas.codigo` |
| Un camión despacha muchas órdenes (la orden en borrador aún no tiene camión) | 0..1 : N | `ordenes_traslado.transporte_clave` → `transportes.clave` (acepta NULL) |
| Una orden contiene muchos productos y un producto está en muchas órdenes | N : M | Tabla intermedia `detalle_traslado`, clave primaria compuesta (`folio`, `sku`) |
| Un producto tiene muchas mermas | 1 : N | `mermas.sku` → `productos.sku` |
| Un producto es un pantalón, un calzado o una chaqueta (herencia) | 1 : 0..1 | `pantalones.sku`, `calzados.sku` y `chaquetas.sku` son clave primaria y foránea a la vez |

`folios` no se relaciona con otras tablas: guarda el último número usado de cada tipo de documento (OT = orden de traslado, ME = merma).

## Diccionario de datos

| Tabla | Clave primaria | Claves foráneas | Atributos |
| --- | --- | --- | --- |
| `tiendas` | `codigo` | — | nombre, direccion, posicion |
| `productos` | `sku` | — | tipo, nombre, foto, stock, talla, color, linea, posicion |
| `pantalones` | `sku` | `sku` → productos | corte |
| `calzados` | `sku` | `sku` → productos | estilo |
| `chaquetas` | `sku` | `sku` → productos | material |
| `transportes` | `clave` | — | nombre, capacidad, carga_minima |
| `ordenes_traslado` | `folio` | `tienda_codigo` → tiendas, `transporte_clave` → transportes | fecha_despacho, estado |
| `detalle_traslado` | (`folio`, `sku`) | `folio` → ordenes_traslado, `sku` → productos | cantidad, posicion |
| `mermas` | `folio` | `sku` → productos | fecha, cantidad, motivo, observacion |
| `folios` | `prefijo` | — | ultimo |

`posicion` guarda el orden en que se muestran los registros en pantalla.

Reglas que protege la base:

- `stock` y `cantidad` son `INT UNSIGNED`: MySQL rechaza números negativos.
- `linea`, `estado`, `motivo`, `corte`, `estilo` y `material` son `ENUM`: solo aceptan los valores permitidos.
- No se puede borrar una tienda con órdenes ni un producto con traslados o mermas (claves foráneas sin `ON DELETE CASCADE`).
- Si se borra una orden, se borra su detalle (`ON DELETE CASCADE`). Si se borra un producto, se borra su fila en la tabla hija.

## Normalización

Se parte de una sola tabla con todo lo que aparece en una orden de traslado impresa:

`ORDEN (folio, fecha, tienda_codigo, tienda_nombre, tienda_direccion, estado, camion, camion_capacidad, [sku, nombre, tipo, talla, color, linea, stock, corte, estilo, material, cantidad]...)`

### Primera Forma Normal (1FN): sin grupos repetidos

Una orden tiene varias prendas, que forman un grupo repetido. Se separan en filas propias y cada fila se identifica por `folio` + `sku`:

- `ORDEN (folio, fecha, tienda_codigo, tienda_nombre, tienda_direccion, estado, camion, camion_capacidad)`
- `LINEA_ORDEN (folio, sku, nombre, tipo, talla, color, linea, stock, corte, estilo, material, cantidad)`

Todos los atributos son atómicos: un solo valor por celda.

### Segunda Forma Normal (2FN): sin dependencias parciales

En `LINEA_ORDEN` la clave es compuesta (`folio`, `sku`), pero `nombre`, `tipo`, `talla`, `color`, `linea`, `stock`, `corte`, `estilo` y `material` dependen **solo de `sku`**. Esos atributos se mueven a `PRODUCTOS`, y en el detalle queda solo lo que depende de la clave completa:

- `DETALLE_TRASLADO (folio, sku, cantidad)`
- `PRODUCTOS (sku, tipo, nombre, foto, stock, talla, color, linea, corte, estilo, material)`

La merma (`MERMAS`) tiene clave simple (`folio`), así que ya cumple 2FN. Por el mismo motivo guarda solo el `sku`, sin repetir el nombre, la talla ni el color.

### Tercera Forma Normal (3FN): sin dependencias transitivas

- **Tienda:** en `ORDEN`, `tienda_nombre` y `tienda_direccion` dependen de `tienda_codigo`, no del folio. Se separan en `TIENDAS (codigo, nombre, direccion)` y la orden guarda solo `tienda_codigo` (FK).
- **Camión:** `camion_capacidad` y `carga_minima` dependen del camión, no de la orden. Se separan en `TRANSPORTES (clave, nombre, capacidad, carga_minima)` y la orden guarda solo `transporte_clave` (FK).
- **Datos que se calculan:** las unidades despachadas son la suma de `detalle_traslado.cantidad`, y el estado del producto (Disponible / Agotado) depende del `stock`. No se guardan, para no tener el mismo dato dos veces. Se calculan al leer.
- **Herencia:** `corte` solo tiene sentido si `tipo = 'pantalon'`, `estilo` si es calzado y `material` si es chaqueta. Cada atributo especial va a la tabla de su clase hija (`PANTALONES`, `CALZADOS`, `CHAQUETAS`), con el mismo `sku` como clave. Así `PRODUCTOS` no tiene columnas que quedan vacías según el tipo. La polera no tiene atributo especial y no necesita tabla.

Con esto, en cada tabla todos los atributos dependen de la clave, de toda la clave y solo de la clave.

## Relación con las clases del programa (POO)

| Clase | Tabla |
| --- | --- |
| `Producto` (abstracta) | `productos` |
| `Pantalon`, `Calzado`, `Chaqueta`, `Polera` | `pantalones`, `calzados`, `chaquetas` (la polera queda solo en `productos`) |
| `Tienda` | `tiendas` |
| `CamionLiviano`, `CamionPesado` | `transportes` (filas `liviano` y `pesado`) |
| `OrdenTraslado` / `DetalleTraslado` | `ordenes_traslado` / `detalle_traslado` |
| `RegistroMerma` | `mermas` |

La clase `RepositorioMySQL` (`src/smartclothes/persistencia/repositorio_mysql.py`) traduce los objetos a estas tablas y las une con `JOIN` al leerlas.
