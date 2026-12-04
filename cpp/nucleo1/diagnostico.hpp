#pragma once
#include "../comun/administracion.hpp"
#include "agentes.hpp"
namespace remoto {
    inline void diagnosticar(bool completo){
        auto r=solicitarAdmin(pedido("estado"));
        if(!r.logico("sandbox_operativo"))throw Error("El aislamiento no supera la prueba real: "+r.texto("diagnostico_sandbox"));
        auto zona=pedido("zona_listar");
        zona["ruta"]="";
        zona["desde"]=0;
        zona["version"]="";
        solicitarAdmin(zona);
        mostrar("CORRECTO: gestor, zona de trabajo y aislamiento operativos.");
        if(!completo)return;
        auto proyecto="Sonda_Visor_"+token().substr(0,20);
        bool creado=false;
        std::string sesion;
        auto p=[&](const std::string&op){
            auto j=pedido(op);
            j["proyecto"]=proyecto;
            return j;
        } ;
        auto limpiar=[&](){
            if(!sesion.empty()){
                auto j=p("gui_cerrar");
                j["sesion"]=sesion;
                solicitarAdmin(j);
                sesion.clear();
            }
            if(creado){
                auto j=p("revision");
                j["ambito"]="proyecto";
                j["ruta"]="";
                auto revisionElemento=solicitarAdmin(j).at("revision");
                j["op"]="borrar";
                j["revision"]=revisionElemento;
                solicitarAdmin(j);
                creado=false;
            }
        } ;
        try{
            solicitarAdmin(p("crear"));
            creado=true;
            auto b=leerArchivo("/opt/pbremote/datos/PruebaCaptura.pb");
            auto j=p("subir");
            j["ruta"]="PruebaCaptura.pb";
            j["datos"]=base64(b);
            j["sha256"]=huella(b);
            j["anterior"]="";
            solicitarAdmin(j);
            j=p("compilar");
            j["ruta"]="PruebaCaptura.pb";
            j["motor"]="c";
            j["formato"]="gui";
            j["hilos"]=false;
            j["optimizar"]=false;
            mostrar("Compilando un programa grafico de comprobacion en el aislamiento...");
            auto compilado=solicitarAdmin(j);
            if(!compilado.contiene("codigo")||compilado.at("codigo").entero()!=0)throw Error("Fallo de compilacion: "+compilado.texto("registro"));
            j=p("gui_iniciar");
            j["ruta"]=compilado.at("ruta");
            mostrar("Abriendo el programa y solicitando captura real 800x600...");
            auto captura=solicitarAdmin(j);
            sesion=captura.at("sesion").cadena();
            auto verificar=[&](){
                if(!captura.at("activo").booleano())return false;
                auto b2=decodificar64(captura.at("datos").cadena(),2*1024*1024);
                return std::int64_t(b2.size())==captura.at("tam").entero()&&huella(b2)==captura.at("sha256").cadena()&&marcadorPantalla(b2);
            } ;
            auto inicio=milisegundos();
            while(!verificar()&&milisegundos()-inicio<5000){
                usleep(150000);
                j=p("gui_ver");
                j["sesion"]=sesion;
                captura=solicitarAdmin(j);
            }
            if(!verificar())throw Error("No se confirma programa activo y pantalla con el color de prueba. "+captura.texto("registro"));
            limpiar();
            mostrar("CORRECTO: compilacion C, programa activo y captura 800x600 con el color esperado. Esto no acredita una instalacion limpia de la traduccion.");
        } catch(const std::exception&e){
            auto causa=std::string(e.what());
            try{
                limpiar();
            } catch(...){
                causa+=" Limpieza pendiente del proyecto propio: "+proyecto;
            }
            throw Error(causa);
        }
    }
}
