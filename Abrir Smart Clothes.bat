@echo off
REM Abre Smart Clothes con doble clic.
cd /d "%~dp0src"
REM Pillow (fotos JPG) y PyMySQL (base de datos de XAMPP). Si faltan, se instalan una sola vez.
python -c "import PIL, pymysql" 2>nul || (
  echo Instalando librerias necesarias, espera un momento...
  python -m pip install --user --quiet pillow pymysql
)
python -m smartclothes
if errorlevel 1 (
  echo.
  echo No se pudo abrir Smart Clothes. Saca una captura de esta ventana.
  pause
)
