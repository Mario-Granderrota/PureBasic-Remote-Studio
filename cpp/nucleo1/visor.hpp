#pragma once
#include "agentes.hpp"
#include <memory>
namespace remoto {
    class ServicioVisor {
        Caminos c;
        std::string sesion,proyecto,carpeta,modo,registro;
        std::unique_ptr<Proceso> proceso;
        std::int64_t nacimiento=0,actividad=0,limpieza=0;
        void cerrar(){
            proceso.reset();
            if(!carpeta.empty()&&tipo(carpeta)==-1){
                try{
                    borrar(carpeta);
                } catch(...){
                }
            }
            sesion.clear();
            proyecto.clear();
            carpeta.clear();
        }
        std::vector<std::string> aislamiento(){
            std::vector<std::string>a{
                "/usr/bin/bwrap","--unshare-all","--die-with-parent","--new-session","--cap-drop","ALL","--clearenv","--setenv","PATH","/usr/bin:/bin","--setenv","LANG","C.UTF-8","--ro-bind","/usr","/usr","--proc","/proc","--dev","/dev","--tmpfs","/tmp","--dir","/trabajo","--setenv","HOME","/tmp","--setenv","TERM","dumb","--ro-bind",carpeta+"/programa","/trabajo/programa","--bind",carpeta+"/datos","/datos","--chdir","/datos","--ro-bind",c.bin(modo=="consola"?"consola_agente":"grafico_agente"),"/agente"
            } ;
            for(auto r:{
                "/bin","/lib","/lib64","/etc/ld.so.cache","/etc/fonts","/etc/alternatives"
            } )if(std::filesystem::exists(r))a.insert(a.end(),{
                "--ro-bind",r,r
            } );
            a.insert(a.end(),{
                "--","/agente"
            } );
            return a;
        }
        void caducar(){
            auto ahoraMs=milisegundos();
            if(ahoraMs>=limpieza){
                auto raiz=c.cache()+"/pruebas";
                if(tipo(raiz)==-1)for(auto&e:std::filesystem::directory_iterator(raiz)){
                    auto n=e.path().filename().string();
                    bool valido=(n.rfind("prueba-",0)==0&&n.size()==13)||(n.rfind("visor-",0)==0&&esHuella(n.substr(6),32));
                    struct stat s{
                    } ;
                    if(valido&&e.path().string()!=carpeta&&lstat(e.path().c_str(),&s)==0&&S_ISDIR(s.st_mode)&&ahora()-s.st_mtim.tv_sec>3600){
                        try{
                            borrar(e.path().string());
                        } catch(...){
                        }
                    }
                }
                limpieza=ahoraMs+60000;
            }
            if(!sesion.empty()&&(ahoraMs-actividad>300000||ahoraMs-nacimiento>900000))cerrar();
        }
        void validar(const Json&j){
            auto op=j.at("op").cadena();
            std::string campos="proyecto sesion";
            if(op=="gui_iniciar")campos="proyecto ruta";
            else if(op=="prueba_iniciar")campos="proyecto ruta prueba formato";
            else if(op=="gui_evento")campos="proyecto sesion tipo x y tecla";
            else if(op!="gui_ver"&&op!="gui_cerrar")throw Error("Operacion no autorizada");
            esquema(j,campos);
            if(!nombre(j.at("proyecto").cadena()))throw Error("Proyecto invalido");
            if(op=="gui_iniciar"||op=="prueba_iniciar"){
                auto ruta=j.at("ruta").cadena();
                if(ruta.size()!=68||ruta.substr(64)!=".elf"||!esHuella(ruta.substr(0,64)))throw Error("Resultado invalido");
            } else if(!esHuella(j.at("sesion").cadena(),32))throw Error("Sesion invalida");
            if(op=="prueba_iniciar"){
                auto prueba=j.at("prueba").cadena(),formato=j.at("formato").cadena();
                if(prueba.size()!=13||prueba.substr(0,7)!="prueba-"||prueba.substr(7).find_first_not_of("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")!=std::string::npos||(formato!="gui"&&formato!="consola"))throw Error("Prueba o formato invalidos");
            }
            if(op=="gui_evento"){
                auto tecla=j.at("tecla").cadena();
                if(modo=="consola"){
                    if(tecla.size()>4096)throw Error("Entrada de consola excesiva");
                    return;
                }
                auto tipoEvento=j.at("tipo").cadena();
                auto x=j.at("x").entero(),y=j.at("y").entero();
                if(x<0||x>=800||y<0||y>=600)throw Error("Coordenadas fuera de pantalla");
                if(tipoEvento!="izquierdo"&&tipoEvento!="derecho"&&tipoEvento!="tecla")throw Error("Evento no admitido");
                if(longitud16(tecla)>20||(tipoEvento=="tecla"&&!teclaPermitida(tecla)))throw Error("Tecla no admitida");
            }
        }
        void crear(const Json&j){
            if(!sesion.empty())throw Error("Ya hay un visor activo; cierralo antes de abrir otro");
            auto p=j.at("proyecto").cadena(),ruta=j.at("ruta").cadena();
            segura(c.proyectos(),p);
            segura(c.resultados(),p);
            auto base=c.proyectos()+"/"+p,destino=c.resultados()+"/"+p;
            if(tipo(base)!=-1)throw Error("Proyecto inseguro");
            segura(destino,ruta);
            modo="gui";
            std::string prueba;
            if(j.at("op").cadena()=="prueba_iniciar"){
                prueba=c.cache()+"/pruebas/"+j.at("prueba").cadena();
                if(tipo(prueba)!=-1)throw Error("Prueba temporal inexistente");
                auto meta=analizar(leerTexto(prueba+"/PRUEBA.json"));
                if(meta.texto("proyecto")!=p||meta.texto("ruta")!=ruta||meta.texto("formato")!=j.at("formato").cadena())throw Error("No coincide la instantanea de prueba");
                destino=prueba;
                base=prueba+"/fuentes";
                modo=j.at("formato").cadena();
            }
            auto b=leerArchivo(destino+"/"+ruta);
            if(!esELF(b)||ruta!=huella(b)+".elf")throw Error("ELF no autorizado");
            struct statvfs montaje{
            } ;
            auto raiz=c.cache()+"/pruebas";
            if(tipo(raiz)!=-1||statvfs(raiz.c_str(),&montaje)||(montaje.f_flag&ST_NOEXEC))throw Error("La cache de pruebas no permite ejecutar (noexec)");
            sesion=token();
            carpeta=raiz+"/visor-"+sesion;
            try{
                crearDirectorio(carpeta);
                crearDirectorio(carpeta+"/datos");
                publicar(carpeta+"/programa",b,0500,false);
                copiarRecursos(base,carpeta+"/datos");
                if(!prueba.empty())borrar(prueba);
                registro.clear();
                proyecto=p;
                nacimiento=actividad=milisegundos();
                proceso=std::make_unique<Proceso>(Proceso::lanzar(aislamiento()));
                if(proceso->errorArranque)throw Error("No se pudo iniciar bubblewrap; POSIX "+std::to_string(proceso->errorArranque));
            } catch(...){
                cerrar();
                throw;
            }
        }
        Json capturar(const Json&j){
            Json orden=objeto({
                {
                    "op",j.at("op").cadena()=="gui_evento"?"evento":"ver"
                }
            } );
            if(orden.texto("op")=="evento"){
                orden["tipo"]=j.at("tipo");
                orden["tecla"]=j.at("tecla");
                orden["x"]=j.at("x");
                orden["y"]=j.at("y");
            }
            auto texto=serializar(orden)+"\n";
            auto inicio=milisegundos();
            std::size_t p=0;
            while(p<texto.size()){
                auto n=write(proceso->entrada,texto.data()+p,texto.size()-p);
                if(n>0)p+=std::size_t(n);
                else if(n<0&&(errno==EAGAIN||errno==EINTR)){
                    if(milisegundos()-inicio>3000)throw Error("El agente no acepta ordenes");
                    usleep(10000);
                } else throw Error("El agente no acepta ordenes");
            }
            std::string respuesta;
            std::array<char,16384>b{
            } ;
            bool fin=false;
            while(milisegundos()-inicio<=6500){
                for(;;){
                    auto n=read(proceso->salida,b.data(),b.size());
                    if(n>0){
                        if(respuesta.size()+std::size_t(n)>4*1024*1024)throw Error("Captura excesiva");
                        respuesta.append(b.data(),std::size_t(n));
                        if(respuesta.find('\n')!=std::string::npos){
                            fin=true;
                            break;
                        }
                    } else{
                        if(n<0&&errno==EINTR)continue;
                        break;
                    }
                }
                for(;;){
                    auto n=read(proceso->errores,b.data(),b.size());
                    if(n>0){
                        auto conservar=std::min(std::size_t(n),32768-registro.size());
                        registro.append(b.data(),conservar);
                    } else{
                        if(n<0&&errno==EINTR)continue;
                        break;
                    }
                }
                if(fin)break;
                if(!proceso->vivo())break;
                pollfd fds[2]{
                    {
                        proceso->salida.valor,POLLIN,0
                    } ,{
                        proceso->errores.valor,POLLIN,0
                    }
                } ;
                poll(fds,2,10);
            }
            if(!fin||respuesta.back()!='\n'||respuesta.find('\n')!=respuesta.size()-1)throw Error("El agente no responde o la captura excede el plazo. "+textoVisible(registro));
            respuesta.pop_back();
            auto r=analizar(respuesta);
            if(!r.at("ok").booleano())throw Error(r.texto("mensaje","Captura rechazada"));
            auto tam=r.at("tam").entero();
            if(tam<0||tam>2*1024*1024||(modo!="consola"&&tam<32))throw Error("Captura invalida");
            auto datos=decodificar64(r.at("datos").cadena(),2*1024*1024);
            if(std::int64_t(datos.size())!=tam||!esHuella(r.at("sha256").cadena())||huella(datos)!=r.at("sha256").cadena())throw Error("Captura no verificable");
            r["sesion"]=sesion;
            r["mensaje"]="Prueba Linux nativa PureBasic (agentes C++ experimentales)";
            r["modo"]=modo;
            actividad=milisegundos();
            return r;
        }
        public:explicit ServicioVisor(Caminos caminos=Caminos{
        } ):c(std::move(caminos)){
        }
        ~ServicioVisor(){
            cerrar();
        }
        Json atender(const Json&j){
            try{
                validar(j);
                caducar();
                auto op=j.at("op").cadena();
                if(op=="gui_iniciar"||op=="prueba_iniciar")crear(j);
                else{
                    if(sesion.empty()||j.at("sesion").cadena()!=sesion||j.at("proyecto").cadena()!=proyecto)throw Error("Sesion inexistente o caducada");
                    if(op=="gui_cerrar"){
                        auto texto=textoVisible(registro);
                        cerrar();
                        return objeto({
                            {
                                "v",0
                            } ,{
                                "ok",true
                            } ,{
                                "registro",texto
                            } ,{
                                "mensaje","Sesion grafica terminada"
                            }
                        } );
                    }
                }
                try{
                    auto r=capturar(j);
                    r["v"]=0;
                    return r;
                } catch(...){
                    cerrar();
                    throw;
                }
            } catch(const std::exception&e){
                return respuestaError(e.what());
            }
        }
        int servir(){
            auto control=c.ruta("/run/pbremote-gui/control.sock");
            struct stat s{
            } ;
            if(lstat(control.c_str(),&s)==0){
                if(!S_ISSOCK(s.st_mode))throw Error("Control existente inseguro");
                if(unlink(control.c_str()))throw Error("No se pudo retirar socket anterior");
            }
            if(control.size()>=sizeof(sockaddr_un::sun_path))throw Error("Ruta de control excesiva");
            Descriptor fd(socket(AF_UNIX,SOCK_STREAM|SOCK_CLOEXEC|SOCK_NONBLOCK,0));
            if(!fd)throw Error("No se pudo crear control");
            sockaddr_un a{
            } ;
            a.sun_family=AF_UNIX;
            std::memcpy(a.sun_path,control.c_str(),control.size()+1);
            if(bind(fd,reinterpret_cast<sockaddr*>(&a),sizeof(a))||listen(fd,4))throw Error("No se pudo publicar control");
            while(true){
                caducar();
                Descriptor cliente(accept4(fd,nullptr,nullptr,SOCK_CLOEXEC));
                if(!cliente){
                    if(errno!=EAGAIN&&errno!=EINTR)throw Error("Fallo de accept");
                    pollfd p{
                        fd.valor,POLLIN,0
                    } ;
                    poll(&p,1,100);
                    continue;
                }
                timeval plazo{
                    8,0
                } ;
                setsockopt(cliente,SOL_SOCKET,SO_RCVTIMEO,&plazo,sizeof(plazo));
                setsockopt(cliente,SOL_SOCKET,SO_SNDTIMEO,&plazo,sizeof(plazo));
                Json r;
                try{
                    ucred cred{
                    } ;
                    socklen_t n=sizeof(cred);
                    if(getsockopt(cliente,SOL_SOCKET,SO_PEERCRED,&cred,&n)||n!=sizeof(cred)||cred.uid!=geteuid())throw Error("Usuario no autorizado");
                    r=atender(analizar(leerTrama(cliente,4096)));
                } catch(const std::exception&e){
                    r=respuestaError(e.what());
                }
                try{
                    enviarTrama(cliente,r,true);
                } catch(...){
                }
            }
        }
    } ;
}
