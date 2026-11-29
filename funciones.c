/*=====================================================================
 * Materia:     Lenguajes de Interfaz
 * Unidad:      4
 * Proyecto:    Estacion de monitoreo (simulado con USB)
 * Alumno:      Gastelum Verduzco Fernando
 * Horario:     10:00 - 11:00
 * Docente:     Dr. Jose Luis Medina Jimenez
 * Institucion: Tecnologico Nacional de Mexico, Instituto Tecnologico de Culiacan
 *
 * Archivo:     funciones.c
 * Descripcion: Funciones en C que llama el programa en ensamblador
 *              (main.asm). Solo usan la API de Windows, porque el punto
 *              de entrada es el main de ensamblador.
 *=====================================================================*/

#include <windows.h>

/* Arma la ruta "E:\nombre" con la letra de la unidad detectada. */
void __stdcall ArmarRuta(int letraUnidad, const char *nombre, char *destino)
{
    wsprintfA(destino, "%c:\\%s", letraUnidad, nombre);
}

/* Lee SITIO e INTERVALO_MS de sensor.ini.
 * Regresa 1 si el perfil es valido y 0 si falta o esta incompleto. */
int __stdcall LeerPerfil(int letraUnidad, char *sitio, int tamSitio, int *intervalo)
{
    char ruta[MAX_PATH];
    DWORD largo;
    int milisegundos;

    ArmarRuta(letraUnidad, "sensor.ini", ruta);

    largo = GetPrivateProfileStringA("sensor", "SITIO", "", sitio, tamSitio, ruta);
    if (largo == 0 || largo >= (DWORD)tamSitio - 1)
        return 0;

    milisegundos = (int)GetPrivateProfileIntA("sensor", "INTERVALO_MS", 0, ruta);
    if (milisegundos <= 0)
        return 0;

    *intervalo = milisegundos;
    return 1;
}

/* Arma el renglon "sitio,numero,temperatura" de resultados.csv.
 * Regresa la cantidad de caracteres que se deben escribir. */
int __stdcall FormarFila(char *destino, const char *sitio, int numero, const char *temperatura)
{
    return wsprintfA(destino, "%s,%d,%s\r\n", sitio, numero, temperatura);
}
