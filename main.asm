;=====================================================================
; Materia:     Lenguajes de Interfaz
; Unidad:      4
; Proyecto:    Estacion de monitoreo (simulado con USB)
; Alumno:      Gastelum Verduzco Fernando
; Horario:     10:00 - 11:00
; Docente:     Dr. Jose Luis Medina Jimenez
; Institucion: Tecnologico Nacional de Mexico, Instituto Tecnologico de Culiacan
;
; Archivo:     main.asm  (programa principal, MASM x86 de 32 bits)
; Descripcion: Detecta una memoria USB nueva, lee lecturas.csv, muestra
;              las temperaturas en un renglon fijo y genera resultados.csv.
;              Programacion hibrida: usa las funciones de funciones.c
;=====================================================================

INCLUDE Irvine32.inc

; Funciones de Windows que no vienen en SmallWin.inc
GetLogicalDrives PROTO
SetErrorMode     PROTO, uMode:DWORD
FlushFileBuffers PROTO, hArchivo:DWORD

; Funciones escritas en C (funciones.c), convencion stdcall
ArmarRuta  PROTO, letraDrive:DWORD, pNombre:PTR BYTE, pDestino:PTR BYTE
LeerPerfil PROTO, letraDrive:DWORD, pSitio:PTR BYTE, tamSitio:DWORD, pIntervalo:PTR DWORD
FormarFila PROTO, pDestino:PTR BYTE, pSitio:PTR BYTE, consecutivo:DWORD, pTemp:PTR BYTE

RENGLON  = 2        ; renglon fijo de la consola para el estado
MAX_FILA = 48       ; longitud maxima de un renglon del CSV

.data
    titulo        BYTE "ESTACION DE MONITOREO USB",0
    msgEspera     BYTE "Esperando memoria USB...",0
    msgDetecta    BYTE "USB detectada: ",0
    msgLeyendo    BYTE "Leyendo archivo...",0
    msgLectura    BYTE "Lectura ",0
    msgDosPuntos  BYTE ": ",0
    msgGrados     BYTE " C",0
    msgFin        BYTE "Proceso terminado. Puede retirar la USB.",0
    msgErrAbrir   BYTE "Error al abrir lecturas.csv",0
    msgErrLeer    BYTE "Error al leer lecturas.csv",0
    msgErrGuardar BYTE "Error al escribir resultados.csv",0
    espacios      BYTE 79 DUP(' '),0

    nombreEntrada BYTE "lecturas.csv",0
    nombreSalida  BYTE "resultados.csv",0
    encabezado    BYTE "temperatura_c",0
    cabSalida     BYTE "sitio,numero,temperatura_c",13,10

    unidadesAntes DWORD ?          ; mascara de la consulta anterior
    nuevas        DWORD ?          ; bits de las unidades que aparecieron
    numUnidad     DWORD ?          ; 0 = A:, 1 = B:, ...
    letraUnidad   DWORD ?          ; caracter de la letra
    intentos      DWORD ?

    sitio         BYTE 49 DUP(0)
    intervalo     DWORD ?

    rutaEntrada   BYTE 260 DUP(0)
    rutaSalida    BYTE 260 DUP(0)
    hEntrada      DWORD INVALID_HANDLE_VALUE
    hSalida       DWORD INVALID_HANDLE_VALUE

    caracter      BYTE ?
    bytesLeidos   DWORD ?
    renglonCsv    BYTE MAX_FILA + 1 DUP(0)
    largoRenglon  DWORD ?
    filaSalida    BYTE 160 DUP(0)
    numLectura    DWORD ?
    porEscribir   DWORD ?
    bytesEscritos DWORD ?

    colorActual   DWORD ?
    pMensaje      DWORD ?

.code
main PROC
    INVOKE SetErrorMode, 1          ; sin ventanas de error por unidades vacias
    call Clrscr
    mov edx, OFFSET titulo
    call WriteString

    INVOKE GetLogicalDrives         ; unidades que ya existian
    mov unidadesAntes, eax

nuevaEspera:
    mov eax, lightGray + (black * 16)
    mov edx, OFFSET msgEspera
    call Estado

