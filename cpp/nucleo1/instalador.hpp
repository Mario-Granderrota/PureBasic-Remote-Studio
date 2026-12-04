#pragma once
#include "../comun/administracion.hpp"
namespace remoto {
    inline void instalarBase(const std::string& paquete,const std::string& cliente,const std::string& claveArchivo,bool aplicar){
        exigirRoot();
        verificarDebian();
        if(!ipv4(cliente))throw Error("Se requiere IPv4 del cliente");
        auto clave=recortar(leerTexto(claveArchivo));
        auto palabras=separar(clave,' ');
        if(palabras.size()<2||palabras[0]!="ssh-ed25519"||clave.find_first_of("\r\n")!=std::string::npos)throw Error("Se requiere clave publica Ed25519");
        exigirOrden({
            "/usr/bin/ssh-keygen","-l","-f",claveArchivo
        } );
        for(auto ruta:{
            "/opt/pbremote","/etc/pbremote","/srv/pbremote","/var/lib/pbremote-ssh","/var/cache/pbremote"
        } )ausente(ruta);
        for(auto&u:unidadesBase())ausente("/etc/systemd/system/"+u);
        for(auto n:{
            "pbremote","pbbuild"
        } )if(!identidadLibre("passwd",n)||!identidadLibre("group",n))throw Error(std::string("Cuenta o grupo existente o consulta fallida: ")+n);
        for(auto&n:binariosBase())if(tipo(paquete+"/bin/"+n)<1)throw Error("Falta binario de distribucion: "+n);
        mostrar("C++ EXPERIMENTAL: traduccion de PureBasic; sin validacion de instalacion en un VPS limpio.");
        mostrar("Plan: cuentas pbremote y pbbuild; clave forzada desde "+cliente+"; proyectos, zona y aislamiento. Se conservan VPN, firewall y configuracion general de SSH.");
        if(!aplicar){
            mostrar("Anade --aplicar para instalar.");
            return;
        }
        auto administracion=bloquear("/run/pbremote-instalar.lock",true);
        verificarDistribucion(paquete);
        dependencias({
            "openssh-server","bubblewrap","util-linux","libssl3","zlib1g"
        } );
        std::vector<std::string> creadas;
        bool remotoCreado=false,compiladorCreado=false,datosCreados=false,socketsIntentados=false;
        auto crear=[&](const std::string&r,mode_t modo,bool compilador=false){
            ausente(r);
            crearDirectorio(r,modo);
            creadas.push_back(r);
            if(compilador)exigirOrden({
                "/usr/bin/chown","pbbuild:pbbuild",r
            } );
        } ;
        auto archivo=[&](const std::string&r,const std::string&texto,mode_t modo=0644){
            ausente(r);
            creadas.push_back(r);
            publicar(r,texto,modo,false);
        } ;
        try{
            exigirOrden({
                "/usr/sbin/useradd","--system","--user-group","--no-create-home","--home-dir","/nonexistent","--shell","/usr/sbin/nologin","pbbuild"
            } );
            compiladorCreado=true;
            exigirOrden({
                "/usr/sbin/useradd","--system","--user-group","--no-create-home","--home-dir","/var/lib/pbremote-ssh","--shell","/bin/sh","pbremote"
            } );
            remotoCreado=true;
            for(auto r:{
                "/opt/pbremote","/opt/pbremote/bin","/etc/pbremote","/var/lib/pbremote-ssh","/var/lib/pbremote-ssh/.ssh"
            } )crear(r,0755);
            for(auto r:{
                "/srv/pbremote","/srv/pbremote/proyectos","/srv/pbremote/resultados","/srv/pbremote/temporales","/var/cache/pbremote","/var/cache/pbremote/trabajos","/var/cache/pbremote/pruebas"
            } )crear(r,0700,true);
            archivo("/var/cache/pbremote/operaciones.lock","",0600);
            exigirOrden({
                "/usr/bin/chown","pbbuild:pbbuild","/var/cache/pbremote/operaciones.lock"
            } );
            if(tipo("/root/Zona_De_Trabajo")==-2)crear("/root/Zona_De_Trabajo",0700);
            else if(tipo("/root/Zona_De_Trabajo")!=-1)throw Error("Zona de trabajo insegura");
            for(auto&n:binariosBase()){
                auto r="/opt/pbremote/bin/"+n;
                creadas.push_back(r);
                publicarBinario(paquete+"/bin/"+n,r);
                if(chown(r.c_str(),0,0))throw Error("Error de propietario de binario");
            }
            ausente("/opt/pbremote/datos");
            datosCreados=true;
            copiarArbolAdministrativo(paquete+"/datos","/opt/pbremote/datos");
            exigirOrden({
                "/usr/bin/chown","-R","--no-dereference","root:root","/opt/pbremote/datos"
            } );
            archivo("/opt/pbremote/plantilla_recuperacion.txt",leerTexto(paquete+"/plantilla_recuperacion.txt"));
            archivo("/var/lib/pbremote-ssh/.ssh/authorized_keys","from=\""+cliente+"\",restrict,command=\"/opt/pbremote/bin/puente_ssh\" "+palabras[0]+" "+palabras[1]+" pbremote\n");
            archivo("/etc/pbremote/revision",std::string(revision)+"\n");
            for(auto&u:unidadesBase())archivo("/etc/systemd/system/"+u,leerTexto(paquete+"/unidades/"+u));
            exigirOrden({
                "/usr/bin/systemctl","daemon-reload"
            } );
            socketsIntentados=true;
            exigirOrden({
                "/usr/bin/systemctl","enable","--now","pbremote.socket","pbremote-zona.socket"
            } );
            exigirOrden({
                "/usr/sbin/sshd","-t"
            } );
            auto zona=pedido("zona_listar");
            zona["ruta"]="";
            zona["desde"]=0;
            zona["version"]="";
            solicitarAdmin(zona);
            exigirOrden({
                "/opt/pbremote/bin/diagnostico"
            } ,180000);
            mostrar("BASE C++ INSTALADA. Diagnostico local correcto; falta confirmar la conexion desde Windows.");
        } catch(const std::exception&e){
            std::string causa=e.what();
            bool completa=true;
            auto intentar=[&](const std::function<void()>&f){
                try{
                    f();
                } catch(...){
                    completa=false;
                }
            } ;
            if(socketsIntentados){
                intentar([&]{
                    exigirOrden({
                        "/usr/bin/systemctl","stop","pbremote.socket","pbremote-zona.socket"
                    } );
                } );
                intentar([&]{
                    exigirOrden({
                        "/usr/bin/systemctl","stop","pbremote@*.service","pbremote-zona@*.service"
                    } );
                } );
                intentar([&]{
                    exigirOrden({
                        "/usr/bin/systemctl","disable","pbremote.socket","pbremote-zona.socket"
                    } );
                } );
            }
            intentar([&]{
                retirarPropio("/opt/pbremote/datos",datosCreados,true);
            } );
            for(auto it=creadas.rbegin();it!=creadas.rend();++it){
                auto ruta=*it;
                intentar([&]{
                    if(tipo(ruta)==-1){
                        if(rmdir(ruta.c_str()))throw Error("Directorio no vacio; se conserva");
                    } else if(tipo(ruta)!=-2&&unlink(ruta.c_str()))throw Error("Retirada incompleta");
                } );
            }
            if(remotoCreado)intentar([&]{
                exigirOrden({
                    "/usr/sbin/userdel","pbremote"
                } );
            } );
            if(compiladorCreado)intentar([&]{
                exigirOrden({
                    "/usr/sbin/userdel","pbbuild"
                } );
            } );
            intentar([&]{
                exigirOrden({
                    "/usr/bin/systemctl","daemon-reload"
                } );
            } );
            throw Error(causa+(completa?"":" REVERSION INCOMPLETA: revisar cuentas, unidades y rutas pbremote; se conservan directorios no vacios."));
        }
    }
    inline int instaladorPrincipal(const std::vector<std::string>&a){
        validarArgumentos(a,{
            "--cliente","--clave-publica","--paquete"
        } ,{
            "--aplicar"
        } );
        auto paquete=argumento(a,"--paquete",std::filesystem::path(binarioActual()).parent_path().parent_path().string());
        auto clave=argumento(a,"--clave-publica");
        if(clave.empty())throw Error("Uso: instalar_base --cliente IPv4 --clave-publica /clave.pub [--aplicar]");
        instalarBase(paquete,argumento(a,"--cliente"),std::filesystem::absolute(clave).string(),opcion(a,"--aplicar"));
        return 0;
    }
}
