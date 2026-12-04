#include "cliente.hpp"
#include <clocale>
#include <iostream>
using namespace remoto;
int main(int argc,char**argv){
#ifdef _WIN32
    SetConsoleOutputCP(CP_UTF8);
    int cantidad=0;
    auto originales=CommandLineToArgvW(GetCommandLineW(),&cantidad);
    if(!originales)return 1;
    std::vector<std::string>unicode;
    for(int i=0;i<cantidad;++i)unicode.push_back(estrecho(originales[i]));
    LocalFree(originales);
    std::vector<char*>punteros;
    for(auto&item:unicode)punteros.push_back(item.data());
    argc=cantidad;
    argv=punteros.data();
#endif
    std::setlocale(LC_ALL,"C.UTF-8");
#ifndef _WIN32
    signal(SIGPIPE,SIG_IGN);
#endif
    try{
        if(argc==2&&std::string(argv[1])=="--version"){
            std::cout<<revision<<" / CLI C++ experimental\n";
            return 0;
        }
        if(argc<3){
            std::cerr<<"Uso: pbremote-cli perfil.json estado|proyectos|crear|listar|huellas|subir|descargar|compilar|probar|revision|borrar|renombrar|zona|zona-descargar|rpc [parametros]\n";
            return 2;
        }
        auto perfil=cargarPerfil(argv[1]);
        Cliente c(perfil);
        auto op=std::string(argv[2]);
        auto argumentoCLI=[&](int n){
            if(argc<=n)throw Error("Falta parametro CLI");
            return std::string(argv[n]);
        } ;
        Json r;
        if(op=="estado"||op=="proyectos"||op=="sdk_estado")r=c.llamar(pedido(op));
        else if(op=="crear"||op=="listar"||op=="huellas"||op=="resultados")r=c.proyecto(op,argumentoCLI(3));
        else if(op=="subir"){
            c.subirArbol(argumentoCLI(3),argumentoCLI(4),argc>5?argv[5]:"");
            r=objeto({
                {
                    "ok",true
                } ,{
                    "mensaje","Subida terminada"
                }
            } );
        } else if(op=="descargar"){
            auto b=c.descargar(argumentoCLI(3),argumentoCLI(4),argc>6?argv[6]:"proyecto");
            guardarLocal(argumentoCLI(5),b);
            r=objeto({
                {
                    "ok",true
                } ,{
                    "sha256",huella(b)
                } ,{
                    "tam",std::int64_t(b.size())
                }
            } );
        } else if(op=="compilar"||op=="probar"){
            r=c.compilar(argumentoCLI(3),argumentoCLI(4),argumentoCLI(5),argumentoCLI(6),op=="probar");
            if(op=="probar"&&r.numero("codigo",125)==0)r=c.iniciarPrueba(argumentoCLI(3),r);
        } else if(op=="revision")r=c.revisionElemento(argumentoCLI(3),argumentoCLI(4),argumentoCLI(5));
        else if(op=="borrar"||op=="renombrar"){
            c.gestionar(op,argumentoCLI(3),argumentoCLI(4),argumentoCLI(5),op=="renombrar"?argumentoCLI(6):"");
            r=objeto({
                {
                    "ok",true
                } ,{
                    "mensaje","Operacion terminada"
                }
            } );
        } else if(op=="zona")r=c.zona(argc>3?argv[3]:"");
        else if(op=="zona-descargar"){
            c.descargarZona(argumentoCLI(3),argumentoCLI(4));
            r=objeto({
                {
                    "ok",true
                } ,{
                    "mensaje","Archivo descargado y bloques verificados"
                }
            } );
        } else if(op=="exportar-sh"||op=="exportar-so"){
            auto p=argumentoCLI(3),ruta=argumentoCLI(4),formato=op=="exportar-so"?std::string("so"):argumentoCLI(6);
            r=c.compilar(p,ruta,"c",formato);
            if(r.numero("codigo",125)!=0)throw Error(r.texto("registro"));
            auto b=c.descargar(p,r.at("ruta").cadena(),"resultado");
            if(op=="exportar-sh")guardarLocal(argumentoCLI(5),crearSH(b));
            else{
                if(!esELF(b,true))throw Error("Biblioteca ELF no valida");
                guardarLocal(argumentoCLI(5),b);
            }
            r["guardado"]=argumentoCLI(5);
        } else if(op=="rpc")r=c.llamar(analizar(argumentoCLI(3)));
        else throw Error("Accion CLI no reconocida");
        std::cout<<serializar(r)<<'\n';
        return r.contiene("codigo")&&r.numero("codigo")!=0?1:0;
    } catch(const std::exception&e){
        std::cerr<<"ACCION NO COMPLETADA: "<<e.what()<<'\n';
        return 1;
    }
}
