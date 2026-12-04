#pragma once
#ifndef _WIN32
#include "datos.hpp"
#include <cerrno>
#include <climits>
#include <csignal>
#include <cstdlib>
#include <cstring>
#include <dirent.h>
#include <fcntl.h>
#include <functional>
#include <poll.h>
#include <sys/file.h>
#include <sys/random.h>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/statvfs.h>
#include <sys/syscall.h>
#include <sys/types.h>
#include <sys/un.h>
#include <sys/wait.h>
#include <unistd.h>
namespace remoto {
    struct Descriptor {
        int valor=-1;
        Descriptor()=default;
        explicit Descriptor(int n):valor(n){
        }
        ~Descriptor(){
            if(valor>=0)::close(valor);
        }
        Descriptor(const Descriptor&)=delete;
        Descriptor& operator=(const Descriptor&)=delete;
        Descriptor(Descriptor&& o)noexcept:valor(o.liberar()){
        }
        Descriptor& operator=(Descriptor&&o)noexcept{
            if(this!=&o){
                if(valor>=0)::close(valor);
                valor=o.liberar();
            }
            return *this;
        }
        int liberar(){
            int n=valor;
            valor=-1;
            return n;
        }
        explicit operator bool()const{
            return valor>=0;
        }
        operator int()const{
            return valor;
        }
    } ;
    inline std::string falloSistema(const std::string&s){
        return s+": "+std::strerror(errno);
    }
    struct Caminos {
        std::string prefijo;
        explicit Caminos(std::string p=""):prefijo(std::move(p)){
        }
        std::string ruta(const std::string& p)const{
            return prefijo+p;
        }
        std::string proyectos()const{
            return ruta("/srv/pbremote/proyectos");
        }
        std::string resultados()const{
            return ruta("/srv/pbremote/resultados");
        }
        std::string temporales()const{
            return ruta("/srv/pbremote/temporales");
        }
        std::string cache()const{
            return ruta("/var/cache/pbremote");
        }
        std::string bin(const std::string& n)const{
            return ruta("/opt/pbremote/bin/")+n;
        }
    } ;
    inline std::int64_t tipo(const std::string& ruta){
        struct stat s{
        } ;
        if(lstat(ruta.c_str(),&s))return errno==ENOENT?-2:-3;
        if(S_ISDIR(s.st_mode))return -1;
        if(S_ISREG(s.st_mode)&&s.st_nlink==1)return s.st_size;
        return -3;
    }
    inline std::int64_t espacio(const std::string& ruta){
        struct statvfs s{
        } ;
        if(statvfs(ruta.c_str(),&s))return -1;
        auto n=static_cast<unsigned long long>(s.f_bavail)*s.f_frsize;
        return n>LLONG_MAX?LLONG_MAX:static_cast<std::int64_t>(n);
    }
    inline void escribirFD(int fd,const unsigned char* datos,std::size_t n,bool socket=false){
        std::size_t p=0;
        while(p<n){
            auto k=socket?send(fd,datos+p,n-p,MSG_NOSIGNAL):write(fd,datos+p,n-p);
            if(k<0&&errno==EINTR)continue;
            if(k<=0)throw Error(falloSistema("Escritura incompleta"));
            p+=static_cast<std::size_t>(k);
        }
    }
    inline void escribirFD(int fd,const std::string& s,bool socket=false){
        escribirFD(fd,reinterpret_cast<const unsigned char*>(s.data()),s.size(),socket);
    }
    inline std::string leerTrama(int fd,std::size_t limite=maxMensaje){
        std::string s;
        std::array<char,16384>b{
        } ;
        while(s.size()<limite){
            auto n=read(fd,b.data(),std::min(b.size(),limite-s.size()));
            if(n<0&&errno==EINTR)continue;
            if(n<=0)throw Error("Trama incompleta");
            for(ssize_t i=0;i<n;++i){
                if(!b[static_cast<std::size_t>(i)])throw Error("NUL en trama");
                if(b[static_cast<std::size_t>(i)]=='\n'){
                    if(i!=n-1)throw Error("Datos despues de la trama");
                    s.append(b.data(),static_cast<std::size_t>(i));
                    return s;
                }
            }
            s.append(b.data(),static_cast<std::size_t>(n));
        }
        throw Error("Trama demasiado grande");
    }
    inline void enviarTrama(int fd,const Json& j,bool socket=false){
        auto s=serializar(j);
        if(s.size()>=maxMensaje)throw Error("Respuesta demasiado grande");
        escribirFD(fd,s+"\n",socket);
    }
    inline Bytes leerArchivo(const std::string& ruta,std::size_t limite=maxArchivo){
        Descriptor fd(open(ruta.c_str(),O_RDONLY|O_CLOEXEC|O_NOFOLLOW|O_NONBLOCK));
        struct stat s{
        } ;
        if(!fd||fstat(fd,&s)||!S_ISREG(s.st_mode)||s.st_nlink!=1||s.st_size<0||static_cast<std::uint64_t>(s.st_size)>limite)throw Error("Archivo ausente o inseguro: "+ruta);
        Bytes b(static_cast<std::size_t>(s.st_size));
        std::size_t p=0;
        while(p<b.size()){
            auto n=read(fd,b.data()+p,b.size()-p);
            if(n<0&&errno==EINTR)continue;
            if(n<=0)throw Error("Lectura incompleta");
            p+=static_cast<std::size_t>(n);
        }
        struct stat fin{
        } ;
        if(fstat(fd,&fin)||s.st_dev!=fin.st_dev||s.st_ino!=fin.st_ino||s.st_size!=fin.st_size||s.st_mtim.tv_sec!=fin.st_mtim.tv_sec||s.st_mtim.tv_nsec!=fin.st_mtim.tv_nsec||s.st_ctim.tv_sec!=fin.st_ctim.tv_sec||s.st_ctim.tv_nsec!=fin.st_ctim.tv_nsec)throw Error("Archivo modificado durante la lectura");
        return b;
    }
    inline std::string leerTexto(const std::string& ruta,std::size_t limite=1024*1024){
        auto b=leerArchivo(ruta,limite);
        return std::string(b.begin(),b.end());
    }
    inline std::string huellaArchivo(const std::string& ruta,std::size_t limite=maxArchivo){
        return huella(leerArchivo(ruta,limite));
    }
    inline void sincronizarDirectorio(const std::string& ruta){
        Descriptor d(open(ruta.c_str(),O_DIRECTORY|O_RDONLY|O_CLOEXEC|O_NOFOLLOW));
        if(!d||fsync(d))throw Error(falloSistema("Sincronizacion del directorio"));
    }
    inline void crearDirectorio(const std::string& ruta,mode_t modo=0700){
        if(mkdir(ruta.c_str(),modo))throw Error(falloSistema("No se pudo crear "+ruta));
        if(chmod(ruta.c_str(),modo))throw Error(falloSistema("Permisos de "+ruta));
    }
    inline std::string temporalDirectorio(const std::string& patron){
        std::vector<char>b(patron.begin(),patron.end());
        b.push_back(0);
        if(!mkdtemp(b.data()))throw Error(falloSistema("No se pudo crear etapa"));
        return b.data();
    }
    inline void mover(const std::string&a,const std::string&b){
        if(syscall(SYS_renameat2,AT_FDCWD,a.c_str(),AT_FDCWD,b.c_str(),1))throw Error(falloSistema("No se pudo renombrar"));
    }
    inline void publicar(const std::string& ruta,const Bytes& datos,mode_t modo=0600,bool sustituir=true,const std::string& temporalRaiz=""){
        auto padre=std::filesystem::path(ruta).parent_path().string();
        std::string patron=(temporalRaiz.empty()?padre:temporalRaiz)+"/pbremote-XXXXXX";
        std::vector<char> nombreTemp(patron.begin(),patron.end());
        nombreTemp.push_back(0);
        Descriptor fd(mkstemp(nombreTemp.data()));
        if(!fd)throw Error(falloSistema("No se pudo crear temporal"));
        std::string temporal=nombreTemp.data();
        try{
            escribirFD(fd,datos.data(),datos.size());
            if(fchmod(fd,modo)||fsync(fd))throw Error(falloSistema("No se pudo guardar"));
            if(sustituir){
                if(rename(temporal.c_str(),ruta.c_str()))throw Error(falloSistema("No se pudo publicar"));
            } else mover(temporal,ruta);
            sincronizarDirectorio(padre);
            if(!temporalRaiz.empty()&&temporalRaiz!=padre)sincronizarDirectorio(temporalRaiz);
        } catch(...){
            unlink(temporal.c_str());
            throw;
        }
    }
    inline void publicar(const std::string&r,const std::string&s,mode_t m=0600,bool sustituir=true,const std::string& temporal=""){
        publicar(r,Bytes(s.begin(),s.end()),m,sustituir,temporal);
    }
    inline void borrarEn(int padre,const std::string& nombre){
        struct stat s{
        } ;
        if(fstatat(padre,nombre.c_str(),&s,AT_SYMLINK_NOFOLLOW))throw Error(falloSistema("No se pudo revisar para borrar"));
        if(!S_ISDIR(s.st_mode)){
            if(unlinkat(padre,nombre.c_str(),0))throw Error(falloSistema("No se pudo desvincular"));
            return;
        }
        Descriptor fd(openat(padre,nombre.c_str(),O_RDONLY|O_CLOEXEC|O_NOFOLLOW|O_DIRECTORY));
        if(!fd)throw Error("Directorio inseguro al borrar");
        DIR* d=fdopendir(fd.liberar());
        if(!d)throw Error(falloSistema("No se pudo enumerar para borrar"));
        try{
            errno=0;
            while(auto e=readdir(d)){
                std::string n=e->d_name;
                if(n!="."&&n!="..")borrarEn(dirfd(d),n);
                errno=0;
            }
            if(errno)throw Error(falloSistema("Enumeracion incompleta"));
            closedir(d);
            d=nullptr;
            if(unlinkat(padre,nombre.c_str(),AT_REMOVEDIR))throw Error(falloSistema("No se pudo retirar directorio"));
        } catch(...){
            if(d)closedir(d);
            throw;
        }
    }
    inline void borrar(const std::string&r){
        auto p=std::filesystem::path(r);
        Descriptor fd(open(p.parent_path().c_str(),O_RDONLY|O_CLOEXEC|O_NOFOLLOW|O_DIRECTORY));
        if(!fd)throw Error("Padre inseguro para borrar");
        borrarEn(fd,p.filename().string());
    }
    inline void retirarPropio(const std::string&r,bool propio,bool arbol=false){
        if(!propio||tipo(r)==-2)return;
        if(arbol){
            if(tipo(r)!=-1)throw Error("Arbol propio cambiado");
            borrar(r);
        } else if(unlink(r.c_str()))throw Error(falloSistema("Retirada incompleta"));
    }
    inline Descriptor bloquear(const std::string& ruta,bool crear=false,int plazoMs=0){
        Descriptor fd(open(ruta.c_str(),O_RDONLY|O_CLOEXEC|O_NOFOLLOW|(crear?O_CREAT:0),0600));
        if(!fd)throw Error("No se pudo abrir el bloqueo");
        auto inicio=milisegundos();
        while(flock(fd,LOCK_EX|LOCK_NB)){
            if((errno!=EWOULDBLOCK&&errno!=EINTR)||milisegundos()-inicio>=plazoMs)throw Error("Servidor ocupado");
            usleep(50000);
        }
        return fd;
    }
    inline Descriptor conectar(const std::string&r,int segundos=9){
        if(r.size()>=sizeof(sockaddr_un::sun_path))throw Error("Ruta de socket excesiva");
        Descriptor fd(socket(AF_UNIX,SOCK_STREAM|SOCK_CLOEXEC,0));
        if(!fd)throw Error(falloSistema("Socket no disponible"));
        timeval t{
            segundos,0
        } ;
        setsockopt(fd,SOL_SOCKET,SO_RCVTIMEO,&t,sizeof(t));
        setsockopt(fd,SOL_SOCKET,SO_SNDTIMEO,&t,sizeof(t));
        sockaddr_un a{
        } ;
        a.sun_family=AF_UNIX;
        std::memcpy(a.sun_path,r.c_str(),r.size()+1);
        if(connect(fd,reinterpret_cast<sockaddr*>(&a),sizeof(a)))throw Error(falloSistema("No se pudo conectar al servicio"));
        return fd;
    }
    inline Json solicitar(const std::string& socket,const Json& j,int segundos=180){
        auto fd=conectar(socket,segundos);
        enviarTrama(fd,j,true);
        shutdown(fd,SHUT_WR);
        return analizar(leerTrama(fd));
    }
    inline std::string token(){
        std::array<unsigned char,16>b{
        } ;
        std::size_t p=0;
        while(p<b.size()){
            auto n=getrandom(b.data()+p,b.size()-p,0);
            if(n<0&&errno==EINTR)continue;
            if(n<=0)throw Error("No se pudo generar identificador");
            p+=static_cast<std::size_t>(n);
        }
        return hexadecimal(b.data(),b.size());
    }
    inline int codigoEstado(int s){
        return WIFEXITED(s)?WEXITSTATUS(s):WIFSIGNALED(s)?128+WTERMSIG(s):125;
    }
    inline void cerrarDesde(unsigned inicio){
        if(syscall(SYS_close_range,inicio,UINT_MAX,0)){
            long max=sysconf(_SC_OPEN_MAX);
            if(max<0||max>1048576)max=1048576;
            for(int fd=static_cast<int>(inicio);fd<max;++fd)close(fd);
        }
    }
    struct ResultadoProceso{
        int codigo=125,errorArranque=0;
        bool truncado=false,agotado=false;
        std::string salida,errores;
    } ;
    class Proceso {
        public:pid_t pid=-1;
        Descriptor entrada,salida,errores;
        int errorArranque=0,estado=0;
        bool terminado=false;
        Proceso()=default;
        Proceso(const Proceso&)=delete;
        Proceso&operator=(const Proceso&)=delete;
        ~Proceso(){
            cerrar();
        }
        Proceso(Proceso&&o)noexcept:pid(o.pid),entrada(std::move(o.entrada)),salida(std::move(o.salida)),errores(std::move(o.errores)),errorArranque(o.errorArranque),estado(o.estado),terminado(o.terminado){
            o.pid=-1;
        }
        void cerrar(){
            if(pid>0&&!terminado){
                kill(-pid,SIGKILL);
                kill(pid,SIGKILL);
                while(waitpid(pid,&estado,0)<0&&errno==EINTR){
                }
                terminado=true;
            }
            pid=-1;
        }
        bool vivo(){
            if(pid<0)return false;
            if(!terminado){
                auto n=waitpid(pid,&estado,WNOHANG);
                if(n==pid)terminado=true;
            }
            return !terminado;
        }
        static Proceso lanzar(const std::vector<std::string>& argumentos,const std::string& directorio="",bool limite=false){
            if(argumentos.empty()||argumentos[0].empty()||argumentos[0][0]!='/')throw Error("Ejecutable no absoluto");
            for(auto&a:argumentos)if(a.find('\0')!=std::string::npos)throw Error("NUL en argumento");
            int a[2],b[2],c[2],e[2];
            if(pipe2(a,O_CLOEXEC))throw Error("No se pudo crear pipe");
            Descriptor a0(a[0]),a1(a[1]);
            if(pipe2(b,O_CLOEXEC))throw Error("No se pudo crear pipe");
            Descriptor b0(b[0]),b1(b[1]);
            if(pipe2(c,O_CLOEXEC))throw Error("No se pudo crear pipe");
            Descriptor c0(c[0]),c1(c[1]);
            if(pipe2(e,O_CLOEXEC))throw Error("No se pudo crear pipe");
            Descriptor e0(e[0]),e1(e[1]);
            std::vector<char*> argv;
            for(auto& x:argumentos)argv.push_back(const_cast<char*>(x.c_str()));
            argv.push_back(nullptr);
            Proceso p;
            p.pid=fork();
            if(p.pid<0)throw Error("No se pudo crear proceso");
            if(!p.pid){
                int errorFd=e1;
                auto fallo=[&](){
                    int numero=errno;
                    ssize_t ignorado=write(errorFd,&numero,sizeof(numero));
                    (void)ignorado;
                    _exit(125);
                } ;
                if(setsid()<0)fallo();
                if(dup2(a0,0)<0||dup2(b1,1)<0||dup2(c1,2)<0)fallo();
                if(errorFd!=3){
                    if(dup3(errorFd,3,O_CLOEXEC)<0)fallo();
                    errorFd=3;
                }
                cerrarDesde(4);
                if(!directorio.empty()&&chdir(directorio.c_str()))fallo();
                if(limite){
                    rlimit l{
                        16*1024*1024,16*1024*1024
                    } ;
                    if(setrlimit(RLIMIT_FSIZE,&l))fallo();
                }
                execv(argv[0],argv.data());
                fallo();
            }
            p.entrada=std::move(a1);
            p.salida=std::move(b0);
            p.errores=std::move(c0);
            a0=Descriptor();
            b1=Descriptor();
            c1=Descriptor();
            e1=Descriptor();
            ssize_t n;
            do{
                n=read(e0,&p.errorArranque,sizeof(p.errorArranque));
            } while(n<0&&errno==EINTR);
            if(n<0)throw Error("Fallo del canal de arranque");
            fcntl(p.entrada,F_SETFL,fcntl(p.entrada,F_GETFL)|O_NONBLOCK);
            fcntl(p.salida,F_SETFL,fcntl(p.salida,F_GETFL)|O_NONBLOCK);
            fcntl(p.errores,F_SETFL,fcntl(p.errores,F_GETFL)|O_NONBLOCK);
            return p;
        }
    } ;
    inline ResultadoProceso ejecutar(const std::vector<std::string>& argumentos,int plazoMs=35000,const std::string& entrada="",std::size_t limite=65536,const std::string& directorio="",bool limitar=false){
        auto p=Proceso::lanzar(argumentos,directorio,limitar);
        ResultadoProceso r;
        r.errorArranque=p.errorArranque;
        std::size_t escrito=0;
        auto inicio=milisegundos();
        std::array<char,16384>b{
        } ;
        while(true){
            if(p.entrada){
                if(escrito==entrada.size())p.entrada=Descriptor();
                else{
                    auto n=write(p.entrada,entrada.data()+escrito,entrada.size()-escrito);
                    if(n>0)escrito+=static_cast<std::size_t>(n);
                    else if(n<0&&errno!=EAGAIN&&errno!=EINTR)p.entrada=Descriptor();
                }
            }
            auto drenar=[&](Descriptor& fd,std::string& s){
                if(!fd)return;
                for(;;){
                    auto n=read(fd,b.data(),b.size());
                    if(n>0){
                        auto conservar=std::min(static_cast<std::size_t>(n),limite-s.size());
                        s.append(b.data(),conservar);
                        if(conservar<static_cast<std::size_t>(n))r.truncado=true;
                    } else{
                        if(n==0||(errno!=EAGAIN&&errno!=EINTR))fd=Descriptor();
                        break;
                    }
                }
            } ;
            drenar(p.salida,r.salida);
            drenar(p.errores,r.errores);
            bool vivo=p.vivo();
            if(!vivo&&!p.salida&&!p.errores)break;
            if(milisegundos()-inicio>plazoMs){
                r.agotado=true;
                p.cerrar();
                r.errores+="\nPlazo agotado";
                break;
            }
            pollfd fds[3]{
                {
                    p.salida.valor,POLLIN,0
                } ,{
                    p.errores.valor,POLLIN,0
                } ,{
                    p.entrada.valor,POLLOUT,0
                }
            } ;
            poll(fds,3,10);
        }
        r.codigo=p.pid>0?codigoEstado(p.estado):r.agotado?124:125;
        if(r.agotado)r.codigo=124;
        return r;
    }
    inline std::string recortar(std::string s){
        auto a=s.find_first_not_of(" \t\r\n"),b=s.find_last_not_of(" \t\r\n");
        return a==std::string::npos?"":s.substr(a,b-a+1);
    }
    inline ResultadoProceso exigirOrden(const std::vector<std::string>& a,int plazo=35000,const std::string& entrada=""){
        auto r=ejecutar(a,plazo,entrada);
        if(r.codigo)throw Error(a[0]+": "+textoVisible(recortar(r.errores+"\n"+r.salida)));
        return r;
    }
}
#endif
