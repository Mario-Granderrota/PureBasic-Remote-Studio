EnableExplicit
If Not OpenWindow(0,40,40,360,160,"Prueba del visor 0.9.2",#PB_Window_SystemMenu)
  End 1
EndIf
SetWindowColor(0,RGB(20,65,125))
TextGadget(0,20,30,320,70,"Captura grafica de PureBasic en Linux"+Chr(10)+"El instalador comprobara esta pantalla.")
SetGadgetColor(0,#PB_Gadget_FrontColor,RGB(255,255,255))
SetGadgetColor(0,#PB_Gadget_BackColor,RGB(20,65,125))
Repeat
Until WaitWindowEvent()=#PB_Event_CloseWindow
