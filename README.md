# Smart Clothes — Bodega principal y traslados

Aplicación de escritorio para administrar el inventario de la bodega principal de Smart Clothes: prendas (pantalones, calzado y poleras), tiendas destino, órdenes de traslado con comprobante y registro de mermas. El caso aplica abstracción, encapsulamiento, herencia y polimorfismo, con arquitectura MVC y base de datos MySQL (XAMPP), con archivos JSON como alternativa.

## Ejecutar

**En Windows, la forma más fácil:**

1. Abre el **panel de control de XAMPP** y presiona **Start** en **MySQL** (Apache no es necesario).
2. Descarga el proyecto (botón verde *Code → Download ZIP*), descomprímelo y haz doble clic en `Abrir Smart Clothes.bat`.

La primera vez, el programa crea solo la base de datos `smartclothes` con sus tablas y copia los datos de ejemplo. Puedes ver las tablas en **phpMyAdmin**: en XAMPP presiona *Start* en Apache y entra a <http://localhost/phpmyadmin>.

También se puede instalar como paquete:

Requiere Python 3.10 o superior (con Tkinter, que viene incluido en el instalador de python.org). Desde la carpeta del repositorio:

```bash
python -m venv .venv
source .venv/bin/activate
python -m pip install -e .
smartclothes
```

En Windows: `.venv\Scripts\Activate.ps1`.

También funciona sin instalar: `python -m smartclothes` desde la carpeta `src`, o con `PYTHONPATH=src`.

## Base de datos

La configuración está en `data/config_bd.json`:

```json
{ "motor": "mysql", "host": "localhost", "puerto": 3306, "usuario": "root", "contrasena": "", "base": "smartclothes" }
```

Los valores por defecto son los de XAMPP (usuario `root` sin contraseña). Cambia `"motor"` a `"json"` para trabajar sin base de datos, con los archivos de la carpeta `data/`. El menú lateral indica dónde se están guardando los datos.

El modelo está normalizado hasta **Tercera Forma Normal (3FN)**. El script, el MER y la explicación de la normalización están en la carpeta [`script/`](script/):

| Archivo | Contenido |
| --- | --- |
| [`script/smartclothes.sql`](script/smartclothes.sql) | Crea la base `smartclothes` y sus 10 tablas. Se importa en phpMyAdmin (pestaña **Importar**); al abrirse, el programa carga los camiones y los datos de ejemplo. |
| [`script/MER_SmartClothes.png`](script/MER_SmartClothes.png) | Diagrama entidad-relación (también en PDF y en Mermaid `.mmd`). |
| [`script/MER_SmartClothes.md`](script/MER_SmartClothes.md) | Diccionario de datos y paso a paso de la normalización (1FN, 2FN, 3FN). |

| Tabla | Contenido |
| --- | --- |
| `productos` | Atributos comunes de la clase padre `Producto`. `tipo` indica la clase hija. |
| `pantalones`, `calzados`, `chaquetas` | Atributo especial de cada clase hija (corte, estilo, material). Relación 1 a 1 con `productos`. |
| `tiendas` | Tiendas destino. |
| `transportes` | Camiones de la empresa: capacidad y carga mínima. |
| `ordenes_traslado` | Encabezado de cada orden: folio, fecha, tienda, estado y camión. |
| `detalle_traslado` | SKU y cantidad de cada orden (clave primaria compuesta `folio` + `sku`). |
| `mermas` | Bajas por daño, pérdida o falla de fábrica. |
| `folios` | Último número usado de OT y ME. |

Si la base no existe, el programa la crea sola al abrirse (con `src/smartclothes/persistencia/esquema.sql`) y carga los datos de ejemplo. Si encuentra una base del modelo anterior, la pasa al modelo normalizado sin perder datos. Cada operación se guarda en una sola transacción: si algo falla, la base queda como estaba y el cambio se deshace también en pantalla. Si MySQL no está encendido, el programa avisa qué hacer.

```bash
python -m unittest discover -s tests -v
smartclothes-demo
```

`smartclothes-demo` recorre registro de prendas, una orden rechazada por stock, la cotización de los dos camiones, un camión pesado rechazado por carga mínima, la confirmación con comprobante, el cambio a Agotado y una merma, sin abrir ventanas.

## Pantallas

Menú lateral con seis módulos (también con **Ctrl + 1 … 6**):

- **Inicio:** indicadores que suben contando, prendas agotadas o con stock bajo (clic para reponer) y últimos documentos.
- **Productos:** buscador, filtros por tipo, línea o agotados, galería de tarjetas con foto, nombre, SKU y estado; al hacer clic en una prenda se abre su ficha para editarla o ingresar unidades.
- **Tiendas:** tabla y ficha para crear o editar.
- **Órdenes de traslado:** tres pasos (prendas → transporte → confirmar). Cada camión se muestra como tarjeta con su ocupación, y se sugiere el más conveniente.
- **Mermas y pérdidas:** formulario guiado con ficha de la prenda, motivo en botones y contador de caracteres.
- **Comprobantes:** listado filtrable y hoja con diseño de documento (logo, folio, datos de la tienda, tabla con fotos, total y firmas). El botón **Imprimir** abre la hoja con el cuadro de impresión, donde también se puede guardar como PDF. Al confirmar un traslado, un camión cruza la pantalla.

