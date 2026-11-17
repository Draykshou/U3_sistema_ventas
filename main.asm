INCLUDE Irvine32.inc

; --- Pantalla ---------------------------------------------------------
; mostrarTexto: imprime una cadena terminada en 00h.
; parametros: texto = etiqueta de la cadena en .data
; modifica: EDX (y los registros que cambie WriteString)
mostrarTexto MACRO texto
    mov edx, OFFSET texto
    call WriteString
ENDM

; mostrarYSaltar: imprime un mensaje y salta a la salida del procedimiento.
; Es la forma estandar de "rechazar" una operacion.
; parametros: texto = etiqueta del mensaje | destino = etiqueta a la que se salta
; modifica: EDX
mostrarYSaltar MACRO texto, destino
    mostrarTexto texto
    jmp destino
ENDM

; imprimirImporte: imprime un mensaje, un importe en centavos y un salto de linea.
; parametros: texto = etiqueta del mensaje | valor = variable o registro con los centavos
; modifica: EAX, EDX
imprimirImporte MACRO texto, valor
    mostrarTexto texto
    mov eax, valor
    call mostrarImporte
    call Crlf
ENDM

; imprimirEntero: imprime un mensaje, un entero y un salto de linea.
; parametros: texto = etiqueta del mensaje | valor = variable o registro con el numero
; modifica: EAX, EDX
imprimirEntero MACRO texto, valor
    mostrarTexto texto
    mov eax, valor
    call mostrarEntero
    call Crlf
ENDM

; --- Captura ----------------------------------------------------------
; preguntarSN: hace una pregunta de si/no (resultado en EAX: 1 = si, 0 = no).
; parametros: texto = etiqueta de la pregunta
; modifica: EAX, EDX
preguntarSN MACRO texto
    mov edx, OFFSET texto
    call confirmarSN
ENDM

; pedirNumeroCon: solicita un entero (resultado en EAX, estado en EDX).
; parametros: texto = etiqueta de la solicitud
; modifica: EAX, EDX
pedirNumeroCon MACRO texto
    mov edx, OFFSET texto
    call pedirNumero
ENDM

; --- Validacion -------------------------------------------------------
; saltarSiError: salta si el procedimiento anterior dejo un estado de
; error en EDX (0 = correcto).
; parametros: destino = etiqueta a la que se salta
saltarSiError MACRO destino
    cmp edx, 0
    jne destino
ENDM

; saltarSiAlFuera: salta si el caracter de AL esta fuera de un rango
; (comparacion sin signo, valores ASCII).
; parametros: minimo, maximo = limites del rango | destino = etiqueta si esta fuera
saltarSiAlFuera MACRO minimo, maximo, destino
    cmp al, minimo
    jb destino
    cmp al, maximo
    ja destino
ENDM

; acumularDigito: acumulado = acumulado * 10 + digito.
; Antes: AL = digito ASCII ya validado, EDI = acumulado.
; Despues: EDI = nuevo acumulado. Si MUL o ADD activan CF, salta a destinoDesb.
; parametros: destinoDesb = etiqueta si el numero no cabe en 32 bits
; modifica: EAX, EBX, EDX, EDI
acumularDigito MACRO destinoDesb
    sub al, '0'
    mov ebx, 0
    mov bl, al
    mov eax, edi
    mov edx, 10
    mul edx
    jc destinoDesb
    add eax, ebx
    jc destinoDesb
    mov edi, eax
ENDM

; --- Memoria ----------------------------------------------------------
; anexarCaracter: escribe un caracter en el cursor EDI y lo avanza.
; parametros: caracter = caracter o codigo ASCII (3Bh es el ';')
; modifica: AL, EDI
anexarCaracter MACRO caracter
    mov al, caracter
    mov [edi], al
    inc edi
ENDM

; calcularDesplazamiento: desplazamiento en bytes = cantidad * 32
; (cada producto ocupa 32 bytes en los cuatro arreglos).
; parametros: registro = registro destino | cantidad = variable con la cantidad
; modifica: el registro indicado
calcularDesplazamiento MACRO registro, cantidad
    mov registro, cantidad
    shl registro, 5
ENDM

; copiarArreglo: copia un arreglo completo (320 bytes) del catalogo
; temporal al catalogo real.
; parametros: origen, destino = etiquetas de los arreglos
; modifica: ECX, ESI, EDI
copiarArreglo MACRO origen, destino
    mov ecx, 320
    mov esi, OFFSET origen
    mov edi, OFFSET destino
    call copiarBloque
ENDM

; --- Productos --------------------------------------------------------
; buscarEnCatalogo: busca en el catalogo el codigo capturado en bufEntrada.
; Despues: EAX = 1 si lo encontro (ESI = desplazamiento) o 0 si no.
; modifica: EAX, ECX, EDX, EDI y ESI (salidas de buscarCodigo)
buscarEnCatalogo MACRO
    mov edi, OFFSET bufEntrada
    mov edx, OFFSET codigos
    mov ecx, numProductos
    call buscarCodigo
ENDM

; localizarProducto: pide un codigo, valida su formato y lo busca.
; Si el codigo es invalido o no existe, muestra el error y salta a destinoSalida.
; Si existe, continua con ESI = desplazamiento del producto.
; Usa una etiqueta interna, por eso se declara con LOCAL.
; parametros: destinoSalida = etiqueta de salida del procedimiento
; modifica: EAX, ECX, EDX, EDI, ESI
localizarProducto MACRO destinoSalida
    LOCAL encontrado
    call pedirCodigo
    saltarSiError destinoSalida
    buscarEnCatalogo
    cmp eax, 0
    jne encontrado
    mostrarYSaltar msgNoExiste, destinoSalida
encontrado:
ENDM

