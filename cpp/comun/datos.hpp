#pragma once
#include "json.hpp"
#include <array>
#include <chrono>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <cstring>
#include <climits>
#ifdef _WIN32
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <bcrypt.h>
#else
#include <openssl/evp.h>
#endif
namespace remoto {
    inline constexpr std::size_t maxArchivo=8*1024*1024,maxMensaje=12*1024*1024;
    inline constexpr const char* revision="0.10.1-piloto-cpp-experimental";
    inline constexpr const char* origenPureBasic="4df5374b013ca360c704f79bf8ae2c86b8c56ff7";
    using Bytes=std::vector<unsigned char>;
    inline std::string hexadecimal(const unsigned char* datos,std::size_t n){
        static const char* digitos="0123456789abcdef";
        std::string r;
        r.reserve(n*2);
        for(std::size_t i=0;i<n;++i){
            r+=digitos[datos[i]>>4];
            r+=digitos[datos[i]&15];
        }
        return r;
    }
    inline std::string huella(const unsigned char* datos,std::size_t n){
        std::array<unsigned char,32> salida{
        } ;
#ifdef _WIN32
        BCRYPT_ALG_HANDLE algoritmo=nullptr;
        BCRYPT_HASH_HANDLE hash=nullptr;
        DWORD tam=0,recibidos=0;
        std::vector<unsigned char> espacio;
        if(BCryptOpenAlgorithmProvider(&algoritmo,BCRYPT_SHA256_ALGORITHM,nullptr,0)<0)throw Error("SHA-256 no disponible");
        auto terminar=[&](){
            if(hash)BCryptDestroyHash(hash);
            BCryptCloseAlgorithmProvider(algoritmo,0);
        } ;
        if(BCryptGetProperty(algoritmo,BCRYPT_OBJECT_LENGTH,reinterpret_cast<PUCHAR>(&tam),sizeof(tam),&recibidos,0)<0){
            terminar();
            throw Error("SHA-256 no disponible");
        }
        espacio.resize(tam);
        if(BCryptCreateHash(algoritmo,&hash,espacio.data(),tam,nullptr,0,0)<0||n>ULONG_MAX||BCryptHashData(hash,const_cast<PUCHAR>(datos),static_cast<ULONG>(n),0)<0||BCryptFinishHash(hash,salida.data(),32,0)<0){
            terminar();
            throw Error("Fallo SHA-256");
        }
        terminar();
#else
        unsigned int tam=0;
        if(EVP_Digest(datos,n,salida.data(),&tam,EVP_sha256(),nullptr)!=1||tam!=32)throw Error("Fallo SHA-256");
#endif
        return hexadecimal(salida.data(),salida.size());
    }
    inline std::string huella(const Bytes& d){
        return huella(d.data(),d.size());
    }
    inline std::string huella(const std::string& s){
        return huella(reinterpret_cast<const unsigned char*>(s.data()),s.size());
    }
    inline std::string base64(const unsigned char* p,std::size_t n){
        static const char* alfabeto="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
        std::string r;
        r.reserve((n+2)/3*4);
        for(std::size_t i=0;i<n;i+=3){
            unsigned valor=unsigned(p[i])<<16;
            if(i+1<n)valor|=unsigned(p[i+1])<<8;
            if(i+2<n)valor|=p[i+2];
            r+=alfabeto[(valor>>18)&63];
            r+=alfabeto[(valor>>12)&63];
            r+=i+1<n?alfabeto[(valor>>6)&63]:'=';
            r+=i+2<n?alfabeto[valor&63]:'=';
        }
        return r;
    }
    inline std::string base64(const Bytes& b){
        return base64(b.data(),b.size());
    }
    inline Bytes decodificar64(const std::string& s,std::size_t limite=maxArchivo){
        static const std::string alfabeto="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
        if(s.size()%4||s.size()>((limite+2)/3)*4)throw Error("Base64 excesivo o no valido");
        Bytes r;
        r.reserve(s.size()/4*3);
        for(std::size_t i=0;i<s.size();i+=4){
            unsigned v=0;
            int relleno=0;
            for(int k=0;k<4;++k){
                char c=s[i+std::size_t(k)];
                if(c=='='){
                    if(k<2)throw Error("Relleno Base64 no valido");
                    ++relleno;
                    v<<=6;
                } else{
                    auto p=alfabeto.find(c);
                    if(p==std::string::npos||relleno)throw Error("Base64 no valido");
                    v=(v<<6)|unsigned(p);
                }
            }
            if(relleno&&i+4!=s.size())throw Error("Relleno Base64 intermedio");
            r.push_back(static_cast<unsigned char>(v>>16));
            if(relleno<2)r.push_back(static_cast<unsigned char>(v>>8));
            if(!relleno)r.push_back(static_cast<unsigned char>(v));
        }
        if(r.size()>limite||base64(r)!=s)throw Error("Base64 no canonico");
        return r;
    }
    inline bool esHuella(const std::string& s,std::size_t n=64){
        return s.size()==n&&s.find_first_not_of("0123456789abcdef")==std::string::npos;
    }
    inline std::string comillaShell(const std::string& s){
        std::string r="'";
        for(char c:s)r+=c=='\''?"'\"'\"'":std::string(1,c);
        return r+"'";
    }
    inline bool nombre(const std::string& s){
        try{
            if(s.empty()||longitud16(s)>80||s.front()==' '||s.back()=='.'||s.back()==' '||s=="."||s=="..")return false;
            for(auto c:puntos(s))if(c<32||c==127||(c<128&&std::string("\"<>|:*?/\\").find(static_cast<char>(c))!=std::string::npos))return false;
            auto base=minusculas(s.substr(0,s.find('.')));
            while(!base.empty()&&base.back()==' ')base.pop_back();
            static const std::string reservados="|con|prn|aux|nul|com1|com2|com3|com4|com5|com6|com7|com8|com9|lpt1|lpt2|lpt3|lpt4|lpt5|lpt6|lpt7|lpt8|lpt9|";
            return reservados.find("|"+base+"|")==std::string::npos;
        } catch(...){
            return false;
        }
    }
    inline std::vector<std::string> separar(const std::string& s,char separador='/'){
        std::vector<std::string> r;
        std::size_t p=0;
        while(true){
            auto n=s.find(separador,p);
            r.push_back(s.substr(p,n==std::string::npos?n:n-p));
            if(n==std::string::npos)break;
            p=n+1;
        }
        return r;
    }
    inline bool rutaValida(const std::string& s){
        try{
            if(longitud16(s)>512)return false;
            auto partes=separar(s);
            if(partes.size()>12)return false;
            for(auto& p:partes)if(!nombre(p))return false;
            return true;
        } catch(...){
            return false;
        }
    }
    inline bool esELF(const Bytes& b,bool biblioteca=false){
        if(b.size()<64||b[0]!=127||b[1]!='E'||b[2]!='L'||b[3]!='F'||b[4]!=2||b[5]!=1||b[18]!=62||b[19])return false;
        return b[17]==0&&(biblioteca?b[16]==3:(b[16]==2||b[16]==3));
    }
    inline std::int64_t ahora(){
        return std::chrono::duration_cast<std::chrono::seconds>(std::chrono::system_clock::now().time_since_epoch()).count();
    }
    inline std::int64_t milisegundos(){
        return std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now().time_since_epoch()).count();
    }
    inline std::string textoVisible(const std::string&s){
        std::string r;
        for(std::size_t i=0;i<s.size();){
            auto c=static_cast<unsigned char>(s[i]);
            if(!c){
                r+='?';
                ++i;
                continue;
            }
            std::size_t n=c<128?1:c>=0xc2&&c<=0xdf?2:c>=0xe0&&c<=0xef?3:c>=0xf0&&c<=0xf4?4:0;
            try{
                if(!n||i+n>s.size())throw Error("UTF8");
                auto b=s.substr(i,n);
                puntos(b);
                r+=b;
                i+=n;
            } catch(...){
                r+="\xef\xbf\xbd";
                ++i;
            }
        }
        return r;
    }
    inline Json respuestaError(const std::string& s){
        return objeto({
            {
                "v",0
            } ,{
                "ok",false
            } ,{
                "mensaje",s
            }
        } );
    }
    inline Json pedido(const std::string& op){
        return objeto({
            {
                "v",0
            } ,{
                "op",op
            }
        } );
    }
}
