#pragma once
#include "zona.hpp"
#include "aislamiento.hpp"
namespace remoto {
    using EjecutorTrabajo=std::function<ResultadoProceso(const std::string&,const std::string&,const std::string&,const std::string&,bool,bool)>;
    class Gestor {
        Caminos c;
        EjecutorTrabajo ejecutarTrabajo;
        Json r=objeto();
        void limpiar(){
            for(auto&e:std::filesystem::directory_iterator(c.cache()+"/trabajos")){
                auto n=e.path().filename().string();
                if(n.rfind("trabajo-",0)==0&&tipo(e.path().string())==-1)borrar(e.path().string());
            }
        }
        std::string nuevoTrabajo(){
            auto dir=temporalDirectorio(c.cache()+"/trabajos/trabajo-XXXXXX");
            crearDirectorio(dir+"/datos");
            return dir;
        }
        ResultadoProceso trabajo(const std::string&dir,const std::string&motor,const std::string&ruta="",const std::string&formato="",bool hilos=false,bool optimizar=false){
            auto salida=ejecutarTrabajo(dir,motor,ruta,formato,hilos,optimizar);
            r["codigo"]=salida.codigo;
            r["registro"]=textoVisible(salida.salida+salida.errores)+(salida.truncado?"\n[Registro truncado]":"");
            r["registro_contiene_nul"]=(salida.salida+salida.errores).find('\0')!=std::string::npos;
            return salida;
        }
        Json gestion(const Json&j,const std::string&base,const std::string&resultados){
            auto ambito=j.at("ambito").cadena(),ruta=j.at("ruta").cadena(),op=j.at("op").cadena();
            std::string origen,segundo;
            if(ambito=="proyecto"){
                if(!ruta.empty())throw Error("Ruta de proyecto no vacia");
                origen=base;
                segundo=resultados;
            } else if(ambito=="fuente"||ambito=="resultado"){
                origen=ambito=="fuente"?base:resultados;
                segura(origen,ruta);
                origen+="/"+ruta;
            } else throw Error("Ambito invalido");
            if(tipo(origen)<-1)throw Error("Elemento inexistente o inseguro");
            auto revisionElemento=revisionArbol(origen);
            if(!segundo.empty())revisionElemento+=":"+revisionArbol(segundo);
            revisionElemento=huella(revisionElemento);
            if(op=="revision"){
                r["revision"]=revisionElemento;
                return r;
            }
            if(j.at("revision").cadena()!=revisionElemento)throw Error("El elemento ha cambiado; vuelve a revisarlo");
            if(op=="borrar"){
                borrar(origen);
                if(!segundo.empty()&&tipo(segundo)!=-2)borrar(segundo);
                r["mensaje"]="Elemento eliminado definitivamente";
                return r;
            }
            auto nuevo=j.at("nuevo").cadena();
            if(!nombre(nuevo))throw Error("Nombre nuevo invalido");
            auto padre=std::filesystem::path(origen).parent_path().string(),destino=padre+"/"+nuevo;
            segura(padre,nuevo);
            if(tipo(destino)!=-2)throw Error("Nombre de destino existente o ambiguo");
            std::string dos;
            if(!segundo.empty()){
                auto p=std::filesystem::path(segundo).parent_path().string();
                segura(p,nuevo);
                dos=p+"/"+nuevo;
                if(tipo(dos)!=-2)throw Error("Resultados de destino existentes");
            }
            mover(origen,destino);
            if(!segundo.empty()&&tipo(segundo)!=-2){
                try{
                    mover(segundo,dos);
                } catch(...){
                    try{
                        mover(destino,origen);
                    } catch(...){
                        throw Error("Renombrado parcial; revisa ambos nombres");
                    }
                    throw Error("No se pudieron renombrar los resultados; fuentes restauradas");
                }
            }
            r["mensaje"]="Nombre cambiado";
            return r;
        }
        void compilar(const Json&j,const std::string&base,const std::string&destino,const std::string&ruta){
            if(!std::filesystem::is_regular_file(c.ruta("/opt/purebasic/compilers/pbcompilerc")))throw Error("Instala el SDK de PureBasic en el VPS antes de compilar");
            auto motor=j.at("motor").cadena(),formato=j.at("formato").cadena(),op=j.at("op").cadena();
            bool hilos=j.at("hilos").booleano(),optimizar=j.at("optimizar").booleano();
            if((motor!="c"&&motor!="asm")||(formato!="consola"&&formato!="gui"&&formato!="so"&&formato!="check")||(op=="probar"&&formato!="gui"&&formato!="consola")||minusculas(std::filesystem::path(ruta).extension().string())!=".pb"||tipo(base+"/"+ruta)<0)throw Error("Fuente, motor o formato invalidos");
            auto inv=inventariar(base);
            if(inv.bytes>32*1024*1024||espacio(c.ruta("/srv/pbremote"))<512*1024*1024+2*inv.bytes+std::int64_t(maxArchivo)||espacio(c.cache())<2*inv.bytes+std::int64_t(maxArchivo))throw Error("Espacio insuficiente");
            auto dir=nuevoTrabajo();
            crearDirectorio(dir+"/datos/fuentes");
            copiarRecursos(base,dir+"/datos/fuentes");
            if(op=="compilar_verificado"){
                auto real=manifiesto(dir+"/datos/fuentes");
                if(!j.at("manifiesto").esObjeto()||j.at("manifiesto").campos().empty()||real!=j.at("manifiesto"))throw Error("Conflicto de instantanea");
                r["fuentes_sha256"]=huella(canonicoManifiesto(dir+"/datos/fuentes"));
                r["motor"]=motor;
                r["formato"]=formato;
                r["principal"]=ruta;
                r["hilos"]=hilos;
                r["optimizar"]=optimizar;
            }
            auto resultado=trabajo(dir,motor,ruta,formato,hilos,optimizar);
            r["sdk_identificador"]="original";
            r["adaptador_gcc"]=true;
            r["mensaje"]=resultado.codigo?"Compilacion fallida":"Compilacion finalizada";
            if(resultado.codigo)return;
            if(formato=="check"){
                r["mensaje"]="Comprobacion de sintaxis finalizada; no se ha creado ni ejecutado un programa";
                return;
            }
            auto archivo=dir+"/datos/resultado"+(formato=="so"?".so":"");
            auto b=leerArchivo(archivo);
            if(!esELF(b,formato=="so"))throw Error("Resultado ELF no valido");
            auto h=huella(b),salida=h+(formato=="so"?".so":".elf");
            if(op=="probar"){
                auto etapa=temporalDirectorio(c.cache()+"/pruebas/prueba-XXXXXX");
                try{
                    r["fase"]="preparar_prueba";
                    publicar(etapa+"/"+salida,b,0600,false);
                    auto rev=revisionArbol(dir+"/datos/fuentes");
                    crearDirectorio(etapa+"/fuentes");
                    copiarRecursos(dir+"/datos/fuentes",etapa+"/fuentes");
                    if(revisionArbol(etapa+"/fuentes")!=rev)throw Error("Instantanea copiada distinta");
                    auto meta=objeto({
                        {
                            "proyecto",j.at("proyecto")
                        } ,{
                            "formato",formato
                        } ,{
                            "ruta",salida
                        } ,{
                            "creado",ahora()
                        }
                    } );
                    publicar(etapa+"/PRUEBA.json",serializar(meta),0600,false);
                    r["prueba"]=std::filesystem::path(etapa).filename().string();
                    r["ruta"]=salida;
                    r["sha256"]=h;
                    r["formato"]=formato;
                    r["mensaje"]="Compilado para prueba temporal; pendiente de ejecutar";
                } catch(...){
                    borrar(etapa);
                    throw;
                }
                return;
            }
            segura(destino,salida);
            if(tipo(destino+"/"+salida)==-2){
                cuota(c,std::int64_t(b.size()),1+(tipo(destino)==-2));
                if(tipo(destino)==-2)crearDirectorio(destino);
                publicar(destino+"/"+salida,b,0600,true,c.temporales());
            } else if(huellaArchivo(destino+"/"+salida)!=h)throw Error("Resultado incoherente");
            r["ruta"]=salida;
            r["sha256"]=h;
        }
        Json operar(const Json&j){
            auto op=j.at("op").cadena();
            if(op.rfind("zona_",0)==0)return solicitar(c.ruta("/run/pbremote-zona.sock"),j,20);
            static const std::map<std::string,std::string> campos{
                {
                    "estado",""
                } ,{
                    "proyectos",""
                } ,{
                    "sdk_estado",""
                } ,{
                    "crear","proyecto"
                } ,{
                    "listar","proyecto"
                } ,{
                    "huellas","proyecto"
                } ,{
                    "resultados","proyecto"
                } ,{
                    "revision","proyecto ruta ambito"
                } ,{
                    "borrar","proyecto ruta ambito revision"
                } ,{
                    "renombrar","proyecto ruta ambito revision nuevo"
                } ,{
                    "gui_iniciar","proyecto ruta"
                } ,{
                    "prueba_iniciar","proyecto ruta prueba formato"
                } ,{
                    "gui_ver","proyecto sesion"
                } ,{
                    "gui_cerrar","proyecto sesion"
                } ,{
                    "gui_evento","proyecto sesion tipo x y tecla"
                } ,{
                    "mkdir","proyecto ruta"
                } ,{
                    "subir","proyecto ruta datos sha256 anterior"
                } ,{
                    "descargar","proyecto ruta origen"
                } ,{
                    "compilar","proyecto ruta motor formato hilos optimizar"
                } ,{
                    "probar","proyecto ruta motor formato hilos optimizar"
                } ,{
                    "compilar_verificado","proyecto ruta motor formato hilos optimizar manifiesto"
                } ,{
                    "ejecutar","proyecto ruta"
                }
            } ;
            auto f=campos.find(op);
            if(f==campos.end())throw Error("Operacion no disponible en piloto; actualizaciones SDK deshabilitadas");
            esquema(j,f->second);
            if(op.rfind("gui_",0)==0||op=="prueba_iniciar"){
                if(serializar(j).size()>4095)throw Error("Peticion del visor excesiva");
                return solicitar(c.ruta("/run/pbremote-gui/control.sock"),j,9);
            }
            if(op=="estado"){
                auto dir=nuevoTrabajo();
                auto codigo=trabajo(dir,"estado").codigo;
                Json::matriz capacidades{
                    "huellas","compilar_verificado","mkdir","pruebas_temporales","zona_trabajo","gestion","gui"
                } ;
                r["mensaje"]="Conexion correcta";
                r["revision_gestor"]=revision;
                r["libre"]=espacio(c.ruta("/srv/pbremote"));
                r["c_instalado"]=std::filesystem::is_regular_file(c.ruta("/opt/purebasic/compilers/pbcompilerc"));
                r["asm_instalado"]=std::filesystem::is_regular_file(c.ruta("/opt/purebasic/compilers/pbcompiler"));
                r["sandbox_instalado"]=tipo("/usr/bin/bwrap")>0;
                r["sandbox_operativo"]=codigo==0;
                r["diagnostico_sandbox"]=r.texto("registro");
                r["capacidades"]=capacidades;
                return r;
            }
            if(op=="sdk_estado"){
                if(!std::filesystem::is_regular_file(c.ruta("/opt/purebasic/compilers/pbcompilerc"))||!std::filesystem::is_regular_file(c.ruta("/opt/purebasic/compilers/pbcompiler"))){
                    r["instalado"]=false;
                    r["version"]="";
                    r["mensaje"]="Base operativa; instala el SDK para compilar";
                } else{
                    std::string version="desconocida";
                    try{
                        version=analizar(leerTexto(c.ruta("/etc/pbremote/sdk.json"))).texto("version",version);
                    } catch(...){
                    }
                    r["instalado"]=true;
                    r["version"]=version;
                    r["edicion"]="SDK local validado en preparacion";
                    r["activo"]="original";
                    r["anterior"]=nullptr;
                    r["correccion"]=true;
                    r["correccion_anterior"]=false;
                    r["mensaje"]="SDK fijo; actualizacion remota no disponible en piloto";
                }
                return r;
            }
            if(op=="proyectos"){
                r["entradas"]=listar(c.proyectos(),true);
                return r;
            }
            auto proyecto=j.at("proyecto").cadena();
            if(!nombre(proyecto))throw Error("Proyecto invalido");
            segura(c.proyectos(),proyecto);
            segura(c.resultados(),proyecto);
            auto base=c.proyectos()+"/"+proyecto,destino=c.resultados()+"/"+proyecto;
            if(op=="crear"){
                if(tipo(base)!=-2)throw Error("Proyecto existente");
                std::size_t n=0;
                for(auto&e:inventariar(c.proyectos()).entradas)if(e.ruta.find('/')==std::string::npos)++n;
                if(n>=64)throw Error("Cuota de proyectos");
                cuota(c,0,1);
                crearDirectorio(base);
                r["mensaje"]="Proyecto creado";
                return r;
            }
            if(tipo(base)!=-1)throw Error("Proyecto inexistente");
            if(op=="revision"||op=="borrar"||op=="renombrar")return gestion(j,base,destino);
            if(op=="listar"||op=="resultados"){
                r["entradas"]=listar(op=="listar"?base:destino);
                return r;
            }
            if(op=="huellas"){
                r["manifiesto"]=manifiesto(base);
                return r;
            }
            auto ruta=j.at("ruta").cadena();
            if(op=="ejecutar"||(op=="descargar"&&j.at("origen").cadena()=="resultado")){
                segura(destino,ruta);
                auto b=leerArchivo(destino+"/"+ruta);
                auto h=huella(b);
                if(op=="ejecutar"){
                    if(ruta!=h+".elf"||!esELF(b))throw Error("Ejecutable no autorizado");
                    auto dir=nuevoTrabajo();
                    publicar(dir+"/datos/programa",b,0700,false);
                    trabajo(dir,"ejecutar");
                    r["mensaje"]="Prueba temporal terminada";
                    return r;
                }
                if(ruta!=h+".elf"&&ruta!=h+".so")throw Error("Resultado incoherente");
                r["datos"]=base64(b);
                r["sha256"]=h;
                r["tam"]=std::int64_t(b.size());
                return r;
            }
            segura(base,ruta);
            if(op=="mkdir"){
                if(tipo(base+"/"+ruta)!=-2||tipo(std::filesystem::path(base+"/"+ruta).parent_path().string())!=-1)throw Error("Carpeta o archivo existente, o padre inexistente");
                cuota(c,0,1);
                crearDirectorio(base+"/"+ruta);
                r["mensaje"]="Carpeta creada";
            } else if(op=="subir"){
                auto h=j.at("sha256").cadena(),anterior=j.at("anterior").cadena();
                if(!esHuella(h))throw Error("Datos invalidos");
                auto viejo=tipo(base+"/"+ruta);
                std::string actual;
                if(viejo>=0)actual=huellaArchivo(base+"/"+ruta);
                else if(viejo==-2)viejo=0;
                else throw Error("Destino no valido");
                if(actual!=anterior)throw Error("Conflicto de huella anterior");
                auto b=decodificar64(j.at("datos").cadena());
                if(huella(b)!=h)throw Error("Base64 o SHA-256 incorrectos");
                auto inv=inventariar(base);
                if(inv.bytes+std::int64_t(b.size())-viejo>32*1024*1024)throw Error("Cuota de proyecto");
                std::string rel;
                std::int64_t nuevas=0;
                for(auto&p:separar(ruta)){
                    rel+="/"+p;
                    if(tipo(base+rel)==-2)++nuevas;
                }
                cuota(c,std::int64_t(b.size())-viejo,nuevas);
                segura(base,ruta,true);
                publicar(base+"/"+ruta,b,0600,true,c.temporales());
                r["sha256"]=h;
                r["mensaje"]="Archivo publicado";
            } else if(op=="descargar"){
                if(j.at("origen").cadena()!="proyecto")throw Error("Origen invalido");
                auto b=leerArchivo(base+"/"+ruta);
                r["datos"]=base64(b);
                r["sha256"]=huella(b);
                r["tam"]=std::int64_t(b.size());
            } else if(op=="compilar"||op=="probar"||op=="compilar_verificado")compilar(j,base,destino,ruta);
            else throw Error("Operacion invalida");
            return r;
        }
        public: explicit Gestor(Caminos caminos=Caminos{
        } ,EjecutorTrabajo executor={
        } ):c(std::move(caminos)),ejecutarTrabajo(std::move(executor)){
            if(!ejecutarTrabajo)ejecutarTrabajo=[this](const std::string&dir,const std::string&motor,const std::string&ruta,const std::string&formato,bool hilos,bool optimizar){
                std::string plazo=motor=="estado"?"10s":motor=="ejecutar"?"20s":"150s";
                return ejecutar({
                    "/usr/bin/timeout","-k","2s",plazo,c.bin("aislar_trabajo"),dir+"/datos",motor,ruta,formato,hilos?"1":"0",optimizar?"1":"0"
                } ,155000,"",131072,"",true);
            } ;
        }
        Json atender(const Json&j){
            r=objeto();
            bool adquirido=false;
            Descriptor bloqueo;
            try{
                if(!j.esObjeto()||!j.contiene("v")||!j.at("v").esEntero()||j.at("v").entero()!=0||!j.contiene("op")||!j.at("op").esCadena())throw Error("Protocolo incompatible");
                bloqueo=bloquear(c.cache()+"/operaciones.lock",true);
                adquirido=true;
                for(auto&e:std::filesystem::directory_iterator(c.temporales())){
                    auto n=e.path().filename().string();
                    if(n.rfind("pbremote-",0)!=0||tipo(e.path().string())<0)throw Error("Temporal inseguro");
                    if(unlink(e.path().c_str()))throw Error("Temporal inseguro");
                }
                r=operar(j);
                limpiar();
                r["v"]=0;
                if(!r.contiene("ok"))r["ok"]=true;
                return r;
            } catch(const std::exception&e){
                if(adquirido){
                    try{
                        limpiar();
                    } catch(...){
                    }
                }
                auto error=respuestaError(e.what());
                for(auto k:{
                    "codigo","registro","fase","error_posix"
                } )if(r.contiene(k))error[k]=r.at(k);
                return error;
            }
        }
    } ;
    inline int gestorPrincipal(){
        try{
            auto j=analizar(leerTrama(0));
            auto r=Gestor{
            }
            .atender(j);
            enviarTrama(1,r);
            return r.logico("ok")?0:1;
        } catch(const std::exception&e){
            try{
                enviarTrama(1,respuestaError(e.what()));
            } catch(...){
            }
            return 1;
        }
    }
    inline int puentePrincipal(){
        try{
            alarm(330);
            const char*original=getenv("SSH_ORIGINAL_COMMAND");
            if(!original||std::string(original)!="pbremote-v0")return 1;
            auto texto=leerTrama(0);
            analizar(texto);
            auto fd=conectar("/run/pbremote.sock",310);
            escribirFD(fd,texto+"\n",true);
            shutdown(fd,SHUT_WR);
            auto respuesta=leerTrama(fd);
            analizar(respuesta);
            escribirFD(1,respuesta+"\n");
            return 0;
        } catch(...){
            return 1;
        }
    }
}
