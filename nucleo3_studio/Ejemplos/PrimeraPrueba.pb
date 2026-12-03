EnableExplicit

Enumeration
  #VentanaPrincipal
  #TextoContador
  #BotonIncrementar
  #BotonReiniciar
  #BotonSalir
EndEnumeration

Define evento.i
Define contador.i = 0
Define salir.b = #False

; Crear la ventana principal
If OpenWindow(#VentanaPrincipal, 0, 0, 340, 200,
              "Mi primera ventana en PureBasic",
              #PB_Window_SystemMenu | #PB_Window_ScreenCentered)

  ; Crear los elementos graficos
  TextGadget(#TextoContador, 20, 25, 300, 40,
             "Contador: 0", #PB_Text_Center)

  ButtonGadget(#BotonIncrementar, 20, 80, 145, 35, "Incrementar")
  ButtonGadget(#BotonReiniciar, 175, 80, 145, 35, "Reiniciar")
  ButtonGadget(#BotonSalir, 20, 135, 300, 35, "Salir")

  ; Bucle principal de eventos
  Repeat

    evento = WaitWindowEvent()

    Select evento

      Case #PB_Event_CloseWindow
        salir = #True

      Case #PB_Event_Gadget

        Select EventGadget()

          Case #BotonIncrementar
            contador = contador + 1
            SetGadgetText(#TextoContador, "Contador: " + Str(contador))

          Case #BotonReiniciar
            contador = 0
            SetGadgetText(#TextoContador, "Contador: 0")

          Case #BotonSalir
            salir = #True

        EndSelect

    EndSelect

  Until salir = #True

  CloseWindow(#VentanaPrincipal)

Else

  MessageRequester("Error", "No se ha podido crear la ventana.")

EndIf

End
; IDE Options = PureBasic 6.41 (Windows - x64)
; CursorPosition = 66
; FirstLine = 33
; EnableXP
; DPIAware