; exigirCantidadPositiva: la cantidad en EAX debe ser mayor que cero.
; Si es 0 muestra el error y salta a destinoSalida.
; Usa una etiqueta interna, por eso se declara con LOCAL.
; parametros: destinoSalida = etiqueta de salida del procedimiento
; modifica: EDX
exigirCantidadPositiva MACRO destinoSalida
    LOCAL positiva
    cmp eax, 0
    jne positiva
    mostrarYSaltar msgErrCantCero, destinoSalida
positiva:
ENDM

.data
    ; ---------------- Catalogos ---------------------------------
    numProductos DWORD 0
    codigos      BYTE 320 DUP(0)        ; "ABC-123",0
    nombres      BYTE 320 DUP(0)        ; hasta 25 caracteres + 00h
    precios      DWORD 80 DUP(0)        ; centavos
    existencias  DWORD 80 DUP(0)        ; unidades

    ; ---------------- Datos de la sesion ---------------------------------
    ingresos     DWORD 0                ; centavos acumulados por ventas
    cambios      DWORD 0                ; 1 si hay cambios sin guardar
 
    ; ---------------- Captura temporal ----------------
    nuevoCodigo  BYTE 8 DUP(0)
    nuevoNombre  BYTE 32 DUP(0)
    nuevoPrecio  DWORD 0
    nuevaExist   DWORD 0
 
    ; ---------------- Variables de trabajo -------------------------------
    prodOffset     DWORD 0
    ventaCantidad  DWORD 0
    ventaBase      DWORD 0
    ventaMitades   DWORD 0
    ventaDescuento DWORD 0
    ventaFinal     DWORD 0
    resUnidades    DWORD 0
    resValor       DWORD 0
 
    ; ---------------- Buffers --------------------------------------------
    bufEntrada   BYTE 256 DUP(0)        ; lo que captura ReadString
    bufNum       BYTE 16 DUP(0)         ; cadenas decimales / importes
    campo        BYTE 32 DUP(0)         ; campo leido del archivo
    delim        BYTE 0                 ; delimitador que termino un campo
 
    ; ---------------- Archivo --------------------------------------------
    archivoNombre BYTE "inventario.txt",0
    encabezado    BYTE "INV1",0Dh,0Ah,0
    archivoHandle DWORD 0
    archivoLen    DWORD 0
    bytesLeidos   DWORD 0
    lecturaOk     DWORD 0
    escrituraOk   DWORD 0
    bufArchivo    BYTE 520 DUP(0)       ; se leen como maximo 512 bytes
 
    ; Catalogo temporal: aqui se valida el archivo antes de reemplazar
    tmpCantidad  DWORD 0
    tmpCodigos   BYTE 320 DUP(0)
    tmpNombres   BYTE 320 DUP(0)
    tmpPrecios   DWORD 80 DUP(0)
    tmpExist     DWORD 80 DUP(0)
 
    ; ---------------- Mensajes -------------------------------------------
    msgMenu BYTE 0Dh,0Ah,"===== ABARROTES: VENTAS E INVENTARIO =====",0Dh,0Ah
            BYTE "1. Registrar producto",0Dh,0Ah
            BYTE "2. Mostrar inventario",0Dh,0Ah
            BYTE "3. Buscar producto por codigo",0Dh,0Ah
            BYTE "4. Recibir mercancia",0Dh,0Ah
            BYTE "5. Vender producto",0Dh,0Ah
            BYTE "6. Resumen",0Dh,0Ah
            BYTE "7. Guardar inventario",0Dh,0Ah
            BYTE "8. Cargar inventario",0Dh,0Ah
            BYTE "0. Salir",0Dh,0Ah
            BYTE "Promocion: en cada grupo de 3 unidades, la tercera a mitad de precio.",0Dh,0Ah
            BYTE "Opcion: ",0
    msgOpcionInv BYTE 0Dh,0Ah,"Opcion no valida.",0Dh,0Ah,0
    msgDespedida BYTE 0Dh,0Ah,"Hasta luego.",0Dh,0Ah,0
    msgConfSalir BYTE "Hay cambios sin guardar. Salir de todos modos? (S/N): ",0
    msgConfCargar BYTE "Hay cambios sin guardar que se perderan al cargar. Continuar? (S/N): ",0
 
    msgPedirCodigo   BYTE 0Dh,0Ah,"Codigo (3 letras mayusculas, guion y 3 digitos, ej. GAL-101): ",0
    msgPedirNombre   BYTE "Nombre (1 a 25 caracteres, sin ;): ",0
    msgPedirPrecio   BYTE "Precio en MXN (ej. 185.50, de 0.01 a 9999.99): ",0
    msgPedirExist    BYTE "Existencia inicial (0 a 100): ",0
    msgPedirCantidad BYTE "Cantidad (entero mayor que cero): ",0
 
    msgErrCodigo      BYTE "Error: codigo invalido. Use el formato ABC-123 con letras mayusculas.",0Dh,0Ah,0
    msgErrNombre      BYTE "Error: nombre invalido (1 a 25 caracteres, sin ; ni espacio inicial).",0Dh,0Ah,0
    msgErrPrecioFmt   BYTE "Error: formato de precio invalido (enteros o hasta 2 decimales con punto).",0Dh,0Ah,0
    msgErrPrecioRango BYTE "Error: precio fuera de rango (0.01 a 9999.99 MXN).",0Dh,0Ah,0
    msgErrNum         BYTE "Error: escriba solo digitos (sin espacios, signos ni letras).",0Dh,0Ah,0
    msgErrDesb        BYTE "Error: el valor es demasiado grande.",0Dh,0Ah,0
    msgErrExistRango  BYTE "Error: la existencia debe estar entre 0 y 100.",0Dh,0Ah,0
    msgErrDup         BYTE "Error: ya existe un producto con ese codigo.",0Dh,0Ah,0
    msgErrLleno       BYTE "Error: el catalogo esta lleno (maximo 10 productos).",0Dh,0Ah,0
    msgNoExiste       BYTE "Error: no existe un producto con ese codigo.",0Dh,0Ah,0
    msgErrCantCero    BYTE "Error: la cantidad debe ser mayor que cero.",0Dh,0Ah,0
    msgErrExcede      BYTE "Error: la existencia resultante superaria 100 unidades.",0Dh,0Ah,0
    msgErrSinStock    BYTE "Error: existencias insuficientes.",0Dh,0Ah,0
    msgErrDesbVenta   BYTE "Error: desbordamiento en el calculo; venta rechazada.",0Dh,0Ah,0
    msgErrIngDesb     BYTE "Error: los ingresos acumulados se desbordarian; venta rechazada.",0Dh,0Ah,0
    msgErrDesbResumen BYTE "Error: desbordamiento al calcular el valor del inventario.",0Dh,0Ah,0
 
    msgAltaOk     BYTE "Producto registrado.",0Dh,0Ah,0
    msgRecibidoOk BYTE "Mercancia recibida. Nueva existencia: ",0
    msgVentaOk    BYTE "Venta registrada. Existencia restante: ",0
    msgSinProd    BYTE "No hay productos registrados.",0Dh,0Ah,0
    msgTituloInv  BYTE 0Dh,0Ah,"--- INVENTARIO ---",0Dh,0Ah,0
    msgSep        BYTE " | ",0
    msgExistencia BYTE "Existencia: ",0
    msgPeso       BYTE "$",0
    msgMXN        BYTE " MXN",0
 
    msgImporteBase BYTE "Importe base: ",0
    msgPromo       BYTE "Promocion aplicada. Unidades a mitad de precio: ",0
    msgSinPromo    BYTE "Sin promocion (se requieren 3 o mas unidades).",0Dh,0Ah,0
    msgDescuento   BYTE "Descuento: ",0
    msgTotal       BYTE "Importe final: ",0
 
    msgTituloRes   BYTE 0Dh,0Ah,"--- RESUMEN ---",0Dh,0Ah,0
    msgUnidades    BYTE "Unidades disponibles: ",0
    msgValorInv    BYTE "Valor total del inventario: ",0
    msgIngresos    BYTE "Ingresos de la sesion: ",0
 
    msgGuardado      BYTE "Inventario guardado en inventario.txt.",0Dh,0Ah,0
    msgErrCrear      BYTE "Error: no se pudo crear inventario.txt.",0Dh,0Ah,0
    msgErrEscribir   BYTE "Error: no se escribieron todos los bytes del archivo.",0Dh,0Ah,0
    msgErrCerrar     BYTE "Error: no se pudo cerrar el archivo.",0Dh,0Ah,0
    msgNoArchivo     BYTE "No se encontro o no se pudo abrir inventario.txt. El catalogo actual no cambio.",0Dh,0Ah,0
    msgErrLeer       BYTE "Error al leer el archivo. El catalogo actual no cambio.",0Dh,0Ah,0
    msgArchivoInv    BYTE "El archivo es invalido o esta danado. El catalogo actual no cambio.",0Dh,0Ah,0
    msgCargado       BYTE "Inventario cargado. Productos: ",0

