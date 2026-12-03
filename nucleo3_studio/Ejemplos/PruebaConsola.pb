; Compilar como Consola Linux (.elf). Probar en el VPS desde Remote Studio.
If Not OpenConsole()
  End 1
EndIf
PrintN("Remote Studio operativo")
PrintN("PureBasic: " + Str(#PB_Compiler_Version))
PrintN("Resultado: " + Str(6 * 7))
CloseConsole()
End 0
