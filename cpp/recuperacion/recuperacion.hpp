#pragma once
#include "../comun/administracion.hpp"
#include <memory>
namespace remoto {
    inline std::string huellaGrande(const std::string&r){
        Descriptor fd(open(r.c_str(),O_RDONLY|O_CLOEXEC|O_NOFOLLOW|O_NONBLOCK));
        struct stat antes{
        } ,despues{
        } ;
        if(!fd||fstat(fd,&antes)||!S_ISREG(antes.st_mode)||antes.st_nlink!=1)throw Error("Archivo inseguro para huella");
        std::unique_ptr<EVP_MD_CTX,decltype(&EVP_MD_CTX_free)> contexto(EVP_MD_CTX_new(),EVP_MD_CTX_free);
        if(!contexto||EVP_DigestInit_ex(contexto.get(),EVP_sha256(),nullptr)!=1)throw Error("SHA-256 no disponible");
        std::array<unsigned char,65536>b{
        } ;
        std::int64_t total=0;
        while(true){
            auto n=read(fd,b.data(),b.size());
            if(n<0&&errno==EINTR)continue;
            if(n<0)throw Error("Lectura de huella fallida");
            if(!n)break;
            if(EVP_DigestUpdate(contexto.get(),b.data(),std::size_t(n))!=1)throw Error("Huella no calculada");
            total+=n;
        }
        std::array<unsigned char,32>h{
        } ;
        unsigned tam=0;
        if(EVP_DigestFinal_ex(contexto.get(),h.data(),&tam)!=1||tam!=32||fstat(fd,&despues)||total!=antes.st_size||antes.st_size!=despues.st_size||antes.st_mtim.tv_sec!=despues.st_mtim.tv_sec||antes.st_mtim.tv_nsec!=despues.st_mtim.tv_nsec||antes.st_ctim.tv_sec!=despues.st_ctim.tv_sec||antes.st_ctim.tv_nsec!=despues.st_ctim.tv_nsec)throw Error("Archivo modificado calculando huella");
        return hexadecimal(h.data(),h.size());
    }
    inline std::vector<std::string> rutasRecuperacion(){
        return {
            "opt/pbremote","opt/purebasic","etc/pbremote","srv/pbremote","var/lib/pbremote-ssh","home/pbremote","root/Zona_De_Trabajo","etc/systemd/system/pbremote.socket","etc/systemd/system/pbremote@.service","etc/systemd/system/pbremote-gui.service","etc/systemd/system/pbremote-zona.socket","etc/systemd/system/pbremote-zona@.service","etc/systemd/system/pbremote-gui.service.d","etc/systemd/system/pbremote@.service.d"
        } ;
    }
    inline bool rutaRecuperable(const std::string&r){
        auto a=rutasRecuperacion();
        if(std::find(a.begin(),a.end(),r)!=a.end())return true;
        return r.rfind("opt/purebasic",0)==0&&r.substr(4).find('/')==std::string::npos&&r.find("..") == std::string::npos;
    }
    inline std::string reemplazar(std::string s,const std::string&a,const std::string&b){
        std::size_t p=0;
        while((p=s.find(a,p))!=std::string::npos){
            s.replace(p,a.size(),b);
            p+=b.size();
        }
        return s;
    }
    inline void crearRecuperacion(const std::string&destino,bool incluirZona){
        exigirRoot();
        verificarDebian();
        if(!std::filesystem::path(destino).is_absolute()||std::filesystem::path(destino).filename().string().rfind("Recuperar_RemoteStudio_",0)!=0||std::filesystem::path(destino).extension()!=".sh")throw Error("Usa una ruta absoluta nueva Recuperar_RemoteStudio_FECHA.sh");
        ausente(destino);
        if(!std::filesystem::is_regular_file("/opt/purebasic/compilers/pbcompilerc"))throw Error("Falta el SDK instalado");
        auto admin=bloquear("/opt/pbremote/bin",false);
        auto operaciones=bloquear("/var/cache/pbremote/operaciones.lock",false,5000);
        auto etapa=temporalDirectorio("/opt/pbremote/.recuperacion-XXXXXX");
        std::string temporal;
        try{
            crearDirectorio(etapa+"/datos_recuperacion");
            publicarBinario("/opt/pbremote/bin/restaurar_sistema",etapa+"/datos_recuperacion/restaurar_sistema");
            Json perfil=objeto();
            Json::matriz cuentas,rutas,red,servicios;
            for(auto n:{
                "pbremote","pbbuild"
            } ){
                auto datos=separar(recortar(exigirOrden({
                    "/usr/bin/getent","passwd",n
                } ).salida),':');
                if(datos.size()!=7)throw Error("Cuenta no reconocida");
                if(std::string(n)=="pbremote"&&datos[5]!="/var/lib/pbremote-ssh"&&datos[5]!="/home/pbremote")throw Error("Hogar SSH no reconocido");
                auto grupo=separar(recortar(exigirOrden({
                    "/usr/bin/getent","group",datos[3]
                } ).salida),':');
                auto shadow=separar(recortar(exigirOrden({
                    "/usr/bin/getent","shadow",n
                } ).salida),':');
                if(grupo.size()!=4||shadow.size()!=9)throw Error("Identidad de cuenta no reconocida");
                cuentas.push_back(objeto({
                    {
                        "nombre",n
                    } ,{
                        "grupo",grupo[0]
                    } ,{
                        "uid",std::int64_t(std::stoll(datos[2]))
                    } ,{
                        "gid",std::int64_t(std::stoll(datos[3]))
                    } ,{
                        "home",datos[5]
                    } ,{
                        "shell",datos[6]
                    } ,{
                        "clave",shadow[1]
                    }
                } ));
            }
            for(auto&r:rutasRecuperacion()){
                if(r=="root/Zona_De_Trabajo"&&!incluirZona)continue;
                struct stat s{
                } ;
                if(lstat(("/"+r).c_str(),&s)==0)rutas.push_back(r);
                else if(errno!=ENOENT)throw Error("No se pudo revisar ruta de recuperacion");
            }
            auto sdk=std::filesystem::canonical("/opt/purebasic").string();
            if(sdk!="/opt/purebasic"&&sdk.rfind("/opt/pbremote/",0)!=0){
                if(!rutaRecuperable(sdk.substr(1)))throw Error("SDK fuera de rutas admitidas");
                rutas.push_back(sdk.substr(1));
            }
            for(auto r:{
                "etc/ssh","etc/wireguard"
            } )if(tipo("/"+std::string(r))==-1)red.push_back(r);
            for(auto n:{
                "pbremote.socket","pbremote-zona.socket","pbremote-gui.service"
            } )if(tipo("/etc/systemd/system/"+std::string(n))>=0)servicios.push_back(objeto({
                {
                    "nombre",n
                } ,{
                    "habilitado",recortar(ejecutar({
                        "/usr/bin/systemctl","is-enabled",n
                    } ).salida)=="enabled"
                } ,{
                    "activo",recortar(ejecutar({
                        "/usr/bin/systemctl","is-active",n
                    } ).salida)=="active"
                }
            } ));
            perfil["cuentas"]=cuentas;
            perfil["rutas"]=rutas;
            perfil["red"]=red;
            perfil["servicios"]=servicios;
            perfil["revision"]=recortar(leerTexto("/etc/pbremote/revision"));
            perfil["creado"]=ahora();
            publicar(etapa+"/datos_recuperacion/perfil.json",serializar(perfil),0600,false);
            std::vector<std::string>a{
                "/usr/bin/tar","--create","--gzip","--file",etapa+"/datos.tar.gz","--exclude=opt/pbremote/respaldo-*","--exclude=opt/pbremote/.recuperacion-*","--exclude=root/Zona_De_Trabajo/Recuperar_RemoteStudio_*","--directory","/"
            } ;
            for(auto&j:rutas)a.push_back(j.cadena());
            for(auto&j:red)a.push_back(j.cadena());
            a.insert(a.end(),{
                "--directory",etapa,"datos_recuperacion"
            } );
            mostrar("Creando recuperacion PRIVADA: incluye SDK licenciado, proyectos y configuracion.");
            exigirOrden(a,1800000);
            auto plantilla=leerTexto("/opt/pbremote/plantilla_recuperacion.txt");
            for(auto marcador:{
                "@DATOS@","@HUELLA@","@REVISION@"
            } )if(plantilla.find(marcador)==std::string::npos||plantilla.find(marcador,plantilla.find(marcador)+1)!=std::string::npos)throw Error("Plantilla no valida");
            plantilla=reemplazar(plantilla,"@HUELLA@",huellaGrande(etapa+"/datos.tar.gz"));
            plantilla=reemplazar(plantilla,"@REVISION@",comillaShell("Recuperacion Remote Studio C++ "+std::string(revision)));
            auto posicion=plantilla.find("@DATOS@");
            auto patron=destino+".temporal-XXXXXX";
            std::vector<char> nombreTemp(patron.begin(),patron.end());
            nombreTemp.push_back(0);
            Descriptor fd(mkstemp(nombreTemp.data()));
            if(!fd)throw Error("No se pudo preparar la salida");
            temporal=nombreTemp.data();
            escribirFD(fd,plantilla.substr(0,posicion));
            Descriptor entrada(open((etapa+"/datos.tar.gz").c_str(),O_RDONLY|O_NOFOLLOW|O_CLOEXEC));
            if(!entrada)throw Error("No se pudo leer archivo integrado");
            std::array<unsigned char,786432>b{
            } ;
            while(true){
                auto n=read(entrada,b.data(),b.size());
                if(n<0&&errno==EINTR)continue;
                if(n<0)throw Error("Lectura incompleta");
                if(!n)break;
                escribirFD(fd,base64(b.data(),std::size_t(n))+"\n");
            }
            escribirFD(fd,plantilla.substr(posicion+7));
            if(fchmod(fd,0700)||fsync(fd))throw Error("Escritura de recuperacion incompleta");
            fd=Descriptor();
            exigirOrden({
                "/bin/sh",temporal,"--verificar"
            } ,1800000);
            mover(temporal,destino);
            temporal.clear();
            sincronizarDirectorio(std::filesystem::path(destino).parent_path().string());
            borrar(etapa);
            mostrar("Recuperacion privada creada: "+destino);
            mostrar("SHA-256: "+huellaGrande(destino));
            mostrar("Integridad comprobada. Restauracion funcional C++ no validada en otro VPS. No publiques este archivo.");
        } catch(...){
            if(!temporal.empty())unlink(temporal.c_str());
            if(tipo(etapa)==-1){
                try{
                    borrar(etapa);
                } catch(...){
                }
            }
            throw;
        }
    }
    inline void restaurarSistema(const std::string&archivo,const std::string&base,bool conRed){
        exigirRoot();
        verificarDebian();
        auto perfil=analizar(leerTexto(base+"/perfil.json"));
        auto cuentas=perfil.at("cuentas").elementos();
        if(cuentas.size()!=2)throw Error("Perfil de cuentas no valido");
        std::set<std::string>nombres,grupos,rutas;
        std::set<std::int64_t>uids,gids;
        auto libre=[](const Json&e){
            return identidadLibre("passwd",e.at("nombre").cadena())&&identidadLibre("passwd",std::to_string(e.at("uid").entero()))&&identidadLibre("group",e.at("grupo").cadena())&&identidadLibre("group",std::to_string(e.at("gid").entero()));
        } ;
        for(auto&e:cuentas){
            auto n=e.at("nombre").cadena(),g=e.at("grupo").cadena(),home=e.at("home").cadena(),shell=e.at("shell").cadena(),clave=e.at("clave").cadena();
            auto uid=e.at("uid").entero(),gid=e.at("gid").entero();
            if((n!="pbremote"&&n!="pbbuild")||!nombre(g)||g.find_first_not_of("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-")!=std::string::npos||g=="root"||uid<1||gid<1||uid>INT_MAX||gid>INT_MAX||!nombres.insert(n).second||!grupos.insert(g).second||!uids.insert(uid).second||!gids.insert(gid).second||clave.find_first_of(":\r\n")!=std::string::npos)throw Error("Identidades no validas o duplicadas");
            if(n=="pbremote"&&((home!="/var/lib/pbremote-ssh"&&home!="/home/pbremote")||(shell!="/bin/sh"&&shell!="/bin/bash")))throw Error("Cuenta SSH incompatible");
            if(n=="pbbuild"&&(home!="/nonexistent"||(shell!="/usr/sbin/nologin"&&shell!="/bin/false")))throw Error("Cuenta de aislamiento incompatible");
            if(!libre(e))throw Error("Identidad ocupada; se conserva el destino");
        }
        auto elementos=perfil.at("rutas").elementos();
        if(elementos.size()<4||elementos.size()>20)throw Error("Rutas de perfil no validas");
        for(auto&e:elementos){
            auto r=e.cadena();
            if(!rutaRecuperable(r)||!rutas.insert(r).second)throw Error("Ruta no admitida o repetida");
            ausente("/"+r);
        }
        for(auto r:{
            "opt/pbremote","opt/purebasic","etc/pbremote","srv/pbremote"
        } )if(!rutas.count(r))throw Error("Faltan rutas esenciales");
        for(auto&e:cuentas)if(e.at("nombre").cadena()=="pbremote"&&!rutas.count(e.at("home").cadena().substr(1)))throw Error("Falta hogar SSH en perfil");
        ausente("/var/cache/pbremote");
        dependencias({
            "bubblewrap","gcc","binutils","libc6-dev","pkg-config","libx11-dev","libgtk-3-0","xvfb","libxtst6","libcurl4","zlib1g","libgl1","openssh-server","sudo","util-linux","wireguard-tools","iproute2","libssl3"
        } );
        for(auto&e:cuentas){
            if(!libre(e))throw Error("Identidad ocupada despues de apt; restauracion detenida");
            auto n=e.at("nombre").cadena();
            exigirOrden({
                "/usr/sbin/groupadd","--gid",std::to_string(e.at("gid").entero()),e.at("grupo").cadena()
            } );
            exigirOrden({
                "/usr/sbin/useradd","--system","--no-create-home","--uid",std::to_string(e.at("uid").entero()),"--gid",std::to_string(e.at("gid").entero()),"--home-dir",e.at("home").cadena(),"--shell",e.at("shell").cadena(),n
            } );
            exigirOrden({
                "/usr/sbin/chpasswd","--encrypted"
            } ,35000,n+":"+e.at("clave").cadena()+"\n");
        }
        std::vector<std::string>a{
            "/usr/bin/tar","--extract","--gzip","--preserve-permissions","--numeric-owner","--keep-old-files","--file",archivo,"--directory","/","--"
        } ;
        for(auto&r:rutas)a.push_back(r);
        exigirOrden(a,1800000);
        for(auto r:{
            "/var/cache/pbremote","/var/cache/pbremote/trabajos","/var/cache/pbremote/pruebas","/srv/pbremote/temporales"
        } )exigirOrden({
            "/usr/bin/install","-d","-o","pbbuild","-g","pbbuild","-m","0700",r
        } );
        exigirOrden({
            "/usr/bin/install","-o","pbbuild","-g","pbbuild","-m","0600","/dev/null","/var/cache/pbremote/operaciones.lock"
        } );
        if(conRed){
            auto copia=temporalDirectorio("/root/red-anterior-pbremote.XXXXXXXX");
            exigirOrden({
                "/usr/bin/cp","-a","/etc/ssh",copia+"/ssh"
            } );
            if(tipo("/etc/wireguard")==-1)exigirOrden({
                "/usr/bin/cp","-a","/etc/wireguard",copia+"/wireguard"
            } );
            std::vector<std::string> extraer{
                "/usr/bin/tar","-xzpf",archivo,"-C","/","--numeric-owner","--"
            } ;
            for(auto&e:perfil.at("red").elementos()){
                auto r=e.cadena();
                if(r!="etc/ssh"&&r!="etc/wireguard")throw Error("Ruta de red no autorizada");
                extraer.push_back(r);
            }
            if(extraer.size()>7)exigirOrden(extraer,1800000);
            auto comprobar=ejecutar({
                "/usr/sbin/sshd","-t"
            } );
            if(comprobar.codigo){
                exigirOrden({
                    "/usr/bin/cp","-a",copia+"/ssh/.","/etc/ssh/"
                } );
                throw Error("SSH recuperado no valido; se conserva el servicio en ejecucion. Copia: "+copia);
            }
            exigirOrden({
                "/usr/bin/systemctl","reload","ssh.service"
            } );
            mostrar("Copia de red anterior: "+copia+". WireGuard NO se inicia automaticamente.");
        }
        exigirOrden({
            "/usr/bin/systemctl","daemon-reload"
        } );
        for(auto&e:perfil.at("servicios").elementos()){
            auto n=e.at("nombre").cadena();
            if(n!="pbremote.socket"&&n!="pbremote-zona.socket"&&n!="pbremote-gui.service")throw Error("Servicio no autorizado");
            if(e.at("habilitado").booleano())exigirOrden({
                "/usr/bin/systemctl","enable",n
            } );
            if(e.at("activo").booleano())exigirOrden({
                "/usr/bin/systemctl","start",n
            } );
        }
        mostrar("Archivos y servicios restaurados. Traduccion C++ sin validacion de restauracion completa. Comprueba conexion y aislamiento antes de darla por operativa.");
    }
}
