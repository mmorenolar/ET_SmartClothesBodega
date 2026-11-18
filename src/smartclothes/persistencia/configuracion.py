"""Decide dónde se guardan los datos según data/config_bd.json.

Ejemplo de config_bd.json:
{
  "motor": "mysql",          <- "mysql" (XAMPP) o "json" (archivos)
  "host": "localhost",
  "puerto": 3306,
  "usuario": "root",
  "contrasena": "",
  "base": "smartclothes"
}
Si el archivo no existe, se usan los archivos JSON.
"""

import json
from pathlib import Path

from smartclothes.modelo.errores import PersistenciaError
from smartclothes.persistencia.repositorio import Repositorio
from smartclothes.persistencia.repositorio_json import RepositorioJSON

ARCHIVO_CONFIGURACION = "config_bd.json"


def leer_configuracion(directorio: Path) -> dict:
    ruta = Path(directorio) / ARCHIVO_CONFIGURACION
    if not ruta.exists():
        return {"motor": "json"}
    try:
        datos = json.loads(ruta.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        raise PersistenciaError(f"No se pudo leer {ARCHIVO_CONFIGURACION}: {error}") from error
    if not isinstance(datos, dict):
        raise PersistenciaError(f"{ARCHIVO_CONFIGURACION} debe contener un objeto con la configuración")
    return datos


def crear_repositorio(directorio: Path) -> Repositorio:
    """Fábrica: entrega el repositorio que corresponde. El resto del programa no sabe cuál es."""
    configuracion = leer_configuracion(directorio)
    motor = str(configuracion.get("motor", "json")).strip().lower()
    if motor == "json":
        return RepositorioJSON(directorio)
    if motor == "mysql":
        from smartclothes.persistencia.repositorio_mysql import RepositorioMySQL

        return RepositorioMySQL(
            host=configuracion.get("host", "localhost"),
            puerto=configuracion.get("puerto", 3306),
            usuario=configuracion.get("usuario", "root"),
            contrasena=configuracion.get("contrasena", ""),
            base=configuracion.get("base", "smartclothes"),
            datos_iniciales=directorio,
        )
    raise PersistenciaError(f"Motor desconocido en {ARCHIVO_CONFIGURACION}: «{motor}». Usa \"mysql\" o \"json\".")
