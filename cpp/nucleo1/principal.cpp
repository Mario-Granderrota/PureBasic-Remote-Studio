#include "gestor.hpp"
#include "visor.hpp"
#include "instalador.hpp"
#include "diagnostico.hpp"
#include "../nucleo2/sdk.hpp"
#include "../herramientas/distribucion.hpp"
#include <clocale>
#include <iostream>
namespace remoto {
    int verificarArranque(){
        auto a=ejecutar({
            "/usr/bin/true"
        } );
        if(a.codigo||a.errorArranque)throw Error("Arranque de true fallido");
        a=ejecutar({
            "/bin/sh","-c","exit 125"
        } );
        if(a.codigo!=125||a.errorArranque)throw Error("Confusion entre exec y retorno 125");
        a=ejecutar({
            "/pbremote-ejecutable-inexistente-cpp"
        } );
        if(a.errorArranque!=ENOENT||a.codigo!=125)throw Error("Error POSIX 2 no distinguido");
        auto ruta=temporalDirectorio(std::filesystem::path(binarioActual()).parent_path().string()+"/pbarranque-XXXXXX");
        try{
            publicar(ruta+"/sin-permiso","dato",0600,false);
            a=ejecutar({
                ruta+"/sin-permiso"
            } );
            if(a.errorArranque!=EACCES||a.codigo!=125)throw Error("Error POSIX 13 no distinguido");
            borrar(ruta);
        } catch(...){
            borrar(ruta);
            throw;
        }
        mostrar("CORRECTO: exec real, retorno 125 y errores POSIX 2 y 13 diferenciados.");
        return 0;
    }
    int verificarCaptura(){
        Xlib x;
        auto inicializar=x.x.obtener<int(*)(ImagenX*)>("XInitImage");
        auto poner=x.x.obtener<int(*)(ImagenX*,int,int,unsigned long)>("XPutPixel");
        auto obtener=x.x.obtener<unsigned long(*)(ImagenX*,int,int)>("XGetPixel");
        Bytes pixeles(800*600*4);
        ImagenX im{
        } ;
        im.ancho=800;
        im.alto=600;
        im.formato=2;
        im.datos=reinterpret_cast<char*>(pixeles.data());
        im.unidad=32;
        im.relleno=32;
        im.profundidad=24;
        im.bytesLinea=3200;
        im.bitsPixel=32;
        im.mascaraRoja=0xff0000;
        im.mascaraVerde=0xff00;
        im.mascaraAzul=0xff;
        if(!inicializar(&im))throw Error("XInitImage no disponible");
        poner(&im,0,0,0xf04020);
        poner(&im,799,599,0x1234ab);
        if(obtener(&im,0,0)!=0xf04020||obtener(&im,799,599)!=0x1234ab)throw Error("Interoperabilidad Xlib no confirmada");
        auto png=codificarPNG(im);
        Bytes rgb(1440600);
        uLongf n=rgb.size();
        if(uncompress(rgb.data(),&n,png.data()+41,leerBE(png,33))!=Z_OK||n!=rgb.size()||rgb[1]!=0xf0||rgb[2]!=0x40||rgb[3]!=0x20||rgb[1438200+2397]!=0x12)throw Error("Colores PNG no coinciden");
        mostrar("CORRECTO: ABI XImage LP64, Xlib real y PNG 800x600. No requiere servidor X; no acredita una captura de programa real.");
        return 0;
    }
}
int main(int argc,char**argv){
    using namespace remoto;
    std::setlocale(LC_ALL,"C.UTF-8");
    umask(0077);
    signal(SIGPIPE,SIG_IGN);
    std::vector<std::string>a;
    for(int i=1;i<argc;++i)a.emplace_back(argv[i]);
    auto nombrePrograma=std::filesystem::path(argv[0]).filename().string();
    if(nombrePrograma=="remoto_core"){
        if(a.empty()){
            std::cerr<<"Uso: remoto_core gestor_remoto|puente_ssh|aislar_trabajo|gcc|zona_remota|grafico_servicio|grafico_agente|consola_agente|instalar_base|gestionar_sdk|diagnostico|crear_recuperacion|restaurar_sistema|distribuir|empaquetar_base\n";
            return 1;
        }
        nombrePrograma=a.front();
        a.erase(a.begin());
    }
    try{
        if(nombrePrograma!="gcc"&&!a.empty()&&(a[0]=="--revision"||a[0]=="--version")&&a.size()==1){
            mostrar(std::string(revision)+" / fuente PureBasic "+origenPureBasic);
            return 0;
        }
        if(nombrePrograma=="gestor_remoto")return gestorPrincipal();
        if(nombrePrograma=="puente_ssh")return puentePrincipal();
        if(nombrePrograma=="zona_remota")return zonaPrincipal();
        if(nombrePrograma=="aislar_trabajo")return aislarPrincipal(a);
        if(nombrePrograma=="gcc")return adaptadorGcc(a);
        if(nombrePrograma=="grafico_servicio")return ServicioVisor{
        }
        .servir();
        if(nombrePrograma=="grafico_agente")return agenteGrafico();
        if(nombrePrograma=="consola_agente")return agenteConsola();
        if(nombrePrograma=="instalar_base")return instaladorPrincipal(a);
        if(nombrePrograma=="gestionar_sdk")return sdkPrincipal(a);
        if(nombrePrograma=="diagnostico"){
            validarArgumentos(a,{
            } , {
                "--completo"
            } );
            diagnosticar(opcion(a,"--completo"));
            return 0;
        }
        if(nombrePrograma=="verificar_captura")return verificarCaptura();
        if(nombrePrograma=="verificar_arranque")return verificarArranque();
        if(nombrePrograma=="crear_recuperacion"){
            if(a.empty()||a.size()>2||(a.size()==2&&a[1]!="--sin-zona"))throw Error("Uso: crear_recuperacion /ruta/Recuperar_RemoteStudio_FECHA.sh [--sin-zona]");
            crearRecuperacion(a[0],!opcion(a,"--sin-zona"));
            return 0;
        }
        if(nombrePrograma=="restaurar_sistema"){
            if(a.size()<2||a.size()>3||(a.size()==3&&!a[2].empty()&&a[2]!="--con-red-y-ssh"))throw Error("Uso interno del .sh de recuperacion");
            restaurarSistema(a[0],a[1],a.size()==3&&a[2]=="--con-red-y-ssh");
            return 0;
        }
        if(nombrePrograma=="distribuir"){
            if(a.size()!=2)throw Error("Uso: remoto_core distribuir /raiz/repositorio /salida/nueva");
            prepararDistribucion(a[0],binarioActual(),a[1]);
            return 0;
        }
        if(nombrePrograma=="empaquetar_base"){
            if(a.size()!=2)throw Error("Uso: remoto_core empaquetar_base /distribucion /instalar-cpp.sh");
            empaquetarBase(a[0],a[1]);
            return 0;
        }
        throw Error("Programa no reconocido");
    } catch(const std::exception&e){
        std::cerr<<"ACCION NO CONFIRMADA: "<<e.what()<<'\n';
        return 1;
    }
}