.code
main PROC
    menu:
    mov edx, OFFSET msgMenu
    call WriteString
    call leerLinea
    cmp eax, 1
    jne mn_invalida
    mov al, bufEntrada
    cmp al, '1'
    je mn_alta
    cmp al, '2'
    je mn_inventario
    cmp al, '3'
    je mn_buscar
    cmp al, '4'
    je mn_recibir
    cmp al, '5'
    je mn_vender
    cmp al, '6'
    je mn_resumen
    cmp al, '7'
    je mn_guardar
    cmp al, '8'
    je mn_cargar
    cmp al, '0'
    je mn_salir
mn_invalida:
    mov edx, OFFSET msgOpcionInv
    call WriteString
    jmp menu
mn_alta:
    call altaProducto
    jmp menu
mn_inventario:
    call mostrarInventario
    jmp menu
mn_buscar:
    call buscarProducto
    jmp menu
mn_recibir:
    call recibirMercancia
    jmp menu
mn_vender:
    call venderProducto
    jmp menu
mn_resumen:
    call mostrarResumen
    jmp menu
mn_guardar:
    call guardarArchivo
    jmp menu
mn_cargar:
    call cargarArchivo
    jmp menu
mn_salir:
    cmp cambios, 0
    je mn_fin
    mov edx, OFFSET msgConfSalir    ; avisar de cambios sin guardar
    call confirmarSN
    cmp eax, 0
    je menu
mn_fin:
    mov edx, OFFSET msgDespedida
    call WriteString
    exit
main ENDP

; -------------------- PROCEDIMIENTOS ------------------------------


; -------------------- Leer Linea: --------------------------
;  Lee una linea de texto desde la consola y la guarda en bufEntrada
; salida: EAX = cantidad de caracteres leidos (el texto queda en bufEntrada)
; conserva (USES): ECX, EDX
leerLinea PROC USES ecx edx
    mov edx, OFFSET bufEntrada
    mov ecx, SIZEOF bufEntrada - 1
    call ReadString
    ret
leerLinea ENDP

; -------------------- ConvertirDecimal: --------------------------
;  convierte un valor decimal en una cadena de caracteres ASCII
; entrada: EAX = valor decimal a convertir | ESI = puntero al buffer de salida
; salida:  EAX = longitud de la cadena

; conserva (USES): EBX, ECX, EDX, ESI
convertirDecimal PROC USES ebx ecx edx esi
    mov ebx, 10
    mov ecx, 0
cd_extraer:
    mov edx, 0
    div ebx
    push edx
    inc ecx
    cmp eax, 0
    jne cd_extraer
    mov eax, ecx
cd_escribir:
    pop edx                         
    add dl, '0'
    mov [esi], dl
    inc esi
    loop cd_escribir
    mov dl, 0
    mov [esi], dl
    ret
convertirDecimal ENDP

