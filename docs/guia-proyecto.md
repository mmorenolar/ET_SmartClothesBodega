# Guía del proyecto Smart Clothes

## Objetivo

Modelar la bodega principal de Smart Clothes con clases, encapsulamiento, abstracción, herencia, polimorfismo y composición. Las reglas viven en el modelo. Tkinter solo presenta datos y envía acciones al controlador. JSON guarda y recupera el estado.

## Recorrido sugerido para la presentación

1. **Negocio.** Mostrar las tres prendas y su atributo especial: corte del pantalón, estilo del calzado y la polera sin extras. Dibujar `BORRADOR → CONFIRMADA` y la salida a `ANULADA`.
2. **Herencia y abstracción.** Abrir `modelo/producto.py`. `Producto` es abstracta; `Pantalon`, `Calzado` y `Polera` implementan `tipo`, `detalle` y `tallas_validas()`.
3. **Encapsulamiento.** Intentar `producto.stock = 5` en la consola: lanza `AttributeError`. El stock solo cambia con `descontar()` o `reponer()`, y el estado lo fija el método privado `__actualizar_estado()`.
4. **Traslado.** Crear una orden, pedir más unidades que el stock (el error sale del modelo, no de la ventana), confirmar y ver el comprobante con folio.
5. **Agotado.** Trasladar todo el stock de una polera: su estado pasa a Agotado y ya no se puede agregar a otra orden. Ingresar unidades la devuelve a Disponible.
6. **Merma.** Registrar una baja con motivo y observación. El stock baja de inmediato y se emite el Registro de Merma.
7. **Polimorfismo.** Mostrar `SmartClothes._aplicar_salida` y `emitir_comprobante`: tratan igual a `OrdenTraslado` y `RegistroMerma` porque ambas cumplen el contrato `SalidaBodega`.
8. **MVC y JSON.** Seguir un clic desde la vista hasta `Controlador`, `SmartClothes` y `RepositorioJSON`. Cerrar y volver a abrir: el stock no se descuenta otra vez y los folios siguen la numeración.

## Qué mirar en la evaluación

| Criterio | Dónde comprobarlo |
| --- | --- |
| Cuatro pilares | `Producto` y `SalidaBodega` con sus subclases; `SmartClothes._aplicar_salida` |
| Reglas de negocio | `tests/test_smartclothes.py` |
| Tkinter y ttk | `src/smartclothes/vista/`, menú Módulos y `Treeview` con fotos |
| MVC | modelo sin Tkinter; vistas sin descontar stock (lo verifica una prueba) |
| JSON | carpeta `data/` y la prueba de recarga |
| Validaciones | `modelo/validacion.py`, controlador y errores del modelo |

## Preguntas que pueden hacer

- ¿Por qué el stock y el estado no tienen setter? Porque el caso exige que solo cambien mediante métodos encapsulados del backend.
- ¿Qué archivo hay que tocar para agregar un tipo de prenda? Solo `producto.py`: una subclase nueva y su entrada en `TIPOS_PRODUCTO` y `CLAVES_PRODUCTO`. Así se agregó `Chaqueta`: el sistema, el controlador y las pantallas la reconocen solos, porque le preguntan a cada clase su atributo especial con `opciones_extra()`.
- ¿De dónde saca el comprobante el nombre, la talla y el color? En la base de datos, `detalle_traslado` guarda solo el SKU y la cantidad (3FN) y esos datos se obtienen de `productos` con un JOIN. Así no se repite información.
- ¿Cuándo se descuenta el stock de un traslado? Al confirmar, no al agregar. Mientras está en borrador queda reservado para que dos órdenes no prometan las mismas unidades.
- ¿Cómo se conectó la base de datos sin reescribir el programa? Toda la lectura y escritura ya estaba en un repositorio. Se creó la clase abstracta `Repositorio` y una segunda implementación, `RepositorioMySQL`, con los mismos métodos que `RepositorioJSON`. `SmartClothes`, el controlador y las pantallas no cambiaron.
- ¿Cómo se guarda la herencia en la base? La tabla `productos` tiene los atributos comunes de la clase padre y la columna `tipo` indica la clase hija. `pantalones`, `calzados` y `chaquetas` guardan solo su atributo especial, con el mismo `sku` como clave primaria y foránea (relación 1 a 1). La polera no tiene atributo especial, así que no necesita tabla.
- ¿Por qué no se guarda el estado (Disponible/Agotado)? Porque depende del stock: guardarlo repetiría información. El programa lo calcula al leer.
- ¿Dónde están el script y el MER? En la carpeta `script/`: `smartclothes.sql`, `MER_SmartClothes.png` y `MER_SmartClothes.md` con la normalización.
