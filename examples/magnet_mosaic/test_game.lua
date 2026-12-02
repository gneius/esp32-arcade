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
local activate=up(g.input,'activate');local masks=up(activate,'masks');local goals=up(gen,'goals')
local function val(name) return up(activate,name) end
local function selection() return up(up(g.tick,'changeColor'),'sel') end
local function direction() return up(nav,'dir') end
local function key() return masks[1]|(masks[2]<<16)|(masks[3]<<32) end
local function selectColor(c) while selection()~=c do edge(6,1);ticks(24);edge(6,0) end end
local function selectDir(d) while direction()~=d do tap(1) end end
local function valid()
 local n=up(gen,'n');local w=up(gen,'walls');local all=w
 for c=1,3 do
  check(masks[c]&all==0 and masks[c]<(1<<(n*n)),'overlap/bounds');all=all|masks[c]
  local a,b=0,0;for i=1,n*n do local bit=1<<(i-1);if masks[c]&bit~=0 then a=a+1 end;if goals[c]&bit~=0 then b=b+1 end end
  check(a==b,'magnet lost')
 end
end
init(123,1000);check(record()==nil);local b=key();tap(1);check(direction()==2 and key()==b)
edge(6,2);edge(6,3);edge(6,0);check(key()==b,'chord moved magnets')
tap(2);reset();check(key()==b and val('moves')==0)
local boards=0;local maxPar=0
for seed=1,40 do
 recording=trace~=nil and (seed==1 or seed==40)
 init(seed)
 for level=1,40 do
  local sc,sd,par=up(gen,'solC'),up(gen,'solD'),up(gen,'par');maxPar=math.max(maxPar,par)
  check(not val('won') and key()~=(goals[1]|(goals[2]<<16)|(goals[3]<<32)))
  valid();local prevScore=select(2,g.snapshot())
  for j=par,1,-1 do selectColor(sc[j]);selectDir(sd[j]);tap(2);valid();render();if val('won') then break end end
  check(val('won') and val('moves')<=par,'solution failed')
  for c=1,3 do check(masks[c]==goals[c]) end
  local _,score,best=g.snapshot();check(score>prevScore and score==best and record()==score and record()==nil)
  boards=boards+1;tap(2);check(up(gen,'level')==level+1)
 end
end
check(maxPar>=12,'scramble depth did not increase')
for i=1,1000 do ticks(120);render() end
if trace then trace:close() end
print('PASS Magnetic Mosaic: '..boards..' solved boards, '..checks..' checks, max scramble '..maxPar..', 120000 stress ticks')
