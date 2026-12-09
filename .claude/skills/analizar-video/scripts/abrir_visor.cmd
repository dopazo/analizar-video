@echo off
rem Doble clic: abre en el visor el video de esta carpeta <video>_analisis.
rem La skill lo deja solo en cada carpeta. A mano: copialo ahi y, si la skill
rem esta instalada en otro lugar, cambia solo la linea SKILL.
chcp 65001 >nul
set "SKILL=%USERPROFILE%\.claude\skills\analizar-video"
uv run "%SKILL%\scripts\visor.py" "%~dp0." %*
if errorlevel 1 pause
