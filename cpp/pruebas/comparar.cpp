#include "../recuperacion/recuperacion.hpp"
#include <clocale>
#include <iostream>
using namespace remoto;
namespace fs=std::filesystem;
int main(int argc,char**argv){
    std::setlocale(LC_ALL,"C.UTF-8");
    signal(SIGPIPE,SIG_IGN);
    try{
        if(argc!=5){
            std::cerr<<"Uso: comparar_purebasic /repositorio /SDK /cpp/build/pruebas /carpeta-nueva\n";
            return 2;
        }
        auto repo=fs::absolute(argv[1]).string(),sdk=fs::absolute(argv[2]).string(),cpp=fs::absolute(argv[3]).string(),base=fs::absolute(argv[4]).string();
        ausente(base);
        crearDirectorio(base);
        auto fuente=base+"/fuentes",pb=base+"/pb",cc=base+"/cpp";
        for(auto ruta:{
            "comun/linux","nucleo1_base/servidor"
        } ){
            fs::create_directories(fuente+"/"+ruta);
            for(auto&e:fs::directory_iterator(repo+"/"+ruta)){
                auto ext=e.path().extension().string();
                if(ext!=".pb"&&ext!=".pbi")continue;
                auto s=leerTexto(e.path().string());
                for(auto prefijo:{
                    "/srv/pbremote","/var/cache/pbremote","/opt/pbremote","/opt/purebasic","/etc/pbremote"
                } )s=reemplazar(s,prefijo,pb+prefijo);
                publicar(fuente+"/"+ruta+"/"+e.path().filename().string(),s,0600,false);
            }
        }
        setenv("PUREBASIC_HOME",sdk.c_str(),1);
        auto compilado=ejecutar({
            sdk+"/compilers/pbcompilerc",fuente+"/nucleo1_base/servidor/GestorRemoto.pb","--console","--output",base+"/gestor_pb"
        } ,180000);
        if(compilado.codigo)throw Error("No se pudo compilar el gestor PureBasic: "+compilado.salida+compilado.errores);
        for(auto&raiz:{
            pb,cc
        } ){
            for(auto ruta:{
                "/srv/pbremote/proyectos","/srv/pbremote/resultados","/srv/pbremote/temporales","/var/cache/pbremote/trabajos","/var/cache/pbremote/pruebas"
            } )fs::create_directories(raiz+ruta);
            publicar(raiz+"/var/cache/pbremote/operaciones.lock","",0600,false);
        }
        std::size_t casos=0;
        auto comparar=[&](const std::string&texto,bool datos=true){
            auto a=ejecutar({
                base+"/gestor_pb"
            } ,10000,texto+"\n",maxMensaje),b=ejecutar({
                cpp,"--gestor-fixture",cc
            } ,10000,texto+"\n",maxMensaje);
            if(a.agotado||b.agotado||a.truncado||b.truncado)throw Error("Comparacion incompleta");
            auto p=analizar(recortar(a.salida)),c=analizar(recortar(b.salida));
            if(p.at("ok")!=c.at("ok"))throw Error("Resultado distinto: "+texto+"\nPB="+serializar(p)+"\nCPP="+serializar(c));
            if(datos&&p.at("ok").booleano()){
                std::get<Json::objeto>(p.valor).erase("mensaje");
                std::get<Json::objeto>(c.valor).erase("mensaje");
                if(p!=c)throw Error("Datos distintos: "+texto+"\nPB="+serializar(p)+"\nCPP="+serializar(c));
            }
            ++casos;
            return p;
        } ;
        auto pedir=[&](const Json&j){
            return comparar(serializar(j));
        } ;
        auto proyecto=[](const std::string&op,const std::string&n="Pruebas_1"){
            auto j=pedido(op);
            j["proyecto"]=n;
            return j;
        } ;
        pedir(pedido("proyectos"));
        for(auto n:{
            "Pruebas_1","Árbol","Zeta","😀"
        } )pedir(proyecto("crear",n));
        pedir(pedido("proyectos"));
        pedir(proyecto("crear"));
        for(auto ruta:{
            "fuentes","datos","fuentes/subcarpeta"
        } ){
            auto j=proyecto("mkdir");
            j["ruta"]=ruta;
            pedir(j);
        }
        std::vector<std::pair<std::string,Bytes>>archivos;
        auto agregar=[&](const std::string&r,const std::string&s){
            archivos.push_back({
                r,Bytes(s.begin(),s.end())
            } );
        } ;
        agregar("fuentes/Prueba.pb","; Español á ·\nPrintN(\"42\")\n");
        Bytes binario;
        for(unsigned i=0;i<256;++i)binario.push_back(static_cast<unsigned char>(i));
        archivos.push_back({
            "datos/binario.dat",binario
        } );
        agregar("datos/😀.txt","");
        agregar("datos/Zeta.txt","Z");
        agregar("datos/Árbol.txt","A");
        for(auto&[ruta,b]:archivos){
            auto j=proyecto("subir");
            j["ruta"]=ruta;
            j["datos"]=base64(b);
            j["sha256"]=huella(b);
            j["anterior"]="";
            pedir(j);
            j=proyecto("descargar");
            j["ruta"]=ruta;
            j["origen"]="proyecto";
            pedir(j);
        }
        pedir(proyecto("listar"));
        pedir(proyecto("huellas"));
        auto rev=proyecto("revision");
        rev["ruta"]="";
        rev["ambito"]="proyecto";
        auto version=pedir(rev).at("revision");
        auto ren=rev;
        ren["op"]="renombrar";
        ren["revision"]=version;
        ren["nuevo"]="Otro";
        pedir(ren);
        rev=proyecto("revision","Otro");
        rev["ruta"]="datos/binario.dat";
        rev["ambito"]="fuente";
        version=pedir(rev).at("revision");
        auto borrar=rev;
        borrar["op"]="borrar";
        borrar["revision"]=version;
        pedir(borrar);
        rev["ambito"]="proyecto";
        rev["ruta"]="";
        version=pedir(rev).at("revision");
        borrar=rev;
        borrar["op"]="borrar";
        borrar["revision"]=version;
        pedir(borrar);
        pedir(pedido("proyectos"));
        for(auto n:{
            "CON","a.","../escape","C:"," a","a/b","a\\b","COM1.txt"
        } )comparar(serializar(proyecto("crear",n)),false);
        for(auto s:{
            "{\"v\":0,\"op\":\"proyectos\",\"op\":\"estado\"}","{\"v\":0.0,\"op\":\"proyectos\"}","{\"v\":0,\"op\":\"crear\",\"proyecto\":\"\\u0000\"}","{\"v\":0,\"op\":\"proyectos\",\"extra\":1}","{\"v\":1,\"op\":\"proyectos\"}"
        } )comparar(s,false);
        std::cout<<"CORRECTO: "<<casos<<" intercambios PureBasic/C++ comparados; sin SSH ni bwrap. Fixtures conservados en "<<base<<'\n';
        return 0;
    } catch(const std::exception&e){
        std::cerr<<e.what()<<'\n';
        return 1;
    }
}
