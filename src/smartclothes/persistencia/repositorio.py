"""Contrato común para guardar y cargar los datos de Smart Clothes.

SmartClothes solo conoce esta clase abstracta. Puede trabajar con archivos JSON
o con MySQL sin saber cuál recibió (polimorfismo): ambos responden a los mismos
métodos con su propia forma de guardar.
"""

from abc import ABC, abstractmethod


class Repositorio(ABC):
    """Lo que el sistema necesita de cualquier forma de almacenamiento."""

    def __init__(self):
        self.advertencias: list[str] = []

    @property
    @abstractmethod
    def descripcion(self) -> str:
        """Texto corto para mostrar dónde están los datos."""

    @abstractmethod
    def cargar_lista(self, nombre: str) -> list:
        """Devuelve productos, tiendas, traslados o mermas como lista de diccionarios."""

    @abstractmethod
    def cargar_objeto(self, nombre: str) -> dict:
        """Devuelve un diccionario, por ejemplo los contadores de folios."""

    @abstractmethod
    def guardar(self, nombre: str, datos: list | dict) -> None:
        """Guarda una colección completa."""

    def guardar_todo(self, colecciones: dict) -> None:
        """Guarda varias colecciones. Por defecto, una por una; MySQL lo hace en una sola transacción."""
        for nombre, datos in colecciones.items():
            self.guardar(nombre, datos)