; -------------------- Centavos a cadena: --------------------------
; Valor de los centavos a una cadena de caracteres ASCII con formato "cantidad.cc"
; entrada: EAX = centavos | ESI = puntero al buffer de salida
; conserva (USES): EAX, EBX, EDX, ESI
centavosACadena PROC USES eax ebx edx esi
    mov edx, 0
    mov ebx, 100
    div ebx
    push edx
    call convertirDecimal
    add esi, eax
    mov al, '.'
    mov [esi], al
    inc esi
    pop eax
    mov edx, 0
    mov ebx, 10
    div ebx
    add al, '0'
    mov [esi], al
    inc esi
    add dl, '0'
    mov [esi], dl
    inc esi
    mov al, 0
    mov [esi], al
    ret
centavosACadena ENDP

; -------------------- Mostrar Entero --------------------------
; mostrarEntero: imprime un entero sin signo con WriteString.
; entrada:  EAX = numero

; conserva (USES): EAX, EDX, ESI
mostrarEntero PROC USES eax edx esi
    mov esi, OFFSET bufNum
    call convertirDecimal
    mostrarTexto bufNum
    ret
mostrarEntero ENDP

; -------------------- Mostrar importe --------------------------
; imprime un importe como "$185.50 MXN".
; entrada:  EAX = importe en centavos
; conserva (USES): EAX, EDX, ESI
mostrarImporte PROC USES eax edx esi
    mov esi, OFFSET bufNum
    call centavosACadena
    mostrarTexto msgPeso
    mostrarTexto bufNum
    mostrarTexto msgMXN
    ret
mostrarImporte ENDP

; -------------------- Cadena a entero --------------------------
; entrada:  ESI = cadena
; salida: EAX = valor | EDX = 0 correcto, 1 formato invalido, 2 desbordamiento
; conserva (USES): EBX, ECX, ESI, EDI
cadenaAEntero PROC USES ebx ecx esi edi
    mov edi, 0
    mov ecx, 0
cae_sig:
    mov al, [esi]
    cmp al, 0
    je cae_fin
    saltarSiAlFuera '0', '9', cae_formato
    acumularDigito cae_desb
    inc esi
    inc ecx
    jmp cae_sig
cae_fin:
    cmp ecx, 0
    je cae_formato
    mov eax, edi
    mov edx, 0
    jmp cae_salir
cae_formato:
    mov eax, 0
    mov edx, 1
    jmp cae_salir
cae_desb:
    mov eax, 0
    mov edx, 2
cae_salir:
    ret
cadenaAEntero ENDP

; -------------------- Cadena a precio --------------------------
; "185.50" -> 18550 centavos
; entrada: esi = cadena
; salida: eax = centavos, edx = 0 correcto, 1 formato invalido, 2 fuera de rango
; conserva (USES): EBX, ECX, ESI, EDI
cadenaAPrecio PROC USES ebx ecx esi edi
    mov edi, 0 ; pesos
    mov ecx, 0 ; digitos de pesos
cap_pesos:
    mov al, [esi]
    saltarSiAlFuera '0', '9', cap_finPesos
    acumularDigito cap_rango
    inc esi
    inc ecx
    jmp cap_pesos
cap_finPesos:
    cmp ecx, 0 ; debe haber al menos un digito de pesos
    je cap_formato
    cmp edi, 9999
    ja cap_rango
    mov eax, edi
    mov edx, 100
    mul edx ; pesos * 100 (no desborda: <= 999900)
    mov edi, eax ; EDI = centavos acumulados
    mov al, [esi]
    cmp al, 0
    je cap_validar ; sin punto: pesos enteros
    cmp al, '.'
    jne cap_formato ; cualquier otro caracter
    inc esi
    mov al, [esi] ; primer decimal (obligatorio)
    saltarSiAlFuera '0', '9', cap_formato
    sub al, '0'
    mov ebx, 0
    mov bl, al
    mov eax, ebx
    mov edx, 10
    mul edx ; decimas * 10 centavos
    add edi, eax
    inc esi
    mov al, [esi] ; segundo decimal (opcional)
    cmp al, 0
    je cap_validar
    saltarSiAlFuera '0', '9', cap_formato
    sub al, '0'
    mov ebx, 0
    mov bl, al
    add edi, ebx
    inc esi
    mov al, [esi] 
    cmp al, 0 
    jne cap_formato                 
cap_validar:
    cmp edi, 1
    jb cap_rango
    cmp edi, 999999
    ja cap_rango
    mov eax, edi
    mov edx, 0
    jmp cap_salir
cap_formato:
    mov eax, 0
    mov edx, 1
    jmp cap_salir
cap_rango:
    mov eax, 0
    mov edx, 2
cap_salir:
    ret
cadenaAPrecio ENDP

; -------------------- Validar codigo --------------------------
; entrada: esi = cadena
; salida: EDX = 0 (si es valida), 1 (si es invalida)
; conserva (USES): ECX, ESI
validarCodigo PROC USES ecx esi
    mov ecx, 3
vc_letras:
    mov al, [esi]
    saltarSiAlFuera 'A', 'Z', vc_malo
    inc esi
    loop vc_letras
    mov al, [esi]
    cmp al, '-'
    jne vc_malo
    inc esi
    mov ecx, 3
vc_digitos:
    mov al, [esi]
    saltarSiAlFuera '0', '9', vc_malo
    inc esi
    loop vc_digitos
    mov al, [esi]
    cmp al, 0 ; no puede haber mas caracteres
    jne vc_malo
    mov edx, 0
    jmp vc_salir
vc_malo:
    mov edx, 1
vc_salir:
    ret
validarCodigo ENDP


; -------------------- Validar nombre --------------------------
; entrada: esi = cadena
; salida: edx = 0 (si es valido), 1 (si es invalida)
; conserva (USES): ECX, ESI
validarNombre PROC USES ecx esi
    mov ecx, 0 ; longitud
    mov al, [esi]
    cmp al, 0 ; vacio
    je vn_malo
    cmp al, ' ' ; no puede iniciar con espacio
    je vn_malo
