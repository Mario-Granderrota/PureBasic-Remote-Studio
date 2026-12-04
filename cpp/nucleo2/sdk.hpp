#pragma once
#include "../comun/administracion.hpp"
namespace remoto {
    inline void prepararEnlace(const std::string&destino){
        std::istringstream f(leerTexto(destino+"/enlaces.tsv"));
        crearDirectorio(destino+"/lib",0755);
        std::string linea;
        while(std::getline(f,linea)){
            if(linea.empty())continue;
            auto p=separar(linea,'\t');
            if(p.size()!=2||p[0].rfind("lib",0)!=0||p[1].rfind("lib",0)!=0)throw Error("Enlace GTK no valido");
            for(auto&s:p)if(s.find_first_not_of("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._+-")!=std::string::npos)throw Error("Nombre de enlace GTK no valido");
            auto objetivo="/usr/lib/x86_64-linux-gnu/"+p[1];
            if(!std::filesystem::is_regular_file(objetivo)||std::filesystem::file_size(objetivo)<1||symlink(objetivo.c_str(),(destino+"/lib/"+p[0]).c_str()))throw Error("Biblioteca de enlace GTK no disponible: "+p[1]);
        }
    }
    struct PublicacionesSDK {
        bool sdk=false,enlace=false,activo=false,perfil=false,servicio=false;
        std::string activoAnterior,habilitadoAnterior;
    } ;
    inline bool revertirSDK(const Caminos&c,const std::string&destino,const PublicacionesSDK&e,const std::function<ResultadoProceso(const std::vector<std::string>&)>&orden=[](const auto&a){
        return ejecutar(a);
    } ){
        bool ok=true;
        auto servicio=[&](const std::vector<std::string>&p){
            auto a=std::vector<std::string>{
                "/usr/bin/systemctl"
            } ;
            a.insert(a.end(),p.begin(),p.end());
            if(orden(a).codigo)ok=false;
        } ;
        if(e.servicio){
            if(e.activoAnterior!="active")servicio({
                "stop","pbremote-gui.service"
            } );
            if(e.habilitadoAnterior!="enabled"&&e.habilitadoAnterior!="enabled-runtime")servicio({
                "disable","pbremote-gui.service"
            } );
            else if(e.habilitadoAnterior=="enabled-runtime"){
                servicio({
                    "disable","pbremote-gui.service"
                } );
                servicio({
                    "enable","--runtime","pbremote-gui.service"
                } );
            }
        }
        try{
            auto bloqueo=bloquear(c.cache()+"/operaciones.lock",false,5000);
            auto retirar=[&](const std::string&r,bool propio,bool arbol=false){
                try{
                    retirarPropio(r,propio,arbol);
                } catch(...){
                    ok=false;
                }
            } ;
            retirar(c.ruta("/opt/purebasic"),e.activo);
            retirar(c.ruta("/etc/pbremote/sdk.json"),e.perfil);
            retirar(c.ruta("/opt/pbremote/enlace-gui"),e.enlace,true);
            retirar(destino,e.sdk,true);
        } catch(...){
            ok=false;
        }
        return ok;
    }
    inline void instalarSDK(const std::string&origenEntrada,const std::string&version,bool aplicar){
        exigirRoot();
        verificarDebian();
        if(!versionValida(version))throw Error("Version no valida");
        auto origen=std::filesystem::canonical(origenEntrada).string(),destino="/opt/pbremote/sdk/"+version;
        if(origen=="/"||std::string("/opt/pbremote/sdk/").rfind(origen+"/",0)==0||tipo(origen)!=-1||!std::filesystem::is_regular_file(origen+"/compilers/pbcompilerc")||!std::filesystem::is_regular_file(origen+"/compilers/pbcompiler"))throw Error("Se requiere carpeta oficial extraida Linux x64; no puede contener el destino");
        if(recortar(leerTexto("/etc/pbremote/revision"))!=revision)throw Error("Se requiere la base C++ compatible; no sustituir la instalacion PureBasic existente");
        for(auto&r:{
            std::string("/opt/purebasic"),std::string("/etc/pbremote/sdk.json"),std::string("/opt/pbremote/enlace-gui"),destino
        } )ausente(r);
        mostrar("Plan C++ experimental: SDK "+version+" desde "+origen+"; dependencias y enlace grafico privado.");
        if(!aplicar){
            mostrar("Anade --aplicar para instalar.");
            return;
        }
        auto admin=bloquear("/opt/pbremote/bin",false);
        dependencias({
            "gcc","binutils","libc6-dev","pkg-config","libx11-dev","libgtk-3-0","xvfb","libxtst6","libcurl4","zlib1g","libgl1"
        } );
        if(tipo("/opt/pbremote/sdk")==-2)crearDirectorio("/opt/pbremote/sdk",0755);
        else if(tipo("/opt/pbremote/sdk")!=-1)throw Error("Almacen SDK inseguro");
        std::string etapa;
        PublicacionesSDK e;
        try{
            auto operaciones=bloquear("/var/cache/pbremote/operaciones.lock",false,5000);
            etapa=temporalDirectorio("/opt/pbremote/sdk/.instalar-XXXXXX");
            copiarArbolAdministrativo(origen,etapa+"/sdk");
            auto v=exigirOrden({
                etapa+"/sdk/compilers/pbcompilerc","--version"
            } ,10000);
            if(v.salida.find("PureBasic "+version+" ")==std::string::npos)throw Error("La version del compilador no coincide con la solicitada");
            copiarArbolAdministrativo("/opt/pbremote/datos/enlace-gui",etapa+"/enlace-gui");
            prepararEnlace(etapa+"/enlace-gui");
            mover(etapa+"/sdk",destino);
            e.sdk=true;
            mover(etapa+"/enlace-gui","/opt/pbremote/enlace-gui");
            e.enlace=true;
            if(symlink(destino.c_str(),"/opt/purebasic"))throw Error("No se pudo activar el SDK");
            e.activo=true;
            e.perfil=true;
            publicar("/etc/pbremote/sdk.json",serializar(objeto({
                {
                    "version",version
                } ,{
                    "ruta",destino
                }
            } )),0644,false);
            operaciones=Descriptor();
            e.activoAnterior=recortar(ejecutar({
                "/usr/bin/systemctl","is-active","pbremote-gui.service"
            } ).salida);
            e.habilitadoAnterior=recortar(ejecutar({
                "/usr/bin/systemctl","is-enabled","pbremote-gui.service"
            } ).salida);
            e.servicio=true;
            exigirOrden({
                "/usr/bin/systemctl","enable","--now","pbremote-gui.service"
            } );
            auto diagnostico=exigirOrden({
                "/opt/pbremote/bin/diagnostico","--completo"
            } ,180000);
            mostrar(textoVisible(diagnostico.salida));
            borrar(etapa);
            mostrar("SDK C++ confirmado por el diagnostico local; esta implementacion sigue siendo experimental.");
        } catch(const std::exception&ex){
            auto causa=std::string(ex.what());
            bool ok=revertirSDK(Caminos{
            } ,destino,e);
            if(!etapa.empty()&&tipo(etapa)==-1){
                try{
                    borrar(etapa);
                } catch(...){
                    ok=false;
                }
            }
            throw Error(causa+(ok?"":" REVERSION INCOMPLETA; revisar SDK, enlace-gui, perfil y visor."));
        }
    }
    inline int sdkPrincipal(const std::vector<std::string>&a){
        validarArgumentos(a,{
            "--origen","--version"
        } ,{
            "--aplicar"
        } );
        auto origen=argumento(a,"--origen"),version=argumento(a,"--version");
        if(origen.empty()||version.empty())throw Error("Uso: gestionar_sdk --origen /carpeta/purebasic --version 6.41 [--aplicar]");
        instalarSDK(origen,version,opcion(a,"--aplicar"));
        return 0;
    }
}
