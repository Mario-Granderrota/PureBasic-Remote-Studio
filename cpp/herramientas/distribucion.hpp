#pragma once
#include "../recuperacion/recuperacion.hpp"
namespace remoto {
    inline void prepararDistribucion(const std::string&repositorio,const std::string&ejecutable,const std::string&destino){
        ausente(destino);
        crearDirectorio(destino,0755);
        crearDirectorio(destino+"/bin",0755);
        auto nombres=binariosBase();
        nombres.insert(nombres.end(),{
            "instalar_base","verificar_captura","verificar_arranque"
        } );
        for(auto&n:nombres)publicarBinario(ejecutable,destino+"/bin/"+n);
        copiarArbolAdministrativo(repositorio+"/nucleo1_base/unidades",destino+"/unidades");
        crearDirectorio(destino+"/datos",0755);
        copiarArbolAdministrativo(repositorio+"/nucleo2_sdk/datos",destino+"/datos/enlace-gui");
        publicar(destino+"/datos/PruebaCaptura.pb",leerArchivo(repositorio+"/pruebas/servidor/PruebaCaptura.pb"),0644,false);
        publicar(destino+"/plantilla_recuperacion.txt",leerArchivo(repositorio+"/recuperacion/plantilla_recuperacion.txt"),0644,false);
        publicar(destino+"/LICENSE",leerArchivo(repositorio+"/LICENSE"),0644,false);
        publicar(destino+"/TERCEROS.md",leerArchivo(repositorio+"/TERCEROS.md"),0644,false);
        publicar(destino+"/ADVERTENCIA_CPP.txt",std::string("TRADUCCION C++ EXPERIMENTAL de PureBasic Remote Studio\nOrigen: ")+origenPureBasic+"\nNo se ha validado una instalacion o recuperacion completa en VPS limpio ni el cliente Windows.\nConsulta cpp/docs/VALIDACION.md para conocer las pruebas efectivamente ejecutadas.\n",0644,false);
        publicar(destino+"/ARCHIVOS.sha256",manifiestoDistribucion(destino),0644,false);
        verificarDistribucion(destino);
        mostrar("Distribucion C++ experimental preparada en "+destino);
    }
    inline void empaquetarBase(const std::string&origen,const std::string&destino){
        ausente(destino);
        verificarDistribucion(origen);
        auto temporal=destino+".datos.tmp";
        ausente(temporal);
        std::string borrable;
        try{
            exigirOrden({
                "/usr/bin/tar","-czf",temporal,"-C",origen,"."
            } ,180000);
            auto hash=huellaGrande(temporal);
            std::string cabecera="#!/bin/sh\nset -eu\numask 077\n";
            cabecera+="base=${PBREMOTE_TMPDIR:-$HOME}\netapa=$(mktemp -d \"$base/.pbremote-instalar.XXXXXX\")\ntrap 'rm -rf -- \"$etapa\"' EXIT\ntrap 'exit 129' HUP\ntrap 'exit 130' INT\ntrap 'exit 143' TERM\nlinea=$(awk '/^__PBREMOTE_DATOS__$/ {print NR+1; exit}' \"$0\")\ntail -n +\"$linea\" \"$0\" > \"$etapa/datos.tar.gz\"\nprintf '%s  %s\\n' '"+hash+"' \"$etapa/datos.tar.gz\" | sha256sum -c -\nmkdir \"$etapa/paquete\"\ntar -xzf \"$etapa/datos.tar.gz\" -C \"$etapa/paquete\"\n\"$etapa/paquete/bin/instalar_base\" \"$@\"\nexit $?\n__PBREMOTE_DATOS__\n";
            auto patron=destino+".salida-XXXXXX";
            std::vector<char> nombreTemp(patron.begin(),patron.end());
            nombreTemp.push_back(0);
            Descriptor fd(mkstemp(nombreTemp.data()));
            if(!fd)throw Error("No se pudo crear salida");
            borrable=nombreTemp.data();
            escribirFD(fd,cabecera);
            Descriptor entrada(open(temporal.c_str(),O_RDONLY|O_CLOEXEC|O_NOFOLLOW));
            if(!entrada)throw Error("No se pudo leer archivo integrado");
            std::array<unsigned char,65536>b{
            } ;
            while(true){
                auto n=read(entrada,b.data(),b.size());
                if(n<0&&errno==EINTR)continue;
                if(n<0)throw Error("Lectura de paquete incompleta");
                if(!n)break;
                escribirFD(fd,b.data(),std::size_t(n));
            }
            if(fchmod(fd,0700)||fsync(fd))throw Error("Escritura de paquete incompleta");
            fd=Descriptor();
            mover(borrable,destino);
            borrable.clear();
            sincronizarDirectorio(std::filesystem::path(destino).parent_path().string());
            unlink(temporal.c_str());
            mostrar("Instalador C++ experimental generado: "+destino);
        } catch(...){
            if(!borrable.empty())unlink(borrable.c_str());
            unlink(temporal.c_str());
            throw;
        }
    }
}
