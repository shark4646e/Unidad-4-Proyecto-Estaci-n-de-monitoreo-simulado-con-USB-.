# Proyecto Unidad 4: Estación de monitoreo (simulado con USB)

- **Materia:** Lenguajes de Interfaz
- **Unidad:** 4
- **Alumno:** Gastelum Verduzco Fernando
- **Horario:** 10:00 - 11:00
- **Docente:** Dr. José Luis Medina Jiménez
- **Institución:** Tecnológico Nacional de México, Instituto Tecnológico de Culiacán

Programa híbrido (MASM x86 de 32 bits y C) que detecta una memoria nueva, lee `lecturas.csv`, muestra las temperaturas y genera `resultados.csv` en la misma unidad.

## Contenido

| Archivo | Descripción |
|---|---|
| [main.asm](main.asm) | Programa principal en ensamblador |
| [funciones.c](funciones.c) | Funciones en C llamadas desde ensamblador |
| [Project.sln](Project.sln) | Solución de Visual Studio |
| [archivos_usb](archivos_usb) | `sensor.ini` y `lecturas.csv` para la raíz de la memoria |
| [resultados](resultados) | `resultados.csv` generado por el programa |
| [prueba_sin_usb](prueba_sin_usb) | Unidad virtual `X:` para probar sin memoria física |
| [Reporte_Proyecto_Unidad4.pdf](Reporte_Proyecto_Unidad4.pdf) | Reporte |

## Cómo ejecutarlo

1. Tener Irvine32 en `C:\Irvine`.
2. Abrir `Project.sln` en Visual Studio (el proyecto usa el conjunto de herramientas v145), configuración Debug y plataforma Win32.
3. Ejecutar con Ctrl+F5 con la memoria desconectada.
4. Copiar `sensor.ini` y `lecturas.csv` a la raíz de la memoria y conectarla.

Sin memoria física: con el programa en espera, abrir `prueba_sin_usb/1_conectar.bat` para crear la unidad `X:` y `2_retirar.bat` para quitarla. Las pruebas del reporte se hicieron de esta forma.
