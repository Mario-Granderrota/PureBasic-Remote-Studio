#pragma once
#include "../nucleo1/archivos.hpp"
#include <pwd.h>
#include <grp.h>
namespace remoto {
    inline void exigirRoot(){
        if(geteuid()!=0)throw Error("Ejecuta como root en el VPS de destino");
    }
    inline void verificarDebian(){
        auto os=leerTexto("/etc/os-release");
        if(("\n"+os).find("\nID=debian\n")==std::string::npos||os.find("VERSION_ID=\"12\"")==std::string::npos||recortar(exigirOrden({
            "/usr/bin/dpkg","--print-architecture"
        } ).salida)!="amd64")throw Error("Primera plataforma admitida: Debian 12 amd64");
    }
    inline void dependencias(const std::vector<std::string>&paquetes){
        setenv("LC_ALL","C",1);
        setenv("DEBIAN_FRONTEND","noninteractive",1);
        exigirOrden({
            "/usr/bin/apt-get","update"
        } ,1800000);
        std::vector<std::string> a{
            "/usr/bin/apt-get","-s","install","-y","--no-install-recommends"
        } ;
        a.insert(a.end(),paquetes.begin(),paquetes.end());
        auto r=ejecutar(a,1800000);
        if(r.codigo||r.truncado||r.salida.find("Inst python")!=std::string::npos||r.salida.find("Inst libpython")!=std::string::npos||r.salida.find("Inst pypy")!=std::string::npos)throw Error("La simulacion apt fallo, esta incompleta o incorpora Python");
        a.erase(a.begin()+1);
        exigirOrden(a,1800000);
    }
    inline Json solicitarAdmin(const Json&j){
        auto inicio=milisegundos();
        while(true){
            auto r=solicitar("/run/pbremote.sock",j);
            if(r.logico("ok"))return r;
            if(r.texto("mensaje")!="Servidor ocupado"||milisegundos()-inicio>5000)throw Error(r.texto("mensaje","Respuesta no confirmada"));
            usleep(50000);
        }
    }
    inline bool ipv4(const std::string&s){
        auto p=separar(s,'.');
        if(p.size()!=4||s=="0.0.0.0"||s=="255.255.255.255")return false;
        for(auto&parte:p){
            if(parte.empty()||parte.size()>3||parte.find_first_not_of("0123456789")!=std::string::npos)return false;
            int n=std::stoi(parte);
            if(n>255||std::to_string(n)!=parte)return false;
        }
        return true;
    }
    inline bool versionValida(const std::string&s){
        return !s.empty()&&s.size()<=40&&s!="."&&s!=".."&&s.find_first_not_of("0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ.-")==std::string::npos;
    }
    inline void publicarBinario(const std::string&o,const std::string&d){
        auto b=leerArchivo(o,128*1024*1024);
        auto h=huella(b);
        publicar(d,b,0755,false);
        if(huellaArchivo(d,128*1024*1024)!=h)throw Error("Copia de binario no verificada");
    }
    inline std::string binarioActual(){
        std::array<char,4096>b{
        } ;
        auto n=readlink("/proc/self/exe",b.data(),b.size()-1);
        if(n<=0)throw Error("No se pudo localizar el programa");
        return std::string(b.data(),std::size_t(n));
    }
    inline void mostrar(const std::string&s){
        escribirFD(1,s+"\n");
    }
    inline void ausente(const std::string&r){
        if(tipo(r)!=-2)throw Error("Destino existente o inseguro; se conserva: "+r);
    }
    inline bool identidadLibre(const std::string&clase,const std::string&n){
        auto r=ejecutar({
            "/usr/bin/getent",clase,n
        } );
        return r.codigo==2;
    }
    inline std::vector<std::string> unidadesBase(){
        return {
            "pbremote.socket","pbremote@.service","pbremote-zona.socket","pbremote-zona@.service","pbremote-gui.service"
        } ;
    }
    inline std::vector<std::string> binariosBase(){
        return {
            "gestor_remoto","puente_ssh","aislar_trabajo","gcc","zona_remota","grafico_servicio","grafico_agente","consola_agente","gestionar_sdk","diagnostico","crear_recuperacion","restaurar_sistema"
        } ;
    }
    inline std::string argumento(const std::vector<std::string>&a,const std::string&nombre,const std::string&defecto=""){
        for(std::size_t i=0;i<a.size();++i)if(a[i]==nombre){
            if(i+1==a.size())throw Error("Falta valor de "+nombre);
            return a[i+1];
        }
        return defecto;
    }
    inline bool opcion(const std::vector<std::string>&a,const std::string&nombre){
        return std::find(a.begin(),a.end(),nombre)!=a.end();
    }
    inline void validarArgumentos(const std::vector<std::string>&a,const std::set<std::string>&valores,const std::set<std::string>&opciones){
        std::set<std::string>vistos;
        for(std::size_t i=0;i<a.size();++i){
            if(!vistos.insert(a[i]).second)throw Error("Opcion repetida: "+a[i]);
            if(valores.count(a[i])){
                if(++i==a.size())throw Error("Falta valor de opcion");
            } else if(!opciones.count(a[i]))throw Error("Opcion no reconocida: "+a[i]);
        }
    }
}
