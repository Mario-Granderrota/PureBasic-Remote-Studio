EnableExplicit
#SondaBase=1
XIncludeFile "../nucleo1_base/instalador/InstalarBase.pb"
OpenConsole()
If Not IPv4Base("10.8.0.2") Or Not IPv4Base("192.168.1.10"): End 1: EndIf
If IPv4Base("10.8.0.256") Or IPv4Base("10.08.0.2") Or IPv4Base("10.8.0.2/32") Or IPv4Base(~"10.8.0.2\n"): End 1: EndIf
If IPv4Base("0.0.0.0") Or IPv4Base("255.255.255.255") Or IPv4Base("1.2.3"): End 1: EndIf
PrintN("CORRECTO: validacion de direcciones para authorized_keys.")
