#pragma once
#include "archivos.hpp"
#include <dlfcn.h>
#include <sys/ioctl.h>
#include <termios.h>
#include <zlib.h>
namespace remoto {
    // ABI Xlib LP64 equivalente a ImagenX Align C del original. Se comprueba antes de capturar.
    struct ImagenX {
        int ancho,alto,desplazamiento,formato;
        char*datos;
        int orden,unidad,ordenBitmap,relleno,profundidad,bytesLinea,bitsPixel;
        unsigned long mascaraRoja,mascaraVerde,mascaraAzul;
        char*datosUsuario;
        void*funciones[6];
    } ;
    static_assert(sizeof(void*)==8 && sizeof(ImagenX)==136 && offsetof(ImagenX,mascaraRoja)==56,"Primera plataforma: Linux x64 LP64");
    class BibliotecaDinamica {
        void* manejador=nullptr;
        public:explicit BibliotecaDinamica(const char*n){
            manejador=dlopen(n,RTLD_NOW|RTLD_LOCAL);
            if(!manejador)throw Error(std::string("Biblioteca no disponible: ")+n);
        }
        ~BibliotecaDinamica(){
            if(manejador)dlclose(manejador);
        }
        BibliotecaDinamica(const BibliotecaDinamica&)=delete;
        template<class T>T obtener(const char*n){
            void*p=dlsym(manejador,n);
            if(!p)throw Error(std::string("Funcion no disponible: ")+n);
            T f{
            } ;
            static_assert(sizeof(f)==sizeof(p));
            std::memcpy(&f,&p,sizeof(p));
            return f;
        }
    } ;
    struct Xlib {
        BibliotecaDinamica x{
            "libX11.so.6"
        } ;
        void*(*abrir)(const char*)=x.obtener<decltype(abrir)>("XOpenDisplay");
        unsigned long(*raiz)(void*)=x.obtener<decltype(raiz)>("XDefaultRootWindow");
        ImagenX*(*capturar)(void*,unsigned long,int,int,unsigned,unsigned,unsigned long,int)=x.obtener<decltype(capturar)>("XGetImage");
        int(*destruir)(ImagenX*)=x.obtener<decltype(destruir)>("XDestroyImage");
        int(*cerrar)(void*)=x.obtener<decltype(cerrar)>("XCloseDisplay");
        int(*sincronizar)(void*,int)=x.obtener<decltype(sincronizar)>("XSync");
        unsigned char(*codigo)(void*,unsigned long)=x.obtener<decltype(codigo)>("XKeysymToKeycode");
        unsigned long(*simbolo)(const char*)=x.obtener<decltype(simbolo)>("XStringToKeysym");
    } ;
    struct Xtst {
        BibliotecaDinamica x{
            "libXtst.so.6"
        } ;
        int(*mover)(void*,int,int,int,unsigned long)=x.obtener<decltype(mover)>("XTestFakeMotionEvent");
        int(*boton)(void*,unsigned,int,unsigned long)=x.obtener<decltype(boton)>("XTestFakeButtonEvent");
        int(*tecla)(void*,unsigned,int,unsigned long)=x.obtener<decltype(tecla)>("XTestFakeKeyEvent");
    } ;
    inline void anadirBE(Bytes&b,std::uint32_t v){
        b.push_back(static_cast<unsigned char>(v>>24));
        b.push_back(static_cast<unsigned char>(v>>16));
        b.push_back(static_cast<unsigned char>(v>>8));
        b.push_back(static_cast<unsigned char>(v));
    }
    inline std::uint32_t leerBE(const Bytes&b,std::size_t p){
        if(p+4>b.size())throw Error("PNG truncado");
        return(std::uint32_t(b[p])<<24)|(std::uint32_t(b[p+1])<<16)|(std::uint32_t(b[p+2])<<8)|b[p+3];
    }
    inline void bloquePNG(Bytes&b,const char*tipoBloque,const Bytes& datos){
        anadirBE(b,static_cast<std::uint32_t>(datos.size()));
        auto inicio=b.size();
        b.insert(b.end(),tipoBloque,tipoBloque+4);
        b.insert(b.end(),datos.begin(),datos.end());
        anadirBE(b,static_cast<std::uint32_t>(crc32(0,b.data()+inicio,static_cast<uInt>(datos.size()+4))));
    }
    inline Bytes codificarPNG(const ImagenX& im){
        if(im.ancho!=800||im.alto!=600||im.bitsPixel!=32||im.orden!=0||im.bytesLinea<3200||im.mascaraRoja!=0xff0000||im.mascaraVerde!=0xff00||im.mascaraAzul!=0xff||!im.datos)throw Error("Formato XImage no admitido");
        Bytes rgb(1440600);
        for(int y=0;y<600;++y)for(int x=0;x<800;++x){
            auto p=reinterpret_cast<unsigned char*>(im.datos)+std::size_t(y)*std::size_t(im.bytesLinea)+std::size_t(x)*4;
            auto d=std::size_t(y)*2401+1+std::size_t(x)*3;
            rgb[d]=p[2];
            rgb[d+1]=p[1];
            rgb[d+2]=p[0];
        }
        Bytes comprimido(compressBound(static_cast<uLong>(rgb.size())));
        uLongf n=comprimido.size();
        if(compress2(comprimido.data(),&n,rgb.data(),rgb.size(),3)!=Z_OK)throw Error("No se pudo comprimir PNG");
        comprimido.resize(n);
        Bytes png{
            137,80,78,71,13,10,26,10
        } ,cabecera;
        anadirBE(cabecera,800);
        anadirBE(cabecera,600);
        cabecera.insert(cabecera.end(),{
            8,2,0,0,0
        } );
        bloquePNG(png,"IHDR",cabecera);
        bloquePNG(png,"IDAT",comprimido);
        bloquePNG(png,"IEND",{
        } );
        return png;
    }
    inline bool marcadorPantalla(const Bytes&png){
        try{
            if(png.size()<57||!std::equal(png.begin(),png.begin()+8,Bytes{
                137,80,78,71,13,10,26,10
            }
            .begin())||leerBE(png,8)!=13||std::string(png.begin()+12,png.begin()+16)!="IHDR"||leerBE(png,16)!=800||leerBE(png,20)!=600||png[24]!=8||png[25]!=2||png[26]||png[27]||png[28])return false;
            auto n=leerBE(png,33);
            if(!n||n!=png.size()-57||std::string(png.begin()+37,png.begin()+41)!="IDAT"||leerBE(png,45+n)||std::string(png.begin()+49+n,png.begin()+53+n)!="IEND")return false;
            Bytes rgb(1440600);
            uLongf tam=rgb.size();
            if(uncompress(rgb.data(),&tam,png.data()+41,n)!=Z_OK||tam!=rgb.size())return false;
            std::size_t azules=0;
            for(int y=0;y<600;++y){
                if(rgb[std::size_t(y)*2401])return false;
                for(int x=0;x<800;++x){
                    auto d=std::size_t(y)*2401+1+std::size_t(x)*3;
                    if(rgb[d]==20&&rgb[d+1]==65&&rgb[d+2]==125)++azules;
                }
            }
            return azules>=5000;
        } catch(...){
            return false;
        }
    }
    struct Hijo {
        pid_t pid=-1;
        int estado=0,error=0;
        bool terminado=false;
        Hijo()=default;
        Hijo(const Hijo&)=delete;
        ~Hijo(){
            if(pid>0&&!terminado){
                kill(pid,SIGKILL);
                while(waitpid(pid,&estado,0)<0&&errno==EINTR){
                }
            }
        }
        bool vivo(){
            if(pid<=0)return false;
            if(!terminado&&waitpid(pid,&estado,WNOHANG)==pid)terminado=true;
            return !terminado;
        }
        void lanzar(const std::vector<std::string>& a){
            std::vector<char*> argv;
            for(auto&s:a)argv.push_back(const_cast<char*>(s.c_str()));
            argv.push_back(nullptr);
            int e[2];
            if(pipe2(e,O_CLOEXEC))throw Error("Fallo de canal de arranque");
            Descriptor lectura(e[0]),escritura(e[1]);
            pid=fork();
            if(pid<0)throw Error("No se pudo crear hijo");
            if(pid==0){
                int errFd=escritura;
                auto fallo=[&](){
                    int numero=errno;
                    ssize_t ignorado=write(errFd,&numero,sizeof(numero));
                    (void)ignorado;
                    _exit(125);
                } ;
                int fd=open("/dev/null",O_RDONLY);
                if(fd<0||dup2(fd,0)<0||dup2(2,1)<0)fallo();
                if(errFd!=3){
                    if(dup3(errFd,3,O_CLOEXEC)<0)fallo();
                    errFd=3;
                }
                cerrarDesde(4);
                execv(argv[0],argv.data());
                fallo();
            }
            escritura=Descriptor();
            ssize_t n;
            do{
                n=read(lectura,&error,sizeof(error));
            } while(n<0&&errno==EINTR);
            if(n<0)throw Error("Canal de arranque interrumpido");
            if(error){
                while(waitpid(pid,&estado,0)<0&&errno==EINTR){
                }
                terminado=true;
            }
        }
    } ;
    inline bool teclaPermitida(const std::string&s){
        return(s.size()==1&&s[0]>=32&&s[0]<=126)||(!s.empty()&&std::string("|Return|Tab|BackSpace|Delete|Escape|Left|Right|Up|Down|Home|End|space|").find("|"+s+"|")!=std::string::npos);
    }
    inline void pulsar(Xlib&x,Xtst&t,void*p,const std::string&s){
        if(!teclaPermitida(s))throw Error("Tecla no admitida");
        auto simbolo=s.size()==1?static_cast<unsigned long>(static_cast<unsigned char>(s[0])):x.simbolo(s.c_str());
        auto codigo=x.codigo(p,simbolo);
        if(!codigo)throw Error("Tecla sin codigo");
        bool mayuscula=s.size()==1&&((s[0]>='A'&&s[0]<='Z')||std::string("~!@#$%^&*()_+{}|:\"<>?").find(s)!=std::string::npos);
        auto shift=x.codigo(p,x.simbolo("Shift_L"));
        if(mayuscula)t.tecla(p,shift,1,0);
        t.tecla(p,codigo,1,0);
        t.tecla(p,codigo,0,0);
        if(mayuscula)t.tecla(p,shift,0,0);
    }
    inline int agenteGrafico(){
        setenv("DISPLAY",":99",1);
        setenv("HOME","/tmp",1);
        setenv("GDK_BACKEND","x11",1);
        setenv("XDG_RUNTIME_DIR","/tmp",1);
        setenv("LANG","C.UTF-8",1);
        if(tipo("/tmp/.X11-unix")==-2)crearDirectorio("/tmp/.X11-unix",01777);
        Xlib x;
        Xtst t;
        Hijo servidor;
        servidor.lanzar({
            "/usr/bin/Xvfb",":99","-screen","0","800x600x24","-nolisten","tcp","-noreset"
        } );
        if(servidor.error)throw Error("Xvfb; error POSIX "+std::to_string(servidor.error));
        void*p=nullptr;
        for(int i=0;i<60;++i){
            p=x.abrir(":99");
            if(p)break;
            if(!servidor.vivo())break;
            usleep(50000);
        }
        if(!p)throw Error("No se pudo abrir X11");
        try{
            Hijo programa;
            programa.lanzar({
                "/trabajo/programa"
            } );
            usleep(350000);
            while(true){
                std::string trama;
                try{
                    trama=leerTrama(0,4096);
                } catch(...){
                    break;
                }
                Json r;
                try{
                    auto j=analizar(trama);
                    auto op=j.at("op").cadena();
                    if(op=="evento"){
                        auto tipoEvento=j.at("tipo").cadena();
                        if(tipoEvento=="izquierdo"||tipoEvento=="derecho"){
                            auto a=j.at("x").entero(),b=j.at("y").entero();
                            if(a<0||a>=800||b<0||b>=600)throw Error("Coordenadas invalidas");
                            t.mover(p,-1,int(a),int(b),0);
                            unsigned boton=tipoEvento=="izquierdo"?1:3;
                            t.boton(p,boton,1,0);
                            t.boton(p,boton,0,0);
                        } else if(tipoEvento=="tecla")pulsar(x,t,p,j.at("tecla").cadena());
                        else throw Error("Evento no admitido");
                        x.sincronizar(p,0);
                        usleep(60000);
                    } else if(op!="ver")throw Error("Operacion no admitida");
                    bool activo=programa.vivo();
                    auto im=x.capturar(p,x.raiz(p),0,0,800,600,0xffffffffUL,2);
                    if(!im)throw Error("XGetImage no devolvio imagen");
                    Bytes png;
                    try{
                        png=codificarPNG(*im);
                    } catch(...){
                        x.destruir(im);
                        throw;
                    }
                    x.destruir(im);
                    r=objeto({
                        {
                            "ok",true
                        } ,{
                            "datos",base64(png)
                        } ,{
                            "sha256",huella(png)
                        } ,{
                            "tam",std::int64_t(png.size())
                        } ,{
                            "ancho",800
                        } ,{
                            "alto",600
                        } ,{
                            "codigo",activo?0:codigoEstado(programa.estado)
                        } ,{
                            "activo",activo
                        }
                    } );
                    if(programa.error)r["registro"]="No se pudo ejecutar /trabajo/programa; error POSIX "+std::to_string(programa.error);
                } catch(const std::exception&e){
                    r=respuestaError(e.what());
                }
                enviarTrama(1,r);
            }
            x.cerrar(p);
            return 0;
        } catch(...){
            x.cerrar(p);
            throw;
        }
    }
    inline int agenteConsola(){
        Descriptor maestro(posix_openpt(O_RDWR|O_NOCTTY|O_CLOEXEC|O_NONBLOCK));
        if(!maestro||grantpt(maestro)||unlockpt(maestro))throw Error("No se pudo preparar PTY");
        auto n=ptsname(maestro);
        if(!n)throw Error("No se pudo consultar PTY");
        std::string esclavo=n;
        winsize medidas{
        } ;
        medidas.ws_row=24;
        medidas.ws_col=100;
        ioctl(maestro,TIOCSWINSZ,&medidas);
        setenv("TERM","dumb",1);
        setenv("HOME","/tmp",1);
        setenv("LANG","C.UTF-8",1);
        Hijo programa;
        programa.pid=fork();
        if(programa.pid<0)throw Error("No se pudo crear consola");
        if(!programa.pid){
            close(maestro);
            if(setsid()<0)_exit(125);
            int fd=open(esclavo.c_str(),O_RDWR);
            if(fd<0||ioctl(fd,TIOCSCTTY,0)<0||dup2(fd,0)<0||dup2(fd,1)<0||dup2(fd,2)<0)_exit(125);
            cerrarDesde(3);
            char archivo[]="/trabajo/programa";
            char* argv[]{
                archivo,nullptr
            } ;
            execv(archivo,argv);
            _exit(125);
        }
        std::string registro;
        std::array<char,16384>b{
        } ;
        bool cerrado=false;
        while(true){
            pollfd fds[2]{
                {
                    0,POLLIN,0
                } ,{
                    cerrado?-1:maestro.valor,POLLIN,0
                }
            } ;
            if(poll(fds,2,50)<0){
                if(errno==EINTR)continue;
                break;
            }
            if(fds[1].revents&(POLLIN|POLLHUP)){
                auto k=read(maestro,b.data(),b.size());
                if(k>0){
                    registro.append(b.data(),std::size_t(k));
                    if(registro.size()>262144)registro.erase(0,registro.size()-262144);
                } else if(!k||errno==EIO)cerrado=true;
            }
            bool activo=programa.vivo();
            if(fds[0].revents&POLLIN){
                Json r;
                try{
                    auto j=analizar(leerTrama(0,16384));
                    auto op=j.at("op").cadena();
                    if(op=="evento"&&activo){
                        auto s=j.at("tecla").cadena();
                        if(s.size()>4096)throw Error("Entrada excesiva");
                        auto inicio=milisegundos();
                        std::size_t p=0;
                        while(p<s.size()){
                            auto k=write(maestro,s.data()+p,s.size()-p);
                            if(k>0)p+=std::size_t(k);
                            else if(k<0&&(errno==EAGAIN||errno==EINTR)){
                                if(milisegundos()-inicio>3000)throw Error("Plazo de entrada agotado");
                                pollfd f{
                                    maestro.valor,POLLOUT,0
                                } ;
                                poll(&f,1,10);
                            } else throw Error("No se pudo enviar entrada");
                        }
                    } else if(op!="ver"&&op!="evento")throw Error("Orden no admitida");
                    r=objeto({
                        {
                            "ok",true
                        } ,{
                            "datos",base64(reinterpret_cast<const unsigned char*>(registro.data()),registro.size())
                        } ,{
                            "sha256",huella(registro)
                        } ,{
                            "tam",std::int64_t(registro.size())
                        } ,{
                            "codigo",activo?125:codigoEstado(programa.estado)
                        } ,{
                            "activo",activo
                        } ,{
                            "modo","consola"
                        } ,{
                            "mensaje",""
                        }
                    } );
                } catch(const std::exception&e){
                    r=respuestaError(e.what());
                }
                enviarTrama(1,r);
            } else if(fds[0].revents&(POLLERR|POLLHUP))break;
        }
        return 0;
    }
}
