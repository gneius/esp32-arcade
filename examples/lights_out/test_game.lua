-- Host regression using only SDK-allowed globals inside the game.
local checks,draws=0,0
local trace=arg and arg[1] and assert(io.open(arg[1],"w"))
local recording=trace~=nil
local function log(...) if recording then trace:write(...);trace:write("\n") end end
local function check(v,m) assert(v,m);checks=checks+1 end
local function xy(x,y) check(math.type(x)=='integer' and math.type(y)=='integer' and x>=0 and x<135 and y>=0 and y<240,'coordinate') end
local function color(c) check(math.type(c)=='integer' and c>=0 and c<=65535,'color') end
local function box(x,y,w,h,c) xy(x,y);check(w>0 and h>0 and x+w<=135 and y+h<=240,'rectangle');color(c);draws=draws+1 end
local gfx={clear=function(c) color(c);draws=draws+1 end,fill_rect=box,draw_rect=box,
 line=function(x,y,a,b,c) xy(x,y);xy(a,b);color(c);draws=draws+1 end,
 circle=function(x,y,r,c,f) xy(x,y);check(r>=0 and x-r>=0 and x+r<135 and y-r>=0 and y+r<240 and type(f)=='boolean');color(c);draws=draws+1 end,
 text=function(x,y,f,a,fg,bg,s) xy(x,y);color(fg);color(bg);check((f==1 or f==2) and a>=0 and a<=2 and type(s)=='string' and #s<=64);local w=#s*(f==1 and 6 or 8);local l=a==0 and x or a==1 and x-w/2 or x-w;check(l>=0 and l+w<=135,'clipped text: '..s);draws=draws+1 end}
local env={arcade=gfx,math={},assert=assert,error=error,ipairs=ipairs,next=next,pairs=pairs,select=select,tonumber=tonumber,type=type,tostring=tostring,string={}}
for _,k in ipairs({'abs','ceil','floor','fmod','max','min','modf','sin','cos','sqrt','atan','pi'}) do env.math[k]=math[k] end
for _,k in ipairs({'byte','char','len','sub'}) do env.string[k]=string[k] end
local g=assert(loadfile('main.lua','t',env))()
local function up(fn,name) for i=1,100 do local n,v=debug.getupvalue(fn,i);if n==name then return v end;if not n then break end end;error('missing '..name) end
local start=up(g.input,'start');local gen=up(start,'generate');local nav=up(g.input,'navigate')
local function edge(e,m) g.input(e,m);log('E ',e,' ',m) end
local function record() local r=g.take_record();log('Q ',r and 1 or 0,' ',r or 0);return r end
local function tap(m) edge(6,m);edge(6,0) end
local function ticks(n) for i=1,n do g.tick(1/60) end;log('T ',n) end
local function reset() edge(6,1);edge(6,3);ticks(60);edge(6,2);edge(6,0) end
local function render() local a,b,c=g.snapshot();draws=0;g.render();check(draws>0 and draws<4096);local d,e,f=g.snapshot();check(a==d and b==e and c==f and g.export_session()=='','render mutation');log('R ',a,' ',b,' ',c) end
local function init(seed,best) g.init('classic',0,seed,best or 0,'');log('I ',seed,' ',best or 0);check(g.snapshot()==0);render();edge(1,0);check(g.snapshot()==1) end
local toggle=up(g.input,'toggle');local function val(name) return up(toggle,name) end
local function selection() return up(nav,'sel') end
init(123,1000);check(record()==nil)
local b=val('board');tap(1);check(selection()==2 and val('board')==b)
edge(6,1);ticks(24);edge(6,0);check(selection()==1)
edge(6,2);edge(6,3);edge(6,0);check(val('board')==b,'chord toggled')
tap(2);reset();check(val('board')==b and val('moves')==0)
local boards=0
for seed=1,40 do
 recording=trace~=nil and (seed==1 or seed==40)
 init(seed)
 for level=1,40 do
  local solution=up(gen,'solution');local n=up(gen,'n');local prevScore=select(2,g.snapshot())
  check(val('board')~=0 and n>=3 and n<=5)
  for i=1,n*n do if solution&(1<<(i-1))~=0 then
   while selection()~=i do tap(1) end
   tap(2);render();if val('won') then break end
  end end
  check(val('won') and val('board')==0 and val('moves')<=up(gen,'par'),'solution failed')
  local _,score,best=g.snapshot();check(score>prevScore and score==best and record()==score and record()==nil)
  boards=boards+1;tap(2);check(up(gen,'level')==level+1)
 end
end
for i=1,1000 do ticks(120);render() end
if trace then trace:close() end
print('PASS Lights Out: '..boards..' solved boards, '..checks..' checks, 120000 stress ticks')
