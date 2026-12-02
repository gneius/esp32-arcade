// Replay deterministic solution traces through the production runtime.
#include "runtime/LuaGameRuntime.h"
#include <algorithm>
#include <cassert>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <iterator>
#include <sstream>
#include <string>
using namespace arcade::runtime;
namespace {
struct Source final : ISource {
 const std::string& data; size_t offset=0;
 explicit Source(const std::string& s):data(s){}
 Result read(uint8_t* dst,size_t cap,size_t& n) override {
  n=std::min(cap,data.size()-offset);
  std::memcpy(dst,data.data()+offset,n);offset+=n;return Result::Ok;
 }
};
struct Graphics final : IGraphics {
 unsigned calls=0;
 void point(int x,int y) { assert(x>=0&&x<135&&y>=0&&y<240); }
 Result clear(Color) override { ++calls;return Result::Ok; }
 Result fillRect(Rect r,Color) override {
  point(r.x,r.y);assert(r.w>0&&r.h>0&&r.x+r.w<=135&&r.y+r.h<=240);
  ++calls;return Result::Ok;
 }
 Result drawRect(Rect r,Color c) override { return fillRect(r,c); }
 Result line(int16_t x,int16_t y,int16_t a,int16_t b,Color) override {
  point(x,y);point(a,b);++calls;return Result::Ok;
 }
 Result circle(int16_t x,int16_t y,int16_t r,Color,bool) override {
  assert(r>=0);point(x-r,y-r);point(x+r,y+r);++calls;return Result::Ok;
 }
 Result pixel(int16_t x,int16_t y,Color) override { point(x,y);++calls;return Result::Ok; }
 Result text(int16_t x,int16_t y,uint8_t f,uint8_t a,Color,Color,const char*,size_t n) override {
  point(x,y);assert((f==1||f==2)&&a<=2&&n<=64);
  const int w=int(n)*(f==1?6:8);
  const int l=a==0?x:a==1?x-w/2:x-w;
  assert(l>=0&&l+w<=135);++calls;return Result::Ok;
 }
};
void check(Result r) { if(r!=Result::Ok) {std::fprintf(stderr,"Runtime error %u\n",unsigned(r));assert(false);} }
}
int main(int argc,char** argv) {
 assert(argc==3);std::ifstream source(argv[1]),trace(argv[2]);assert(source&&trace);
 const std::string src((std::istreambuf_iterator<char>(source)),{});
 LuaGameRuntime vm(80*1024);Graphics gfx;
 unsigned commands=0,initializations=0,solved=0,ticks=0;size_t peak=0;
 bool active=false;
 for(std::string line;std::getline(trace,line);) {
  std::istringstream in(line);char op=0;assert(in>>op);++commands;
  if(op=='I') {
   if(active) {peak=std::max(peak,vm.memory().peak());vm.unload();assert(vm.memory().used()==0);}
   StartContext c{};assert(in>>c.seed>>c.best);std::strcpy(c.world.id,"classic");
   c.world.controls=ControlProfile::Rhythm;c.world.orientation=Orientation::Portrait;
   Source s(src);check(vm.load(s));check(vm.initialize(c));active=true;++initializations;
  } else {
   assert(active);
   if(op=='E') {
    unsigned event,mask;assert(in>>event>>mask);assert(event<=6&&mask<=3);
    check(vm.input(static_cast<Event>(event),uint8_t(mask)));
   } else if(op=='T') {
    unsigned n;assert(in>>n);assert(n<=120);for(unsigned i=0;i<n;++i)check(vm.tick());ticks+=n;
   } else if(op=='R') {
    unsigned state;uint32_t score,best;assert(in>>state>>score>>best);
    auto verify=[&](){Snapshot s{};check(vm.snapshot(s));assert(unsigned(s.state)==state&&s.score==score&&s.best==best);};
    verify();gfx.calls=0;check(vm.render(gfx));assert(gfx.calls>0&&gfx.calls<4096);verify();
    Session session{};check(vm.exportSession(session));assert(session.size==0);
   } else if(op=='Q') {
    unsigned dirty;uint32_t best;assert(in>>dirty>>best);Record r{};check(vm.takeRecord(r));
    assert(r.dirty==(dirty!=0));if(r.dirty){assert(r.best==best);++solved;}
   } else {assert(false);}
  }
  std::string extra;assert(!(in>>extra));
 }
 assert(initializations==3&&solved==80&&ticks>=120000);
 peak=std::max(peak,vm.memory().peak());vm.unload();assert(vm.memory().used()==0);
 std::printf("PASS production Lua trace: %u commands, %u solved boards, %u ticks, peak %zu bytes\n",commands,solved,ticks,peak);
}
