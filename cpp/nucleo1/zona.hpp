#pragma once
#include "archivos.hpp"
#include <linux/stat.h>
namespace remoto {
    inline std::string versionZona(const struct stat&s){
        return huella(std::to_string(s.st_dev)+":"+std::to_string(s.st_ino)+":"+std::to_string(s.st_size)+":"+std::to_string(s.st_mtim.tv_sec)+":"+std::to_string(s.st_mtim.tv_nsec)+":"+std::to_string(s.st_ctim.tv_sec)+":"+std::to_string(s.st_ctim.tv_nsec));
    }
    inline Descriptor abrirZona(const std::string&raiz,const std::string& ruta,bool directorio){
        Descriptor fd(open(raiz.c_str(),O_RDONLY|O_DIRECTORY|O_NOFOLLOW|O_CLOEXEC));
        if(!fd)throw Error("Zona inaccesible");
        if(ruta.empty()){
            if(directorio)return fd;
            throw Error("Falta archivo");
        }
        auto partes=separar(ruta);
        if(partes.size()>64||ruta.size()>4096)throw Error("Ruta de zona excesiva");
        for(std::size_t i=0;i<partes.size();++i){
            auto&p=partes[i];
            puntos(p);
            if(p.empty()||p=="."||p==".."||p.size()>255)throw Error("Ruta de zona no valida");
            Descriptor nuevo(openat(fd,p.c_str(),O_RDONLY|O_NOFOLLOW|O_CLOEXEC|O_NONBLOCK|((directorio||i+1<partes.size())?O_DIRECTORY:0)));
            if(!nuevo)throw Error("Archivo inaccesible o enlace no permitido");
            fd=std::move(nuevo);
        }
        return fd;
    }
    inline Json operarZona(const Json&j,const Caminos& c){
        auto op=j.at("op").cadena();
        esquema(j,op=="zona_leer"?"ruta desde version cantidad":"ruta desde version");
        auto ruta=j.at("ruta").cadena(),version=j.at("version").cadena();
        auto desde=j.at("desde").entero();
        if(desde<0)throw Error("Posicion no valida");
        auto raiz=c.ruta("/root/Zona_De_Trabajo");
        Json r=objeto();
        if(op=="zona_listar"){
            if(desde>1000000)throw Error("Pagina no valida");
            auto fd=abrirZona(raiz,ruta,true);
            struct stat antes{
            } ,despues{
            } ;
            if(fstat(fd,&antes))throw Error("No se pudo revisar el directorio");
            if(!version.empty()&&version!=versionZona(antes))throw Error("El directorio ha cambiado; actualiza desde el principio");
            DIR*d=fdopendir(fd.liberar());
            if(!d)throw Error("No se pudo enumerar");
            Json::matriz entradas;
            std::int64_t indice=0;
            bool mas=false;
            try{
                errno=0;
                while(auto e=readdir(d)){
                    std::string n=e->d_name;
                    if(n=="."||n=="..")continue;
                    if(indice<desde){
                        ++indice;
                        continue;
                    }
                    if(entradas.size()==256){
                        mas=true;
                        break;
                    }
                    puntos(n);
                    struct stat s{
                    } ;
                    if(fstatat(dirfd(d),n.c_str(),&s,AT_SYMLINK_NOFOLLOW))throw Error("El directorio cambio durante el listado");
                    auto tipoEntrada=S_ISDIR(s.st_mode)?"carpeta":S_ISREG(s.st_mode)?"archivo":S_ISLNK(s.st_mode)?"enlace":"especial";
                    Json fila=objeto({
                        {
                            "ruta",n
                        } ,{
                            "tipo",tipoEntrada
                        } ,{
                            "tam",std::int64_t(s.st_size)
                        } ,{
                            "modificado",std::int64_t(s.st_mtim.tv_sec)
                        }
                    } );
                    struct statx sx{
                    } ;
                    if(syscall(SYS_statx,dirfd(d),n.c_str(),AT_SYMLINK_NOFOLLOW|AT_NO_AUTOMOUNT,STATX_TYPE|STATX_INO|STATX_BTIME,&sx)==0&&(sx.stx_mask&(STATX_TYPE|STATX_INO|STATX_BTIME))==(STATX_TYPE|STATX_INO|STATX_BTIME)&&sx.stx_ino==s.st_ino&&(sx.stx_mode&S_IFMT)==(s.st_mode&S_IFMT))fila["creado"]=std::int64_t(sx.stx_btime.tv_sec);
                    entradas.push_back(fila);
                    ++indice;
                    errno=0;
                }
                if(errno)throw Error("Listado de zona incompleto");
                if(fstat(dirfd(d),&despues)||versionZona(antes)!=versionZona(despues))throw Error("El directorio cambio durante el listado");
                closedir(d);
            } catch(...){
                closedir(d);
                throw;
            }
            r=objeto({
                {
                    "entradas",entradas
                } ,{
                    "version",versionZona(antes)
                } ,{
                    "revision_zona","0.9.3"
                } ,{
                    "raiz","/root/Zona_De_Trabajo"
                } ,{
                    "siguiente",mas?indice:std::int64_t(-1)
                }
            } );
        } else if(op=="zona_leer"){
            auto cantidad=j.at("cantidad").entero();
            auto fd=abrirZona(raiz,ruta,false);
            struct stat s{
            } ,despues{
            } ;
            if(fstat(fd,&s)||!S_ISREG(s.st_mode))throw Error("Solo se leen archivos regulares");
            auto v=versionZona(s);
            if(desde>s.st_size||cantidad<1||cantidad>262144||(!version.empty()&&version!=v))throw Error("Archivo modificado o bloque no valido");
            cantidad=std::min(cantidad,std::int64_t(s.st_size)-desde);
            Bytes b(static_cast<std::size_t>(cantidad));
            std::size_t leidos=0;
            while(leidos<b.size()){
                auto n=pread(fd,b.data()+leidos,b.size()-leidos,static_cast<off_t>(desde+std::int64_t(leidos)));
                if(n<0&&errno==EINTR)continue;
                if(n<=0)throw Error("Lectura de zona incompleta");
                leidos+=static_cast<std::size_t>(n);
            }
            if(fstat(fd,&despues)||versionZona(despues)!=v)throw Error("Archivo modificado durante la lectura");
            r=objeto({
                {
                    "datos",base64(b)
                } ,{
                    "sha256",huella(b)
                } ,{
                    "version",v
                } ,{
                    "tam",std::int64_t(b.size())
                } ,{
                    "total",std::int64_t(s.st_size)
                } ,{
                    "desde",desde
                } ,{
                    "fin",desde+cantidad==s.st_size
                }
            } );
        } else throw Error("Operacion de zona no permitida");
        r["v"]=0;
        r["ok"]=true;
        return r;
    }
    inline int zonaPrincipal(){
        try{
            alarm(25);
            auto j=analizar(leerTrama(0,16384));
            enviarTrama(1,operarZona(j,Caminos{
            } ));
            return 0;
        } catch(const std::exception&e){
            try{
                enviarTrama(1,respuestaError(e.what()));
            } catch(...){
            }
            return 1;
        }
    }
}