vn_sig:
    mov al, [esi]
    cmp al, 0
    je vn_fin
    cmp al, 20h
    jb vn_malo
    cmp al, ';'
    je vn_malo
    cmp al, 7Fh
    je vn_malo
    inc esi
    inc ecx
    jmp vn_sig
vn_fin:
    cmp ecx, 25
    ja vn_malo
    mov edx, 0
    jmp vn_salir
vn_malo:
    mov edx, 1
vn_salir:
    ret
validarNombre ENDP

; -------------------- copiar cadena --------------------------
; copia una cadena
; entrada: EDX = cadena origen, EDI = destino
; conserva (USES): EAX, EDX, EDI
copiarCadena PROC USES eax edx edi
cc_sig:
    mov al, [edx]
    mov [edi], al
    inc edx
    inc edi
    cmp al, 0
    jne cc_sig
    ret
copiarCadena ENDP


; -------------------- anexar Cadena --------------------------
; agrega una cadena al final de un buffer
; entrada: EDX = cadena origen, EDI = cursor de destino
; salida: EDI = cursor avanzado despues del ultimo caracter copiado
; conserva (USES): EAX, EDX
anexarCadena PROC USES eax edx
ac_sig:
    mov al, [edx]
    cmp al, 0
    je ac_fin
    mov [edi], al
    inc edx
    inc edi
    jmp ac_sig
ac_fin:
    ret
anexarCadena ENDP

; -------------------- copiar Bloque --------------------------
; copia ECX bytes de ESI a EDI
; entrada: ESI = origen, EDI = destino, ECX = cantidad de bytes
; conserva (USES): EAX, ECX, ESI, EDI
copiarBloque PROC USES eax ecx esi edi
cb_sig:
    mov al, [esi]
    mov [edi], al
    inc esi
    inc edi
    loop cb_sig
    ret
copiarBloque ENDP

; -------------------- Buscar codigo --------------------------
; recorre los productos con ESI (0, 32, 64, ...) hasta el limite cantidad*32 y compara el codigo caracter por caracter.
; entrada: EDI = codigo buscado (cadena) | EDX = base del arreglo de codigos | ECX = cantidad de productos de ese arreglo
; Salida: EAX = 1 encontrado,  0 no encontrado | ESI = desplazamiento del producto (solo si EAX = 1)
; conserva (USES): EBX, ECX
buscarCodigo PROC USES ebx ecx
    shl ecx, 5 ; limite en bytes (cantidad * 32)
    mov esi, 0
bc_sig:
    cmp esi, ecx
    jae bc_no
    mov ebx, edx
    add ebx, esi ; EBX = codigo del producto actual
    push edi
bc_cmp:
    mov al, [ebx]
    cmp al, [edi]
    jne bc_dif
    cmp al, 0 ; iguales hasta el 00h: coincide
    je bc_igual
    inc ebx
    inc edi
    jmp bc_cmp
bc_dif:
    pop edi
    add esi, 32 ; siguiente producto
    jmp bc_sig
bc_igual:
    pop edi
    mov eax, 1
    jmp bc_salir
bc_no:
    mov eax, 0
bc_salir:
    ret
buscarCodigo ENDP

; -------------------- pedir codigo --------------------------
; solicita un codigo y valida su formato
; Salida: EDX = 0 valido,  1 invalido (el error ya se mostro)
; conserva (USES): EAX, ESI
pedirCodigo PROC USES eax esi
    mostrarTexto msgPedirCodigo
    call leerLinea
    mov esi, OFFSET bufEntrada
    call validarCodigo
    cmp edx, 0
    je pco_fin
    mostrarTexto msgErrCodigo
    mov edx, 1
pco_fin:
    ret
pedirCodigo ENDP

; -------------------- pedir numero --------------------------
; solicita un numero y lo convierte
; entrada: EDX = mensaje de solicitud
; Salida: EAX = valor, EDX = 0 correcto, distinto de 0 si la entrada fue invalida (el error ya se mostro)
; conserva (USES): ESI
pedirNumero PROC USES esi
    call WriteString
    call leerLinea
    mov esi, OFFSET bufEntrada
    call cadenaAEntero
    cmp edx, 0
    je pn_fin
    cmp edx, 1
    jne pn_desb
    mostrarTexto msgErrNum
    mov edx, 1
    jmp pn_fin
pn_desb:
    mostrarTexto msgErrDesb
    mov edx, 2
pn_fin:
    ret
pedirNumero ENDP

; -------------------- confirmar S/N --------------------------
; Muestra una pregunta y lee la respuesta
; entrada: EDX = pregunta
; Salida: EAX = 1 si responde si, 0 en cualquier otro caso
confirmarSN PROC
    call WriteString
    call leerLinea
    cmp eax, 1
    jne cn_no
    mov al, bufEntrada
    cmp al, 'S'
    je cn_si
    cmp al, 's'
    je cn_si
cn_no:
    mov eax, 0
    ret
cn_si:
    mov eax, 1
    ret
confirmarSN ENDP

; -------------------- mostrar producto --------------------------
; Muestra la información de un producto
; entrada: ESI = desplazamiento del producto (indice * 32)
; conserva (USES): EAX, EDX
mostrarProducto PROC USES eax edx
    mov edx, OFFSET codigos
    add edx, esi ; codigos[ESI]
    call WriteString
    mostrarTexto msgSep
    mov edx, OFFSET nombres
    add edx, esi ; nombres[ESI]
    call WriteString
    mostrarTexto msgSep
    mov eax, precios[esi] ; precios[ESI]
    call mostrarImporte
    mostrarTexto msgSep
    imprimirEntero msgExistencia, existencias[esi]    ; existencias[ESI]
    ret
mostrarProducto ENDP

; -------------------- mostrar inventario --------------------------
; Muestra la información de todos los productos
; entrada: nada
; conserva (USES): EAX, EDX, ESI
mostrarInventario PROC USES eax edx esi
    cmp numProductos, 0
    jne mi_hay
    mostrarYSaltar msgSinProd, mi_fin
