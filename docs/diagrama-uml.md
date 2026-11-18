# Diagrama de clases

```mermaid
classDiagram
    class Producto {
        <<abstract>>
        -sku
        -nombre
        -foto
        -stock
        -talla
        -color
        -linea
        -estado
        +tipo*
        +detalle*
        +tallas_validas()*
        +tallas_infantiles()*
        +tallas_para(linea)
        +actualizar_especifico(extra)*
        +opciones_extra()
        +validar_salida(cantidad)
        +descontar(cantidad)
        +reponer(cantidad)
        -__actualizar_estado()
    }
    class Pantalon {
        -corte
    }
    class Calzado {
        -estilo
    }
    class Polera
    class Chaqueta {
        -material
    }
    class EstadoProducto {
        <<enumeration>>
        DISPONIBLE
        AGOTADO
    }
    Producto <|-- Pantalon
    Producto <|-- Calzado
    Producto <|-- Polera
    Producto <|-- Chaqueta
    Producto --> EstadoProducto

    class SalidaBodega {
        <<abstract>>
        -folio
        -fecha
        +unidades
        +lineas()*
        +marcar_aplicada()*
        +comprobante(catalogo)
    }
    class OrdenTraslado {
        -tienda_codigo
        -estado
        +agregar(producto, cantidad)
        +quitar(sku)
        +anular()
        +cotizar(transporte) PlanDespacho
    }
    class RegistroMerma {
        -sku
        -cantidad
        -motivo
        -observacion
    }
    class DetalleTraslado {
        -sku
        -nombre
        -foto
        -talla
        -color
        -cantidad
    }
    class EstadoOrden {
        <<enumeration>>
        BORRADOR
        CONFIRMADA
        ANULADA
    }
    class MotivoMerma {
        <<enumeration>>
        DANO
        PERDIDA
        FALLA_FABRICA
    }
    SalidaBodega <|-- OrdenTraslado
    SalidaBodega <|-- RegistroMerma
    OrdenTraslado *-- DetalleTraslado
    OrdenTraslado --> EstadoOrden
    OrdenTraslado --> Tienda
    RegistroMerma --> MotivoMerma
    DetalleTraslado ..> Producto : copia datos

    class Transporte {
        <<abstract>>
        +nombre*
        +capacidad*
        +carga_minima
        +motivo_rechazo(unidades)
        +planificar(unidades) PlanDespacho
    }
    class CamionLiviano {
        capacidad = 300
    }
    class CamionPesado {
        capacidad = 3000
        carga_minima = 200
    }
    class PlanDespacho {
        transporte
        unidades
        capacidad
        ocupacion
    }
    Transporte <|-- CamionLiviano
    Transporte <|-- CamionPesado
    Transporte ..> PlanDespacho : crea
    OrdenTraslado --> PlanDespacho : despacho

    class Tienda {
        -codigo
        -nombre
        -direccion
    }

    class SmartClothes {
        +registrar_producto()
        +ingresar_stock(sku, cantidad)
        +crear_orden(tienda, fecha)
        +agregar_a_orden(folio, sku, cantidad)
        +cotizar_despachos(folio)
        +transporte_sugerido(folio)
        +confirmar_orden(folio, transporte)
        +registrar_merma(sku, cantidad, motivo, obs)
        +emitir_comprobante(folio)
        -_aplicar_salida(salida)
    }
    class Repositorio {
        <<abstract>>
        +descripcion*
        +cargar_lista(nombre)*
        +cargar_objeto(nombre)*
        +guardar(nombre, datos)*
        +guardar_todo(colecciones)
    }
    class RepositorioJSON
    class RepositorioMySQL {
        -conexion
        +guardar_todo(colecciones)
    }
    Repositorio <|-- RepositorioJSON
    Repositorio <|-- RepositorioMySQL
    class Controlador
    class Aplicacion
    SmartClothes o-- Producto
    SmartClothes o-- Tienda
    SmartClothes o-- OrdenTraslado
    SmartClothes o-- RegistroMerma
    SmartClothes --> Repositorio
    Controlador --> SmartClothes
    Aplicacion --> Controlador
```

`SmartClothes.confirmar_orden` recibe cualquier `Transporte` y la orden llama a `planificar()`. Cada camión responde con su propia capacidad y carga mínima. Agregar un furgón, por ejemplo, es crear `class Furgon(Transporte)` y sumarlo a `TRANSPORTES`, sin modificar `OrdenTraslado` ni `SmartClothes`.

`SmartClothes._aplicar_salida` recibe cualquier `SalidaBodega`: recorre `lineas()`, valida y descuenta con `Producto.descontar()`, y luego llama a `marcar_aplicada()`. No tiene una rama para traslados y otra para mermas. Para sumar un nuevo tipo de salida (por ejemplo, una devolución a proveedor) basta con crear otra subclase.

`SmartClothes` guarda y carga a través de la clase abstracta `Repositorio`. `RepositorioMySQL` reparte los datos en las tablas de la base `smartclothes` (XAMPP) y guarda todo en una sola transacción; `RepositorioJSON` usa archivos. La función `crear_repositorio()` elige cuál usar según `data/config_bd.json`, y el resto del programa no cambia.
