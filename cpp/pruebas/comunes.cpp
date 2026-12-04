#include "../nucleo3/cliente.hpp"
#include <iostream>
int main(){
    using namespace remoto;
    try{
        if(huella("abc")!="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")throw Error("SHA-256");
        Bytes b{
            0,255,1,128
        } ;
        if(decodificar64(base64(b))!=b)throw Error("Base64");
        auto j=analizar("{\"texto\":\"Español · Linux\",\"entero\":42,\"activo\":true}");
        if(analizar(serializar(j))!=j)throw Error("JSON UTF-8");
        bool rechazo=false;
        try{
            analizar("{\"x\":1,\"x\":2}");
        } catch(const Error&){
            rechazo=true;
        }
        if(!rechazo)throw Error("Duplicados");
        rechazo=false;
        try{
            analizar("[\"\\u0000\"]");
        } catch(const Error&){
            rechazo=true;
        }
        if(!rechazo)throw Error("NUL");
        if(!rutaValida("carpeta/Prueba.pb")||rutaValida("../escape.pb")||nombre("CON.txt"))throw Error("Rutas");
        Bytes elf(64);
        elf[0]=127;
        elf[1]='E';
        elf[2]='L';
        elf[3]='F';
        elf[4]=2;
        elf[5]=1;
        elf[16]=2;
        elf[18]=62;
        auto sh=crearSH(elf);
        if(sh.find(huella(elf))==std::string::npos||sh.find("\"$@\"")==std::string::npos)throw Error("Salida .sh");
#ifdef _WIN32
        auto s=std::string("C:/Usuarios/Prueba con espacios/á.pb");
        if(estrecho(ancho(s))!=s)throw Error("Unicode Win32");
        if(citarWindows(L"a b")!=L"\"a b\"")throw Error("Argumentos Win32");
#endif
        std::cout<<"CORRECTO: protocolo, SHA-256, Base64, UTF-8, rutas y construccion de salida. No acredita GUI ni VPS.\n";
        return 0;
    } catch(const std::exception&e){
        std::cerr<<e.what()<<'\n';
        return 1;
    }
}
