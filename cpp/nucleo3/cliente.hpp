#pragma once
#include "../comun/datos.hpp"
#include <atomic>
#include <mutex>
#include <thread>
#include <system_error>
#include <set>
#include <climits>
#ifndef _WIN32
#include "../comun/posix.hpp"
#else
#include <shellapi.h>
#include <memory>
#endif
namespace remoto {
    namespace fs=std::filesystem;
    inline fs::path caminoLocal(const std::string&s){
        return fs::u8path(s);
    }
#ifdef _WIN32
    inline std::wstring ancho(const std::string&s){
        if(s.empty())return {
        } ;
        int n=MultiByteToWideChar(CP_UTF8,MB_ERR_INVALID_CHARS,s.data(),int(s.size()),nullptr,0);
        if(!n)throw Error("UTF-8 no valido");
        std::wstring r(std::size_t(n),0);
        if(MultiByteToWideChar(CP_UTF8,MB_ERR_INVALID_CHARS,s.data(),int(s.size()),r.data(),n)!=n)throw Error("Conversion Unicode fallida");
        return r;
    }
    inline std::string estrecho(const std::wstring&s){
        if(s.empty())return {
        } ;
        int n=WideCharToMultiByte(CP_UTF8,WC_ERR_INVALID_CHARS,s.data(),int(s.size()),nullptr,0,nullptr,nullptr);
        if(!n)throw Error("UTF-16 no valido");
        std::string r(std::size_t(n),0);
        if(WideCharToMultiByte(CP_UTF8,WC_ERR_INVALID_CHARS,s.data(),int(s.size()),r.data(),n,nullptr,nullptr)!=n)throw Error("Conversion UTF-8 fallida");
        return r;
    }
    struct Manejador{
        HANDLE valor=nullptr;
        Manejador()=default;
        explicit Manejador(HANDLE h):valor(h){
        }
        ~Manejador(){
            if(valor&&valor!=INVALID_HANDLE_VALUE)CloseHandle(valor);
        }
        Manejador(const Manejador&)=delete;
        Manejador&operator=(const Manejador&)=delete;
        Manejador(Manejador&&o)noexcept:valor(o.liberar()){
        }
        Manejador&operator=(Manejador&&o)noexcept{
            if(this!=&o){
                if(valor&&valor!=INVALID_HANDLE_VALUE)CloseHandle(valor);
                valor=o.liberar();
            }
            return *this;
        }
        HANDLE liberar(){
            auto h=valor;
            valor=nullptr;
            return h;
        }
        explicit operator bool()const{
            return valor&&valor!=INVALID_HANDLE_VALUE;
        }
    } ;
    inline std::wstring citarWindows(const std::wstring&s){
        std::wstring r=L"\"";
        std::size_t barras=0;
        for(auto c:s){
            if(c==L'\\'){
                ++barras;
                continue;
            }
            if(c==L'\"'){
                r.append(barras*2+1,L'\\');
                r+=c;
                barras=0;
                continue;
            }
            r.append(barras,L'\\');
            barras=0;
            r+=c;
        }
        r.append(barras*2,L'\\');
        return r+L'\"';
    }
#endif
    inline Bytes leerLocal(const std::string&r,std::size_t limite=maxArchivo){
        auto p=caminoLocal(r);
        std::error_code e;
        auto estado=fs::symlink_status(p,e);
        if(e||!fs::is_regular_file(estado)||fs::is_symlink(estado))throw Error("Archivo local ausente o inseguro");
        auto n=fs::file_size(p);
        if(n>limite)throw Error("Archivo local demasiado grande");
        std::ifstream f(p,std::ios::binary);
        if(!f)throw Error("No se pudo abrir archivo local");
        Bytes b(static_cast<std::size_t>(n));
        if(n&&!f.read(reinterpret_cast<char*>(b.data()),static_cast<std::streamsize>(n)))throw Error("Lectura local incompleta");
        if(f.peek()!=std::char_traits<char>::eof())throw Error("Archivo local modificado");
        return b;
    }
    inline bool existeLocal(const fs::path&p){
        std::error_code e;
        auto s=fs::symlink_status(p,e);
        if(e&&e!=std::errc::no_such_file_or_directory)throw Error("No se pudo revisar destino local");
        return s.type()!=fs::file_type::not_found&&s.type()!=fs::file_type::none;
    }
    inline void publicarLocal(const fs::path&temporal,const fs::path&destino){
#ifdef _WIN32
        if(!MoveFileExW(temporal.c_str(),destino.c_str(),MOVEFILE_WRITE_THROUGH))throw Error("No se pudo publicar; se conserva un destino existente");
#else
        mover(temporal.string(),destino.string());
        sincronizarDirectorio(destino.parent_path().string());
#endif
    }
    inline void guardarLocal(const std::string&r,const Bytes&b,bool reemplazar=false){
        auto destino=fs::absolute(caminoLocal(r));
        if(!reemplazar&&existeLocal(destino))throw Error("El archivo de destino ya existe");
#ifdef _WIN32
        std::array<unsigned char,16>azar{
        } ;
        if(BCryptGenRandom(nullptr,azar.data(),ULONG(azar.size()),BCRYPT_USE_SYSTEM_PREFERRED_RNG)<0)throw Error("No se pudo crear temporal");
        auto temporal=destino;
        temporal+=L".pbremote-"+ancho(hexadecimal(azar.data(),azar.size()));
        Manejador fd(CreateFileW(temporal.c_str(),GENERIC_WRITE,0,nullptr,CREATE_NEW,FILE_ATTRIBUTE_NORMAL,nullptr));
        if(!fd)throw Error("No se pudo crear archivo local");
        try{
            std::size_t p=0;
            while(p<b.size()){
                DWORD n=0,cantidad=DWORD(std::min(std::size_t(65536),b.size()-p));
                if(!WriteFile(fd.valor,b.data()+p,cantidad,&n,nullptr)||!n)throw Error("Escritura local incompleta");
                p+=n;
            }
            if(!FlushFileBuffers(fd.valor))throw Error("No se pudo sincronizar archivo local");
            fd=Manejador();
            if(reemplazar){
                if(!MoveFileExW(temporal.c_str(),destino.c_str(),MOVEFILE_REPLACE_EXISTING|MOVEFILE_WRITE_THROUGH))throw Error("No se pudo guardar archivo local");
            } else publicarLocal(temporal,destino);
        } catch(...){
            fd=Manejador();
            DeleteFileW(temporal.c_str());
            throw;
        }
#else
        publicar(destino.string(),b,0600,reemplazar);
#endif
    }
    inline void guardarLocal(const std::string&r,const std::string&s,bool reemplazar=false){
        guardarLocal(r,Bytes(s.begin(),s.end()),reemplazar);
    }
    // Crear la descarga con exclusividad; nunca seguir un temporal colocado por otro proceso.
    class EscritorExclusivo {
#ifdef _WIN32
        Manejador fd;
#else
        Descriptor fd;
#endif
        public: explicit EscritorExclusivo(const fs::path&p){
#ifdef _WIN32
            fd=Manejador(CreateFileW(p.c_str(),GENERIC_WRITE,0,nullptr,CREATE_NEW,FILE_ATTRIBUTE_NORMAL,nullptr));
#else
            fd=Descriptor(open(p.c_str(),O_WRONLY|O_CREAT|O_EXCL|O_NOFOLLOW|O_CLOEXEC,0600));
#endif
            if(!fd)throw Error("No se pudo crear descarga exclusiva");
        }
        void escribir(const Bytes&b){
#ifdef _WIN32
            std::size_t p=0;
            while(p<b.size()){
                DWORD n=0;
                if(!WriteFile(fd.valor,b.data()+p,DWORD(std::min(std::size_t(65536),b.size()-p)),&n,nullptr)||!n)throw Error("Escritura de descarga incompleta");
                p+=n;
            }
#else
            escribirFD(fd,b.data(),b.size());
#endif
        }
        void cerrar(){
#ifdef _WIN32
            if(!FlushFileBuffers(fd.valor))throw Error("No se pudo sincronizar descarga");
            fd=Manejador();
#else
            if(fsync(fd))throw Error("No se pudo sincronizar descarga");
            fd=Descriptor();
#endif
        }
    } ;
    struct PerfilConexion {
        std::string ip,clave,hosts;
        int puerto=22;
    } ;
    inline bool ipCliente(const std::string&s){
        auto partes=separar(s,'.');
        if(partes.size()!=4)return false;
        for(auto&p:partes){
            if(p.empty()||p.size()>3||p.find_first_not_of("0123456789")!=std::string::npos)return false;
            auto n=std::stoi(p);
            if(n>255||std::to_string(n)!=p)return false;
        }
        return true;
    }
    inline void validarPerfil(const PerfilConexion&p){
        if(!ipCliente(p.ip)||p.puerto<1||p.puerto>65535)throw Error("IPv4 o puerto no validos");
        for(auto&r:{
            p.clave,p.hosts
        } ){
            if(!caminoLocal(r).is_absolute()||r.empty()||r.back()=='/'||r.find_first_of("\"%$\r\n")!=std::string::npos)throw Error("Ruta SSH no valida; no se admiten tokens ni variables");
            for(auto c:puntos(r))if(c<32||c==127)throw Error("Control en ruta SSH");
            std::error_code e;
            if(!fs::is_regular_file(caminoLocal(r),e)||e||fs::file_size(caminoLocal(r))<1)throw Error("Clave o known_hosts no disponibles");
        }
        auto nombreHosts=caminoLocal(p.hosts).filename().u8string();
        if(nombreHosts.empty()||nombreHosts.find_first_not_of("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.-")!=std::string::npos||nombreHosts=="."||nombreHosts=="..")throw Error("Nombre de known_hosts no valido; su carpeta puede contener espacios");
    }
    inline PerfilConexion cargarPerfil(const std::string&r){
        auto b=leerLocal(r,65536);
        std::string s(b.begin(),b.end());
        if(s.rfind("\xef\xbb\xbf",0)==0)s.erase(0,3);
        auto j=analizar(s);
        if(!j.esObjeto()||j.campos().size()!=4)throw Error("Campos de perfil incorrectos");
        PerfilConexion p{
            j.at("ip").cadena(),j.at("clave").cadena(),j.at("hosts").cadena(),0
        } ;
        auto puerto=j.at("puerto").entero();
        if(puerto<1||puerto>65535)throw Error("Puerto no valido");
        p.puerto=int(puerto);
        auto base=fs::absolute(caminoLocal(r)).parent_path();
        for(auto v:{
            &p.clave,&p.hosts
        } ){
            std::replace(v->begin(),v->end(),'\\','/');
            auto ruta=caminoLocal(*v);
            if(!ruta.is_absolute()){
                for(auto&parte:ruta)if(parte==".."||parte=="."||parte.empty())throw Error("Ruta relativa no valida");
                ruta=base/ruta;
            }
            *v=ruta.u8string();
        }
        validarPerfil(p);
        return p;
    }
    inline std::vector<std::string> argumentosSSH(const PerfilConexion&p){
        validarPerfil(p);
        std::string ssh;
#ifdef _WIN32
        std::array<wchar_t,32768>carpeta{
        } ;
        UINT n=GetWindowsDirectoryW(carpeta.data(),UINT(carpeta.size()));
        if(!n||n>=carpeta.size())throw Error("No se pudo localizar Windows");
        ssh=estrecho(std::wstring(carpeta.data(),n)+L"\\System32\\OpenSSH\\ssh.exe");
#else
        ssh="/usr/bin/ssh";
#endif
        return {
            ssh,"-F","none","-T","-o","BatchMode=yes","-o","StrictHostKeyChecking=yes","-o","GlobalKnownHostsFile=none","-o","UpdateHostKeys=no","-o","IdentitiesOnly=yes","-o","PreferredAuthentications=publickey","-o","ClearAllForwardings=yes","-o","ConnectTimeout=8","-o","ServerAliveInterval=10","-o","ServerAliveCountMax=2","-o","UserKnownHostsFile=./"+caminoLocal(p.hosts).filename().u8string(),"-i",p.clave,"-p",std::to_string(p.puerto),"pbremote@"+p.ip,"pbremote-v0"
        } ;
    }
#ifdef _WIN32
    inline std::string enviarWindows(const std::vector<std::string>&a,const std::string&directorio,const std::string&entrada,std::atomic<bool>*cancelar){
        SECURITY_ATTRIBUTES sa{
            sizeof(sa),nullptr,TRUE
        } ;
        HANDLE e0=nullptr,e1=nullptr,s0=nullptr,s1=nullptr,r0=nullptr,r1=nullptr;
        if(!CreatePipe(&e0,&e1,&sa,0))throw Error("No se pudo crear pipe");
        Manejador lecturaEntrada(e0),escrituraEntrada(e1);
        if(!CreatePipe(&s0,&s1,&sa,0))throw Error("No se pudo crear pipe");
        Manejador lecturaSalida(s0),escrituraSalida(s1);
        if(!CreatePipe(&r0,&r1,&sa,0))throw Error("No se pudo crear pipe");
        Manejador lecturaError(r0),escrituraError(r1);
        if(!SetHandleInformation(e1,HANDLE_FLAG_INHERIT,0)||!SetHandleInformation(s0,HANDLE_FLAG_INHERIT,0)||!SetHandleInformation(r0,HANDLE_FLAG_INHERIT,0))throw Error("No se pudo proteger herencia de pipes");
        SIZE_T tam=0;
        InitializeProcThreadAttributeList(nullptr,1,0,&tam);
        std::vector<unsigned char>atributos(tam);
        auto lista=reinterpret_cast<LPPROC_THREAD_ATTRIBUTE_LIST>(atributos.data());
        if(!InitializeProcThreadAttributeList(lista,1,0,&tam))throw Error("No se pudo preparar proceso SSH");
        struct LimpiarAtributos{
            LPPROC_THREAD_ATTRIBUTE_LIST p;
            ~LimpiarAtributos(){
                DeleteProcThreadAttributeList(p);
            }
        }
        limpiar{
            lista
        } ;
        HANDLE heredados[]{
            e0,s1,r1
        } ;
        if(!UpdateProcThreadAttribute(lista,0,PROC_THREAD_ATTRIBUTE_HANDLE_LIST,heredados,sizeof(heredados),nullptr,nullptr))throw Error("No se pudo limitar herencia de SSH");
        STARTUPINFOEXW si{
        } ;
        si.StartupInfo.cb=sizeof(si);
        si.StartupInfo.dwFlags=STARTF_USESTDHANDLES;
        si.StartupInfo.hStdInput=e0;
        si.StartupInfo.hStdOutput=s1;
        si.StartupInfo.hStdError=r1;
        si.lpAttributeList=lista;
        std::wstring linea;
        for(auto&s:a){
            if(!linea.empty())linea+=L' ';
            linea+=citarWindows(ancho(s));
        }
        linea.push_back(0);
        PROCESS_INFORMATION pi{
        } ;
        Manejador job(CreateJobObjectW(nullptr,nullptr));
        if(!job)throw Error("No se pudo crear supervision SSH");
        JOBOBJECT_EXTENDED_LIMIT_INFORMATION limite{
        } ;
        limite.BasicLimitInformation.LimitFlags=JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE;
        if(!SetInformationJobObject(job.valor,JobObjectExtendedLimitInformation,&limite,sizeof(limite)))throw Error("No se pudo limitar SSH");
        auto ejecutable=ancho(a[0]),dir=ancho(directorio);
        if(!CreateProcessW(ejecutable.c_str(),linea.data(),nullptr,nullptr,TRUE,CREATE_NO_WINDOW|CREATE_SUSPENDED|EXTENDED_STARTUPINFO_PRESENT,nullptr,dir.c_str(),&si.StartupInfo,&pi))throw Error("No se pudo iniciar OpenSSH de Windows");
        Manejador proceso(pi.hProcess),hilo(pi.hThread);
        if(!AssignProcessToJobObject(job.valor,proceso.valor)){
            TerminateProcess(proceso.valor,125);
            throw Error("No se pudo supervisar SSH");
        }
        if(ResumeThread(hilo.valor)==DWORD(-1)){
            TerminateJobObject(job.valor,125);
            throw Error("No se pudo reanudar SSH");
        }
        lecturaEntrada=Manejador();
        escrituraSalida=Manejador();
        escrituraError=Manejador();
        std::atomic<bool>escrito{
            false
        } ;
        std::thread escritor([fd=std::move(escrituraEntrada),&entrada,&escrito]()mutable{
            std::size_t p=0;while(p<entrada.size()){
                DWORD n=0,cantidad=DWORD(std::min(std::size_t(65536),entrada.size()-p));if(!WriteFile(fd.valor,entrada.data()+p,cantidad,&n,nullptr)||!n)return;p+=n;
            }
            escrito=true;
        } );
        std::string salida,errores;
        std::string fallo;
        auto inicio=milisegundos();
        try{
            while(true){
                auto drenar=[&](HANDLE fd,std::string&s,std::size_t max){
                    DWORD disponibles=0;
                    if(!PeekNamedPipe(fd,nullptr,0,nullptr,&disponibles,nullptr)){
                        auto e=GetLastError();
                        if(e==ERROR_BROKEN_PIPE)return false;
                        throw Error("Lectura SSH fallida");
                    } while(disponibles){
                        std::array<char,16384>b{
                        } ;
                        DWORD n=0;
                        if(!ReadFile(fd,b.data(),std::min(DWORD(b.size()),disponibles),&n,nullptr)||!n)throw Error("Lectura SSH interrumpida");
                        if(s.size()+n>max)throw Error("Salida SSH excesiva");
                        s.append(b.data(),n);
                        disponibles-=n;
                    }
                    return true;
                } ;
                bool abierto=drenar(lecturaSalida.valor,salida,maxMensaje),errorAbierto=drenar(lecturaError.valor,errores,65536);
                auto estado=WaitForSingleObject(proceso.valor,0);
                if(estado==WAIT_FAILED)throw Error("Supervision SSH fallida");
                if(estado==WAIT_OBJECT_0&&!abierto&&!errorAbierto)break;
                if(milisegundos()-inicio>330000)throw Error("Plazo SSH agotado");
                if(cancelar&&cancelar->load())throw Error("Operacion cancelada");
                Sleep(10);
            }
        } catch(const std::exception&e){
            fallo=e.what();
            TerminateJobObject(job.valor,125);
        }
        WaitForSingleObject(proceso.valor,5000);
        if(escritor.joinable())escritor.join();
        DWORD codigo=125;
        GetExitCodeProcess(proceso.valor,&codigo);
        if(!fallo.empty())throw Error(fallo);
        if(!escrito||codigo||!errores.empty())throw Error("SSH retorno "+std::to_string(codigo)+": "+errores);
        return salida;
    }
#endif
    inline Json enviarSSH(const PerfilConexion&p,const Json&j,std::atomic<bool>*cancelar=nullptr){
        static std::mutex mutex;
        std::lock_guard<std::mutex>guardia(mutex);
        auto texto=serializar(j)+"\n";
        if(texto.size()>maxMensaje)throw Error("Peticion demasiado grande");
        auto a=argumentosSSH(p);
        auto directorio=caminoLocal(p.hosts).parent_path().u8string();
        std::string respuesta;
#ifdef _WIN32
        respuesta=enviarWindows(a,directorio,texto,cancelar);
#else
        (void)cancelar;
        auto transporte=ejecutar(a,330000,texto,maxMensaje,directorio);
        if(transporte.codigo||transporte.truncado||!transporte.errores.empty())throw Error("SSH retorno "+std::to_string(transporte.codigo)+": "+textoVisible(transporte.errores));
        respuesta=transporte.salida;
#endif
        if(respuesta.empty()||respuesta.back()!='\n'||respuesta.find('\n')!=respuesta.size()-1||respuesta.size()>maxMensaje)throw Error("Trama SSH incompleta");
        respuesta.pop_back();
        auto r=analizar(respuesta);
        if(!r.esObjeto()||r.at("v").entero()!=0||!r.at("ok").esBooleano())throw Error("Respuesta incompatible");
        return r;
    }
    class Cliente {
        PerfilConexion perfil;
        std::atomic<bool>*cancelar;
        public:explicit Cliente(PerfilConexion p,std::atomic<bool>*cancelacion=nullptr):perfil(std::move(p)),cancelar(cancelacion){
        }
        Json llamar(const Json&j){
            auto r=enviarSSH(perfil,j,cancelar);
            if(!r.at("ok").booleano())throw Error(r.texto("mensaje","Operacion rechazada")+(r.contiene("registro")?"\n"+r.texto("registro"):""));
            return r;
        }
        Json proyecto(const std::string&op,const std::string&p){
            auto j=pedido(op);
            j["proyecto"]=p;
            return llamar(j);
        }
        Json revisionElemento(const std::string&p,const std::string&r,const std::string&a){
            auto j=pedido("revision");
            j["proyecto"]=p;
            j["ruta"]=r;
            j["ambito"]=a;
            return llamar(j);
        }
        void gestionar(const std::string&op,const std::string&p,const std::string&r,const std::string&a,const std::string&nuevo=""){
            auto rev=revisionElemento(p,r,a).at("revision");
            auto j=pedido(op);
            j["proyecto"]=p;
            j["ruta"]=r;
            j["ambito"]=a;
            j["revision"]=rev;
            if(op=="renombrar")j["nuevo"]=nuevo;
            llamar(j);
        }
        void subir(const std::string&p,const std::string&r,const Bytes&b,const std::string&anterior){
            if(!rutaValida(r)||b.size()>maxArchivo)throw Error("Ruta o archivo de subida no validos");
            auto j=pedido("subir");
            j["proyecto"]=p;
            j["ruta"]=r;
            j["datos"]=base64(b);
            j["sha256"]=huella(b);
            j["anterior"]=anterior;
            llamar(j);
        }
        Bytes descargar(const std::string&p,const std::string&r,const std::string&origen="proyecto"){
            auto j=pedido("descargar");
            j["proyecto"]=p;
            j["ruta"]=r;
            j["origen"]=origen;
            auto d=llamar(j);
            auto b=decodificar64(d.at("datos").cadena());
            if(std::int64_t(b.size())!=d.at("tam").entero()||huella(b)!=d.at("sha256").cadena())throw Error("Descarga no verificada");
            return b;
        }
        Json compilar(const std::string&p,const std::string&r,const std::string&motor,const std::string&formato,bool probar=false,bool hilos=false,bool optimizar=false){
            auto j=pedido(probar?"probar":"compilar");
            j["proyecto"]=p;
            j["ruta"]=r;
            j["motor"]=motor;
            j["formato"]=formato;
            j["hilos"]=hilos;
            j["optimizar"]=optimizar;
            return llamar(j);
        }
        Json iniciarPrueba(const std::string&p,const Json&compilado){
            if(compilado.at("codigo").entero()!=0)throw Error("La compilacion fallo: "+compilado.texto("registro"));
            auto j=pedido("prueba_iniciar");
            j["proyecto"]=p;
            j["ruta"]=compilado.at("ruta");
            j["prueba"]=compilado.at("prueba");
            j["formato"]=compilado.at("formato");
            return llamar(j);
        }
        Json zona(const std::string&r,std::int64_t desde=0,const std::string&version=""){
            auto j=pedido("zona_listar");
            j["ruta"]=r;
            j["desde"]=desde;
            j["version"]=version;
            return llamar(j);
        }
        Json leerZona(const std::string&r,std::int64_t desde,std::int64_t cantidad,const std::string&version=""){
            auto j=pedido("zona_leer");
            j["ruta"]=r;
            j["desde"]=desde;
            j["cantidad"]=cantidad;
            j["version"]=version;
            auto d=llamar(j);
            auto b=decodificar64(d.at("datos").cadena(),262144);
            if(std::int64_t(b.size())!=d.at("tam").entero()||d.at("desde").entero()!=desde||huella(b)!=d.at("sha256").cadena())throw Error("Bloque de zona no verificado");
            return d;
        }
        void descargarZona(const std::string&r,const std::string&destino){
            auto d=fs::absolute(caminoLocal(destino));
            if(existeLocal(d))throw Error("Destino existente");
            auto temporal=d;
            temporal+=".pbremote-"+huella(std::to_string(ahora())+r+std::to_string(milisegundos())).substr(0,20);
            if(existeLocal(temporal))throw Error("Temporal existente");
            EscritorExclusivo f(temporal);
            try{
                std::string version;
                std::int64_t desde=0,total=-1;
                while(true){
                    auto bloque=leerZona(r,desde,262144,version);
                    if(version.empty())version=bloque.at("version").cadena();
                    else if(version!=bloque.at("version").cadena())throw Error("Archivo remoto modificado");
                    if(total<0)total=bloque.at("total").entero();
                    if(total!=bloque.at("total").entero())throw Error("Tamano remoto modificado");
                    auto b=decodificar64(bloque.at("datos").cadena(),262144);
                    f.escribir(b);
                    desde+=std::int64_t(b.size());
                    if(bloque.at("fin").booleano()){
                        if(desde!=total)throw Error("Descarga incompleta");
                        break;
                    }
                    if(b.empty())throw Error("Bloque remoto sin avance");
                }
                f.cerrar();
                publicarLocal(temporal,d);
            } catch(...){
                try{
                    f.cerrar();
                } catch(...){
                }
                std::error_code e;
                fs::remove(temporal,e);
                throw;
            }
        }
        void subirArbol(const std::string&p,const std::string&local,const std::string&prefijo=""){
            auto raiz=caminoLocal(local);
            auto estado=fs::symlink_status(raiz);
            if(fs::is_symlink(estado))throw Error("No se suben enlaces locales");
            auto manifiestoActual=proyecto("huellas",p).at("manifiesto");
            auto entradasActuales=proyecto("listar",p).at("entradas").elementos();
            std::set<std::string>carpetas;
            for(auto&e:entradasActuales)if(e.texto("tipo")=="carpeta")carpetas.insert(e.at("ruta").cadena());
            std::vector<std::pair<std::string,Bytes>>archivos;
            std::set<std::string>nombresVisitados;
            std::int64_t total=0;
            auto agregar=[&](const fs::path&r,const std::string&remoto){
                if(!rutaValida(remoto)||!nombresVisitados.insert(minusculas(remoto)).second)throw Error("Nombre local invalido o colision");
                auto b=leerLocal(r.u8string());
                total+=std::int64_t(b.size());
                if(archivos.size()>=1024||total>32*1024*1024)throw Error("Cuota de subida de arbol");
                archivos.emplace_back(remoto,std::move(b));
            } ;
            std::vector<std::string>dirs;
            auto unir=[&](const std::string&r){
                return prefijo.empty()?r:prefijo+"/"+r;
            } ;
            if(fs::is_directory(estado)){
                auto nombreRaiz=raiz.filename().u8string();
                dirs.push_back(unir(nombreRaiz));
                for(auto&e:fs::recursive_directory_iterator(raiz)){
                    auto s=e.symlink_status();
                    if(fs::is_symlink(s)||(!fs::is_directory(s)&&!fs::is_regular_file(s)))throw Error("Enlace o archivo especial local");
                    auto rel=unir(nombreRaiz+"/"+fs::relative(e.path(),raiz).generic_u8string());
                    if(fs::is_directory(s)){
                        if(!rutaValida(rel)||!nombresVisitados.insert(minusculas(rel)).second)throw Error("Carpeta invalida o colision");
                        dirs.push_back(rel);
                    } else agregar(e.path(),rel);
                }
            } else if(fs::is_regular_file(estado))agregar(raiz,unir(raiz.filename().u8string()));
            else throw Error("Origen local no valido");
            if(dirs.size()+archivos.size()>1024)throw Error("Demasiadas entradas");
            std::sort(dirs.begin(),dirs.end(),[](auto&a,auto&b){
                auto na=std::count(a.begin(),a.end(),'/'),nb=std::count(b.begin(),b.end(),'/');return na!=nb?na<nb:a<b;
            } );
            for(auto&r:dirs){
                if(!rutaValida(r))throw Error("Carpeta de destino no valida");
                if(!carpetas.count(r)){
                    auto j=pedido("mkdir");
                    j["proyecto"]=p;
                    j["ruta"]=r;
                    llamar(j);
                    carpetas.insert(r);
                }
            }
            for(auto&[ruta,b]:archivos){
                auto anterior=manifiestoActual.texto(ruta);
                if(anterior!=huella(b))subir(p,ruta,b,anterior);
            }
        }
    } ;
    inline std::string crearSH(const Bytes& b){
        if(!esELF(b)||b.size()>maxArchivo)throw Error("ELF Linux x64 no valido");
        auto h=huella(b),marca="PBREMOTE_BINARIO_"+h.substr(0,24),datos=base64(b);
        std::string s="#!/bin/sh\nset -eu\numask 077\ndirectorio=$(CDPATH= cd -- \"$(dirname -- \"$0\")\" && pwd)\ntemporal=$(mktemp -d \"${TMPDIR:-/tmp}/pbprograma.XXXXXXXX\")\ntrap 'rm -rf -- \"$temporal\"' 0\ntrap 'exit 129' HUP\ntrap 'exit 130' INT\ntrap 'exit 143' TERM\nprograma=\"$temporal/programa\"\nbase64 -d > \"$programa\" <<'"+marca+"'\n";
        for(std::size_t i=0;i<datos.size();i+=76)s+=datos.substr(i,76)+"\n";
        s+=marca+"\ncomprobacion=$(sha256sum -- \"$programa\")\ncomprobacion=${comprobacion%% *}\n[ \"$comprobacion\" = '"+h+"' ] || { printf '%s\\n' 'El ejecutable no supera SHA-256.' >&2; exit 126; }\nchmod u+x -- \"$programa\"\ncd -- \"$directorio\"\nif \"$programa\" \"$@\"; then codigo=0; else codigo=$?; fi\nexit \"$codigo\"\n";
        return s;
    }
}