buscar:
    mov eax, 500
    call Delay
    INVOKE GetLogicalDrives         ; EAX: un bit por cada letra
    mov ebx, eax
    mov ecx, unidadesAntes
    not ecx
    and eax, ecx                    ; quedan solo las unidades nuevas
    mov unidadesAntes, ebx
    mov nuevas, eax

revisar:
    bsf ecx, nuevas                 ; posicion del primer bit encendido
    jz buscar                       ; ya no hay unidades por revisar
    btr nuevas, ecx
    mov numUnidad, ecx
    add ecx, 'A'
    mov letraUnidad, ecx
    call BuscarPerfil               ; EAX = 1 si tiene sensor.ini valido
    cmp eax, 1
    jne revisar

    call Sesion                     ; una sola sesion por conexion

esperarRetiro:
    mov eax, 500
    call Delay
    INVOKE GetLogicalDrives
    mov ecx, numUnidad
    bt eax, ecx                     ; CF = 1 si la unidad sigue conectada
    jc esperarRetiro
    mov unidadesAntes, eax
    jmp nuevaEspera
main ENDP

;---------------------------------------------------------------------
; BuscarPerfil: intenta leer sensor.ini (Windows puede tardar un poco
; en montar la memoria). Regresa EAX = 1 si lo encontro.
;---------------------------------------------------------------------
BuscarPerfil PROC
    mov intentos, 6
otroIntento:
    INVOKE LeerPerfil, letraUnidad, ADDR sitio, SIZEOF sitio, ADDR intervalo
    cmp eax, 1
    je encontrado
    mov eax, 500
    call Delay
    dec intentos
    jnz otroIntento
    mov eax, 0
encontrado:
    ret
BuscarPerfil ENDP

;---------------------------------------------------------------------
; Estado: limpia el renglon fijo y escribe un mensaje con color.
; Recibe: EAX = color, EDX = mensaje
;---------------------------------------------------------------------
Estado PROC
    mov colorActual, eax
    mov pMensaje, edx

    mov eax, lightGray + (black * 16)
    call SetTextColor
    mov dh, RENGLON
    mov dl, 0
    call Gotoxy
    mov edx, OFFSET espacios        ; borra restos del mensaje anterior
    call WriteString

    mov dh, RENGLON
    mov dl, 0
    call Gotoxy
    mov eax, colorActual
    call SetTextColor
    mov edx, pMensaje
    call WriteString
    ret
Estado ENDP

;---------------------------------------------------------------------
; Sesion: lee lecturas.csv, muestra cada medicion y la guarda.
;---------------------------------------------------------------------
Sesion PROC
    mov numLectura, 0
    mov hEntrada, INVALID_HANDLE_VALUE
    mov hSalida, INVALID_HANDLE_VALUE

    mov eax, cyan + (black * 16)
    mov edx, OFFSET msgDetecta
    call Estado
    mov edx, OFFSET sitio
    call WriteString
    mov eax, 2000
    call Delay

    mov eax, white + (blue * 16)
    mov edx, OFFSET msgLeyendo
    call Estado
    mov eax, 2000
    call Delay

    INVOKE ArmarRuta, letraUnidad, ADDR nombreEntrada, ADDR rutaEntrada
    INVOKE CreateFile, ADDR rutaEntrada, GENERIC_READ, FILE_SHARE_READ, 0,
           OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, INVALID_HANDLE_VALUE
    je errorAbrir
    mov hEntrada, eax

    ; El primer renglon debe ser el encabezado
    call LeerFila
    cmp eax, 1
    jne errorLectura
    mov esi, OFFSET renglonCsv
    cmp BYTE PTR [esi], 0EFh        ; marca UTF-8 que agregan algunos editores
    jne sinMarca
    add esi, 3
sinMarca:
    INVOKE Str_compare, esi, ADDR encabezado
    jne errorLectura

    ; Crear o reemplazar resultados.csv
    INVOKE ArmarRuta, letraUnidad, ADDR nombreSalida, ADDR rutaSalida
    INVOKE CreateFile, ADDR rutaSalida, GENERIC_WRITE, DO_NOT_SHARE, 0,
           CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0
    cmp eax, INVALID_HANDLE_VALUE
    je errorGuardar
    mov hSalida, eax
    mov edx, OFFSET cabSalida
    mov ecx, SIZEOF cabSalida
    call Guardar
    cmp eax, 1
    jne errorGuardar

