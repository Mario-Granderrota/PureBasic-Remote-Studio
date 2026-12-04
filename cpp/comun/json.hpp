#pragma once
#include <algorithm>
#include <charconv>
#include <cstdint>
#include <cwctype>
#include <iomanip>
#include <initializer_list>
#include <limits>
#include <map>
#include <sstream>
#include <stdexcept>
#include <string>
#include <variant>
#include <vector>
#ifdef _WIN32
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#endif
namespace remoto {
    struct Error : std::runtime_error {
        using std::runtime_error::runtime_error;
    } ;
    inline std::vector<std::uint32_t> puntos(const std::string& texto) {
        std::vector<std::uint32_t> resultado;
        for (std::size_t i=0;i<texto.size();) {
            auto c=static_cast<unsigned char>(texto[i++]);
            std::uint32_t valor=c;
            unsigned resto=0;
            if(c==0) throw Error("NUL no permitido");
            if(c>=0xc2 && c<=0xdf){
                valor=c&31;
                resto=1;
            } else if(c>=0xe0 && c<=0xef){
                valor=c&15;
                resto=2;
            } else if(c>=0xf0 && c<=0xf4){
                valor=c&7;
                resto=3;
            } else if(c>=0x80) throw Error("UTF-8 no valido");
            if(i+resto>texto.size()) throw Error("UTF-8 incompleto");
            for(unsigned k=0;k<resto;++k){
                auto b=static_cast<unsigned char>(texto[i++]);
                if((b&0xc0)!=0x80)throw Error("UTF-8 no valido");
                valor=(valor<<6)|(b&63);
            }
            if((resto==1&&valor<0x80)||(resto==2&&valor<0x800)||(resto==3&&valor<0x10000)||valor>0x10ffff||(valor>=0xd800&&valor<=0xdfff))throw Error("UTF-8 no canonico");
            resultado.push_back(valor);
        }
        return resultado;
    }
    inline std::string utf8(std::uint32_t c) {
        std::string s;
        if(!c||c>0x10ffff||(c>=0xd800&&c<=0xdfff))throw Error("Caracter no valido");
        if(c<128)s+=static_cast<char>(c);
        else if(c<0x800){
            s+=static_cast<char>(0xc0|(c>>6));
            s+=static_cast<char>(0x80|(c&63));
        } else if(c<0x10000){
            s+=static_cast<char>(0xe0|(c>>12));
            s+=static_cast<char>(0x80|((c>>6)&63));
            s+=static_cast<char>(0x80|(c&63));
        } else{
            s+=static_cast<char>(0xf0|(c>>18));
            s+=static_cast<char>(0x80|((c>>12)&63));
            s+=static_cast<char>(0x80|((c>>6)&63));
            s+=static_cast<char>(0x80|(c&63));
        }
        return s;
    }
    inline std::size_t longitud16(const std::string& s){
        std::size_t n=0;
        for(auto c:puntos(s))n+=c>0xffff?2:1;
        return n;
    }
    inline std::string minusculas(const std::string& s){
#ifdef _WIN32
        std::wstring entrada;
        for(auto c:puntos(s)){
            if(c<=0xffff)entrada+=static_cast<wchar_t>(c);
            else{
                c-=0x10000;
                entrada+=static_cast<wchar_t>(0xd800+(c>>10));
                entrada+=static_cast<wchar_t>(0xdc00+(c&1023));
            }
        }
        if(entrada.empty())return {
        } ;
        int n=LCMapStringEx(LOCALE_NAME_INVARIANT,LCMAP_LOWERCASE,entrada.data(),static_cast<int>(entrada.size()),nullptr,0,nullptr,nullptr,0);
        if(!n)throw Error("No se pudo normalizar el nombre Unicode");
        std::wstring salida(static_cast<std::size_t>(n),0);
        if(!LCMapStringEx(LOCALE_NAME_INVARIANT,LCMAP_LOWERCASE,entrada.data(),static_cast<int>(entrada.size()),salida.data(),n,nullptr,nullptr,0))throw Error("No se pudo normalizar el nombre Unicode");
        std::string r;
        for(std::size_t i=0;i<salida.size();++i){
            std::uint32_t c=salida[i];
            if(c>=0xd800&&c<=0xdbff){
                if(++i==salida.size()||salida[i]<0xdc00||salida[i]>0xdfff)throw Error("Unicode no valido");
                c=0x10000+((c-0xd800)<<10)+(salida[i]-0xdc00);
            }
            r+=utf8(c);
        }
        return r;
#else
        std::string r;
        for(auto c:puntos(s))r+=utf8(static_cast<std::uint32_t>(std::towlower(static_cast<wint_t>(c))));
        return r;
#endif
    }
    struct Json {
        using objeto=std::map<std::string,Json>;
        using matriz=std::vector<Json>;
        std::variant<std::nullptr_t,bool,std::int64_t,std::string,objeto,matriz> valor=nullptr;
        Json()=default;
        Json(std::nullptr_t):valor(nullptr){
        }
        Json(bool v):valor(v){
        }
        Json(int v):valor(std::int64_t(v)){
        }
        Json(std::int64_t v):valor(v){
        }
        Json(const char* v):valor(std::string(v)){
        }
        Json(std::string v):valor(std::move(v)){
        }
        Json(objeto v):valor(std::move(v)){
        }
        Json(matriz v):valor(std::move(v)){
        }
        bool esObjeto()const{
            return std::holds_alternative<objeto>(valor);
        }
        bool esMatriz()const{
            return std::holds_alternative<matriz>(valor);
        }
        bool esCadena()const{
            return std::holds_alternative<std::string>(valor);
        }
        bool esEntero()const{
            return std::holds_alternative<std::int64_t>(valor);
        }
        bool esBooleano()const{
            return std::holds_alternative<bool>(valor);
        }
        bool esNulo()const{
            return std::holds_alternative<std::nullptr_t>(valor);
        }
        const objeto& campos()const{
            if(!esObjeto())throw Error("Se esperaba un objeto");
            return std::get<objeto>(valor);
        }
        const matriz& elementos()const{
            if(!esMatriz())throw Error("Se esperaba una matriz");
            return std::get<matriz>(valor);
        }
        matriz& elementos(){
            if(!esMatriz())throw Error("Se esperaba una matriz");
            return std::get<matriz>(valor);
        }
        const std::string& cadena()const{
            if(!esCadena())throw Error("Se esperaba una cadena");
            return std::get<std::string>(valor);
        }
        std::int64_t entero()const{
            if(!esEntero())throw Error("Se esperaba un entero");
            return std::get<std::int64_t>(valor);
        }
        bool booleano()const{
            if(!esBooleano())throw Error("Se esperaba un booleano");
            return std::get<bool>(valor);
        }
        bool contiene(const std::string& k)const{
            return esObjeto()&&campos().count(k)!=0;
        }
        const Json& at(const std::string& k)const{
            auto p=campos().find(k);
            if(p==campos().end())throw Error("Falta el campo "+k);
            return p->second;
        }
        Json& operator[](const std::string& k){
            if(!esObjeto())throw Error("Se esperaba un objeto");
            return std::get<objeto>(valor)[k];
        }
        std::string texto(const std::string& k,const std::string& defecto="")const{
            return contiene(k)&&at(k).esCadena()?at(k).cadena():defecto;
        }
        std::int64_t numero(const std::string& k,std::int64_t defecto=0)const{
            return contiene(k)&&at(k).esEntero()?at(k).entero():defecto;
        }
        bool logico(const std::string& k,bool defecto=false)const{
            return contiene(k)&&at(k).esBooleano()?at(k).booleano():defecto;
        }
        friend bool operator==(const Json&a,const Json&b){
            return a.valor==b.valor;
        }
        friend bool operator!=(const Json&a,const Json&b){
            return !(a==b);
        }
    } ;
    inline Json objeto(std::initializer_list<std::pair<const std::string,Json>> campos={
    } ){
        return Json::objeto(campos);
    }
    inline std::string escapar(const std::string& s){
        puntos(s);
        std::ostringstream o;
        o<<'"';
        for(unsigned char c:s){
            switch(c){
                case '"':o<<"\\\"";
                break;
                case '\\':o<<"\\\\";
                break;
                case '\b':o<<"\\b";
                break;
                case '\f':o<<"\\f";
                break;
                case '\n':o<<"\\n";
                break;
                case '\r':o<<"\\r";
                break;
                case '\t':o<<"\\t";
                break;
                default:if(c<32)o<<"\\u"<<std::hex<<std::setw(4)<<std::setfill('0')<<unsigned(c)<<std::dec;
                else o<<static_cast<char>(c);
            }
        }
        o<<'"';
        return o.str();
    }
    inline std::string serializar(const Json& j){
        if(j.esNulo())return "null";
        if(j.esBooleano())return j.booleano()?"true":"false";
        if(j.esEntero())return std::to_string(j.entero());
        if(j.esCadena())return escapar(j.cadena());
        std::string r=j.esObjeto()?"{":"[",separador;
        if(j.esObjeto())for(auto& [k,v]:j.campos()){
            r+=separador+escapar(k)+":"+serializar(v);
            separador=",";
        } else for(auto&v:j.elementos()){
            r+=separador+serializar(v);
            separador=",";
        }
        return r+(j.esObjeto()?"}":"]");
    }
    class Analizador {
        const std::string& s;
        std::size_t p=0,miembros=0,separadores=0;
        void blanco(){
            while(p<s.size()&&(s[p]==' '||s[p]=='\t'||s[p]=='\r'||s[p]=='\n'))++p;
        }
        char tomar(){
            if(p==s.size())throw Error("JSON incompleto");
            return s[p++];
        }
        unsigned hexadecimal(){
            unsigned n=0;
            for(int k=0;k<4;++k){
                char c=tomar();
                n*=16;
                if(c>='0'&&c<='9')n+=unsigned(c-'0');
                else if(c>='a'&&c<='f')n+=unsigned(c-'a'+10);
                else if(c>='A'&&c<='F')n+=unsigned(c-'A'+10);
                else throw Error("Escape JSON no valido");
            }
            return n;
        }
        std::string cadena(){
            if(tomar()!='"')throw Error("Cadena JSON no valida");
            std::string r;
            while(true){
                unsigned char c=static_cast<unsigned char>(tomar());
                if(c=='"')return r;
                if(c<32)throw Error("Control en JSON");
                if(c!='\\'){
                    r+=static_cast<char>(c);
                    continue;
                }
                switch(tomar()){
                    case '"':r+='"';
                    break;
                    case '\\':r+='\\';
                    break;
                    case '/':r+='/';
                    break;
                    case 'b':r+='\b';
                    break;
                    case 'f':r+='\f';
                    break;
                    case 'n':r+='\n';
                    break;
                    case 'r':r+='\r';
                    break;
                    case 't':r+='\t';
                    break;
                    case 'u':{
                        std::uint32_t c2=hexadecimal();
                        if(c2>=0xd800&&c2<=0xdbff){
                            if(tomar()!='\\'||tomar()!='u')throw Error("Par Unicode incompleto");
                            auto bajo=hexadecimal();
                            if(bajo<0xdc00||bajo>0xdfff)throw Error("Par Unicode no valido");
                            c2=0x10000+((c2-0xd800)<<10)+(bajo-0xdc00);
                        }
                        r+=utf8(c2);
                        break;
                    }
                    default:throw Error("Escape JSON no valido");
                }
            }
        }
        Json leer(unsigned profundidad){
            blanco();
            if(p==s.size())throw Error("JSON vacio");
            char c=s[p];
            if(c=='"')return cadena();
            if(c=='{'||c=='['){
                if(profundidad>=16)throw Error("JSON demasiado profundo");
                ++p;
                blanco();
                bool mapa=c=='{';
                char fin=mapa?'}':']';
                Json resultado=mapa?objeto():Json(Json::matriz{
                } );
                if(p<s.size()&&s[p]==fin){
                    ++p;
                    return resultado;
                } while(true){
                    if(mapa){
                        blanco();
                        auto k=cadena();
                        blanco();
                        if(tomar()!=':'||++miembros>2048)throw Error("Miembros JSON no validos");
                        if(resultado.contiene(k))throw Error("Clave JSON duplicada");
                        resultado[k]=leer(profundidad+1);
                    } else resultado.elementos().push_back(leer(profundidad+1));
                    blanco();
                    auto t=tomar();
                    if(t==fin)break;
                    if(t!=','||++separadores>4096)throw Error("Separador JSON no valido");
                }
                return resultado;
            }
            for(auto literal:{
                std::string("true"),std::string("false"),std::string("null")
            } )if(s.compare(p,literal.size(),literal)==0){
                p+=literal.size();
                if(literal=="null")return nullptr;
                return literal=="true";
            }
            std::size_t inicio=p;
            if(c=='-')++p;
            if(p==s.size()||s[p]<'0'||s[p]>'9')throw Error("Entero JSON no valido");
            if(s[p]=='0')++p;
            else while(p<s.size()&&s[p]>='0'&&s[p]<='9')++p;
            if(p<s.size()&&s[p]!=','&&s[p]!=']'&&s[p]!='}'&&s[p]!=' '&&s[p]!='\t'&&s[p]!='\r'&&s[p]!='\n')throw Error("Solo se admiten enteros JSON canonicos");
            std::int64_t n;
            auto resultado=std::from_chars(s.data()+inicio,s.data()+p,n);
            if(resultado.ec!=std::errc{
            } )throw Error("Entero fuera de rango");
            return n;
        }
        public:explicit Analizador(const std::string& texto):s(texto){
        }
        Json analizar(){
            puntos(s);
            auto r=leer(0);
            blanco();
            if(p!=s.size())throw Error("Datos despues de JSON");
            return r;
        }
    } ;
    inline Json analizar(const std::string& s){
        return Analizador(s).analizar();
    }
    inline void esquema(const Json& j,const std::string& campos){
        if(!j.esObjeto()||!j.contiene("v")||!j.at("v").esEntero()||j.at("v").entero()!=0||!j.contiene("op")||!j.at("op").esCadena())throw Error("Protocolo incompatible");
        std::istringstream f(campos);
        std::string k;
        std::size_t n=2;
        while(f>>k){
            j.at(k);
            ++n;
        }
        if(j.campos().size()!=n)throw Error("Campos no autorizados");
    }
}
