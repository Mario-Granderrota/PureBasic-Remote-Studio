DeclareModule Transferencias
  UseModule Modelo
  Declare.i PrepararSubida(*s.Solicitud,obj.i)
  Declare GuardarDescarga(*s.Solicitud,jRespuesta.i)
EndDeclareModule
Module Transferencias
  UseModule Modelo
Procedure.i PrepararSubida(*s.Solicitud,obj.i)
  ; CONTRATO C77: la transferencia es responsable de bytes, límites y huellas; no inicia conexiones ni decide la operación remota.
  Protected f.i,tam.q,*datos,n.i,huella.s
      f = ReadFile(#PB_Any,*s\local)
      If Not f : *s\errorTransporte = "No se pudo leer el archivo" : ProcedureReturn #False : EndIf
      tam = Lof(f)
      If tam < 0 Or tam > #MaxArchivo
        CloseFile(f) : *s\errorTransporte = "Máximo 8 MiB por archivo" : ProcedureReturn #False
      EndIf
      *datos = AllocateMemory(tam + 1)
      If Not *datos : CloseFile(f) : *s\errorTransporte = "Memoria insuficiente" : ProcedureReturn #False : EndIf
      n = ReadData(f,*datos,tam) : CloseFile(f)
      If n <> tam : FreeMemory(*datos) : *s\errorTransporte = "Lectura incompleta" : ProcedureReturn #False : EndIf
      huella=LCase(Fingerprint(*datos,tam,#PB_Cipher_SHA2,256))
      If *s\huellaLocal<>"" And huella<>*s\huellaLocal
        FreeMemory(*datos): *s\errorTransporte="El archivo local cambio despues de preparar el lote": ProcedureReturn #False
      EndIf
      Protocolo::Agregar(obj,"datos",Base64Encoder(*datos,tam))
      Protocolo::Agregar(obj,"sha256",huella)
      FreeMemory(*datos)
      ; CONTRATO C59: las escrituras automatizadas solo sustituyen una fuente si el servidor verifica la huella anterior explícita.
      Protocolo::Agregar(obj,"anterior",*s\anterior)
  ProcedureReturn #True
EndProcedure
Procedure GuardarDescarga(*s.Solicitud,jRespuesta.i)
  Protected r.i=JSONValue(jRespuesta),texto.s,huella.s,miembro.i,tam.q,*datos,n.i,temporal.s,f.i
    ; CONTRATO C97: incluso una descarga de cero bytes exige un campo datos de tipo cadena y una codificacion Base64 canonica.
    miembro=GetJSONMember(r,"datos")
    If Not miembro Or JSONType(miembro)<>#PB_JSON_String
      *s\errorTransporte="Respuesta sin datos binarios válidos" : *s\respuesta="" : ProcedureReturn
    EndIf
    texto = GetJSONString(miembro)
    huella = Protocolo::Cadena(r,"sha256")
    ; CONTRATO C119: una descarga de resultado verifica tambien la identidad por contenido solicitada, no solo el hash de la respuesta.
    If *s\origen="resultado" And (*s\ruta<>LCase(huella)+".elf" And *s\ruta<>LCase(huella)+".so")
      *s\errorTransporte="La identidad del resultado descargado no coincide" : *s\respuesta="" : ProcedureReturn
    EndIf
    miembro = GetJSONMember(r,"tam")
    If miembro And JSONType(miembro) = #PB_JSON_Number : tam = GetJSONInteger(miembro) : If GetJSONDouble(miembro) <> tam : tam = -1 : EndIf : Else : tam = -1 : EndIf
    ; CONTRATO C21: validar tamaño y SHA-256 antes de publicar; nunca guardar una descarga parcial o sobreescribir un archivo local.
    If tam < 0 Or tam > #MaxArchivo Or Len(texto) > #MaxMensaje Or FileSize(*s\local) <> -1
      *s\errorTransporte = "Descarga rechazada: tamaño no válido o destino existente"
    Else
      *datos = AllocateMemory(#MaxArchivo + 1)
      If *datos
        n = Base64Decoder(texto,*datos,#MaxArchivo + 1)
        If n = tam And Base64Encoder(*datos,n)=texto And LCase(Fingerprint(*datos,n,#PB_Cipher_SHA2,256)) = LCase(huella)
          temporal = *s\local + ".pbremote-" + Str(Random(2147483647)) + ".tmp"
          If FileSize(temporal) = -1
            f = CreateFile(#PB_Any,temporal)
            If f
              n = WriteData(f,*datos,tam) : CloseFile(f)
              If n = tam And FileSize(*s\local) = -1 And Archivos::PublicarDescarga(temporal,*s\local)
                *s\errorTransporte = ""
                RemoveJSONMember(r,"datos")
                Protocolo::Agregar(r,"mensaje","Descarga verificada y guardada")
                *s\respuesta = ComposeJSON(jRespuesta)
              Else
                DeleteFile(temporal) : *s\errorTransporte = "No se pudo publicar la descarga"
              EndIf
            Else : *s\errorTransporte = "No se pudo crear archivo temporal" : EndIf
          Else : *s\errorTransporte = "Colisión con archivo temporal" : EndIf
        Else : *s\errorTransporte = "Huella SHA-256 o tamaño incorrectos" : EndIf
        FreeMemory(*datos)
      Else : *s\errorTransporte = "Memoria insuficiente" : EndIf
    EndIf
    If *s\errorTransporte <> "" : *s\respuesta = "" : EndIf
EndProcedure
EndModule