**Fotos:** en la ficha de la prenda, *Elegir imagen…* acepta JPG, PNG, GIF, WEBP o BMP. La foto se achica y se copia como PNG a `data/fotos`, así viaja con el proyecto. Para JPG se usa la librería Pillow, que `Abrir Smart Clothes.bat` instala sola la primera vez.

Los avisos aparecen en la esquina y se van solos; las acciones que no se pueden deshacer piden confirmación. Los colores y fuentes de toda la app están en `src/smartclothes/vista/tema.py`.

## Estados

```text
Producto:          DISPONIBLE ⇄ AGOTADO      (lo decide el stock, nunca el usuario)

Orden de traslado: BORRADOR → CONFIRMADA
                       └────→ ANULADA
```

Una orden se edita solo en Borrador. Confirmada es final: las prendas ya salieron de bodega.

## Reglas

1. Toda prenda tiene SKU, nombre, foto, stock, talla, color, **línea** (Dama, Hombre o Infantil) y estado. El pantalón agrega **corte** (Slim, Regular, Skinny, Ancho), el calzado agrega **estilo** (Deportivo, Casual, Formal), la chaqueta agrega **material** (Cuero sintético, Cuero, Mezclilla, Algodón, Poliéster, Lana) y la polera no agrega nada.
2. Cada tipo de prenda valida su propia tabla de tallas: polera y chaqueta XS–XXL, pantalón 36–50, calzado 35–46. La línea Infantil usa tallas de niño: polera, chaqueta y pantalón 2–16, calzado 20–34.
3. El SKU es único, en mayúsculas, con letras, números y guiones.
4. Una orden de traslado lleva fecha de despacho (no anterior a hoy), tienda destino y prendas elegidas por SKU con su cantidad.
5. No se agrega una cantidad mayor que el stock, contando lo ya reservado en otras órdenes en borrador. La prenda debe estar **Disponible**.
6. Al confirmar se vuelve a validar todo y se descuenta el stock de inmediato. Si una línea falla, no se descuenta ninguna.
7. Si el stock llega a cero, el estado cambia solo a **Agotado**. Un ingreso a bodega lo devuelve a **Disponible**.
8. Al confirmar se elige el **transporte**. Los camiones son propios de la bodega, así que no hay costo de despacho. El **camión 3/4 (liviano)** lleva hasta 300 prendas. El **camión pesado** lleva de 200 a 3.000 prendas; no sale con menos de 200 porque no conviene sacarlo casi vacío. La pantalla muestra cuánto se ocuparía cada uno y sugiere el más chico que alcanza. Si el camión elegido no sirve para la carga, la orden no se confirma y no se descuenta nada.
9. La confirmación emite un comprobante con folio único (`OT-000001`), fecha de despacho, tienda destino, cada prenda con SKU, foto, nombre, talla, color y cantidad, y el transporte con su ocupación.
10. Una merma pide SKU, cantidad, motivo (Daño, Pérdida, Falla de fábrica) y una observación de al menos 10 caracteres. Descuenta en el momento, puede agotar la prenda y emite un Registro de Merma con folio propio (`ME-000001`).
11. El stock y el estado **no se editan a mano**: solo cambian con `Producto.descontar()` y `Producto.reponer()`. Editar la ficha no toca el stock.
12. No se elimina una prenda con traslados o mermas, ni una tienda con órdenes.
13. Una operación inválida muestra el error y la aplicación sigue abierta.

## Pilares de POO

| Pilar | Dónde se ve |
| --- | --- |
| Abstracción | `Producto`, `SalidaBodega` y `Transporte` son clases abstractas (`abc`). No se instancian. |
| Encapsulamiento | Stock y estado sin setters. Cambian solo con `descontar()` y `reponer()`; el estado se recalcula en el método privado `__actualizar_estado()`. |
| Herencia | `Pantalon`, `Calzado`, `Polera` y `Chaqueta` especializan `Producto`. `OrdenTraslado` y `RegistroMerma` especializan `SalidaBodega`. `CamionLiviano` y `CamionPesado` especializan `Transporte`. |
| Polimorfismo | `OrdenTraslado.cotizar` llama a `transporte.planificar()` sin saber qué camión recibió: cada uno responde con su propia capacidad y carga mínima. `SmartClothes._aplicar_salida` recorre `lineas()` y `emitir_comprobante` llama a `comprobante()` sin saber si recibió un traslado o una merma. `detalle` y `tallas_validas()` cambian según la prenda. |
| Composición | Una `OrdenTraslado` contiene varios `DetalleTraslado`. |
| Polimorfismo en los datos | `SmartClothes` recibe un `Repositorio` (clase abstracta) y no sabe si es `RepositorioMySQL` o `RepositorioJSON`: ambos responden a `cargar_lista()` y `guardar()` a su manera. |

## Estructura

```text
src/smartclothes/modelo/          entidades, reglas y SmartClothes
src/smartclothes/persistencia/    repositorios MySQL y JSON, esquema.sql y configuración
src/smartclothes/controladores/   traducción de la interfaz al modelo
src/smartclothes/vista/           ventanas Tkinter y ttk
data/                             datos de ejemplo y fotos de las prendas
script/                           script SQL de la base de datos y MER normalizado
tests/                            reglas, persistencia y recorrido de pantallas
```

El modelo no importa Tkinter. Las pantallas no descuentan stock ni deciden estados.

## Documentación

- [Diagrama de clases](docs/diagrama-uml.md)
- [MER y normalización de la base de datos](script/MER_SmartClothes.md)
- [Guía del proyecto](docs/guia-proyecto.md)
