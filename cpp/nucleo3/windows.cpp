#ifdef _WIN32
#ifndef UNICODE
#define UNICODE
#endif
#ifndef _UNICODE
#define _UNICODE
#endif
#include "cliente.hpp"
#include <commctrl.h>
#include <commdlg.h>
#include <shlobj.h>
#include <wincodec.h>
#include <functional>
#include <deque>
#include <condition_variable>
#include <sstream>
#include <set>
#include <tuple>
#include <optional>
using namespace remoto;
namespace {
    constexpr UINT mensajeResultado=WM_APP+10;
    enum Identificador{
        Perfil=101,Conectar,NuevoProyecto,Proyecto,RenombrarProyecto,BorrarProyecto,Zona,Anterior,Actualizar,Siguiente,SubirArchivo,SubirCarpeta,CarpetaLocal,SubirSeleccion,Ver,Descargar,Renombrar,Borrar,NuevaCarpeta,Sintaxis,Compilar,Probar,CrearSH,CrearSO,Motor,Formato,CerrarPrueba,EnviarEntrada,GuardarRegistro,Hilos,Optimizar,Configurar
    } ;
    struct Fila {
        std::string nombre,tipo,ruta;
        std::int64_t tam=0,modificado=0,creado=0;
        bool tieneModificado=false,tieneCreado=false;
    } ;
    struct EstadoUI {
        HWND ventana=nullptr,proyectos=nullptr,local=nullptr,remoto=nullptr,ruta=nullptr,rutaLocal=nullptr,registro=nullptr,estado=nullptr,motor=nullptr,formato=nullptr,entrada=nullptr,visor=nullptr;
        PerfilConexion perfil;
        bool tienePerfil=false,zona=false,ocupado=false,cerrando=false,activo=false;
        std::string proyecto,carpeta,carpetaLocal,sesion,proyectoSesion,modo;
        std::int64_t siguiente=-1;
        std::string versionZona;
        std::vector<Fila>filas,locales;
        int ordenColumna=0;
        bool descendente=false;
        HBITMAP imagen=nullptr;
        std::atomic<bool>cancelar{
            false
        } ;
        std::mutex mutex;
        std::condition_variable condicion;
        std::deque<std::function<void()>>cola;
        std::thread trabajador;
    } ;
    EstadoUI e;
    void error(const std::string&s){
        MessageBoxW(e.ventana,ancho(s).c_str(),L"Acción no completada · C++ experimental",MB_OK|MB_ICONERROR);
    }
    std::wstring texto(HWND h){
        int n=GetWindowTextLengthW(h);
        std::wstring s(std::size_t(n)+1,0);
        GetWindowTextW(h,s.data(),n+1);
        s.resize(std::size_t(n));
        return s;
    }
    void estado(const std::string&s){
        SetWindowTextW(e.estado,ancho(s).c_str());
    }
    void registrar(const std::string&s){
        auto t=ancho(s+"\r\n");
        auto n=GetWindowTextLengthW(e.registro);
        SendMessageW(e.registro,EM_SETSEL,n,n);
        SendMessageW(e.registro,EM_REPLACESEL,FALSE,reinterpret_cast<LPARAM>(t.c_str()));
        SendMessageW(e.registro,EM_SCROLLCARET,0,0);
    }
    void publicarUI(std::function<void()>f){
        auto p=new std::function<void()>(std::move(f));
        if(!PostMessageW(e.ventana,mensajeResultado,0,reinterpret_cast<LPARAM>(p)))delete p;
    }
    void asincrono(const std::string&descripcion,std::function<void(Cliente&)>accion,std::optional<PerfilConexion>perfilElegido={
    } ){
        if(e.ocupado||e.cerrando){
            estado("Hay una operación en curso.");
            return;
        }
        if(!e.tienePerfil&&!perfilElegido){
            error("Carga primero un perfil de conexión SSH.");
            return;
        }
        e.ocupado=true;
        estado(descripcion);
        auto perfil=perfilElegido?*perfilElegido:e.perfil;
        {
            std::lock_guard<std::mutex>g(e.mutex);
            e.cola.push_back([perfil,accion=std::move(accion)]{
                try{
                    Cliente cliente(perfil,&e.cancelar);accion(cliente);publicarUI([]{
                        e.ocupado=false;estado("Operación terminada · versión C++ experimental");
                    } );
                } catch(const std::exception&ex){
                    auto s=std::string(ex.what());publicarUI([s]{
                        e.ocupado=false;e.activo=false;registrar("NO SE HA COMPLETADO LA ACCIÓN\r\n"+s);estado("Acción no completada");if(!e.cerrando)error(s);
                    } );
                }
            } );
        }
        e.condicion.notify_one();
    }
    std::string elegirArchivo(bool guardar,const wchar_t*filtro=L"Todos los archivos\0*.*\0",const std::wstring&nombre=L""){
        std::array<wchar_t,32768>b{
        } ;
        if(nombre.size()<b.size())std::copy(nombre.begin(),nombre.end(),b.begin());
        OPENFILENAMEW o{
        } ;
        o.lStructSize=sizeof(o);
        o.hwndOwner=e.ventana;
        o.lpstrFile=b.data();
        o.nMaxFile=DWORD(b.size());
        o.lpstrFilter=filtro;
        o.Flags=OFN_EXPLORER|OFN_NOCHANGEDIR|(guardar?OFN_OVERWRITEPROMPT:OFN_FILEMUSTEXIST);
        if((guardar?GetSaveFileNameW(&o):GetOpenFileNameW(&o)))return estrecho(b.data());
        return {
        } ;
    }
    std::string elegirCarpeta(){
        BROWSEINFOW b{
        } ;
        b.hwndOwner=e.ventana;
        b.lpszTitle=L"Selecciona la carpeta que deseas subir";
        b.ulFlags=BIF_RETURNONLYFSDIRS|BIF_NEWDIALOGSTYLE;
        auto pid=SHBrowseForFolderW(&b);
        if(!pid)return {
        } ;
        std::array<wchar_t,32768>ruta{
        } ;
        bool ok=SHGetPathFromIDListW(pid,ruta.data())!=FALSE;
        CoTaskMemFree(pid);
        return ok?estrecho(ruta.data()):std::string{
        } ;
    }
    struct Pregunta {
        std::wstring resultado;
        bool terminada=false,aceptada=false;
        HWND campo=nullptr;
    } ;
    LRESULT CALLBACK procedimientoPregunta(HWND h,UINT m,WPARAM w,LPARAM l){
        auto p=reinterpret_cast<Pregunta*>(GetWindowLongPtrW(h,GWLP_USERDATA));
        if(m==WM_NCCREATE){
            p=reinterpret_cast<Pregunta*>(reinterpret_cast<CREATESTRUCTW*>(l)->lpCreateParams);
            SetWindowLongPtrW(h,GWLP_USERDATA,reinterpret_cast<LONG_PTR>(p));
        }
        if(m==WM_COMMAND&&p){
            if(LOWORD(w)==IDOK){
                p->resultado=texto(p->campo);
                p->aceptada=true;
                p->terminada=true;
                DestroyWindow(h);
                return 0;
            }
            if(LOWORD(w)==IDCANCEL){
                p->terminada=true;
                DestroyWindow(h);
                return 0;
            }
        }
        if(m==WM_CLOSE&&p){
            p->terminada=true;
            DestroyWindow(h);
            return 0;
        }
        return DefWindowProcW(h,m,w,l);
    }
    std::string preguntar(const std::wstring&titulo,const std::wstring&inicial=L""){
        Pregunta p;
        WNDCLASSW c{
        } ;
        c.lpfnWndProc=procedimientoPregunta;
        c.hInstance=GetModuleHandleW(nullptr);
        c.lpszClassName=L"PBRemotoPreguntaCPP";
        c.hbrBackground=reinterpret_cast<HBRUSH>(COLOR_BTNFACE+1);
        RegisterClassW(&c);
        HWND h=CreateWindowExW(WS_EX_DLGMODALFRAME,c.lpszClassName,titulo.c_str(),WS_CAPTION|WS_SYSMENU, CW_USEDEFAULT,CW_USEDEFAULT,520,155,e.ventana,nullptr,c.hInstance,&p);
        if(!h)throw Error("No se pudo crear pregunta");
        p.campo=CreateWindowExW(WS_EX_CLIENTEDGE,L"EDIT",inicial.c_str(),WS_CHILD|WS_VISIBLE|ES_AUTOHSCROLL,15,15,475,28,h,reinterpret_cast<HMENU>(100),c.hInstance,nullptr);
        CreateWindowW(L"BUTTON",L"Aceptar",WS_CHILD|WS_VISIBLE|BS_DEFPUSHBUTTON,285,58,98,30,h,reinterpret_cast<HMENU>(IDOK),c.hInstance,nullptr);
        CreateWindowW(L"BUTTON",L"Cancelar",WS_CHILD|WS_VISIBLE,392,58,98,30,h,reinterpret_cast<HMENU>(IDCANCEL),c.hInstance,nullptr);
        EnableWindow(e.ventana,FALSE);
        ShowWindow(h,SW_SHOW);
        SetFocus(p.campo);
        MSG msg{
        } ;
        while(!p.terminada&&GetMessageW(&msg,nullptr,0,0)>0){
            if(!IsDialogMessageW(h,&msg)){
                TranslateMessage(&msg);
                DispatchMessageW(&msg);
            }
        }
        EnableWindow(e.ventana,TRUE);
        SetForegroundWindow(e.ventana);
        return p.aceptada?estrecho(p.resultado):std::string{
        } ;
    }
    std::wstring fecha(std::int64_t segundos,bool disponible){
        if(!disponible)return L"—";
        if(segundos< -11644473600LL||segundos>253402300799LL)return L"Fuera de rango";
        ULARGE_INTEGER t{
        } ;
        t.QuadPart=static_cast<ULONGLONG>(segundos+11644473600LL)*10000000ULL;
        FILETIME utc{
            t.LowPart,t.HighPart
        } ;
        SYSTEMTIME universal{
        } ,s{
        } ;
        DYNAMIC_TIME_ZONE_INFORMATION zona{
        } ;
        if(!FileTimeToSystemTime(&utc,&universal)||GetDynamicTimeZoneInformation(&zona)==TIME_ZONE_ID_INVALID||!SystemTimeToTzSpecificLocalTimeEx(&zona,&universal,&s))return L"No disponible";
        wchar_t b[64];
        swprintf_s(b,L"%02u/%02u/%04u %02u:%02u:%02u",s.wDay,s.wMonth,s.wYear,s.wHour,s.wMinute,s.wSecond);
        return b;
    }
    void ponerFila(HWND lista,int indice,const Fila&f){
        auto n=ancho(f.nombre);
        LVITEMW item{
        } ;
        item.mask=LVIF_TEXT;
        item.iItem=indice;
        item.pszText=n.data();
        ListView_InsertItem(lista,&item);
        auto tipo=ancho(f.tipo);
        ListView_SetItemText(lista,indice,1,tipo.data());
        auto tam=f.tipo=="carpeta"?std::wstring{
        }
        :std::to_wstring(f.tam);
        ListView_SetItemText(lista,indice,2,tam.data());
        auto mod=fecha(f.modificado,f.tieneModificado),cre=fecha(f.creado,f.tieneCreado);
        ListView_SetItemText(lista,indice,3,mod.data());
        ListView_SetItemText(lista,indice,4,cre.data());
    }
    void mostrarFilas(){
        ListView_DeleteAllItems(e.remoto);
        std::stable_sort(e.filas.begin(),e.filas.end(),[](const Fila&a,const Fila&b){
            if((a.tipo=="carpeta")!=(b.tipo=="carpeta"))return a.tipo=="carpeta";int comparacion=0;if(e.ordenColumna==2)comparacion=a.tam<b.tam?-1:a.tam>b.tam?1:0;else if(e.ordenColumna==3||e.ordenColumna==4){
                bool x=e.ordenColumna==3?a.tieneModificado:a.tieneCreado,y=e.ordenColumna==3?b.tieneModificado:b.tieneCreado;if(x!=y)return x;auto va=e.ordenColumna==3?a.modificado:a.creado,vb=e.ordenColumna==3?b.modificado:b.creado;comparacion=va<vb?-1:va>vb?1:0;
            } else{
                auto x=ancho(e.ordenColumna==1?a.tipo:a.nombre),y=ancho(e.ordenColumna==1?b.tipo:b.nombre);comparacion=CompareStringOrdinal(x.c_str(),-1,y.c_str(),-1,TRUE)-CSTR_EQUAL;
            }
            return e.descendente?comparacion>0:comparacion<0;
        } );
        for(std::size_t i=0;i<e.filas.size();++i)ponerFila(e.remoto,int(i),e.filas[i]);
        SetWindowTextW(e.ruta,ancho((e.zona?"/root/Zona_De_Trabajo/":"/srv/pbremote/proyectos/"+e.proyecto+"/")+e.carpeta).c_str());
        EnableWindow(GetDlgItem(e.ventana,Siguiente),e.zona&&e.siguiente>=0);
    }
    void actualizarLocal(){
        try{
            e.locales.clear();
            ListView_DeleteAllItems(e.local);
            if(e.carpetaLocal.empty()){
                std::array<wchar_t,32768>b{
                } ;
                DWORD n=GetEnvironmentVariableW(L"USERPROFILE",b.data(),DWORD(b.size()));
                e.carpetaLocal=n&&n<b.size()?estrecho(b.data()):fs::current_path().u8string();
            }
            auto ruta=caminoLocal(e.carpetaLocal);
            if(ruta.has_parent_path()&&ruta!=ruta.root_path())e.locales.push_back({
                "..","carpeta",ruta.parent_path().u8string()
            } );
            for(auto&item:fs::directory_iterator(ruta)){
                auto s=item.symlink_status();
                Fila f;
                f.nombre=item.path().filename().u8string();
                f.ruta=item.path().u8string();
                f.tipo=fs::is_symlink(s)?"enlace":fs::is_directory(s)?"carpeta":fs::is_regular_file(s)?"archivo":"especial";
                if(f.tipo=="archivo")f.tam=std::int64_t(item.file_size());
                WIN32_FILE_ATTRIBUTE_DATA datos{
                } ;
                if(GetFileAttributesExW(item.path().c_str(),GetFileExInfoStandard,&datos)){
                    ULARGE_INTEGER t{
                    } ;
                    t.LowPart=datos.ftLastWriteTime.dwLowDateTime;
                    t.HighPart=datos.ftLastWriteTime.dwHighDateTime;
                    f.modificado=std::int64_t(t.QuadPart/10000000ULL)-11644473600LL;
                    f.tieneModificado=true;
                    t.LowPart=datos.ftCreationTime.dwLowDateTime;
                    t.HighPart=datos.ftCreationTime.dwHighDateTime;
                    f.creado=std::int64_t(t.QuadPart/10000000ULL)-11644473600LL;
                    f.tieneCreado=true;
                }
                e.locales.push_back(f);
            }
            std::stable_sort(e.locales.begin(),e.locales.end(),[](auto&a,auto&b){
                if(a.nombre=="..")return true;if(b.nombre=="..")return false;if((a.tipo=="carpeta")!=(b.tipo=="carpeta"))return a.tipo=="carpeta";return ancho(a.nombre)<ancho(b.nombre);
            } );
            for(std::size_t i=0;i<e.locales.size();++i)ponerFila(e.local,int(i),e.locales[i]);
            SetWindowTextW(e.rutaLocal,ancho(e.carpetaLocal).c_str());
        } catch(const std::exception&ex){
            error(ex.what());
        }
    }
    void refrescar(bool siguiente=false){
        auto p=e.proyecto,carpeta=e.carpeta;
        bool zona=e.zona;
        auto desde=siguiente?e.siguiente:0;
        auto version=siguiente?e.versionZona:std::string{
        } ;
        if(!zona&&p.empty()){
            estado("Selecciona o crea un proyecto.");
            return;
        }
        asincrono("Leyendo archivos remotos…",[p,carpeta,zona,desde,version](Cliente&c){
            auto r=zona?c.zona(carpeta,desde,version):c.proyecto("listar",p);std::vector<Fila>filas;for(auto&item:r.at("entradas").elementos()){
                auto ruta=item.at("ruta").cadena(),nombreFila=ruta;if(!zona){
                    auto prefijo=carpeta.empty()?"":carpeta+"/";if(ruta.rfind(prefijo,0)!=0)continue;nombreFila=ruta.substr(prefijo.size());if(nombreFila.find('/')!=std::string::npos)continue;
                }
                Fila f;f.nombre=nombreFila;f.ruta=zona?(carpeta.empty()?ruta:carpeta+"/"+ruta):ruta;f.tipo=item.at("tipo").cadena();f.tam=item.at("tam").entero();f.tieneModificado=item.contiene("modificado");f.tieneCreado=item.contiene("creado");f.modificado=item.numero("modificado");f.creado=item.numero("creado");filas.push_back(f);
            }
            publicarUI([filas=std::move(filas),r,zona]{
                e.filas=filas;e.siguiente=zona?r.numero("siguiente",-1):-1;e.versionZona=zona?r.texto("version"):"";mostrarFilas();
            } );
        } );
    }
    void cargarProyectos(){
        asincrono("Conectando y consultando el estado…",[](Cliente&c){
            auto estadoRemoto=c.llamar(pedido("estado"));auto lista=c.llamar(pedido("proyectos"));publicarUI([lista,estadoRemoto]{
                SendMessageW(e.proyectos,CB_RESETCONTENT,0,0);for(auto&item:lista.at("entradas").elementos()){
                    auto n=ancho(item.at("ruta").cadena());SendMessageW(e.proyectos,CB_ADDSTRING,0,reinterpret_cast<LPARAM>(n.c_str()));
                }
                if(SendMessageW(e.proyectos,CB_GETCOUNT,0,0)>0){
                    SendMessageW(e.proyectos,CB_SETCURSEL,0,0);e.proyecto=estrecho(texto(e.proyectos));
                }
                registrar(serializar(estadoRemoto));
            } );
        } );
    }
    Fila seleccion(){
        int i=ListView_GetNextItem(e.remoto,-1,LVNI_SELECTED);
        if(i<0||std::size_t(i)>=e.filas.size())throw Error("Selecciona un archivo o carpeta.");
        return e.filas[std::size_t(i)];
    }
    std::string contenidoVisible(const Bytes&b,bool&editable){
        std::string s(b.begin(),b.end());
        editable=true;
        try{
            puntos(s);
            for(auto c:puntos(s))if(c<32&&c!='\n'&&c!='\r'&&c!='\t')editable=false;
        } catch(...){
            editable=false;
        }
        if(editable)return s;
        std::ostringstream o;
        o<<"Vista hexadecimal (archivo binario). Descarga el archivo para abrirlo con su aplicación.\r\n\r\n";
        for(std::size_t i=0;i<b.size()&&i<65536;i+=16){
            o<<std::hex<<std::setw(8)<<std::setfill('0')<<i<<"  ";
            for(std::size_t k=i;k<std::min(i+16,b.size());++k)o<<std::setw(2)<<unsigned(b[k])<<' ';
            o<<"\r\n";
        }
        return o.str();
    }
    struct Documento{
        HWND edit=nullptr;
        PerfilConexion perfil;
        std::string proyecto,ruta,anterior;
        bool editable=false,crlf=false,propietarioVentana=false;
        std::uint64_t serial=0;
    } ;
    LRESULT CALLBACK procedimientoEditor(HWND h,UINT m,WPARAM w,LPARAM l){
        try{
            auto d=reinterpret_cast<Documento*>(GetWindowLongPtrW(h,GWLP_USERDATA));
            if(m==WM_NCCREATE){
                d=reinterpret_cast<Documento*>(reinterpret_cast<CREATESTRUCTW*>(l)->lpCreateParams);
                SetWindowLongPtrW(h,GWLP_USERDATA,reinterpret_cast<LONG_PTR>(d));
            }
            if(m==WM_SIZE&&d&&d->edit){
                MoveWindow(d->edit,10,10,LOWORD(l)-20,HIWORD(l)-65,TRUE);
                MoveWindow(GetDlgItem(h,1),10,HIWORD(l)-45,180,30,TRUE);
                return 0;
            }
            if(m==WM_COMMAND&&LOWORD(w)==1&&d&&d->editable){
                auto entrada=estrecho(texto(d->edit));
                std::string s;
                for(std::size_t i=0;i<entrada.size();++i){
                    if(entrada[i]=='\r'&&i+1<entrada.size()&&entrada[i+1]=='\n')continue;
                    if(entrada[i]=='\n'&&d->crlf)s+='\r';
                    s+=entrada[i];
                }
                auto ruta=d->ruta,p=d->proyecto,anterior=d->anterior;
                auto serial=d->serial;
                Bytes b(s.begin(),s.end());
                if(b.size()>maxArchivo){
                    error("Texto demasiado grande");
                    return 0;
                }
                asincrono("Guardando texto con comprobación de revisión…",[p,ruta,anterior,b,h,serial](Cliente&c){
                    c.subir(p,ruta,b,anterior);publicarUI([h,hash=huella(b),serial]{
                        if(IsWindow(h)){
                            auto doc=reinterpret_cast<Documento*>(GetWindowLongPtrW(h,GWLP_USERDATA));if(doc&&doc->serial==serial)doc->anterior=hash;
                        }
                        registrar("Archivo guardado y verificado.");
                    } );
                } ,d->perfil);
                return 0;
            }
            if(m==WM_NCDESTROY){
                SetWindowLongPtrW(h,GWLP_USERDATA,0);
                if(d&&d->propietarioVentana)delete d;
            }
            return DefWindowProcW(h,m,w,l);
        } catch(const std::exception&ex){
            error(ex.what());
            return 0;
        }
    }
    void abrirEditor(const std::string&r,const Bytes&b,const std::string&p,bool zona,bool parcial){
        bool esTexto=false;
        auto contenido=contenidoVisible(b,esTexto);
        auto d=new Documento;
        static std::uint64_t contadorDocumento=0;
        d->serial=++contadorDocumento;
        d->perfil=e.perfil;
        d->proyecto=p;
        d->ruta=r;
        d->anterior=huella(b);
        d->crlf=contenido.find("\r\n")!=std::string::npos;
        std::string visible;
        for(std::size_t i=0;i<contenido.size();++i){
            if(contenido[i]=='\r'&&i+1<contenido.size()&&contenido[i+1]=='\n')continue;
            if(contenido[i]=='\n')visible+='\r';
            visible+=contenido[i];
        }
        contenido=visible;
        d->editable=!zona&&esTexto&&!parcial;
        WNDCLASSW c{
        } ;
        c.lpfnWndProc=procedimientoEditor;
        c.hInstance=GetModuleHandleW(nullptr);
        c.lpszClassName=L"PBRemotoEditorCPP";
        c.hCursor=LoadCursorW(nullptr,IDC_IBEAM);
        c.hbrBackground=reinterpret_cast<HBRUSH>(COLOR_WINDOW+1);
        RegisterClassW(&c);
        auto titulo=ancho(r+(d->editable?" · Editor remoto":" · Solo lectura")+(parcial?" · Vista parcial":""));
        HWND h=CreateWindowW(c.lpszClassName,titulo.c_str(),WS_OVERLAPPEDWINDOW,CW_USEDEFAULT,CW_USEDEFAULT,1000,700,e.ventana,nullptr,c.hInstance,d);
        if(!h){
            delete d;
            throw Error("No se pudo abrir editor");
        }
        d->propietarioVentana=true;
        d->edit=CreateWindowExW(WS_EX_CLIENTEDGE,L"EDIT",ancho(contenido).c_str(),WS_CHILD|WS_VISIBLE|WS_VSCROLL|WS_HSCROLL|ES_MULTILINE|ES_AUTOVSCROLL|ES_AUTOHSCROLL|(d->editable?0:ES_READONLY),10,10,960,590,h,nullptr,c.hInstance,nullptr);
        if(!d->edit){
            DestroyWindow(h);
            throw Error("No se pudo crear el control de texto");
        }
        SendMessageW(d->edit,EM_SETLIMITTEXT,1024*1024,0);
        SendMessageW(d->edit,WM_SETFONT,reinterpret_cast<WPARAM>(GetStockObject(ANSI_FIXED_FONT)),TRUE);
        auto guardar=CreateWindowW(L"BUTTON",L"Guardar en el VPS",WS_CHILD|WS_VISIBLE,10,610,180,30,h,reinterpret_cast<HMENU>(1),c.hInstance,nullptr);
        EnableWindow(guardar,d->editable);
        ShowWindow(h,SW_SHOW);
    }
    void verSeleccion(){
        auto f=seleccion();
        if(f.tipo=="carpeta"){
            e.carpeta=f.ruta;
            refrescar();
            return;
        }
        if(f.tipo!="archivo")throw Error("Los enlaces y archivos especiales se muestran sin seguirlos.");
        auto p=e.proyecto;
        bool zona=e.zona;
        asincrono("Leyendo contenido…",[f,p,zona](Cliente&c){
            Bytes b;bool parcial=false;if(zona){
                auto j=c.leerZona(f.ruta,0,262144);b=decodificar64(j.at("datos").cadena(),262144);parcial=!j.at("fin").booleano();
            } else{
                b=c.descargar(p,f.ruta);if(b.size()>1024*1024)throw Error("Para archivos mayores de 1 MiB utiliza Descargar.");
            }
            publicarUI([f,p,zona,b=std::move(b),parcial]{
                abrirEditor(f.ruta,b,p,zona,parcial);
            } );
        } );
    }
    HBITMAP decodificarPNG(const Bytes&b){
        IWICImagingFactory*f=nullptr;
        IStream*s=nullptr;
        IWICBitmapDecoder*d=nullptr;
        IWICBitmapFrameDecode*frame=nullptr;
        IWICFormatConverter*convertidor=nullptr;
        HBITMAP imagen=nullptr;
        auto limpiar=[&]{
            if(convertidor)convertidor->Release();
            if(frame)frame->Release();
            if(d)d->Release();
            if(s)s->Release();
            if(f)f->Release();
        } ;
        try{
            auto memoria=GlobalAlloc(GMEM_MOVEABLE,b.size());
            if(!memoria)throw Error("Sin memoria para captura");
            auto datos=GlobalLock(memoria);
            if(!datos){
                GlobalFree(memoria);
                throw Error("No se pudo leer captura");
            }
            std::memcpy(datos,b.data(),b.size());
            GlobalUnlock(memoria);
            if(FAILED(CreateStreamOnHGlobal(memoria,TRUE,&s))){
                GlobalFree(memoria);
                throw Error("No se pudo abrir PNG");
            }
            if(FAILED(CoCreateInstance(CLSID_WICImagingFactory,nullptr,CLSCTX_INPROC_SERVER,IID_PPV_ARGS(&f)))||FAILED(f->CreateDecoderFromStream(s,nullptr,WICDecodeMetadataCacheOnLoad,&d))||FAILED(d->GetFrame(0,&frame))||FAILED(f->CreateFormatConverter(&convertidor))||FAILED(convertidor->Initialize(frame,GUID_WICPixelFormat32bppBGRA,WICBitmapDitherTypeNone,nullptr,0,WICBitmapPaletteTypeCustom)))throw Error("PNG no disponible");
            UINT anchoImagen=0,alto=0;
            if(FAILED(convertidor->GetSize(&anchoImagen,&alto))||anchoImagen!=800||alto!=600)throw Error("Dimensiones de captura no validas");
            BITMAPINFO info{
            } ;
            info.bmiHeader.biSize=sizeof(BITMAPINFOHEADER);
            info.bmiHeader.biWidth=800;
            info.bmiHeader.biHeight=-600;
            info.bmiHeader.biPlanes=1;
            info.bmiHeader.biBitCount=32;
            info.bmiHeader.biCompression=BI_RGB;
            void*pixeles=nullptr;
            auto dc=GetDC(e.ventana);
            imagen=CreateDIBSection(dc,&info,DIB_RGB_COLORS,&pixeles,nullptr,0);
            ReleaseDC(e.ventana,dc);
            if(!imagen||FAILED(convertidor->CopyPixels(nullptr,3200,800*600*4,static_cast<BYTE*>(pixeles))))throw Error("No se pudo decodificar captura");
            limpiar();
            return imagen;
        } catch(...){
            if(imagen)DeleteObject(imagen);
            limpiar();
            throw;
        }
    }
    void enviarEvento(const std::string&tipo,const std::string&tecla,int x=0,int y=0);
    LRESULT CALLBACK procedimientoVisor(HWND h,UINT m,WPARAM w,LPARAM l){
        if(m==WM_PAINT){
            PAINTSTRUCT p{
            } ;
            auto dc=BeginPaint(h,&p);
            RECT r{
            } ;
            GetClientRect(h,&r);
            FillRect(dc,&r,reinterpret_cast<HBRUSH>(COLOR_WINDOW+1));
            if(e.imagen){
                auto memoria=CreateCompatibleDC(dc);
                auto anterior=SelectObject(memoria,e.imagen);
                SetStretchBltMode(dc,HALFTONE);
                StretchBlt(dc,0,0,r.right,r.bottom,memoria,0,0,800,600,SRCCOPY);
                SelectObject(memoria,anterior);
                DeleteDC(memoria);
            }
            EndPaint(h,&p);
            return 0;
        }
        if(m==WM_LBUTTONDOWN||m==WM_RBUTTONDOWN){
            RECT r{
            } ;
            GetClientRect(h,&r);
            int x=static_cast<short>(LOWORD(l)),y=static_cast<short>(HIWORD(l));
            if(r.right&&r.bottom)enviarEvento(m==WM_LBUTTONDOWN?"izquierdo":"derecho","",std::clamp(x*800/int(r.right),0,799),std::clamp(y*600/int(r.bottom),0,599));
            SetFocus(h);
            return 0;
        }
        if(m==WM_KEYDOWN){
            static const std::map<WPARAM,std::string>teclas{
                {
                    VK_RETURN,"Return"
                } ,{
                    VK_TAB,"Tab"
                } ,{
                    VK_BACK,"BackSpace"
                } ,{
                    VK_DELETE,"Delete"
                } ,{
                    VK_ESCAPE,"Escape"
                } ,{
                    VK_LEFT,"Left"
                } ,{
                    VK_RIGHT,"Right"
                } ,{
                    VK_UP,"Up"
                } ,{
                    VK_DOWN,"Down"
                } ,{
                    VK_HOME,"Home"
                } ,{
                    VK_END,"End"
                }
            } ;
            auto i=teclas.find(w);
            if(i!=teclas.end())enviarEvento("tecla",i->second);
            return 0;
        }
        if(m==WM_CHAR&&w>=32&&w<=126){
            enviarEvento("tecla",std::string(1,char(w)));
            return 0;
        }
        if(m==WM_CLOSE){
            ShowWindow(h,SW_HIDE);
            return 0;
        }
        return DefWindowProcW(h,m,w,l);
    }
    void recibirCaptura(const Json&r){
        auto tam=r.at("tam").entero();
        if(tam<0||tam>2*1024*1024)throw Error("Captura excesiva");
        auto b=decodificar64(r.at("datos").cadena(),2*1024*1024);
        if(std::int64_t(b.size())!=tam||huella(b)!=r.at("sha256").cadena())throw Error("Captura no verificada");
        e.sesion=r.at("sesion").cadena();
        e.activo=r.at("activo").booleano();
        e.modo=r.texto("modo","gui");
        if(e.modo=="consola"){
            std::string s(b.begin(),b.end());
            SetWindowTextW(e.registro,ancho(textoVisible(s)).c_str());
        } else{
            auto imagen=decodificarPNG(b);
            if(e.imagen)DeleteObject(e.imagen);
            e.imagen=imagen;
            if(!e.visor){
                WNDCLASSW c{
                } ;
                c.lpfnWndProc=procedimientoVisor;
                c.hInstance=GetModuleHandleW(nullptr);
                c.lpszClassName=L"PBRemotoVisorCPP";
                c.hCursor=LoadCursorW(nullptr,IDC_ARROW);
                RegisterClassW(&c);
                e.visor=CreateWindowW(c.lpszClassName,L"Prueba gráfica Linux · C++ experimental",WS_OVERLAPPEDWINDOW,CW_USEDEFAULT,CW_USEDEFAULT,830,660,e.ventana,nullptr,c.hInstance,nullptr);
            }
            ShowWindow(e.visor,SW_SHOW);
            InvalidateRect(e.visor,nullptr,FALSE);
        }
        if(!e.activo)registrar("PRUEBA FINALIZADA · retorno "+std::to_string(r.at("codigo").entero())+"\r\nEl resultado funcional debe comprobarse durante la prueba.");
    }
    void enviarEvento(const std::string&tipo,const std::string&tecla,int x,int y){
        if(e.sesion.empty()||!e.activo||e.ocupado)return;
        auto sesion=e.sesion,p=e.proyectoSesion;
        asincrono("Enviando entrada…",[sesion,p,tipo,tecla,x,y](Cliente&c){
            auto j=pedido("gui_evento");j["proyecto"]=p;j["sesion"]=sesion;j["tipo"]=tipo;j["tecla"]=tecla;j["x"]=x;j["y"]=y;auto r=c.llamar(j);publicarUI([r]{
                recibirCaptura(r);
            } );
        } );
    }
    void compilarAccion(int accion){
        bool hilos=SendMessageW(GetDlgItem(e.ventana,Hilos),BM_GETCHECK,0,0)==BST_CHECKED,optimizar=SendMessageW(GetDlgItem(e.ventana,Optimizar),BM_GETCHECK,0,0)==BST_CHECKED;
        if(e.zona)throw Error("Selecciona un proyecto para compilar.");
        auto f=seleccion();
        if(f.tipo!="archivo"||minusculas(fs::path(f.ruta).extension().u8string())!=".pb")throw Error("Selecciona el archivo principal .pb.");
        auto p=e.proyecto;
        auto motor=SendMessageW(e.motor,CB_GETCURSEL,0,0)==1?"asm":"c";
        std::string formato="consola";
        switch(SendMessageW(e.formato,CB_GETCURSEL,0,0)){
            case 1:formato="gui";
            break;
            case 2:formato="so";
            break;
            case 3:formato="check";
            break;
        }
        if(accion==Sintaxis)formato="check";
        if(accion==CrearSO)formato="so";
        if((accion==Probar||accion==CrearSH)&&(formato=="so"||formato=="check"))throw Error("Para probar o crear un .sh elige Consola o Gráfico.");
        if(accion==Probar&&!e.sesion.empty())throw Error("Cierra la prueba actual antes de abrir otra.");
        std::string destino;
        if(accion==CrearSH||accion==CrearSO){
            destino=elegirArchivo(true,accion==CrearSH?L"Script Linux\0*.sh\0":L"Biblioteca Linux\0*.so\0",ancho(fs::path(f.nombre).stem().u8string()+(accion==CrearSH?".sh":".so")));
            if(destino.empty())return;
            if(existeLocal(caminoLocal(destino)))throw Error("Elige un nombre nuevo: la exportación conserva archivos existentes.");
        }
        asincrono("Compilando en Linux…",[accion,p,f,motor,formato,destino,hilos,optimizar](Cliente&c){
            auto r=c.compilar(p,f.ruta,motor,formato,accion==Probar,hilos,optimizar);if(r.numero("codigo",125)!=0)throw Error("COMPILACIÓN FALLIDA\r\n"+r.texto("registro"));publicarUI([r]{
                registrar((r.contiene("prueba")?"COMPILACIÓN CORRECTA · pendiente de ejecutar":"COMPILACIÓN CORRECTA · programa sin ejecutar")+std::string("\r\n")+r.texto("registro"));
            } );if(accion==Probar){
                auto captura=c.iniciarPrueba(p,r);publicarUI([captura,p]{
                    e.proyectoSesion=p;recibirCaptura(captura);
                } );
            } else if(accion==CrearSH||accion==CrearSO){
                auto b=c.descargar(p,r.at("ruta").cadena(),"resultado");if(accion==CrearSH)guardarLocal(destino,crearSH(b));else{
                    if(!esELF(b,true))throw Error("Biblioteca ELF no válida");guardarLocal(destino,b);
                }
                publicarUI([destino]{
                    registrar("SALIDA GUARDADA: "+destino+"\r\nGuardar no acredita ejecución.");
                } );
            }
        } );
    }
    void subirRutas(const std::vector<std::string>&rutas){
        if(e.zona||e.proyecto.empty())throw Error("La zona completa es de solo lectura. Selecciona un proyecto para subir.");
        auto p=e.proyecto,carpeta=e.carpeta;
        asincrono("Subiendo archivos y carpetas…",[rutas,p,carpeta](Cliente&c){
            for(auto&r:rutas)c.subirArbol(p,r,carpeta);publicarUI([]{
                registrar("Subida terminada. Pulsa Actualizar para consultar el resultado.");
            } );
        } );
    }
    LRESULT CALLBACK subclaseLista(HWND h,UINT m,WPARAM w,LPARAM l,UINT_PTR,DWORD_PTR){
        if(m==WM_DROPFILES){
            SendMessageW(e.ventana,m,w,l);
            return 0;
        }
        return DefSubclassProc(h,m,w,l);
    }
    void columna(HWND h,int n,const wchar_t*textoCol,int tam){
        LVCOLUMNW c{
        } ;
        c.mask=LVCF_TEXT|LVCF_WIDTH;
        c.pszText=const_cast<wchar_t*>(textoCol);
        c.cx=tam;
        ListView_InsertColumn(h,n,&c);
    }
    HWND control(const wchar_t*clase,const wchar_t*titulo,DWORD estilo,int x,int y,int anchoControl,int alto,int id){
        auto h=CreateWindowExW(std::wstring(clase)==L"EDIT"||std::wstring(clase)==WC_LISTVIEWW?WS_EX_CLIENTEDGE:0,clase,titulo,WS_CHILD|WS_VISIBLE|estilo,x,y,anchoControl,alto,e.ventana,reinterpret_cast<HMENU>(INT_PTR(id)),GetModuleHandleW(nullptr),nullptr);
        SendMessageW(h,WM_SETFONT,reinterpret_cast<WPARAM>(GetStockObject(DEFAULT_GUI_FONT)),TRUE);
        return h;
    }
    void distribuir(){
        int posicion=10;
        RECT r{
        } ;
        GetClientRect(e.ventana,&r);
        int w=r.right,h=r.bottom,mitad=w/3;
        for(auto id:{
            Sintaxis,Compilar,Probar,CrearSH,CrearSO,GuardarRegistro
        } ){
            MoveWindow(GetDlgItem(e.ventana,id),posicion,h-267,135,28,TRUE);
            posicion+=142;
        }
        MoveWindow(e.local,10,190,mitad-20,std::max(100,h-470),TRUE);
        MoveWindow(e.remoto,mitad,190,w-mitad-10,std::max(100,h-470),TRUE);
        MoveWindow(e.rutaLocal,10,155,mitad-20,28,TRUE);
        MoveWindow(e.ruta,mitad,155,w-mitad-10,28,TRUE);
        MoveWindow(e.registro,10,h-225,w-20,150,TRUE);
        MoveWindow(e.entrada,10,h-65,w-350,28,TRUE);
        MoveWindow(GetDlgItem(e.ventana,EnviarEntrada),w-330,h-65,150,28,TRUE);
        MoveWindow(GetDlgItem(e.ventana,CerrarPrueba),w-170,h-65,160,28,TRUE);
        MoveWindow(e.estado,10,h-30,w-20,22,TRUE);
    }
    void crearControles(){
        control(L"STATIC",L"Remote Studio · Traducción C++ experimental · No validada en VPS limpio ni en Windows",0,10,8,1150,22,0);
        int x=10;
        auto boton=[&](const wchar_t*t,int id,int tam=125){
            control(L"BUTTON",t,BS_PUSHBUTTON,x,38,tam,29,id);
            x+=tam+7;
        } ;
        boton(L"Cargar perfil…",Perfil);
        boton(L"Conectar",Conectar,100);
        boton(L"Nuevo proyecto",NuevoProyecto,130);
        e.proyectos=control(L"COMBOBOX",L"",CBS_DROPDOWNLIST|WS_VSCROLL,x,38,190,300,Proyecto);
        x+=197;
        boton(L"Renombrar proyecto",RenombrarProyecto,160);
        boton(L"Eliminar proyecto",BorrarProyecto,150);
        boton(L"Zona completa",Zona,140);
        x=10;
        for(auto [t,id,tam]:std::vector<std::tuple<const wchar_t*,int,int>>{
            {
                L"Carpeta superior",Anterior,135
            } ,{
                L"Actualizar",Actualizar,100
            } ,{
                L"Página siguiente",Siguiente,135
            } ,{
                L"Ver / editar",Ver,110
            } ,{
                L"Descargar…",Descargar,110
            } ,{
                L"Renombrar…",Renombrar,115
            } ,{
                L"Eliminar…",Borrar,100
            } ,{
                L"Nueva carpeta…",NuevaCarpeta,140
            }
        } ){
            control(L"BUTTON",t,0,x,76,tam,28,id);
            x+=tam+7;
        }
        x=10;
        for(auto [t,id,tam]:std::vector<std::tuple<const wchar_t*,int,int>>{
            {
                L"Subir archivo…",SubirArchivo,135
            } ,{
                L"Subir carpeta…",SubirCarpeta,135
            } ,{
                L"Carpeta local…",CarpetaLocal,135
            } ,{
                L"Subir selección local",SubirSeleccion,170
            }
        } ){
            control(L"BUTTON",t,0,x,115,tam,28,id);
            x+=tam+7;
        }
        e.motor=control(L"COMBOBOX",L"",CBS_DROPDOWNLIST,x,115,75,150,Motor);
        for(auto t:{
            L"C",L"ASM"
        } )SendMessageW(e.motor,CB_ADDSTRING,0,reinterpret_cast<LPARAM>(t));
        SendMessageW(e.motor,CB_SETCURSEL,0,0);
        x+=82;
        e.formato=control(L"COMBOBOX",L"",CBS_DROPDOWNLIST,x,115,130,200,Formato);
        for(auto t:{
            L"Consola",L"Gráfico",L"Biblioteca .so",L"Sintaxis"
        } )SendMessageW(e.formato,CB_ADDSTRING,0,reinterpret_cast<LPARAM>(t));
        SendMessageW(e.formato,CB_SETCURSEL,0,0);
        x+=137;
        for(auto [t,id,tam]:std::vector<std::tuple<const wchar_t*,int,int>>{
            {
                L"Comprobar",Sintaxis,95
            } ,{
                L"Compilar",Compilar,85
            } ,{
                L"Probar",Probar,80
            } ,{
                L"Crear .sh…",CrearSH,95
            } ,{
                L"Crear .so…",CrearSO,95
            }
        } ){
            control(L"BUTTON",t,0,x,115,tam,28,id);
            x+=tam+7;
        }
        control(L"BUTTON",L"Hilos",BS_AUTOCHECKBOX,840,115,90,28,Hilos);
        control(L"BUTTON",L"Optimizar",BS_AUTOCHECKBOX,940,115,110,28,Optimizar);
        control(L"BUTTON",L"Guardar salida…",0,10,600,135,28,GuardarRegistro);
        e.rutaLocal=control(L"EDIT",L"",ES_READONLY|ES_AUTOHSCROLL,10,155,400,28,0);
        e.ruta=control(L"EDIT",L"",ES_READONLY|ES_AUTOHSCROLL,420,155,700,28,0);
        e.local=control(WC_LISTVIEWW,L"",LVS_REPORT|LVS_SHOWSELALWAYS|WS_TABSTOP,10,190,400,400,0);
        e.remoto=control(WC_LISTVIEWW,L"",LVS_REPORT|LVS_SINGLESEL|LVS_SHOWSELALWAYS|WS_TABSTOP,420,190,700,400,0);
        for(auto h:{
            e.local,e.remoto
        } ){
            ListView_SetExtendedListViewStyle(h,LVS_EX_FULLROWSELECT|LVS_EX_DOUBLEBUFFER);
            columna(h,0,L"Nombre",330);
            columna(h,1,L"Tipo",80);
            columna(h,2,L"Bytes",100);
            columna(h,3,L"Modificado · hora local",170);
            columna(h,4,L"Creado · hora local",170);
        }
        DragAcceptFiles(e.remoto,TRUE);
        SetWindowSubclass(e.remoto,subclaseLista,1,0);
        DragAcceptFiles(e.ventana,TRUE);
        e.registro=control(L"EDIT",L"",ES_MULTILINE|ES_READONLY|ES_AUTOVSCROLL|ES_AUTOHSCROLL|WS_VSCROLL|WS_HSCROLL,10,620,1100,150,0);
        SendMessageW(e.registro,EM_SETLIMITTEXT,2*1024*1024,0);
        e.entrada=control(L"EDIT",L"",ES_AUTOHSCROLL,10,780,700,28,0);
        control(L"BUTTON",L"Enviar a consola",0,720,780,150,28,EnviarEntrada);
        control(L"BUTTON",L"Cerrar prueba",0,880,780,160,28,CerrarPrueba);
        e.estado=control(L"STATIC",L"Carga un perfil SSH existente. La clave privada permanece en tu equipo.",0,10,820,1100,22,0);
        distribuir();
        actualizarLocal();
    }
    void comando(int id){
        switch(id){
            case Configurar:{
                if(!e.sesion.empty())throw Error("Cierra la prueba antes de cambiar conexión.");
                auto ip=preguntar(L"IPv4 del VPS",e.tienePerfil?ancho(e.perfil.ip):L"10.8.0.1");
                if(ip.empty())break;
                auto puerto=preguntar(L"Puerto SSH",L"22");
                if(puerto.empty())break;
                if(puerto.find_first_not_of("0123456789")!=std::string::npos||puerto.size()>5)throw Error("Puerto no válido");
                auto clave=elegirArchivo(false,L"Clave privada SSH\0*.*\0");
                if(clave.empty())break;
                auto hosts=elegirArchivo(false,L"known_hosts verificado\0*.*\0");
                if(hosts.empty())break;
                PerfilConexion perfil{
                    ip,clave,hosts,std::stoi(puerto)
                } ;
                validarPerfil(perfil);
                auto destino=elegirArchivo(true,L"Perfil JSON\0*.json\0",L"conexion.json");
                if(destino.empty())break;
                guardarLocal(destino,serializar(objeto({
                    {
                        "ip",perfil.ip
                    } ,{
                        "puerto",perfil.puerto
                    } ,{
                        "clave",perfil.clave
                    } ,{
                        "hosts",perfil.hosts
                    }
                } )),true);
                e.perfil=perfil;
                e.tienePerfil=true;
                e.proyecto.clear();
                e.carpeta.clear();
                e.filas.clear();
                e.zona=false;
                SendMessageW(e.proyectos,CB_RESETCONTENT,0,0);
                mostrarFilas();
                estado("Perfil creado; la clave privada no se copia al perfil.");
                break;
            }
            case Perfil:{
                if(MessageBoxW(e.ventana,L"¿Quieres crear un perfil nuevo?\nElige No para cargar uno existente.",L"Perfil SSH",MB_YESNO|MB_ICONQUESTION)==IDYES){
                    comando(Configurar);
                    break;
                }
                auto ruta=elegirArchivo(false,L"Perfil de conexión\0*.json\0Todos\0*.*\0");
                if(ruta.empty())break;
                if(e.ocupado||!e.sesion.empty())throw Error("Termina la operación y cierra la prueba antes de cambiar conexión.");
                e.perfil=cargarPerfil(ruta);
                e.tienePerfil=true;
                e.proyecto.clear();
                e.carpeta.clear();
                e.filas.clear();
                e.zona=false;
                SendMessageW(e.proyectos,CB_RESETCONTENT,0,0);
                mostrarFilas();
                estado("Perfil cargado · verificación estricta de clave del servidor activada");
                break;
            }
            case Conectar:cargarProyectos();
            break;
            case NuevoProyecto:{
                auto n=preguntar(L"Nombre del proyecto");
                if(n.empty())break;
                if(!nombre(n))throw Error("Nombre de proyecto no válido");
                asincrono("Creando proyecto…",[n](Cliente&c){
                    c.proyecto("crear",n);publicarUI([n]{
                        auto t=ancho(n);auto i=SendMessageW(e.proyectos,CB_ADDSTRING,0,reinterpret_cast<LPARAM>(t.c_str()));SendMessageW(e.proyectos,CB_SETCURSEL,i,0);e.proyecto=n;e.zona=false;e.carpeta.clear();
                    } );
                } );
                break;
            }
            case Zona:e.zona=!e.zona;
            e.carpeta.clear();
            e.versionZona.clear();
            refrescar();
            break;
            case Actualizar:actualizarLocal();
            refrescar();
            break;
            case Anterior:if(!e.carpeta.empty())e.carpeta=fs::path(e.carpeta).parent_path().generic_u8string();
            refrescar();
            break;
            case Siguiente:if(e.zona&&e.siguiente>=0)refrescar(true);
            break;
            case Ver:verSeleccion();
            break;
            case SubirArchivo:{
                auto r=elegirArchivo(false);
                if(!r.empty())subirRutas({
                    r
                } );
                break;
            }
            case SubirCarpeta:{
                auto r=elegirCarpeta();
                if(!r.empty())subirRutas({
                    r
                } );
                break;
            }
            case CarpetaLocal:{
                auto r=elegirCarpeta();
                if(!r.empty()){
                    e.carpetaLocal=r;
                    actualizarLocal();
                }
                break;
            }
            case SubirSeleccion:{
                std::vector<std::string>rutas;
                int i=-1;
                while((i=ListView_GetNextItem(e.local,i,LVNI_SELECTED))>=0)if(std::size_t(i)<e.locales.size()&&e.locales[std::size_t(i)].nombre!="..")rutas.push_back(e.locales[std::size_t(i)].ruta);
                if(rutas.empty())throw Error("Selecciona archivos o carpetas locales.");
                subirRutas(rutas);
                break;
            }
            case Descargar:{
                auto f=seleccion();
                if(f.tipo!="archivo")throw Error("Selecciona un archivo regular.");
                auto destino=elegirArchivo(true,L"Todos\0*.*\0",ancho(f.nombre));
                if(destino.empty())break;
                if(existeLocal(caminoLocal(destino)))throw Error("Elige un destino nuevo.");
                auto p=e.proyecto;
                bool zona=e.zona;
                asincrono("Descargando y verificando…",[f,p,zona,destino](Cliente&c){
                    if(zona)c.descargarZona(f.ruta,destino);else guardarLocal(destino,c.descargar(p,f.ruta));publicarUI([destino]{
                        registrar("Descarga verificada: "+destino);
                    } );
                } );
                break;
            }
            case NuevaCarpeta:{
                if(e.zona)throw Error("La zona completa es de solo lectura.");
                auto n=preguntar(L"Nombre de la nueva carpeta");
                if(n.empty())break;
                if(!nombre(n))throw Error("Nombre no válido");
                auto ruta=e.carpeta.empty()?n:e.carpeta+"/"+n,p=e.proyecto;
                asincrono("Creando carpeta…",[p,ruta](Cliente&c){
                    auto j=pedido("mkdir");j["proyecto"]=p;j["ruta"]=ruta;c.llamar(j);
                } );
                break;
            }
            case Borrar:case Renombrar:case BorrarProyecto:case RenombrarProyecto:{
                if(e.zona)throw Error("La zona completa es de solo lectura.");
                bool proyectoCompleto=id==BorrarProyecto||id==RenombrarProyecto;
                bool borrarElemento=id==Borrar||id==BorrarProyecto;
                auto f=proyectoCompleto?Fila{
                    e.proyecto,"carpeta",""
                }
                :seleccion();
                auto p=e.proyecto;
                if(p.empty())throw Error("Selecciona proyecto.");
                std::string nuevo;
                if(borrarElemento){
                    if(MessageBoxW(e.ventana,ancho(std::string("Eliminar definitivamente ")+(proyectoCompleto?"el proyecto ":"")+f.nombre+" y su contenido. ¿Continuar?").c_str(),L"Confirmar eliminación",MB_YESNO|MB_ICONWARNING|MB_DEFBUTTON2)!=IDYES)break;
                } else{
                    nuevo=preguntar(L"Nombre nuevo",ancho(f.nombre));
                    if(nuevo.empty())break;
                    if(!nombre(nuevo))throw Error("Nombre no válido");
                }
                asincrono(borrarElemento?"Revisando y eliminando…":"Revisando y renombrando…",[p,f,proyectoCompleto,borrarElemento,nuevo](Cliente&c){
                    c.gestionar(borrarElemento?"borrar":"renombrar",p,f.ruta,proyectoCompleto?"proyecto":"fuente",nuevo);publicarUI([]{
                        registrar("Operación terminada. Actualiza el listado o vuelve a conectar para actualizar los proyectos.");
                    } );
                } );
                break;
            }
            case Sintaxis:case Compilar:case Probar:case CrearSH:case CrearSO:compilarAccion(id);
            break;
            case GuardarRegistro:{
                auto ruta=elegirArchivo(true,L"Texto UTF-8\0*.txt\0Todos\0*.*\0",L"salida.txt");
                if(!ruta.empty())guardarLocal(ruta,estrecho(texto(e.registro)),true);
                break;
            }
            case EnviarEntrada:if(e.modo!="consola"||e.sesion.empty())throw Error("No hay una consola de prueba abierta.");
            enviarEvento("entrada",estrecho(texto(e.entrada))+"\n");
            SetWindowTextW(e.entrada,L"");
            break;
            case CerrarPrueba:{
                if(e.sesion.empty())break;
                auto p=e.proyectoSesion,s=e.sesion;
                asincrono("Cerrando prueba…",[p,s](Cliente&c){
                    auto j=pedido("gui_cerrar");j["proyecto"]=p;j["sesion"]=s;c.llamar(j);publicarUI([]{
                        e.sesion.clear();e.activo=false;if(e.visor)ShowWindow(e.visor,SW_HIDE);registrar("Prueba cerrada.");
                    } );
                } );
                break;
            }
            default:break;
        }
    }
    LRESULT CALLBACK procedimiento(HWND h,UINT m,WPARAM w,LPARAM l){
        try{
            switch(m){
                case WM_CREATE:e.ventana=h;
                crearControles();
                SetTimer(h,1,1000,nullptr);
                return 0;
                case WM_SIZE:if(e.local)distribuir();
                return 0;
                case WM_GETMINMAXINFO:{
                    auto p=reinterpret_cast<MINMAXINFO*>(l);
                    p->ptMinTrackSize={
                        1350,760
                    } ;
                    return 0;
                }
                case WM_COMMAND:if(e.ocupado){
                    if(LOWORD(w)==Proyecto){
                        auto nombre=ancho(e.proyecto);
                        auto indice=SendMessageW(e.proyectos,CB_FINDSTRINGEXACT,WPARAM(-1),reinterpret_cast<LPARAM>(nombre.c_str()));
                        if(indice!=CB_ERR)SendMessageW(e.proyectos,CB_SETCURSEL,indice,0);
                    }
                    estado("Espera a que termine la operación en curso.");
                    return 0;
                }
                if(LOWORD(w)==Proyecto&&HIWORD(w)==CBN_SELCHANGE){
                    e.proyecto=estrecho(texto(e.proyectos));
                    e.zona=false;
                    e.carpeta.clear();
                    refrescar();
                } else if(HIWORD(w)==BN_CLICKED)comando(LOWORD(w));
                return 0;
                case WM_NOTIFY:{
                    auto n=reinterpret_cast<NMHDR*>(l);
                    if(n->hwndFrom==e.remoto&&n->code==NM_DBLCLK){
                        if(!e.ocupado)verSeleccion();
                    } else if(n->hwndFrom==e.local&&n->code==NM_DBLCLK){
                        int i=ListView_GetNextItem(e.local,-1,LVNI_SELECTED);
                        if(i>=0&&std::size_t(i)<e.locales.size()&&e.locales[std::size_t(i)].tipo=="carpeta"){
                            e.carpetaLocal=e.locales[std::size_t(i)].ruta;
                            actualizarLocal();
                        }
                    } else if(n->hwndFrom==e.remoto&&n->code==LVN_COLUMNCLICK){
                        auto p=reinterpret_cast<NMLISTVIEW*>(l);
                        if(e.ordenColumna==p->iSubItem)e.descendente=!e.descendente;
                        else{
                            e.ordenColumna=p->iSubItem;
                            e.descendente=false;
                        }
                        mostrarFilas();
                    }
                    return 0;
                }
                case WM_DROPFILES:{
                    HDROP drop=reinterpret_cast<HDROP>(w);
                    UINT n=DragQueryFileW(drop,0xffffffff,nullptr,0);
                    std::vector<std::string>rutas;
                    for(UINT i=0;i<n;++i){
                        UINT tam=DragQueryFileW(drop,i,nullptr,0);
                        std::wstring s(std::size_t(tam)+1,0);
                        DragQueryFileW(drop,i,s.data(),tam+1);
                        s.resize(tam);
                        rutas.push_back(estrecho(s));
                    }
                    DragFinish(drop);
                    subirRutas(rutas);
                    return 0;
                }
                case mensajeResultado:{
                    std::unique_ptr<std::function<void()>>f(reinterpret_cast<std::function<void()>*>(l));
                    if(!e.cerrando)(*f)();
                    return 0;
                }
                case WM_TIMER:if(!e.ocupado&&!e.sesion.empty()&&e.activo){
                    auto p=e.proyectoSesion,s=e.sesion;
                    asincrono("Consultando prueba…",[p,s](Cliente&c){
                        auto j=pedido("gui_ver");j["proyecto"]=p;j["sesion"]=s;auto r=c.llamar(j);publicarUI([r]{
                            recibirCaptura(r);
                        } );
                    } );
                }
                return 0;
                case WM_CLOSE:e.cerrando=true;
                e.cancelar=true;
                DestroyWindow(h);
                return 0;
                case WM_DESTROY:KillTimer(h,1);
                PostQuitMessage(0);
                return 0;
            }
        } catch(const std::exception&ex){
            error(ex.what());
        }
        return DefWindowProcW(h,m,w,l);
    }
}
int WINAPI wWinMain(HINSTANCE instancia,HINSTANCE,PWSTR,int mostrarVentana){
    CoInitializeEx(nullptr,COINIT_APARTMENTTHREADED);
    INITCOMMONCONTROLSEX controles{
        sizeof(controles),ICC_LISTVIEW_CLASSES|ICC_STANDARD_CLASSES
    } ;
    InitCommonControlsEx(&controles);
    e.trabajador=std::thread([]{
        while(true){
            std::function<void()>f;{
                std::unique_lock<std::mutex>g(e.mutex);e.condicion.wait(g,[]{
                    return e.cancelar.load()||!e.cola.empty();
                } );if(e.cancelar.load())break;f=std::move(e.cola.front());e.cola.pop_front();
            }
            f();
        }
    } );
    WNDCLASSW clase{
    } ;
    clase.lpfnWndProc=procedimiento;
    clase.hInstance=instancia;
    clase.hCursor=LoadCursorW(nullptr,IDC_ARROW);
    clase.hIcon=LoadIconW(nullptr,IDI_APPLICATION);
    clase.hbrBackground=reinterpret_cast<HBRUSH>(COLOR_BTNFACE+1);
    clase.lpszClassName=L"PureBasicRemoteStudioCPP";
    RegisterClassW(&clase);
    auto h=CreateWindowW(clase.lpszClassName,L"PureBasic Remote Studio · C++ experimental",WS_OVERLAPPEDWINDOW,CW_USEDEFAULT,CW_USEDEFAULT,1450,900,nullptr,nullptr,instancia,nullptr);
    if(h){
        ShowWindow(h,mostrarVentana);
        MSG m{
        } ;
        while(GetMessageW(&m,nullptr,0,0)>0){
            TranslateMessage(&m);
            DispatchMessageW(&m);
        }
    }
    e.cancelar=true;
    e.condicion.notify_all();
    if(e.trabajador.joinable())e.trabajador.join();
    MSG pendiente{
    } ;
    while(PeekMessageW(&pendiente,nullptr,mensajeResultado,mensajeResultado,PM_REMOVE))delete reinterpret_cast<std::function<void()>*>(pendiente.lParam);
    if(e.imagen)DeleteObject(e.imagen);
    CoUninitialize();
    return h?0:1;
}
#endif
