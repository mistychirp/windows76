// Windows76 Update Engine v0.1: per-user, offline, single optional component.
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <algorithm>
#include <chrono>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <map>
#include <set>
#include <sstream>
#include <stdexcept>
#include <vector>
#ifdef _WIN32
#include <windows.h>
#include <shlobj.h>
#else
#include <fcntl.h>
#include <sys/file.h>
#include <unistd.h>
#endif
#include "sha256.h"
namespace fs=std::filesystem;
namespace {
constexpr const char* baseline="win7-sp1-amd64-m2.9";
constexpr const char* dp0Pin="2751cedc1b811a79749b38d32d7358526e5c4006cfff5d38e71b762aa12982a4";
constexpr const char* editorPin="e91b387a372572d6ad2b904066471e63dbaee2be880808730346014710f47de9";
constexpr const char* providerPin="9cb26144ea2a48a0491113ffc071884c04641f8d7a14fce69e702597611c1973";
void require(bool b,const std::string& s){if(!b)throw std::runtime_error(s);}
bool pin(const std::string& s){return s.size()==64&&s.find_first_not_of("0123456789abcdef")==std::string::npos;}
std::string read(const fs::path& p,size_t limit=1024*1024){std::ifstream f(p,std::ios::binary);require(bool(f),"cannot read file");
    std::string s;char b[4096];while(f){f.read(b,sizeof b);s.append(b,static_cast<size_t>(f.gcount()));require(s.size()<=limit,"text size limit");}require(f.eof(),"read failure");return s;}
std::vector<std::string> lines(const std::string& s){require(!s.empty()&&s.back()=='\n'&&s.find('\0')==std::string::npos,"invalid text framing");
    std::vector<std::string> out;std::istringstream f(s);std::string l;while(std::getline(f,l)){if(!l.empty()&&l.back()=='\r')l.pop_back();out.push_back(l);}return out;}
std::string id(){static unsigned counter=0;std::ostringstream s;s<<std::hex<<std::chrono::high_resolution_clock::now().time_since_epoch().count()<<'-'<<++counter;return s.str();}
void safeAncestors(fs::path p){p=fs::absolute(p).lexically_normal();for(;!p.empty();){
    if(fs::exists(p)){
#ifdef _WIN32
        const DWORD a=GetFileAttributesW(p.c_str());require(a!=INVALID_FILE_ATTRIBUTES&&!(a&FILE_ATTRIBUTE_REPARSE_POINT),"reparse point forbidden");
#endif
        require(!fs::is_symlink(fs::symlink_status(p)),"symlink forbidden");}
    auto parent=p.parent_path();if(parent==p)break;p=parent;}}
void treeSafe(const fs::path& root){safeAncestors(root);require(fs::is_directory(root),"directory required");
    for(fs::recursive_directory_iterator it(root),end;it!=end;++it){safeAncestors(it->path());auto st=it->symlink_status();require(fs::is_directory(st)||fs::is_regular_file(st),"special entry forbidden");
        if(fs::is_regular_file(st))require(fs::hard_link_count(it->path())==1,"hardlinked payload forbidden");}}
void relativeSafe(const std::string& name){require(!name.empty()&&name.size()<180&&name.front()!='/'&&name.back()!='/'&&name.find('\\')==std::string::npos,"unsafe relative path");
    std::istringstream s(name);std::string c;while(std::getline(s,c,'/')){require(!c.empty()&&c!="."&&c!=".."&&c.back()!='.'&&c.back()!=' ',"unsafe path component");
        require(c.find_first_not_of("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.+-")==std::string::npos,"unsafe path characters");
        std::string u=c.substr(0,c.find('.'));std::transform(u.begin(),u.end(),u.begin(),[](unsigned char x){return char(std::toupper(x));});
        require(u!="CON"&&u!="PRN"&&u!="AUX"&&u!="NUL"&&!(u.size()==4&&(u.substr(0,3)=="COM"||u.substr(0,3)=="LPT")&&u[3]>='0'&&u[3]<='9'),"reserved filename");}}
void atomicWrite(const fs::path& dest,const std::string& s){safeAncestors(dest.parent_path());fs::path tmp=dest;tmp+=".tmp-"+id();
#ifdef _WIN32
    HANDLE h=CreateFileW(tmp.c_str(),GENERIC_WRITE,0,nullptr,CREATE_NEW,FILE_ATTRIBUTE_NORMAL,nullptr);require(h!=INVALID_HANDLE_VALUE,"create transaction file failed");
    DWORD written=0;bool ok=WriteFile(h,s.data(),static_cast<DWORD>(s.size()),&written,nullptr)&&written==s.size()&&FlushFileBuffers(h);CloseHandle(h);require(ok,"flush transaction file failed");
    require(MoveFileExW(tmp.c_str(),dest.c_str(),MOVEFILE_REPLACE_EXISTING|MOVEFILE_WRITE_THROUGH)!=0,"atomic state replacement failed");
#else
    int fd=open(tmp.c_str(),O_WRONLY|O_CREAT|O_EXCL,0600);require(fd>=0,"create transaction file failed");auto n=write(fd,s.data(),s.size());int rc=fsync(fd);close(fd);require(n==static_cast<ssize_t>(s.size())&&rc==0,"flush transaction file failed");fs::rename(tmp,dest);
    int dir=open(dest.parent_path().c_str(),O_RDONLY|O_DIRECTORY);if(dir>=0){rc=fsync(dir);close(dir);require(rc==0,"directory flush failed");}
#endif
}
class Lock {
#ifdef _WIN32
    HANDLE h;
#else
    int h;
#endif
public: explicit Lock(const fs::path& p){safeAncestors(p);
#ifdef _WIN32
    h=CreateFileW(p.c_str(),GENERIC_READ|GENERIC_WRITE,0,nullptr,OPEN_ALWAYS,FILE_ATTRIBUTE_NORMAL,nullptr);require(h!=INVALID_HANDLE_VALUE,"engine busy or lock unavailable");
#else
    h=open(p.c_str(),O_RDWR|O_CREAT,0600);require(h>=0,"lock open failure");if(flock(h,LOCK_EX|LOCK_NB)!=0){close(h);throw std::runtime_error("engine busy");}
#endif
}~Lock(){
#ifdef _WIN32
CloseHandle(h);
#else
close(h);
#endif
}};
void fault(const char* phase){
#ifdef W76_HOST_TEST
    auto p=std::getenv("W76UPDATE_FAILPOINT");if(p&&std::string(p)==phase)std::_Exit(97);
#else
    (void)phase;
#endif
}
struct Package {std::string hash,version;std::map<std::string,std::string> files;};
Package inspect(const fs::path& dir,const std::string& trusted){require(pin(trusted),"independent package manifest pin required");treeSafe(dir);
    require(hashFile(dir/"manifest.txt")==trusted,"package manifest pin mismatch");auto l=lines(read(dir/"manifest.txt"));
    require(l.size()>=8&&l[0]=="W76PKG 1"&&l[1]=="component w76dpi"&&l[2]=="version 0.1.0"&&l[3]=="arch amd64"&&l[4]==std::string("baseline ")+baseline&&l[5]=="requires dp0 0.0.0","incompatible metadata/dependency");
    Package p{trusted,"0.1.0",{}};std::set<std::string> folded;uint64_t total=0;
    for(size_t i=6;i<l.size();++i){std::istringstream s(l[i]);std::string tag,sha,size,name,extra;s>>tag>>sha>>size>>name;require(tag=="file"&&pin(sha)&&!(s>>extra)&&!name.empty(),"malformed file record");relativeSafe(name);
        require(size.size()<=10&&size.find_first_not_of("0123456789")==std::string::npos&&!size.empty(),"invalid file size");auto bytes=std::stoull(size);total+=bytes;require(bytes<=64*1024*1024&&total<=128*1024*1024,"payload limit");
        std::string lower=name;std::transform(lower.begin(),lower.end(),lower.begin(),[](unsigned char c){return char(std::tolower(c));});require(folded.insert(lower).second,"duplicate case-insensitive path");
        auto f=dir/fs::u8path(name);require(fs::is_regular_file(f)&&fs::file_size(f)==bytes&&hashFile(f)==sha,"payload size/hash mismatch");p.files.emplace(name,sha);}
    require(p.files.size()==2&&p.files.count("app/notepad++.exe")&&p.files.count("app/w76dpi.dll"),"v0.1 permits only reviewed editor/provider files");
#ifndef W76_HOST_TEST
    require(p.files.at("app/notepad++.exe")==editorPin&&p.files.at("app/w76dpi.dll")==providerPin,"unreviewed component payload");
#endif
    std::set<std::string> expected{"manifest.txt","app"};for(auto& f:p.files)expected.insert(f.first);
    for(auto& e:fs::recursive_directory_iterator(dir))require(expected.count(e.path().lexically_relative(dir).generic_u8string()),"unexpected package entry");
    return p;
}
struct State {std::string dp0="none",current="none",previous="none";};
std::string encode(const State& s){return "W76STATE 1\n"+s.dp0+"\n"+s.current+"\n"+s.previous+"\n";}
State decode(const std::string& b){auto l=lines(b);require(l.size()==4&&l[0]=="W76STATE 1","invalid state");for(size_t i=1;i<4;++i)require(l[i]=="none"||pin(l[i]),"invalid state identifier");return {l[1],l[2],l[3]};}
void baselineCheck(){
#ifdef _WIN32
    SYSTEM_INFO si{};GetNativeSystemInfo(&si);OSVERSIONINFOW os{};os.dwOSVersionInfoSize=sizeof os;
    require(GetVersionExW(&os)&&os.dwMajorVersion==6&&os.dwMinorVersion==1&&os.dwBuildNumber==7601&&si.wProcessorArchitecture==PROCESSOR_ARCHITECTURE_AMD64,"requires native Win7 SP1 AMD64");
    HKEY key=nullptr;require(RegOpenKeyExW(HKEY_LOCAL_MACHINE,L"SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Component Based Servicing\\Packages",0,KEY_READ|KEY_WOW64_64KEY,&key)==ERROR_SUCCESS,"CBS baseline unavailable");
    const std::vector<std::wstring> kbs{L"KB3020369",L"KB3125574",L"KB2670838",L"KB4490628",L"KB4474419",L"KB4536952",L"KB4534310"};std::set<std::wstring> installed;
    for(DWORD index=0;;++index){wchar_t name[512];DWORD n=512;auto rc=RegEnumKeyExW(key,index,name,&n,nullptr,nullptr,nullptr,nullptr);if(rc==ERROR_NO_MORE_ITEMS)break;if(rc!=ERROR_SUCCESS){RegCloseKey(key);throw std::runtime_error("CBS enumeration failure");}
        for(auto& kb:kbs)if(std::wstring(name).find(kb)!=std::wstring::npos){HKEY child=nullptr;if(RegOpenKeyExW(key,name,0,KEY_QUERY_VALUE,&child)==ERROR_SUCCESS){DWORD state=0,size=sizeof state,type=0;
            if(RegQueryValueExW(child,L"CurrentState",nullptr,&type,reinterpret_cast<BYTE*>(&state),&size)==ERROR_SUCCESS&&type==REG_DWORD&&state==112) { installed.insert(kb); }
            RegCloseKey(child);}}}
    RegCloseKey(key);require(installed.size()==kbs.size(),"M2.9 required CBS package state not Installed");
#endif
}
struct Engine {
    fs::path home,root,dp0;
    explicit Engine(const fs::path& h):home(h),root(h/"UpdateEngine"),dp0(h/"DeveloperPreview0"){
        safeAncestors(root);fs::create_directories(root);treeSafe(root);for(const char* d:{"revisions","staging","history","UserData"}){safeAncestors(root/d);fs::create_directories(root/d);}}
    void log(const std::string& s){std::ofstream f(root/"engine.log",std::ios::app);require(bool(f),"log open failed");f<<id()<<" "<<s<<"\n";f.flush();require(bool(f),"log write failed");}
    State state(){if(!fs::exists(root/"state.txt"))return {};return decode(read(root/"state.txt"));}
    void checkState(const State& s){if(s.dp0=="none"){require(s.current=="none"&&s.previous=="none","unadopted revision state");return;}
        // A damaged inactive revision must not prevent returning to a valid prior version.
        // The destination is validated when selected, never trusted from its pointer alone.
        if(s.current!="none")inspect(root/"revisions"/s.current,s.current);}
    void recover(){if(!fs::exists(root/"pending.txt"))return;auto l=lines(read(root/"pending.txt"));require(l.size()==8,"invalid recovery journal");
        auto join=[&](size_t i){return l[i]+"\n"+l[i+1]+"\n"+l[i+2]+"\n"+l[i+3]+"\n";};auto before=decode(join(0)),after=decode(join(4));auto now=state();
        require(encode(now)==encode(before)||encode(now)==encode(after),"state/journal conflict; manual review required");
        try { checkState(now); } catch(const std::exception&) {
            require(encode(now)==encode(after),"invalid pre-transaction state; manual review required");checkState(before);atomicWrite(root/"state.txt",encode(before));now=before;log("RECOVER invalid new revision; restored validated previous pointer");
        }
        log(encode(now)==encode(after)?"RECOVER committed pointer retained":"RECOVER uncommitted pointer retained");
        fs::rename(root/"pending.txt",root/"history"/(id()+".txt"));}
    void change(const State& next){auto old=state();checkState(next);atomicWrite(root/"pending.txt",encode(old)+encode(next));fault("after-journal");
        atomicWrite(root/"state.txt",encode(next));fault("after-commit");log("COMMIT current="+next.current+" previous="+next.previous);
        fs::rename(root/"pending.txt",root/"history"/(id()+".txt"));}
    void verifyDp0(const std::string& trusted){require(pin(trusted),"DP0 manifest pin required");
#ifndef W76_HOST_TEST
        require(trusted==dp0Pin,"unsupported DP0 baseline manifest");
#endif
        treeSafe(dp0);require(hashFile(dp0/"SHA256SUMS")==trusted,"DP0 manifest mismatch");auto l=lines(read(dp0/"SHA256SUMS"));require(l.size()<=256,"DP0 manifest limit");
        std::set<std::string> seen;for(auto& row:l){require(row.size()>66&&row.substr(64,2)=="  "&&pin(row.substr(0,64)),"invalid DP0 record");auto name=row.substr(66);relativeSafe(name);require(seen.insert(name).second,"duplicate DP0 path");require(hashFile(dp0/fs::u8path(name))==row.substr(0,64),"modified immutable DP0 file");}
        require(seen.count("DP0.json")&&seen.count("Apps/Editor/notepad++.exe"),"DP0 identity incomplete");}
    void adopt(const std::string& trusted){baselineCheck();verifyDp0(trusted);auto s=state();require(s.dp0=="none"||s.dp0==trusted,"different adoption exists");s.dp0=trusted;change(s);log("ADOPT verified DP0 0.0.0; user files retained");}
    void install(const fs::path& package,const std::string& trusted){baselineCheck();auto s=state();require(s.dp0!="none","adopt DP0 first");verifyDp0(s.dp0);auto p=inspect(package,trusted);(void)p;
        require(s.current!=trusted,"component already active");auto stage=root/"staging"/id();fs::create_directory(stage);fs::copy(package,stage,fs::copy_options::recursive);inspect(stage,trusted);fault("after-stage");
        auto dest=root/"revisions"/trusted;if(fs::exists(dest)){inspect(dest,trusted);log("REUSE verified retained revision");}else fs::rename(stage,dest);
        s.previous=s.current;s.current=trusted;change(s);}
    void rollback(){baselineCheck();auto s=state();require(s.dp0!="none"&&s.current!=s.previous,"no distinct rollback state");verifyDp0(s.dp0);std::swap(s.current,s.previous);change(s);}
    void status(){auto s=state();checkState(s);std::cout<<"engine=0.1.0\ndp0="<<(s.dp0=="none"?"unadopted":"0.0.0")<<"\ncurrent="<<s.current<<"\nprevious="<<s.previous<<"\n";
        if(s.dp0!="none")std::cout<<"python-x86=3.11.9 python-amd64=3.11.9 editor-control=8.8.8 (adopted immutable inputs)\n";
        if(s.current!="none")std::cout<<"component=w76dpi version=0.1.0 arch=amd64\n";}
    void launch(const std::string& mode){baselineCheck();require(mode=="--opt-in"||mode=="--fallback","explicit --opt-in or --fallback required");auto s=state();require(s.current!="none","optional component inactive; original DP0 remains available");
        auto package=root/"revisions"/s.current;auto p=inspect(package,s.current);auto workspace=root/"UserData"/(s.current+(mode=="--fallback"?"-fallback":"-opt-in"));
        if(!fs::exists(workspace)){auto temporary=root/"staging"/("workspace-"+id());fs::create_directory(temporary);fs::copy_file(package/"app/notepad++.exe",temporary/"notepad++.exe");if(mode=="--opt-in")fs::copy_file(package/"app/w76dpi.dll",temporary/"w76dpi.dll");
            atomicWrite(temporary/"doLocalConf.xml","");auto config=dp0/"Apps/Editor/config.xml";safeAncestors(config);if(fs::exists(config)){require(fs::is_regular_file(config)&&fs::file_size(config)<4*1024*1024,"invalid original config");fs::copy_file(config,temporary/"config.xml");}fs::rename(temporary,workspace);}
        treeSafe(workspace);require(fs::is_regular_file(workspace/"doLocalConf.xml")&&fs::file_size(workspace/"doLocalConf.xml")==0,"portable configuration marker missing/modified");require(hashFile(workspace/"notepad++.exe")==p.files.at("app/notepad++.exe"),"modified workspace executable");
        if(mode=="--opt-in")require(hashFile(workspace/"w76dpi.dll")==p.files.at("app/w76dpi.dll"),"modified workspace provider");else require(!fs::exists(workspace/"w76dpi.dll"),"unexpected fallback provider");
        log("LAUNCH "+mode+" workspace="+workspace.filename().u8string());
#ifdef _WIN32
        auto exe=workspace/L"notepad++.exe";std::wstring args=L"\""+exe.wstring()+L"\" -multiInst -nosession -noPlugin";
        // --fallback is the M3 absent-provider negative arm: request routing but omit DLL.
        // The reviewed adapter must report fallback-unavailable; this is not silent global forcing.
        wchar_t prior[16]{};DWORD count=GetEnvironmentVariableW(L"W76_NPP_DPI",prior,16);require(count<16,"unexpected inherited opt-in value");require(SetEnvironmentVariableW(L"W76_NPP_DPI",L"1")!=0,"set child opt-in failed");
        STARTUPINFOW startup{};startup.cb=sizeof startup;PROCESS_INFORMATION process{};BOOL ok=CreateProcessW(exe.c_str(),args.data(),nullptr,nullptr,FALSE,0,nullptr,workspace.c_str(),&startup,&process);
        SetEnvironmentVariableW(L"W76_NPP_DPI",count?prior:nullptr);require(ok!=0,"application launch failed");CloseHandle(process.hThread);DWORD wait=WaitForSingleObject(process.hProcess,INFINITE),code=1;
        bool got=GetExitCodeProcess(process.hProcess,&code)!=0;CloseHandle(process.hProcess);require(wait==WAIT_OBJECT_0&&got&&code==0,"application exit failure");
#else
        throw std::runtime_error("host test cannot launch Windows application");
#endif
    }
};
fs::path userHome(){
#ifdef _WIN32
    wchar_t p[MAX_PATH]{};require(SUCCEEDED(SHGetFolderPathW(nullptr,CSIDL_LOCAL_APPDATA,nullptr,SHGFP_TYPE_CURRENT,p)),"LOCALAPPDATA unavailable");return fs::path(p)/L"Windows76";
#else
    const char* p=std::getenv("W76UPDATE_TEST_HOME");require(p&&*p,"host test root required");return fs::u8path(p);
#endif
}
int run(const std::vector<std::string>& args){fs::path logroot;try{
    require(args.size()>=2,"usage: status | adopt PIN | inspect PACKAGE PIN | install PACKAGE PIN | rollback | recover | launch --opt-in/--fallback");
    Engine e(userHome());logroot=e.root;Lock lock(e.root/"lock");e.recover();auto cmd=args[1];
    if(cmd=="status"&&args.size()==2)e.status();
    else if(cmd=="recover"&&args.size()==2){e.log("RECOVER checked");e.status();}
    else if(cmd=="adopt"&&args.size()==3)e.adopt(args[2]);
    else if(cmd=="inspect"&&args.size()==4){baselineCheck();auto s=e.state();require(s.dp0!="none","adopt DP0 first");auto p=inspect(fs::u8path(args[2]),args[3]);std::cout<<"VALID component=w76dpi version="<<p.version<<" baseline="<<baseline<<" requires=dp0:0.0.0\n";}
    else if(cmd=="install"&&args.size()==4)e.install(fs::u8path(args[2]),args[3]);
    else if(cmd=="rollback"&&args.size()==2)e.rollback();
    else if(cmd=="launch"&&args.size()==3)e.launch(args[2]);
    else throw std::runtime_error("invalid command/arguments");
    std::cout<<"RESULT PASS\n";return 0;
}catch(const std::exception& error){std::cerr<<"RESULT FAIL: "<<error.what()<<"\n";if(!logroot.empty()){std::ofstream f(logroot/"failures.log",std::ios::app);f<<id()<<" FAIL "<<error.what()<<"\n";}return 1;}}
}
#ifdef _WIN32
int wmain(int argc,wchar_t** argv){std::vector<std::string> args;for(int i=0;i<argc;++i){int n=WideCharToMultiByte(CP_UTF8,WC_ERR_INVALID_CHARS,argv[i],-1,nullptr,0,nullptr,nullptr);if(n<1)return 2;std::string s(static_cast<size_t>(n),'\0');WideCharToMultiByte(CP_UTF8,WC_ERR_INVALID_CHARS,argv[i],-1,s.data(),n,nullptr,nullptr);s.pop_back();args.push_back(s);}return run(args);}
#else
int main(int argc,char** argv){return run(std::vector<std::string>(argv,argv+argc));}
#endif