mi_hay:
    mostrarTexto msgTituloInv
    mov esi, 0
mi_sig:
    call mostrarProducto
    add esi, 32
    calcularDesplazamiento eax, numProductos    ; limite = productos * 32
    cmp esi, eax
    jb mi_sig
mi_fin:
    ret
mostrarInventario ENDP

; -------------------- alta de un producto --------------------------
; registra un producto nuevo: captura y valida codigo, nombre, precio y existencia. Los datos se guardan en variables temporales y solo se copian al 
; catalogo al final, por eso un rechazo no deja cambios parciales.
; conserva (USES): EAX, ECX, EDX, ESI, EDI
altaProducto PROC USES eax ecx edx esi edi
    cmp numProductos, 10  ; capacidad maxima
    jb al_hay
    mostrarYSaltar msgErrLleno, al_fin
al_hay:
    call pedirCodigo
    saltarSiError al_fin
    buscarEnCatalogo    ; rechazar codigo duplicado
    cmp eax, 0
    je al_nuevo
    mostrarYSaltar msgErrDup, al_fin
al_nuevo:
    mov edx, OFFSET bufEntrada
    mov edi, OFFSET nuevoCodigo
    call copiarCadena
    mostrarTexto msgPedirNombre    ; nombre
    call leerLinea
    mov esi, OFFSET bufEntrada
    call validarNombre
    cmp edx, 0
    je al_nomOk
    mostrarYSaltar msgErrNombre, al_fin
al_nomOk:
    mov edx, OFFSET bufEntrada
    mov edi, OFFSET nuevoNombre
    call copiarCadena
    mostrarTexto msgPedirPrecio    ; precio
    call leerLinea
    mov esi, OFFSET bufEntrada
    call cadenaAPrecio
    cmp edx, 0
    je al_preOk
    cmp edx, 1
    jne al_preRango
    mostrarYSaltar msgErrPrecioFmt, al_fin
al_preRango:
    mostrarYSaltar msgErrPrecioRango, al_fin
al_preOk:
    mov nuevoPrecio, eax
    pedirNumeroCon msgPedirExist    ; existencia 0 a 100
    saltarSiError al_fin
    cmp eax, 100
    jbe al_exOk
    mostrarYSaltar msgErrExistRango, al_fin
al_exOk:
    mov nuevaExist, eax
    calcularDesplazamiento eax, numProductos    ; todo valido: copiar al catalogo
    mov esi, eax ; ESI = desplazamiento del nuevo producto
    mov edx, OFFSET nuevoCodigo
    mov edi, OFFSET codigos
    add edi, esi
    call copiarCadena
    mov edx, OFFSET nuevoNombre
    mov edi, OFFSET nombres
    add edi, esi
    call copiarCadena
    mov eax, nuevoPrecio
    mov precios[esi], eax
    mov eax, nuevaExist
    mov existencias[esi], eax
    inc numProductos
    mov cambios, 1
    mostrarTexto msgAltaOk
al_fin:
    ret
altaProducto ENDP

; -------------------- buscar producto --------------------------
; busca por codigo y muestra el producto
; conserva (USES): EAX, ECX, EDX, ESI, EDI
buscarProducto PROC USES eax ecx edx esi edi
    localizarProducto bp_fin
    call mostrarProducto  ; ESI = desplazamiento encontrado
bp_fin:
    ret
buscarProducto ENDP

; -------------------- recibir mercancia --------------------------
; aumenta las unidades existentes a un producto sin exceder las 100
; conserva (USES): EAX, ECX, EDX, ESI, EDI
recibirMercancia PROC USES eax ecx edx esi edi
    localizarProducto rm_fin
    mov prodOffset, esi
    call mostrarProducto
    pedirNumeroCon msgPedirCantidad
    saltarSiError rm_fin
    exigirCantidadPositiva rm_fin
    mov esi, prodOffset
    add eax, existencias[esi]  ; existencia + cantidad
    jc rm_excede   ; desbordamiento de 32 bits
    cmp eax, 100
    ja rm_excede
    mov existencias[esi], eax ; se acepta: actualizar
    mov cambios, 1
    mostrarTexto msgRecibidoOk
    mov esi, prodOffset
    mov eax, existencias[esi]
    call mostrarEntero
    call Crlf
    jmp rm_fin
rm_excede:
    mostrarTexto msgErrExcede
rm_fin:
    ret
recibirMercancia ENDP

; -------------------- Vender Producto --------------------------
; funcion de venta del producto
; aquí aplica regla de negocio: cada tercera unidad cuesta la mitad
; conserva (USES): EAX, EBX, ECX, EDX, ESI, EDI
venderProducto PROC USES eax ebx ecx edx esi edi
    localizarProducto vp_fin
    mov prodOffset, esi
    call mostrarProducto
    pedirNumeroCon msgPedirCantidad
    saltarSiError vp_fin
    exigirCantidadPositiva vp_fin
    mov ventaCantidad, eax
    mov esi, prodOffset
    cmp eax, existencias[esi] ; cantidad <= existencia
    jbe vp_stock
    mostrarYSaltar msgErrSinStock, vp_fin
vp_stock:
    mov eax, precios[esi] ; importe base = precio * cantidad
    mov ebx, ventaCantidad
    mul ebx
    jc vp_desb
    mov ventaBase, eax
    mov eax, ventaCantidad ; mitades = cantidad / 3
    mov edx, 0
    mov ebx, 3
    div ebx
    mov ventaMitades, eax
    mov ebx, precios[esi] ; descuento = mitades * precio / 2
    mul ebx
    jc vp_desb
    mov edx, 0
    mov ebx, 2
    div ebx  ; se descarta la fraccion de centavo
    mov ventaDescuento, eax
    mov eax, ventaBase  ; importe final = base - descuento
    sub eax, ventaDescuento
    jb vp_desb
    mov ventaFinal, eax
    add eax, ingresos  ; ingresos + importe final
    jc vp_ingDesb
    mov ingresos, eax ; --- se acepta la venta ---
    mov eax, existencias[esi]
    sub eax, ventaCantidad
    mov existencias[esi], eax
    mov cambios, 1
    imprimirImporte msgImporteBase, ventaBase
    cmp ventaMitades, 0
    je vp_sinPromo
    imprimirEntero msgPromo, ventaMitades
    imprimirImporte msgDescuento, ventaDescuento
    jmp vp_total
