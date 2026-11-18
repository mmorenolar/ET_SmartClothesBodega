"""Guarda los datos en una base MySQL (por ejemplo, la de XAMPP).

Responde a los mismos métodos que RepositorioJSON, así SmartClothes no cambia.
Por dentro reparte cada colección en tablas relacionales (ver esquema.sql).
"""

from datetime import date, datetime
from pathlib import Path

from smartclothes.modelo.errores import PersistenciaError
from smartclothes.persistencia.repositorio import Repositorio

ESQUEMA = Path(__file__).with_name("esquema.sql")
FORMATO_FECHA = "%d-%m-%Y"
ATRIBUTOS_ESPECIALES = ("corte", "estilo", "material")


def _a_fecha(texto: str) -> date:
    return datetime.strptime(texto, FORMATO_FECHA).date()


def _a_texto(fecha: date) -> str:
    return fecha.strftime(FORMATO_FECHA)


class RepositorioMySQL(Repositorio):
    def __init__(self, host: str = "localhost", puerto: int = 3306, usuario: str = "root", contrasena: str = "",
                 base: str = "smartclothes", datos_iniciales: str | Path | None = None):
        super().__init__()
        try:
            import pymysql
        except ImportError as error:
            raise PersistenciaError(
                "Falta la librería PyMySQL para conectarse a MySQL.\n"
                "Instálala con: python -m pip install pymysql\n"
                "(el archivo 'Abrir Smart Clothes.bat' la instala solo)."
            ) from error
        self._pymysql = pymysql
        self._host, self._puerto, self._base = host, int(puerto), base
        try:
            # Modo estricto: MySQL rechaza datos inválidos (por ejemplo, stock negativo) en vez de "arreglarlos".
            self._conexion = pymysql.connect(host=host, port=int(puerto), user=usuario, password=contrasena,
                                             charset="utf8mb4", autocommit=False,
                                             init_command="SET SESSION sql_mode='STRICT_ALL_TABLES'")
        except pymysql.err.OperationalError as error:
            raise PersistenciaError(
                f"No se pudo conectar a MySQL en {host}:{puerto}.\n\n"
                "Abre el panel de XAMPP y presiona «Start» en MySQL, luego vuelve a abrir Smart Clothes.\n"
                "Si prefieres trabajar sin base de datos, cambia \"motor\" a \"json\" en data/config_bd.json.\n\n"
                f"Detalle: {error}"
            ) from error
        self._crear_esquema()
        if datos_iniciales is not None and self._esta_vacia():
            self._importar_desde_json(Path(datos_iniciales))

    @property
    def descripcion(self) -> str:
        return f"MySQL · {self._base}"

    def cerrar(self) -> None:
        try:
            self._conexion.close()
        except self._pymysql.err.Error:
            pass

    # ----- Preparación -----

    def _crear_esquema(self) -> None:
        """Crea la base y las tablas si no existen, usando el mismo script que se puede importar a mano."""
        sentencias = [parte.strip() for parte in self._sin_comentarios(ESQUEMA.read_text("utf-8")).split(";")]
        try:
            with self._conexion.cursor() as cursor:
                cursor.execute(
                    f"CREATE DATABASE IF NOT EXISTS `{self._base}` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
                )
                cursor.execute(f"USE `{self._base}`")
                for sentencia in sentencias:
                    if not sentencia or sentencia.upper().startswith(("CREATE DATABASE", "USE ")):
                        continue
                    cursor.execute(sentencia)
            self._conexion.commit()
        except self._pymysql.err.Error as error:
            raise PersistenciaError(f"No se pudo preparar la base de datos {self._base}: {error}") from error

    @staticmethod
    def _sin_comentarios(texto: str) -> str:
        return "\n".join(linea.split("--", 1)[0] for linea in texto.splitlines())

    def _esta_vacia(self) -> bool:
        with self._cursor() as cursor:
            cursor.execute("SELECT (SELECT COUNT(*) FROM productos) + (SELECT COUNT(*) FROM tiendas) AS total")
            return cursor.fetchone()["total"] == 0

    def _importar_desde_json(self, carpeta: Path) -> None:
        """La primera vez, copia a MySQL los datos de ejemplo de los archivos JSON."""
        from smartclothes.persistencia.repositorio_json import RepositorioJSON

        if not (carpeta / "productos.json").exists():
            return
        origen = RepositorioJSON(carpeta)
        for nombre in ("productos", "tiendas", "traslados", "mermas"):
            self.guardar(nombre, origen.cargar_lista(nombre))
        self.guardar("folios", origen.cargar_objeto("folios"))
        self.advertencias.extend(origen.advertencias)

    def _cursor(self):
        try:
            self._conexion.ping()
        except self._pymysql.err.Error:
            try:  # si MySQL se reinició, se vuelve a conectar una vez
                self._conexion.connect()
                self._conexion.select_db(self._base)
            except self._pymysql.err.Error as error:
                raise PersistenciaError(
                    f"Se perdió la conexión con MySQL. Revisa que siga encendido en XAMPP. Detalle: {error}"
                ) from error
        return self._conexion.cursor(self._pymysql.cursors.DictCursor)

    # ----- Lectura -----

    def cargar_lista(self, nombre: str) -> list:
        lectores = {
            "productos": self._leer_productos,
            "tiendas": self._leer_tiendas,
            "traslados": self._leer_traslados,
            "mermas": self._leer_mermas,
        }
        if nombre not in lectores:
            return []
        try:
            return lectores[nombre]()
        except self._pymysql.err.Error as error:
            raise PersistenciaError(f"No se pudo leer {nombre} desde MySQL: {error}") from error

    def cargar_objeto(self, nombre: str) -> dict:
        if nombre != "folios":
            return {}
        with self._cursor() as cursor:
            cursor.execute("SELECT prefijo, ultimo FROM folios")
            return {fila["prefijo"]: int(fila["ultimo"]) for fila in cursor.fetchall()}

    def _leer_productos(self) -> list:
        with self._cursor() as cursor:
            cursor.execute("SELECT * FROM productos ORDER BY posicion, sku")
            productos = []
            for fila in cursor.fetchall():
                datos = {clave: fila[clave] for clave in
                         ("sku", "tipo", "nombre", "foto", "talla", "color", "linea", "estado")}
                datos["stock"] = int(fila["stock"])
                for atributo in ATRIBUTOS_ESPECIALES:
                    if fila[atributo] is not None:
                        datos[atributo] = fila[atributo]
                productos.append(datos)
            return productos

    def _leer_tiendas(self) -> list:
        with self._cursor() as cursor:
            cursor.execute("SELECT codigo, nombre, direccion FROM tiendas ORDER BY posicion, codigo")
            return list(cursor.fetchall())

    def _leer_traslados(self) -> list:
        with self._cursor() as cursor:
            cursor.execute("SELECT * FROM ordenes_traslado ORDER BY folio")
            ordenes = cursor.fetchall()
            cursor.execute("SELECT * FROM detalle_traslado ORDER BY id")
            detalles: dict[str, list] = {}
            for fila in cursor.fetchall():
                detalles.setdefault(fila["folio"], []).append({
                    "sku": fila["sku"], "nombre": fila["nombre"], "foto": fila["foto"],
                    "talla": fila["talla"], "color": fila["color"], "cantidad": int(fila["cantidad"]),
                })
        resultado = []
        for fila in ordenes:
            despacho = None
            if fila["transporte"]:
                despacho = {
                    "transporte": fila["transporte"],
                    "nombre": fila["transporte_nombre"],
                    "unidades": int(fila["unidades_despachadas"]),
                    "capacidad": int(fila["capacidad_camion"]),
                }
            resultado.append({
                "folio": fila["folio"],
                "tipo": "traslado",
                "fecha_despacho": _a_texto(fila["fecha_despacho"]),
                "tienda_codigo": fila["tienda_codigo"],
                "estado": fila["estado"],
                "despacho": despacho,
                "detalles": detalles.get(fila["folio"], []),
            })
        return resultado

    def _leer_mermas(self) -> list:
        with self._cursor() as cursor:
            cursor.execute("SELECT * FROM mermas ORDER BY folio")
            return [
                {
                    "folio": fila["folio"], "tipo": "merma", "fecha": _a_texto(fila["fecha"]), "sku": fila["sku"],
                    "nombre": fila["nombre"], "talla": fila["talla"], "color": fila["color"],
                    "cantidad": int(fila["cantidad"]), "motivo": fila["motivo"], "observacion": fila["observacion"],
                }
                for fila in cursor.fetchall()
            ]

    # ----- Escritura -----

    def guardar(self, nombre: str, datos: list | dict) -> None:
        """Deja la tabla igual a la colección recibida, todo en una sola transacción."""
        escritores = self._escritores()
        if nombre not in escritores:
            return
        try:
            with self._cursor() as cursor:
                escritores[nombre](cursor, datos)
            self._conexion.commit()
        except (self._pymysql.err.Error, KeyError, ValueError, TypeError) as error:
            self._deshacer()
            raise PersistenciaError(f"No se pudo guardar {nombre} en MySQL: {error}") from error

    def guardar_todo(self, colecciones: dict) -> None:
        """Todo en una transacción: si algo falla, la base queda exactamente como estaba."""
        orden = ("productos", "tiendas", "traslados", "mermas", "folios")
        escritores = self._escritores()
        try:
            with self._cursor() as cursor:
                for nombre in sorted(colecciones, key=lambda clave: orden.index(clave) if clave in orden else 99):
                    if nombre in escritores:
                        escritores[nombre](cursor, colecciones[nombre])
            self._conexion.commit()
        except (self._pymysql.err.Error, KeyError, ValueError, TypeError) as error:
            self._deshacer()
            raise PersistenciaError(f"No se pudieron guardar los cambios en MySQL: {error}") from error

    def _deshacer(self) -> None:
        try:
            self._conexion.rollback()
        except self._pymysql.err.Error:
            pass

    def _escritores(self) -> dict:
        return {
            "productos": self._guardar_productos,
            "tiendas": self._guardar_tiendas,
            "traslados": self._guardar_traslados,
            "mermas": self._guardar_mermas,
            "folios": self._guardar_folios,
        }

    @staticmethod
    def _borrar_faltantes(cursor, tabla: str, clave: str, presentes: list[str]) -> None:
        if presentes:
            marcas = ", ".join(["%s"] * len(presentes))
            cursor.execute(f"DELETE FROM {tabla} WHERE {clave} NOT IN ({marcas})", presentes)
        else:
            cursor.execute(f"DELETE FROM {tabla}")

    def _guardar_productos(self, cursor, productos: list) -> None:
        sentencia = (
            "INSERT INTO productos (sku, tipo, nombre, foto, stock, talla, color, linea, estado, corte, estilo, "
            "material, posicion) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s) "
            "ON DUPLICATE KEY UPDATE tipo=VALUES(tipo), nombre=VALUES(nombre), foto=VALUES(foto), "
            "stock=VALUES(stock), talla=VALUES(talla), color=VALUES(color), linea=VALUES(linea), "
            "estado=VALUES(estado), corte=VALUES(corte), estilo=VALUES(estilo), material=VALUES(material), "
            "posicion=VALUES(posicion)"
        )
        for posicion, item in enumerate(productos):
            cursor.execute(sentencia, (
                item["sku"], item["tipo"], item["nombre"], item["foto"], item["stock"], item["talla"],
                item["color"], item["linea"], item["estado"],
                *(item.get(atributo) for atributo in ATRIBUTOS_ESPECIALES), posicion,
            ))
        self._borrar_faltantes(cursor, "productos", "sku", [item["sku"] for item in productos])

    def _guardar_tiendas(self, cursor, tiendas: list) -> None:
        sentencia = (
            "INSERT INTO tiendas (codigo, nombre, direccion, posicion) VALUES (%s, %s, %s, %s) "
            "ON DUPLICATE KEY UPDATE nombre=VALUES(nombre), direccion=VALUES(direccion), posicion=VALUES(posicion)"
        )
        for posicion, item in enumerate(tiendas):
            cursor.execute(sentencia, (item["codigo"], item["nombre"], item["direccion"], posicion))
        self._borrar_faltantes(cursor, "tiendas", "codigo", [item["codigo"] for item in tiendas])

    def _guardar_traslados(self, cursor, ordenes: list) -> None:
        sentencia = (
            "INSERT INTO ordenes_traslado (folio, fecha_despacho, tienda_codigo, estado, transporte, "
            "transporte_nombre, unidades_despachadas, capacidad_camion) VALUES (%s, %s, %s, %s, %s, %s, %s, %s) "
            "ON DUPLICATE KEY UPDATE fecha_despacho=VALUES(fecha_despacho), tienda_codigo=VALUES(tienda_codigo), "
            "estado=VALUES(estado), transporte=VALUES(transporte), transporte_nombre=VALUES(transporte_nombre), "
            "unidades_despachadas=VALUES(unidades_despachadas), capacidad_camion=VALUES(capacidad_camion)"
        )
        self._borrar_faltantes(cursor, "ordenes_traslado", "folio", [item["folio"] for item in ordenes])
        for item in ordenes:
            despacho = item.get("despacho") or {}
            cursor.execute(sentencia, (
                item["folio"], _a_fecha(item["fecha_despacho"]), item["tienda_codigo"], item["estado"],
                despacho.get("transporte"), despacho.get("nombre"), despacho.get("unidades"),
                despacho.get("capacidad"),
            ))
            cursor.execute("DELETE FROM detalle_traslado WHERE folio = %s", (item["folio"],))
            for linea in item["detalles"]:
                cursor.execute(
                    "INSERT INTO detalle_traslado (folio, sku, nombre, foto, talla, color, cantidad) "
                    "VALUES (%s, %s, %s, %s, %s, %s, %s)",
                    (item["folio"], linea["sku"], linea["nombre"], linea["foto"], linea["talla"], linea["color"],
                     linea["cantidad"]),
                )

    def _guardar_mermas(self, cursor, mermas: list) -> None:
        sentencia = (
            "INSERT INTO mermas (folio, fecha, sku, nombre, talla, color, cantidad, motivo, observacion) "
            "VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s) "
            "ON DUPLICATE KEY UPDATE fecha=VALUES(fecha), sku=VALUES(sku), nombre=VALUES(nombre), "
            "talla=VALUES(talla), color=VALUES(color), cantidad=VALUES(cantidad), motivo=VALUES(motivo), "
            "observacion=VALUES(observacion)"
        )
        for item in mermas:
            cursor.execute(sentencia, (
                item["folio"], _a_fecha(item["fecha"]), item["sku"], item["nombre"], item["talla"], item["color"],
                item["cantidad"], item["motivo"], item["observacion"],
            ))
        self._borrar_faltantes(cursor, "mermas", "folio", [item["folio"] for item in mermas])

    def _guardar_folios(self, cursor, folios: dict) -> None:
        for prefijo, ultimo in folios.items():
            cursor.execute(
                "INSERT INTO folios (prefijo, ultimo) VALUES (%s, %s) ON DUPLICATE KEY UPDATE ultimo=VALUES(ultimo)",
                (prefijo, ultimo),
            )