otraFila:
    call LeerFila
    cmp eax, 0
    je terminar
    cmp eax, 2
    je errorLectura
    inc numLectura

    mov eax, lightGreen + (black * 16)
    mov edx, OFFSET msgLectura
    call Estado
    mov eax, numLectura
    call WriteDec
    mov edx, OFFSET msgDosPuntos
    call WriteString
    mov edx, OFFSET renglonCsv      ; la temperatura se conserva como texto
    call WriteString
    mov edx, OFFSET msgGrados
    call WriteString

    ; sitio,numero,temperatura (la arma la funcion en C)
    INVOKE FormarFila, ADDR filaSalida, ADDR sitio, numLectura, ADDR renglonCsv
    mov ecx, eax                    ; longitud de la fila
    mov edx, OFFSET filaSalida
    call Guardar
    cmp eax, 1
    jne errorGuardar

    mov eax, intervalo
    call Delay
    jmp otraFila

terminar:
    INVOKE FlushFileBuffers, hSalida
    cmp eax, 0
    je errorGuardar
    call Cerrar
    mov eax, lightGreen + (black * 16)
    mov edx, OFFSET msgFin
    call Estado
    ret

errorAbrir:
    mov edx, OFFSET msgErrAbrir
    jmp mostrarError
errorLectura:
    mov edx, OFFSET msgErrLeer
    jmp mostrarError
errorGuardar:
    mov edx, OFFSET msgErrGuardar
mostrarError:
    push edx
    call Cerrar
    pop edx
    mov eax, lightRed + (black * 16)
    call Estado
    ret
Sesion ENDP

;---------------------------------------------------------------------
; LeerFila: lee un renglon de hEntrada, byte por byte.
; Regresa EAX: 0 = fin de archivo, 1 = renglon leido, 2 = error
;---------------------------------------------------------------------
LeerFila PROC
    mov largoRenglon, 0
leerByte:
    INVOKE ReadFile, hEntrada, ADDR caracter, 1, ADDR bytesLeidos, 0
    cmp eax, 0
    je fallo
    cmp bytesLeidos, 0              ; solo se usan los bytes entregados
    je finArchivo
    mov al, caracter
    cmp al, 13
    je leerByte
    cmp al, 10
    je finRenglon
    mov esi, largoRenglon
    cmp esi, MAX_FILA
    jae fallo
    mov renglonCsv[esi], al
    inc largoRenglon
    jmp leerByte
finRenglon:
    cmp largoRenglon, 0             ; ignora renglones vacios
    je leerByte
    jmp entregar
finArchivo:
    cmp largoRenglon, 0
    je sinDatos
entregar:
    mov esi, largoRenglon
    mov renglonCsv[esi], 0
    mov eax, 1
    ret
sinDatos:
    mov eax, 0
    ret
fallo:
    mov eax, 2
    ret
LeerFila ENDP

;---------------------------------------------------------------------
; Guardar: escribe en hSalida. Recibe EDX = datos, ECX = cantidad.
; Regresa EAX = 1 si se guardaron todos los bytes.
;---------------------------------------------------------------------
Guardar PROC
    mov porEscribir, ecx
    INVOKE WriteFile, hSalida, edx, ecx, ADDR bytesEscritos, 0
    cmp eax, 0
    je noGuardado
    mov eax, bytesEscritos
    cmp eax, porEscribir
    jne noGuardado
    mov eax, 1
    ret
noGuardado:
    mov eax, 0
    ret
Guardar ENDP

;---------------------------------------------------------------------
; Cerrar: cierra los archivos que esten abiertos.
;---------------------------------------------------------------------
Cerrar PROC
    cmp hEntrada, INVALID_HANDLE_VALUE
    je cerrarSalida
    INVOKE CloseHandle, hEntrada
    mov hEntrada, INVALID_HANDLE_VALUE
cerrarSalida:
    cmp hSalida, INVALID_HANDLE_VALUE
    je cerrado
    INVOKE CloseHandle, hSalida
    mov hSalida, INVALID_HANDLE_VALUE
cerrado:
    ret
Cerrar ENDP

END main