vp_sinPromo:
    mostrarTexto msgSinPromo
vp_total:
    imprimirImporte msgTotal, ventaFinal
    mostrarTexto msgVentaOk
    mov esi, prodOffset
    mov eax, existencias[esi]
    call mostrarEntero
    call Crlf
    jmp vp_fin
vp_desb:
    mostrarYSaltar msgErrDesbVenta, vp_fin
vp_ingDesb:
    mostrarTexto msgErrIngDesb
vp_fin:
    ret
venderProducto ENDP

; -------------------- Mostrar Resumen --------------------------
; muestra un resumen de unidades, valor del inventario e ingresos de la sesion
; conserva (USES): EAX, EBX, ECX, EDX, ESI, EDI
mostrarResumen PROC USES eax ebx ecx edx esi edi
    mov ebx, 0  ; unidades
    mov edi, 0  ; valor en centavos
    mov esi, 0
mr_sig:
    calcularDesplazamiento eax, numProductos
    cmp esi, eax
    jae mr_mostrar
    add ebx, existencias[esi]
    mov eax, precios[esi]
    mov ecx, existencias[esi]
    mul ecx ; precio * existencia
    jc mr_desb
    add edi, eax
    jc mr_desb
    add esi, 32
    jmp mr_sig
mr_mostrar:
    mov resUnidades, ebx
    mov resValor, edi
    mostrarTexto msgTituloRes
    imprimirEntero msgUnidades, resUnidades
    imprimirImporte msgValorInv, resValor
    imprimirImporte msgIngresos, ingresos
    jmp mr_fin
mr_desb:
    mostrarTexto msgErrDesbResumen
mr_fin:
    ret
mostrarResumen ENDP

; -------------------- Leer campo --------------------------
; copia caracteres desde la posicion ESI hasta encontrar ';', CR (0Dh), LF (0Ah) o el fin de la cadena (00h). El campo queda en "campo" con su 00h.
; entrada: ESI = posicion actual dentro de bufArchivo
; salida:  ESI = posicion del delimitador encontrado | AL = ese delimitador | EDX = 0 correcto, 1 si el campo tiene mas de 30 caracteres
; conserva (USES): EBX, EDI
leerCampo PROC USES ebx edi
    mov edi, OFFSET campo
    mov ebx, 0                      ; longitud del campo
lc_sig:
    mov al, [esi]
    cmp al, ';'
    je lc_fin
    cmp al, 0Dh
    je lc_fin
    cmp al, 0Ah
    je lc_fin
    cmp al, 0
    je lc_fin
    cmp ebx, 30                     ; el campo debe caber en "campo"
    jae lc_largo
    mov [edi], al
    inc edi
    inc esi
    inc ebx
    jmp lc_sig
lc_fin:
    mov bl, 0
    mov [edi], bl                   ; 00h al final del campo
    mov edx, 0
    jmp lc_salir
lc_largo:
    mov edx, 1
lc_salir:
    ret
leerCampo ENDP

; -------------------- analiza archivo --------------------------
; valida el contenido de bufArchivo y lo carga en el catalogo temporal, sin tocar el catalogo real.
; salida:  EAX = 1 archivo valido, 0 invalido
; conserva (USES): EBX, ECX, EDX, ESI, EDI
analizarArchivo PROC USES ebx ecx edx esi edi
    mov tmpCantidad, 0
    mov esi, OFFSET bufArchivo
    mov edi, OFFSET encabezado
    mov ecx, 6                      ; "INV1" + CR + LF
aa_enc:
    mov al, [esi]
    cmp al, [edi]
    jne aa_malo
    inc esi
    inc edi
    loop aa_enc
aa_linea:
    mov al, [esi]
    cmp al, 0                       ; fin del archivo
    je aa_bien
    cmp tmpCantidad, 10             ; mas de 10 productos
    jae aa_malo
    ; ---------- campo 1: codigo ----------
    call leerCampo
    saltarSiError aa_malo
    cmp al, ';'
    jne aa_malo
    inc esi                         ; saltar el ';'
    push esi
    mov esi, OFFSET campo
    call validarCodigo
    pop esi
    saltarSiError aa_malo
    push esi                        ; codigo repetido dentro del archivo
    mov edi, OFFSET campo
    mov edx, OFFSET tmpCodigos
    mov ecx, tmpCantidad
    call buscarCodigo
    pop esi
    cmp eax, 0
    jne aa_malo
    calcularDesplazamiento eax, tmpCantidad
    mov edi, OFFSET tmpCodigos
    add edi, eax
    mov edx, OFFSET campo
    call copiarCadena
    ; ---------- campo 2: nombre ----------
    call leerCampo
    saltarSiError aa_malo
    cmp al, ';'
    jne aa_malo
    inc esi
    push esi
    mov esi, OFFSET campo
    call validarNombre
    pop esi
    saltarSiError aa_malo
    calcularDesplazamiento eax, tmpCantidad
    mov edi, OFFSET tmpNombres
    add edi, eax
    mov edx, OFFSET campo
    call copiarCadena
    ; ---------- campo 3: precio ----------
    call leerCampo
    saltarSiError aa_malo
    cmp al, ';'
    jne aa_malo
    inc esi
    push esi
    mov esi, OFFSET campo
    call cadenaAPrecio              ; EAX = centavos, EDX = estado
    pop esi
    saltarSiError aa_malo
    calcularDesplazamiento ebx, tmpCantidad
    mov tmpPrecios[ebx], eax
    ; ---------- campo 4: existencia ----------
    call leerCampo
    saltarSiError aa_malo
    mov delim, al                   ; debe ser CR o fin de archivo
    push esi
    mov esi, OFFSET campo
    call cadenaAEntero
    pop esi
    saltarSiError aa_malo
    cmp eax, 100
    ja aa_malo
    calcularDesplazamiento ebx, tmpCantidad
    mov tmpExist[ebx], eax
    inc tmpCantidad                 ; la linea completa es valida
    ; ---------- fin de linea ----------
    mov al, delim
    cmp al, 0
    je aa_linea                     ; ultima linea sin CR LF
    cmp al, 0Dh
    jne aa_malo
    inc esi
    mov al, [esi]
    cmp al, 0Ah
    jne aa_malo
    inc esi
    jmp aa_linea
