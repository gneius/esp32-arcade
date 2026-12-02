-- Lights Out: solution-first puzzles, bounded 3x3 to 5x5 grids.
local A=arcade
local min,max=math.min,math.max
local BG,PANEL,INK,DIM,GOLD,MINT=0x08A5,0x194A,0xEFFF,0x7471,0xFE68,0x77F5
local n,level,board,initial,solution,sel,moves,par,stars,won,state,score,best,dirty,seed,rng,held,age,blocked,flash,clock,diagonal
local function rand(k) rng=(rng*48271)%2147483647;return rng%k end
local function bit(i) return 1<<(i-1) end
local function pattern(i)
 local x,y=(i-1)%n,(i-1)//n
 local m=bit(i)
 for dy=-1,1 do for dx=-1,1 do
  if (diagonal and dx~=0 and dy~=0) or (not diagonal and math.abs(dx)+math.abs(dy)==1) then
   local a,b=x+dx,y+dy
   if a>=0 and a<n and b>=0 and b<n then m=m|bit(b*n+a+1) end
  end
 end end
 return m
end
local function generate()
 n=level<=4 and 3 or level<=12 and 4 or 5
 diagonal=level>=16 and level%4==0
 par=min(n*n,1+(level-1)//2)
 solution,board=0,0
 local start=rand(n*n)
 for j=1,par do
  local i=(start+rand(n*n))%(n*n)+1
  while solution&bit(i)~=0 do i=i%(n*n)+1 end
  solution=solution|bit(i);board=board~pattern(i)
 end
 if board==0 then solution=bit(start+1);board=pattern(start+1);par=1 end
 initial=board;sel=1;moves,stars,flash=0,0,0;won=false
end
local function restart() board=initial;sel=1;moves,stars,flash=0,0,0;won=false end
local function start() level,score,rng,state=1,0,seed,1;generate() end
local function navigate(d) if not won then sel=(sel-1+d)%(n*n)+1 end end
local function toggle()
 if won then level=min(9999,level+1);generate();return end
 board=board~pattern(sel);moves=min(999999,moves+1);flash=9
 if board==0 then
  won=true;stars=moves<=par and 3 or moves<=par+3 and 2 or 1
  score=min(9999999,score+100+stars*30+min(level*5,100))
  if score>best then best=score;dirty=true end
 end
end
-- Singles commit on release, so a chord cannot also toggle a tile.
local function input(event,mask)
 if event==1 and state==0 then start();return end
 if event~=6 then return end
 if state==0 then if mask~=0 then start();held=mask;blocked=true;age=0 end;return end
 local old=held;held=mask
 if mask==3 then blocked=true;age=0;return end
 if blocked then if mask==0 then blocked=false;age=0 end;return end
 if old~=0 and mask~=0 and old~=mask then blocked=true;age=0;return end
 if old==0 and mask~=0 then age=0
 elseif mask==0 then
  if old==1 and age<24 then navigate(1)
  elseif old==2 then toggle() end
  age=0
 end
end
local function tick(_dt)
 clock=(clock+1)%3600;flash=max(0,flash-1)
 if state~=1 then return end
 if held==3 and blocked then
  age=age+1;if age==60 and not won then restart() end
 elseif held==1 and not blocked then
  age=age+1;if age==24 or (age>24 and (age-24)%10==0) then navigate(-1) end
 end
end
local function txt(x,y,s,c,a,b,f) A.text(x,y,f or 1,a or 0,c,b or BG,s) end
local function render()
 A.clear(BG);txt(67,5,'LIGHTS OUT',GOLD,1,BG,2)
 txt(5,25,'LV '..level,INK);txt(130,25,'B:'..best,DIM,2)
 local count=0;for i=1,n*n do if board&bit(i)~=0 then count=count+1 end end
 txt(5,39,diagonal and 'DIAGONAL' or 'CROSS',MINT);txt(130,39,count..' ON',GOLD,2)
 local step=120//n;local left=(135-step*n)//2;local affected=pattern(sel)
 for i=1,n*n do
  local x=left+(i-1)%n*step;local y=53+(i-1)//n*step;local cx,cy=x+step//2,y+step//2
  local on=board&bit(i)~=0;local c=on and GOLD or PANEL
  A.fill_rect(x+2,y+2,step-4,step-4,c)
  A.circle(cx,cy,step//5,on and 0xFFFF or DIM,true)
  if not won and affected&bit(i)~=0 then A.draw_rect(x+4,y+4,step-8,step-8,flash>0 and INK or DIM) end
  if not won and i==sel then A.draw_rect(x,y,step,step,MINT);A.draw_rect(x+1,y+1,step-2,step-2,MINT) end
 end
 txt(67,181,won and 'ALL LIGHTS OFF!' or 'TURN ALL LIGHTS OFF',won and MINT or INK,1)
 txt(5,195,'M:'..min(moves,9999),DIM);txt(130,195,won and ('STARS '..stars..'/3') or ('PAR '..par),DIM,2)
 A.fill_rect(5,210,125,26,PANEL)
 txt(67,213,won and 'BOTTOM: NEXT' or 'TOP PICK / BTM FLIP',MINT,1,PANEL)
 txt(67,224,won and ('SCORE '..score) or 'HOLD TOP BACK',INK,1,PANEL)
 if state==0 then
  A.fill_rect(3,67,129,99,BG);A.draw_rect(3,67,129,99,MINT)
  txt(67,78,'LIGHTS OUT',GOLD,1);txt(67,94,'FLIP LIGHTS TO DARK',INK,1)
  txt(67,109,'TOP PICK / HOLD BACK',INK,1);txt(67,123,'BOTTOM FLIP',INK,1)
  txt(67,145,'PRESS TO START',MINT,1)
 end
end
return {api_version=1,init=function(world,variant,s,b,_session)
 assert(world=='classic' and variant==0);seed=s%2147483646+1;best,dirty,held,age,blocked,clock=b,false,0,0,false,0;start();state=0
 end,input=input,tick=tick,render=render,snapshot=function() return state,score,best end,
 take_record=function() if not dirty then return nil end;dirty=false;return best end,export_session=function() return '' end}
