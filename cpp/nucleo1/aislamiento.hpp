#pragma once
#include "archivos.hpp"
namespace remoto {
    inline void ejecutarVector(const std::vector<std::string>& a){
        if(a.empty())throw Error("Falta ejecutable");
        std::vector<char*> argv;
        for(auto&s:a){
            if(s.find('\0')!=std::string::npos)throw Error("NUL en argumento");
            argv.push_back(const_cast<char*>(s.c_str()));
        }
        argv.push_back(nullptr);
        execv(a[0].c_str(),argv.data());
        throw Error(falloSistema("No se pudo ejecutar "+a[0]));
    }
    inline std::vector<std::string> argumentosTrabajo(const std::vector<std::string>& p){
        if(p.size()!=6)throw Error("Se requieren seis parametros tipados");
        auto dir=p[0],motor=p[1],ruta=p[2],formato=p[3],hilos=p[4],optimizar=p[5];
        std::string prefijo="/var/cache/pbremote/trabajos/trabajo-";
        if(dir.size()!=prefijo.size()+12||dir.substr(0,prefijo.size())!=prefijo||dir.substr(dir.size()-6)!="/datos"||tipo(dir)!=-1)throw Error("Directorio de trabajo no valido");
        auto identificador=dir.substr(prefijo.size(),6);
        if(identificador.find_first_not_of("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")!=std::string::npos)throw Error("Identificador no valido");
        if(motor!="estado"&&motor!="ejecutar"&&motor!="c"&&motor!="asm")throw Error("Motor no valido");
        std::vector<std::string>a{
            "/usr/bin/bwrap","--unshare-all","--die-with-parent","--new-session","--cap-drop","ALL","--clearenv","--setenv","PATH","/adaptador:/usr/bin:/bin","--setenv","HOME","/tmp","--setenv","LANG","C.UTF-8"
        } ;
        auto vincular=[&](const std::string&o,const std::string&d){
            a.insert(a.end(),{
                "--ro-bind",o,d
            } );
        } ;
        for(auto r:{
            "/usr","/bin","/lib","/lib64","/sbin","/etc/alternatives","/etc/ld.so.cache","/etc/fonts"
        } )if(std::filesystem::exists(r))vincular(r,r);
        a.insert(a.end(),{
            "--proc","/proc","--dev","/dev","--tmpfs","/tmp","--bind",dir,"/trabajo","--chdir","/trabajo"
        } );
        if(motor=="c"||motor=="asm"){
            if(!rutaValida(ruta)||(hilos!="0"&&hilos!="1")||(optimizar!="0"&&optimizar!="1")||(formato!="consola"&&formato!="gui"&&formato!="so"&&formato!="check"))throw Error("Opciones de compilacion no validas");
            if(!std::filesystem::is_regular_file("/opt/purebasic/compilers/pbcompilerc"))throw Error("SDK no instalado");
            vincular("/opt/purebasic","/opt/purebasic");
            a.insert(a.end(),{
                "--setenv","PUREBASIC_HOME","/opt/purebasic","--dir","/adaptador"
            } );
            vincular("/opt/pbremote/bin/gcc","/adaptador/gcc");
            if(tipo("/opt/pbremote/enlace-gui")==-1){
                vincular("/opt/pbremote/enlace-gui","/adaptador/enlace");
                a.insert(a.end(),{
                    "--setenv","PKG_CONFIG_PATH","/adaptador/enlace/pkgconfig","--setenv","LIBRARY_PATH","/adaptador/enlace/lib"
                } );
            }
        }
        a.push_back("--");
        if(motor=="estado")a.push_back("/usr/bin/true");
        else if(motor=="ejecutar")a.push_back("/trabajo/programa");
        else{
            a.push_back("/opt/purebasic/compilers/"+std::string(motor=="c"?"pbcompilerc":"pbcompiler"));
            a.push_back("/trabajo/fuentes/"+ruta);
            if(formato=="check")a.push_back("--check");
            else if(formato=="so")a.insert(a.end(),{
                "--sharedobject","/trabajo/resultado.so"
            } );
            else{
                if(formato=="consola")a.push_back("--console");
                a.insert(a.end(),{
                    "--output","/trabajo/resultado"
                } );
            }
            if(hilos=="1")a.push_back("--thread");
            if(optimizar=="1")a.push_back("--optimizer");
        }
        return a;
    }
    inline int aislarPrincipal(const std::vector<std::string>&p){
        try{
            ejecutarVector(argumentosTrabajo(p));
        } catch(const std::exception&e){
            escribirFD(2,std::string(e.what())+"\n");
        }
        return 125;
    }
    inline int adaptadorGcc(const std::vector<std::string>&p){
        std::vector<std::string>a{
            "/usr/bin/gcc"
        } ;
        a.insert(a.end(),p.begin(),p.end());
        auto contiene=[&](const std::string&s){
            return std::find(p.begin(),p.end(),s)!=p.end();
        } ;
        const char*entorno=getenv("PUREBASIC_HOME");
        if(contiene("-Wl,--wrap=memcpy")&&contiene("-lpbmimalloc")&&entorno&&contiene(std::string(entorno)+"/compilers/systembase.a")&&!contiene("-Wl,-u,__wrap_memcpy"))a.push_back("-Wl,-u,__wrap_memcpy");
        try{
            ejecutarVector(a);
        } catch(...){
        }
        return 125;
    }
}