aa_bien:
    mov eax, 1
    jmp aa_salir
aa_malo:
    mov eax, 0
aa_salir:
    ret
analizarArchivo ENDP

; -------------------- guardar archivo --------------------------
; prepara el texto del catalogo en el buffer de archivo y lo escribe
; conserva (USES): EAX, ECX, EDX, ESI, EDI
guardarArchivo PROC USES eax ecx edx esi edi
    mov edi, OFFSET bufArchivo      ; EDI = cursor de escritura
    mov edx, OFFSET encabezado
    call anexarCadena               ; "INV1" CR LF
    mov esi, 0
ga_prod:
    calcularDesplazamiento eax, numProductos
    cmp esi, eax
    jae ga_listo
    mov prodOffset, esi
    mov edx, OFFSET codigos
    add edx, esi
    call anexarCadena               ; codigo
    anexarCaracter 3Bh
    mov edx, OFFSET nombres
    add edx, esi
    call anexarCadena               ; nombre
    anexarCaracter 3Bh
    mov eax, precios[esi]
    mov esi, OFFSET bufNum
    call centavosACadena            ; "pesos.cc"
    mov edx, OFFSET bufNum
    call anexarCadena
    mov esi, prodOffset
    anexarCaracter 3Bh
    mov eax, existencias[esi]
    mov esi, OFFSET bufNum
    call convertirDecimal           ; existencia
    mov edx, OFFSET bufNum
    call anexarCadena
    mov esi, prodOffset
    anexarCaracter 0Dh
    anexarCaracter 0Ah
    add esi, 32
    jmp ga_prod
ga_listo:
    mov eax, edi
    sub eax, OFFSET bufArchivo      ; longitud = cursor - inicio
    mov archivoLen, eax
    mov edx, OFFSET archivoNombre
    call CreateOutputFile
    cmp eax, INVALID_HANDLE_VALUE
    jne ga_abierto
    mostrarYSaltar msgErrCrear, ga_fin
ga_abierto:
    mov archivoHandle, eax
    mov edx, OFFSET bufArchivo
    mov ecx, archivoLen
    call WriteToFile
    jc ga_errEsc                    ; CF = 1: error
    cmp eax, archivoLen             ; EAX = bytes escritos
    jne ga_errEsc
    mov escrituraOk, 1
    jmp ga_cerrar
ga_errEsc:
    mov escrituraOk, 0
ga_cerrar:
    mov eax, archivoHandle
    call CloseFile
    cmp eax, 0
    je ga_errCerrar
    cmp escrituraOk, 0
    je ga_msgEsc
    mov cambios, 0                  ; guardado completo
    mostrarYSaltar msgGuardado, ga_fin
ga_errCerrar:
    mostrarYSaltar msgErrCerrar, ga_fin
ga_msgEsc:
    mostrarTexto msgErrEscribir
ga_fin:
    ret
guardarArchivo ENDP

; -------------------- cargar archivo --------------------------
; lee el contenido del archivo y lo carga si es valido
; conserva (USES): EAX, ECX, EDX, ESI, EDI
cargarArchivo PROC USES eax ecx edx esi edi
    cmp cambios, 0
    je ca_abrir
    preguntarSN msgConfCargar
    cmp eax, 0
    je ca_fin
ca_abrir:
    mov edx, OFFSET archivoNombre
    call OpenInputFile
    cmp eax, INVALID_HANDLE_VALUE
    jne ca_abierto
    mostrarYSaltar msgNoArchivo, ca_fin    ; archivo ausente
ca_abierto:
    mov archivoHandle, eax
    mov edx, OFFSET bufArchivo
    mov ecx, 512                    ; capacidad de lectura (buffer de 520)
    call ReadFromFile
    jc ca_errLeer
    mov bytesLeidos, eax
    mov lecturaOk, 1
    jmp ca_cerrar
ca_errLeer:
    mov lecturaOk, 0
ca_cerrar:
    mov eax, archivoHandle
    call CloseFile
    cmp eax, 0
    je ca_errCerrar
    cmp lecturaOk, 0
    je ca_msgLeer
    cmp bytesLeidos, 512            ; no cupo todo el archivo
    jae ca_invalido
    mov esi, bytesLeidos
    mov al, 0
    mov bufArchivo[esi], al         ; 00h despues del ultimo byte leido
    call analizarArchivo
    cmp eax, 0
    je ca_invalido
    copiarArreglo tmpCodigos, codigos    ; archivo valido: reemplazar catalogo
    copiarArreglo tmpNombres, nombres
    copiarArreglo tmpPrecios, precios
    copiarArreglo tmpExist, existencias
    mov eax, tmpCantidad
    mov numProductos, eax
    mov cambios, 0
    imprimirEntero msgCargado, numProductos
    jmp ca_fin
ca_invalido:
    mostrarYSaltar msgArchivoInv, ca_fin
ca_msgLeer:
    mostrarYSaltar msgErrLeer, ca_fin
ca_errCerrar:
    mostrarTexto msgErrCerrar
ca_fin:
    ret
cargarArchivo ENDP



END main