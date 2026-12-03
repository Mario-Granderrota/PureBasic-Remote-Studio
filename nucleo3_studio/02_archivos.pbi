DeclareModule Archivos
  Declare.s TextoUTF8(*datos,tam.i)
  Declare PublicarDescarga(temporal.s, destino.s)
EndDeclareModule
Module Archivos
CompilerIf #PB_Compiler_OS = #PB_OS_Linux
  ImportC ""
    EnlaceAtomico(*origen, *destino) As "link"
    RenombrarSinReemplazo(dirOrigen.l,*origen,dirDestino.l,*destino,banderas.l) As "renameat2"
  EndImport
CompilerEndIf
Procedure.s TextoUTF8(*datos,tam.i)
  ; CONTRATO C89: decodificar sin perdida; un NUL oculto o UTF-8 no reversible invalida la trama completa.
  Protected texto.s, *copia
  If Not *datos Or tam<=0 : ProcedureReturn "" : EndIf
  texto=PeekS(*datos,tam,#PB_UTF8 | #PB_ByteLength)
  If StringByteLength(texto,#PB_UTF8)<>tam : ProcedureReturn "" : EndIf
  *copia=UTF8(texto)
  If Not *copia : ProcedureReturn "" : EndIf
  If Not CompareMemory(*datos,*copia,tam) : texto="" : EndIf
  FreeMemory(*copia) : ProcedureReturn texto
EndProcedure
Procedure PublicarDescarga(temporal.s, destino.s)
  CompilerIf #PB_Compiler_OS = #PB_OS_Windows
    ; MoveFile no permite sustituir un destino existente (a diferencia de MoveFileEx con REPLACE_EXISTING).
    ProcedureReturn MoveFile_(temporal, destino)
  CompilerElse
    ; link(2) publica sin reemplazo, incluso si otro proceso crea el destino entre la comprobación y la publicación.
    Protected *origen=UTF8(temporal), *final=UTF8(destino), correcto.i
    If *origen And *final
      ; CONTRATO C102: publicar sin reemplazo tambien en sistemas sin enlaces duros cuando admitan RENAME_NOREPLACE; nunca degradar a rename que sobrescribe.
      correcto=Bool(RenombrarSinReemplazo(-100,*origen,-100,*final,1)=0)
      If Not correcto
        correcto=Bool(EnlaceAtomico(*origen,*final)=0)
        If correcto : DeleteFile(temporal) : EndIf
      EndIf
    EndIf
    If *origen : FreeMemory(*origen) : EndIf
    If *final : FreeMemory(*final) : EndIf
    ProcedureReturn correcto
  CompilerEndIf
  ProcedureReturn #False
EndProcedure
EndModule
