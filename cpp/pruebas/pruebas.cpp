#include "../nucleo1/gestor.hpp"
#include "../nucleo1/agentes.hpp"
#include "../nucleo2/sdk.hpp"
#include "../recuperacion/recuperacion.hpp"
#include "../nucleo3/cliente.hpp"
#include <clocale>
#include <iostream>
#include <future>
namespace {
    using namespace remoto;
    int comprobaciones=0;
    void exigir(bool valor,const std::string& mensaje){
        ++comprobaciones;
        if(!valor)throw Error("FALLO: "+mensaje);
    }
    template<class F> void rechazar(F f,const std::string&mensaje){
        bool rechazo=false;
        try{
            f();
        } catch(const std::exception&){
            rechazo=true;
        }
        exigir(rechazo,mensaje);
    }
    Json peticionProyecto(const std::string&op,const std::string&nombreProyecto="Pruebas_1"){
        auto j=pedido(op);
        j["proyecto"]=nombreProyecto;
        return j;
    }
    void probarJson(){
        exigir(huella("")=="e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855","SHA-256 vacio");
        exigir(huella("abc")=="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","SHA-256 abc");
        for(auto s:{
            "","f","fo","foo","áéíóú · Linux"
        } ){
            Bytes b(s,s+std::strlen(s));
            exigir(decodificar64(base64(b))==b,"Base64 UTF8 y vacio");
        }
        for(auto s:{
            "Zg= ","Zh==","Zg======","=g==","Zm9v\n"
        } )rechazar([&]{
            decodificar64(s);
        } ,"Base64 no canonico");
        auto j=analizar("{\"a\":1,\"b\":true,\"c\":[null,\"á\",\"\\ud83d\\ude00\"]}");
        exigir(analizar(serializar(j))==j,"JSON ida y vuelta");
        for(auto s:{
            "{\"a\":1,\"a\":2}","{\"a\":1,\"\\u0061\":2}","{\"x\":1.0}","{\"x\":1e2}","[01]","[+1]","[9223372036854775808]","[\"\\u0000\"]","[\"\\ud800\"]","[\"\\udc00\"]","[true,]","false0","{}{}"
        } )rechazar([&]{
            analizar(s);
        } ,"JSON rechazado");
        rechazar([]{
            analizar(std::string("\xc0\xaf",2));
        } ,"UTF8 sobrelargo");
        rechazar([]{
            analizar(std::string(17,'[')+"0"+std::string(17,']'));
        } ,"Profundidad JSON");
        exigir(analizar("-9223372036854775808").entero()==INT64_MIN,"Minimo int64");
        for(auto s:{
            "Carpeta","Prueba.pb","Árbol","a b"
        } )exigir(nombre(s),"Nombre portable valido");
        for(auto s:{
            "CON","con.txt","COM1.pb","a."," a","a ","..","a/b","a\\b","a:b"
        } )exigir(!nombre(s),"Nombre inseguro");
        exigir(rutaValida("uno/dos/a.pb")&&!rutaValida("../a.pb")&&!rutaValida("/a.pb")&&!rutaValida("a//b"),"Rutas relativas");
        exigir(ipv4("10.8.0.2")&&!ipv4("10.08.0.2")&&!ipv4("10.8.0.256"),"IPv4");
        exigir(versionValida("6.41")&&!versionValida("../6.41"),"Version SDK");
    }
    void preparar(const Caminos&c){
        for(auto r:{
            "/srv/pbremote/proyectos","/srv/pbremote/resultados","/srv/pbremote/temporales","/var/cache/pbremote/trabajos","/var/cache/pbremote/pruebas","/opt/purebasic/compilers","/opt/pbremote/bin","/etc/pbremote","/root/Zona_De_Trabajo"
        } )fs::create_directories(c.ruta(r));
        publicar(c.cache()+"/operaciones.lock","",0600,false);
    }
    void probarArchivos(const std::string&raiz){
        Caminos c(raiz+"/archivos");
        preparar(c);
        auto elf=raiz+"/programa.elf",biblioteca=raiz+"/biblioteca.so";
        publicar(raiz+"/programa.cpp","#include <cstdio>\n#include <cstdlib>\nint main(int n,char**a){std::printf(\"resultado=42 %s\\n\",n>1?a[1]:\"\");return n>2?std::atoi(a[2]):0;}\n",0600,false);
        publicar(raiz+"/biblioteca.cpp","extern \"C\" long Sumar(long a,long b){return a+b;}\n",0600,false);
        exigirOrden({
            "/usr/bin/g++","-std=c++17",raiz+"/programa.cpp","-o",elf
        } );
        exigirOrden({
            "/usr/bin/g++","-shared","-fPIC",raiz+"/biblioteca.cpp","-o",biblioteca
        } );
        auto executor=[&](const std::string&dir,const std::string&motor,const std::string&,const std::string&formato,bool,bool){
            ResultadoProceso r;
            r.codigo=0;
            if(motor=="c"||motor=="asm"){
                r.salida="Compilacion de prueba simulada; el ELF se ha construido realmente con g++.";
                if(formato!="check")publicar(dir+"/datos/resultado"+(formato=="so"?".so":""),leerArchivo(formato=="so"?biblioteca:elf),0700,false);
            }
            return r;
        } ;
        Gestor gestor(c,executor);
        auto pedir=[&](const Json&j){
            auto r=gestor.atender(j);
            exigir(r.logico("ok"),"RPC correcta: "+j.texto("op")+" "+r.texto("mensaje"));
            return r;
        } ;
        exigir(!gestor.atender(objeto({
            {
                "v",1
            } ,{
                "op","estado"
            }
        } )).logico("ok"),"Version no permitida");
        pedir(peticionProyecto("crear"));
        exigir(!gestor.atender(peticionProyecto("crear")).logico("ok"),"Proyecto duplicado");
        auto j=peticionProyecto("mkdir");
        j["ruta"]="fuentes";
        pedir(j);
        std::string contenido="; UTF-8: á · prueba\nPrintN(\"42\")\n";
        j=peticionProyecto("subir");
        j["ruta"]="fuentes/Prueba.pb";
        j["datos"]=base64(reinterpret_cast<const unsigned char*>(contenido.data()),contenido.size());
        j["sha256"]=huella(contenido);
        j["anterior"]="";
        pedir(j);
        exigir(!gestor.atender(j).logico("ok"),"Conflicto de huella anterior");
        auto manifiestoActual=pedir(peticionProyecto("huellas")).at("manifiesto");
        exigir(manifiestoActual.texto("fuentes/Prueba.pb")==huella(contenido),"Manifiesto remoto");
        auto listarProyecto=pedir(peticionProyecto("listar"));
        exigir(listarProyecto.at("entradas").elementos().size()==2,"Listado de carpeta y archivo");
        auto descarga=peticionProyecto("descargar");
        descarga["ruta"]="fuentes/Prueba.pb";
        descarga["origen"]="proyecto";
        auto d=pedir(descarga);
        exigir(decodificar64(d.at("datos").cadena())==Bytes(contenido.begin(),contenido.end()),"Descarga exacta");
        auto rev=peticionProyecto("revision");
        rev["ambito"]="fuente";
        rev["ruta"]="fuentes/Prueba.pb";
        auto version=pedir(rev).at("revision");
        auto ren=rev;
        ren["op"]="renombrar";
        ren["revision"]=std::string(64,'0');
        ren["nuevo"]="Otro.pb";
        exigir(!gestor.atender(ren).logico("ok"),"Revision obsoleta no renombra");
        ren["revision"]=version;
        pedir(ren);
        exigir(tipo(c.proyectos()+"/Pruebas_1/fuentes/Otro.pb")>=0,"Renombrado aplicado");
        auto colision=peticionProyecto("mkdir");
        colision["ruta"]="FUENTES";
        exigir(!gestor.atender(colision).logico("ok"),"Colision mayusculas");
        auto fuera=c.proyectos()+"/Pruebas_1/enlace";
        exigir(symlink("/etc",fuera.c_str())==0,"Preparar enlace");
        exigir(!gestor.atender(peticionProyecto("listar")).logico("ok"),"Inventario rechaza enlaces");
        unlink(fuera.c_str());
        auto comp=peticionProyecto("compilar");
        comp["ruta"]="fuentes/Otro.pb";
        comp["motor"]="c";
        comp["formato"]="gui";
        comp["hilos"]=false;
        comp["optimizar"]=false;
        exigir(!gestor.atender(comp).logico("ok"),"SDK ausente");
        publicar(c.ruta("/opt/purebasic/compilers/pbcompilerc"),"fixture",0700,false);
        publicar(c.ruta("/opt/purebasic/compilers/pbcompiler"),"fixture",0700,false);
        auto compilado=pedir(comp);
        exigir(compilado.numero("codigo",125)==0&&esHuella(compilado.texto("sha256")),"Contrato compilacion y artefacto");
        auto resultado=peticionProyecto("descargar");
        resultado["ruta"]=compilado.at("ruta");
        resultado["origen"]="resultado";
        auto binario=decodificar64(pedir(resultado).at("datos").cadena());
        exigir(esELF(binario)&&binario==leerArchivo(elf),"ELF resultado verificado");
        comp["op"]="compilar_verificado";
        comp["manifiesto"]=pedir(peticionProyecto("huellas")).at("manifiesto");
        auto verificado=pedir(comp);
        exigir(verificado.texto("fuentes_sha256")==huella(canonicoManifiesto(c.proyectos()+"/Pruebas_1")),"Instantanea canonica");
        comp["manifiesto"]["fuentes/Otro.pb"]=std::string(64,'0');
        exigir(!gestor.atender(comp).logico("ok"),"Manifiesto cambiado rechazado");
        comp=peticionProyecto("probar");
        comp["ruta"]="fuentes/Otro.pb";
        comp["motor"]="c";
        comp["formato"]="consola";
        comp["hilos"]=false;
        comp["optimizar"]=false;
        auto prueba=pedir(comp);
        auto etapa=c.cache()+"/pruebas/"+prueba.texto("prueba");
        exigir(tipo(etapa+"/PRUEBA.json")>0&&tipo(etapa+"/fuentes/fuentes/Otro.pb")>0,"Prueba temporal con fuentes");
        exigir(fs::is_empty(c.cache()+"/trabajos"),"Trabajos retirados bajo bloqueo");
        comp["op"]="compilar";
        comp["formato"]="so";
        auto so=pedir(comp);
        auto b=leerArchivo(c.resultados()+"/Pruebas_1/"+so.texto("ruta"));
        exigir(esELF(b,true),"Resultado .so");
        void*lib=dlopen(biblioteca.c_str(),RTLD_NOW|RTLD_LOCAL);
        exigir(lib!=nullptr,"Cargar .so real");
        auto funcion=dlsym(lib,"Sumar");
        long(*sumar)(long,long)=nullptr;
        std::memcpy(&sumar,&funcion,sizeof(sumar));
        exigir(sumar&&sumar(17,25)==42,"Funcion .so devuelve 42");
        dlclose(lib);
        auto sh=crearSH(binario);
        publicar(raiz+"/programa.sh",sh,0700,false);
        const char*antes=getenv("TMPDIR");
        std::string anterior=antes?antes:"";
        setenv("TMPDIR",raiz.c_str(),1);
        auto ejecutado=ejecutar({
            "/bin/sh",raiz+"/programa.sh","argumento","7"
        } );
        if(antes)setenv("TMPDIR",anterior.c_str(),1);
        else unsetenv("TMPDIR");
        exigir(ejecutado.codigo==7&&ejecutado.salida.find("resultado=42 argumento")!=std::string::npos,"Unico .sh conserva argumentos y retorno real");
        rev=peticionProyecto("revision");
        rev["ambito"]="proyecto";
        rev["ruta"]="";
        auto revisionProyecto=pedir(rev).at("revision");
        ren=rev;
        ren["op"]="renombrar";
        ren["nuevo"]="Renombrado";
        ren["revision"]=revisionProyecto;
        pedir(ren);
        exigir(tipo(c.resultados()+"/Renombrado")==-1,"Resultados renombrados con proyecto");
        rev["proyecto"]="Renombrado";
        auto actual=pedir(rev).at("revision");
        rev["op"]="borrar";
        rev["revision"]=actual;
        pedir(rev);
        exigir(tipo(c.proyectos()+"/Renombrado")==-2&&tipo(c.resultados()+"/Renombrado")==-2,"Borrar proyecto y resultados");
    }
    void probarZona(const std::string&raiz){
        Caminos c(raiz+"/zona");
        preparar(c);
        auto zona=c.ruta("/root/Zona_De_Trabajo");
        Bytes binario{
            0,255,1,2,128
        } ;
        publicar(zona+"/antiguo:archivo.bin",binario,0600,false);
        exigir(symlink("/etc",(zona+"/enlace").c_str())==0,"Enlace de zona");
        exigir(mkfifo((zona+"/fifo").c_str(),0600)==0,"FIFO de zona");
        auto j=pedido("zona_listar");
        j["ruta"]="";
        j["desde"]=0;
        j["version"]="";
        auto listado=operarZona(j,c);
        exigir(listado.at("entradas").elementos().size()==3,"Listar todo tipo de entradas");
        auto r=pedido("zona_leer");
        r["ruta"]="antiguo:archivo.bin";
        r["desde"]=0;
        r["cantidad"]=2;
        r["version"]="";
        auto d=operarZona(r,c);
        exigir(decodificar64(d.at("datos").cadena())==Bytes({
            0,255
        } )&&!d.logico("fin"),"Zona binaria por bloques");
        r["desde"]=2;
        r["cantidad"]=262144;
        r["version"]=d.at("version");
        d=operarZona(r,c);
        exigir(d.logico("fin")&&decodificar64(d.at("datos").cadena())==Bytes({
            1,2,128
        } ),"Ultimo bloque");
        for(auto nombreArchivo:{
            "enlace/passwd","fifo","../etc/passwd"
        } ){
            r["ruta"]=nombreArchivo;
            r["desde"]=0;
            r["version"]="";
            rechazar([&]{
                operarZona(r,c);
            } ,"Zona sin seguir enlaces ni dispositivos");
        }
        r["ruta"]="antiguo:archivo.bin";
        r["version"]=d.at("version");
        publicar(zona+"/antiguo:archivo.bin","cambiado",0600,true);
        rechazar([&]{
            operarZona(r,c);
        } ,"Archivo de zona cambiado");
        for(int i=0;i<257;++i)publicar(zona+"/f"+std::to_string(i),"",0600,false);
        auto pagina=operarZona(j,c);
        exigir(pagina.at("entradas").elementos().size()==256&&pagina.numero("siguiente")==256,"Pagina zona 256");
        j["desde"]=pagina.at("siguiente");
        j["version"]=pagina.at("version");
        auto siguiente=operarZona(j,c);
        exigir(siguiente.at("entradas").elementos().size()==4&&siguiente.numero("siguiente")==-1,"Ultima pagina de zona");
        publicar(zona+"/nuevo","",0600,false);
        rechazar([&]{
            operarZona(j,c);
        } ,"Listado cambiado entre paginas");
    }
    void probarAdministracion(const std::string&raiz){
        auto paquete=raiz+"/paquete";
        crearDirectorio(paquete);
        publicar(paquete+"/a.txt","dato",0600,false);
        publicar(paquete+"/ARCHIVOS.sha256",manifiestoDistribucion(paquete),0600,false);
        verificarDistribucion(paquete);
        exigir(true,"Manifiesto completo");
        publicar(paquete+"/extra","",0600,false);
        rechazar([&]{
            verificarDistribucion(paquete);
        } ,"Archivo adicional rechazado");
        unlink((paquete+"/extra").c_str());
        publicar(paquete+"/a.txt","otro",0600,true);
        rechazar([&]{
            verificarDistribucion(paquete);
        } ,"Archivo alterado rechazado");
        publicar(paquete+"/a.txt","dato",0600,true);
        exigir(symlink("/inexistente",(paquete+"/roto").c_str())==0,"Enlace roto de paquete");
        rechazar([&]{
            verificarDistribucion(paquete);
        } ,"Paquete rechaza enlace roto");
        exigir(tipo(paquete+"/roto")==-3,"lstat distingue enlace roto");
        Caminos c(raiz+"/reversion");
        preparar(c);
        crearDirectorio(c.ruta("/opt/pbremote/sdk"));
        auto destino=c.ruta("/opt/pbremote/sdk/6.41");
        crearDirectorio(c.ruta("/opt/pbremote/enlace-gui"));
        publicar(c.ruta("/opt/pbremote/enlace-gui/ajeno.txt"),"ajeno",0600,false);
        PublicacionesSDK e;
        std::vector<std::vector<std::string>>ordenes;
        auto orden=[&](const std::vector<std::string>&a){
            ordenes.push_back(a);
            ResultadoProceso r;
            r.codigo=0;
            return r;
        } ;
        exigir(revertirSDK(c,destino,e,orden)&&leerTexto(c.ruta("/opt/pbremote/enlace-gui/ajeno.txt"))=="ajeno"&&ordenes.empty(),"Reversion conserva datos ajenos y servicio no tocado");
        borrar(c.ruta("/opt/pbremote/enlace-gui"));
        crearDirectorio(c.ruta("/opt/pbremote/enlace-gui"));
        crearDirectorio(destino);
        publicar(c.ruta("/etc/pbremote/sdk.json"),"{}",0600,false);
        borrar(c.ruta("/opt/purebasic"));
        exigir(symlink(destino.c_str(),c.ruta("/opt/purebasic").c_str())==0,"Activacion SDK fixture");
        e.sdk=e.enlace=e.activo=e.perfil=e.servicio=true;
        e.activoAnterior="active";
        e.habilitadoAnterior="enabled-runtime";
        exigir(revertirSDK(c,destino,e,orden),"Reversion de destinos propios");
        exigir(tipo(destino)==-2&&tipo(c.ruta("/opt/purebasic"))==-2&&tipo(c.ruta("/etc/pbremote/sdk.json"))==-2,"Retirada SDK propia completa");
        bool parada=false,temporal=false;
        for(auto&a:ordenes){
            parada|=std::find(a.begin(),a.end(),"stop")!=a.end();
            temporal|=std::find(a.begin(),a.end(),"--runtime")!=a.end();
        }
        exigir(!parada&&temporal,"Estado previo del visor conservado");
        auto bloqueo=c.cache()+"/operaciones.lock";
        auto mantenedor=bloquear(bloqueo);
        rechazar([&]{
            auto otro=bloquear(bloqueo,false,30);
        } ,"Bloqueo ocupado");
        mantenedor=Descriptor();
        auto otro=bloquear(bloqueo,false,100);
        exigir(bool(otro),"Bloqueo liberado");
        auto proceso=ejecutar({
            "/usr/bin/head","-c","70000","/dev/zero"
        } );
        exigir(proceso.codigo==0&&proceso.truncado&&proceso.salida.size()==65536,"Truncamiento administrativo explicito");
        auto plazo=ejecutar({
            "/bin/sleep","2"
        } ,30);
        exigir(plazo.agotado&&plazo.codigo==124,"Tiempo de proceso acotado");
        exigir(huellaGrande(raiz+"/programa.elf")==huellaArchivo(raiz+"/programa.elf"),"SHA-256 streaming igual al de memoria");
    }
    void probarPantalla(){
        Bytes pixeles(800*600*4);
        ImagenX im{
        } ;
        im.ancho=800;
        im.alto=600;
        im.bitsPixel=32;
        im.bytesLinea=3200;
        im.mascaraRoja=0xff0000;
        im.mascaraVerde=0xff00;
        im.mascaraAzul=0xff;
        im.datos=reinterpret_cast<char*>(pixeles.data());
        auto negro=codificarPNG(im);
        exigir(!marcadorPantalla(negro),"Pantalla negra rechazada");
        for(std::size_t i=0;i<pixeles.size();i+=4){
            pixeles[i]=125;
            pixeles[i+1]=65;
            pixeles[i+2]=20;
        }
        auto azul=codificarPNG(im);
        exigir(marcadorPantalla(azul),"Color del programa detectado");
        azul.pop_back();
        exigir(!marcadorPantalla(azul),"PNG truncado rechazado");
        im.bitsPixel=24;
        rechazar([&]{
            codificarPNG(im);
        } ,"Formato XImage incompatible");
    }
}
int main(int argc,char**argv){
    using namespace remoto;
    std::setlocale(LC_ALL,"C.UTF-8");
    signal(SIGPIPE,SIG_IGN);
    if(argc==3&&std::string(argv[1])=="--gestor-fixture"){
        try{
            Gestor g(Caminos{
                argv[2]
            } ,[](const auto&,const auto&,const auto&,const auto&,bool,bool){
                ResultadoProceso r;r.codigo=0;return r;
            } );
            auto r=g.atender(analizar(leerTrama(0)));
            enviarTrama(1,r);
            return 0;
        } catch(const std::exception&e){
            enviarTrama(1,respuestaError(e.what()));
            return 0;
        }
    }
    std::string raiz;
    try{
        raiz=temporalDirectorio(fs::path(binarioActual()).parent_path().string()+"/pruebas-XXXXXX");
        probarJson();
        probarArchivos(raiz);
        probarZona(raiz);
        probarAdministracion(raiz);
        probarPantalla();
        borrar(raiz);
        std::cout<<"CORRECTO: "<<comprobaciones<<" comprobaciones C++ locales; sin instalacion administrativa ni validacion de VPS/Windows.\n";
        return 0;
    } catch(const std::exception&e){
        std::cerr<<e.what()<<"\nFixture conservado: "<<raiz<<'\n';
        return 1;
    }
}
