#pragma once
#include "../comun/posix.hpp"
#include <set>
namespace remoto {
    struct EntradaDisco{
        std::string ruta;
        std::int64_t tam;
    } ;
    struct Inventario{
        std::vector<EntradaDisco> entradas;
        std::int64_t bytes=0;
    } ;
    inline bool menorUTF16(const std::string&a,const std::string&b){
        auto convertir=[](const std::string&s){
            std::u16string r;
            for(auto c:puntos(s)){
                if(c<=0xffff)r+=static_cast<char16_t>(c);
                else{
                    c-=0x10000;
                    r+=static_cast<char16_t>(0xd800+(c>>10));
                    r+=static_cast<char16_t>(0xdc00+(c&1023));
                }
            }
            return r;
        } ;
        return convertir(a)<convertir(b);
    }
    inline void recorrer(const std::string& base,const std::string& rel,int profundidad,Inventario& resultado){
        if(profundidad>14||tipo(base+rel)!=-1)throw Error("Arbol inseguro");
        DIR* d=opendir((base+rel).c_str());
        if(!d)throw Error("Inventario inaccesible");
        std::set<std::string> vistos;
        try{
            errno=0;
            while(auto e=readdir(d)){
                std::string n=e->d_name;
                if(n=="."||n=="..")continue;
                auto r=rel+n;
                auto t=tipo(base+r);
                if(!nombre(n)||!vistos.insert(minusculas(n)).second||t< -1||t>std::int64_t(maxArchivo)||longitud16(r)>600)throw Error("Inventario inseguro");
                resultado.entradas.push_back({
                    r,t
                } );
                if(t>=0)resultado.bytes+=t;
                if(resultado.entradas.size()>1024||resultado.bytes>128*1024*1024)throw Error("Cuota agotada");
                if(t==-1)recorrer(base,r+"/",profundidad+1,resultado);
                errno=0;
            }
            if(errno)throw Error("Inventario incompleto");
            closedir(d);
        } catch(...){
            closedir(d);
            throw;
        }
    }
    inline Inventario inventariar(std::string base){
        if(base.empty()||base.back()!='/')base+='/';
        Inventario r;
        recorrer(base,"",0,r);
        std::sort(r.entradas.begin(),r.entradas.end(),[](auto&a,auto&b){
            return menorUTF16(a.ruta,b.ruta);
        } );
        return r;
    }
    inline void segura(std::string base,const std::string& ruta,bool crear=false){
        if(!rutaValida(ruta))throw Error("Ruta no valida");
        auto partes=separar(ruta);
        for(std::size_t i=0;i<partes.size();++i){
            auto t=tipo(base);
            if(t==-1){
                DIR*d=opendir(base.c_str());
                if(!d)throw Error("Directorio inaccesible");
                bool colision=false;
                try{
                    while(auto e=readdir(d)){
                        std::string n=e->d_name;
                        if(minusculas(n)==minusculas(partes[i])&&n!=partes[i]){
                            colision=true;
                            break;
                        }
                    }
                } catch(...){
                    closedir(d);
                    throw;
                }
                closedir(d);
                if(colision)throw Error("Colision de nombres");
            } else if(t!=-2)throw Error("Directorio inseguro");
            base+="/"+partes[i];
            t=tipo(base);
            if(t==-3)throw Error("Elemento inseguro");
            if(i+1<partes.size()){
                if(t==-2&&crear)crearDirectorio(base);
                else if(t!=-1&&t!=-2)throw Error("Componente no es directorio");
            }
        }
    }
    inline void cuota(const Caminos& c,std::int64_t delta,std::int64_t entradas){
        auto i=inventariar(c.ruta("/srv/pbremote"));
        if(i.bytes+delta>128*1024*1024||std::int64_t(i.entradas.size())+entradas>1024||espacio(c.ruta("/srv/pbremote"))<512*1024*1024+delta)throw Error("Cuota o reserva de disco insuficiente");
    }
    inline Json listar(const std::string&base,bool carpetas=false){
        Json::matriz r;
        if(tipo(base)==-2)return r;
        for(auto&e:inventariar(base).entradas){
            if(carpetas&&(e.tam!=-1||e.ruta.find('/')!=std::string::npos))continue;
            r.push_back(objeto({
                {
                    "ruta",e.ruta
                } ,{
                    "tipo",e.tam==-1?"carpeta":"archivo"
                } ,{
                    "tam",e.tam<0?std::int64_t(0):e.tam
                }
            } ));
        }
        return r;
    }
    inline Json manifiesto(const std::string&base){
        Json r=objeto();
        for(auto&e:inventariar(base).entradas)if(e.tam>=0)r[e.ruta]=huellaArchivo(base+"/"+e.ruta);
        return r;
    }
    inline std::string canonicoManifiesto(const std::string&base){
        auto i=inventariar(base);
        std::string r="{",separador;
        for(auto&e:i.entradas)if(e.tam>=0){
            r+=separador+escapar(e.ruta)+":"+escapar(huellaArchivo(base+"/"+e.ruta));
            separador=",";
        }
        return r+"}";
    }
    inline std::string revisionArbol(const std::string&r){
        auto t=tipo(r);
        if(t==-2)return "ausente";
        if(t>=0)return huellaArchivo(r);
        auto i=inventariar(r);
        std::string texto="directorio\n";
        for(auto&e:i.entradas)texto+=e.ruta+"\t"+(e.tam==-1?"carpeta":huellaArchivo(r+"/"+e.ruta))+"\n";
        return huella(texto);
    }
    inline void copiarRecursos(const std::string&origen,const std::string&destino){
        auto i=inventariar(origen);
        if(i.bytes>32*1024*1024)throw Error("Cuota de recursos");
        for(auto&e:i.entradas){
            auto d=destino+"/"+e.ruta;
            if(e.tam==-1)crearDirectorio(d);
            else publicar(d,leerArchivo(origen+"/"+e.ruta),0600,false);
        }
    }
    inline void copiarArbolAdministrativo(const std::string&origen,const std::string&destino){
        if(tipo(origen)!=-1)throw Error("Origen de copia inseguro");
        crearDirectorio(destino,0755);
        DIR*d=opendir(origen.c_str());
        if(!d)throw Error("Copia inaccesible");
        try{
            errno=0;
            while(auto e=readdir(d)){
                std::string n=e->d_name;
                if(n=="."||n=="..")continue;
                struct stat s{
                } ;
                auto o=origen+"/"+n,t=destino+"/"+n;
                if(lstat(o.c_str(),&s))throw Error("Copia incompleta");
                if(S_ISDIR(s.st_mode))copiarArbolAdministrativo(o,t);
                else if(S_ISREG(s.st_mode)&&s.st_nlink==1){
                    auto b=leerArchivo(o,1024ULL*1024*1024);
                    publicar(t,b,(s.st_mode&0111)?0755:0644,false);
                    if(huellaArchivo(t,1024ULL*1024*1024)!=huella(b))throw Error("Huella de copia distinta");
                } else throw Error("Enlace o archivo especial en origen");
                errno=0;
            }
            if(errno)throw Error("Copia incompleta");
            closedir(d);
        } catch(...){
            closedir(d);
            throw;
        }
    }
    inline std::string manifiestoDistribucion(const std::string&raiz){
        std::string texto;
        std::function<void(const std::string&)> recorrerArbol=[&](const std::string&rel){
            auto base=raiz+(rel.empty()?"":"/"+rel);
            DIR*d=opendir(base.c_str());
            if(!d)throw Error("Distribucion inaccesible");
            try{
                errno=0;
                while(auto e=readdir(d)){
                    std::string n=e->d_name;
                    if(n=="."||n=="..")continue;
                    auto ruta=rel.empty()?n:rel+"/"+n;
                    if(ruta=="ARCHIVOS.sha256")continue;
                    if(n.find_first_of("\r\n\\")!=std::string::npos)throw Error("Nombre de distribucion no valido");
                    auto t=tipo(raiz+"/"+ruta);
                    if(t==-1)recorrerArbol(ruta);
                    else if(t>=0)texto+=huellaArchivo(raiz+"/"+ruta,1024ULL*1024*1024)+"  "+ruta+"\n";
                    else throw Error("Archivo especial en distribucion");
                    errno=0;
                }
                if(errno)throw Error("Distribucion incompleta");
                closedir(d);
            } catch(...){
                closedir(d);
                throw;
            }
        } ;
        recorrerArbol("");
        return texto;
    }
    inline void verificarDistribucion(const std::string&raiz){
        auto leer=[](const std::string&s){
            std::map<std::string,std::string> r;
            std::istringstream f(s);
            std::string linea;
            while(std::getline(f,linea)){
                if(linea.size()<67||linea.substr(64,2)!="  "||!esHuella(linea.substr(0,64))||!r.emplace(linea.substr(66),linea.substr(0,64)).second)throw Error("Manifiesto invalido o duplicado");
            }
            return r;
        } ;
        auto esperado=leer(leerTexto(raiz+"/ARCHIVOS.sha256"));
        if(esperado.empty()||esperado!=leer(manifiestoDistribucion(raiz)))throw Error("Conjunto de distribucion distinto del manifiesto");
    }
}
