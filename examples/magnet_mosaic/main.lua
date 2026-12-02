-- Magnetic Mosaic: move same-color magnets together; blocked magnets stay.
local A=arcade
local min,max=math.min,math.max
local BG,PANEL,INK,DIM,MINT=0x10A7,0x294D,0xF7BE,0x8C92,0x77F5
local colors={0xBD7F,0xFBCB,0x5E9F};local names={'VIOLET','CORAL','BLUE'}
local dx,dy={0,1,0,-1},{-1,0,1,0};local arrows={'UP','RIGHT','DOWN','LEFT'}
local masks,goals,initial,solC,solD={0,0,0},{0,0,0},{0,0,0},{},{}
local n,groups,walls,level,seed,rng,score,best,dirty,state,sel,dir,moves,par,won,stars,held,age,blocked,clock,flash
local function rand(k) rng=(rng*48271)%2147483647;return rng%k end
local function bit(i) return 1<<(i-1) end
local function neighbor(i,d)
 local x,y=(i-1)%n+dx[d],(i-1)//n+dy[d]
 if x<0 or y<0 or x>=n or y>=n then return nil end
 return y*n+x+1
end
local function obstacles(c) return walls|masks[c%3+1]|masks[(c+1)%3+1] end
-- Process the leading edge first. Following magnets may enter vacated cells.
local function pull(c,d,m)
 local solid=obstacles(c)
 for k=1,n*n do
  local i=(d==2 or d==3) and n*n+1-k or k
  if m&bit(i)~=0 then local j=neighbor(i,d)
   if j and (solid|m)&bit(j)==0 then m=(m~bit(i))|bit(j) end
  end
 end
 return m
end
local function solved() return masks[1]==goals[1] and masks[2]==goals[2] and masks[3]==goals[3] end
local function key() return masks[1]|(masks[2]<<16)|(masks[3]<<32) end
local function generate()
 n=level<=4 and 3 or 4;groups=level<=2 and 1 or level<=8 and 2 or 3
 local mirror,turn=rand(2),rand(4)
 local function pos(x,y)
  if mirror==1 then x=n-1-x end
  for j=1,turn do x,y=n-1-y,x end
  return bit(y*n+x+1)
 end
 goals[1]=pos(1,0)|pos(1,1);goals[2]=groups>=2 and (pos(2,1)|pos(2,2)) or 0
 goals[3]=groups==3 and (pos(3,2)|pos(3,3)) or 0
 walls=level>=7 and pos(0,n-1) or 0
 if level>=12 then walls=walls|pos(n-1,0) end
 for c=1,3 do masks[c]=goals[c] end
 local seen={[key()]=true};par=0
 local depth=min(16,1+(level-1)//1)
 for step=1,depth do
  local start=rand(groups*4);local found=false
  for a=0,groups*4-1 do
   local k=(start+a)%(groups*4);local c,d=k//4+1,k%4+1;local back=(d+1)%4+1
   local original=masks[c];local pre=pull(c,back,original)
   -- Test the reverse move and single-magnet predecessors; never assume reversibility.
   for attempt=0,n*n do
    if attempt>0 then
     pre=original;local j=neighbor(attempt,back)
     if original&bit(attempt)~=0 and j and (obstacles(c)|original)&bit(j)==0 then pre=(original~bit(attempt))|bit(j) end
    end
    if pre~=original and pull(c,d,pre)==original then
     masks[c]=pre;local id=key()
     if not seen[id] then
      seen[id]=true;par=par+1;solC[par],solD[par]=c,d;found=true;break
     end
     masks[c]=original
    end
   end
   if found then break end
  end
  if not found then break end
 end
 assert(par>0 and not solved(),'invalid scramble')
 for c=1,3 do initial[c]=masks[c] end
 sel,dir,moves,stars,flash,won=1,1,0,0,0,false
end
local function restart() for c=1,3 do masks[c]=initial[c] end;sel,dir,moves,stars,flash,won=1,1,0,0,0,false end
local function start() level,score,rng,state=1,0,seed,1;generate() end
local function navigate() if not won then dir=dir%4+1 end end
local function changeColor() if not won then sel=sel%groups+1 end end
local function activate()
 if won then level=min(9999,level+1);generate();return end
 local m=pull(sel,dir,masks[sel]);flash=m==masks[sel] and -9 or 9
 if m==masks[sel] then return end
 masks[sel]=m;moves=min(999999,moves+1)
 if solved() then
  won=true;stars=moves<=par and 3 or moves<=par+3 and 2 or 1
  score=min(9999999,score+100+stars*30+min(level*5,100))
  if score>best then best=score;dirty=true end
 end
end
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
  if old==1 and age<24 then navigate() elseif old==2 then activate() end
  age=0
 end
end
local function tick(_dt)
 clock=(clock+1)%3600
 if flash>0 then flash=flash-1 elseif flash<0 then flash=flash+1 end
 if state~=1 then return end
 if held==3 and blocked then age=age+1;if age==60 and not won then restart() end
 elseif held==1 and not blocked then age=age+1;if age==24 then changeColor() end end
end
local function txt(x,y,s,c,a,b,f) A.text(x,y,f or 1,a or 0,c,b or BG,s) end
local function arrow(x,y,d,c)
 local ex,ey=x+dx[d]*7,y+dy[d]*7;local bx,by=x-dx[d]*5,y-dy[d]*5
 A.line(bx,by,ex,ey,c);A.line(ex,ey,ex-dx[d]*5+dy[d]*4,ey-dy[d]*5+dx[d]*4,c)
 A.line(ex,ey,ex-dx[d]*5-dy[d]*4,ey-dy[d]*5-dx[d]*4,c)
end
local function render()
 A.clear(BG);txt(67,5,'MAGNETIC MOSAIC',INK,1)
 txt(5,20,'LV '..level,INK);txt(130,20,'B:'..best,DIM,2)
 A.fill_rect(5,34,125,15,PANEL);txt(9,38,names[sel],colors[sel],0,PANEL);txt(126,38,arrows[dir],MINT,2,PANEL)
 local step=120//n;local left=(135-step*n)//2
 for i=1,n*n do
  local x=left+(i-1)%n*step;local y=54+(i-1)//n*step;local cx,cy=x+step//2,y+step//2;local b=bit(i)
  A.fill_rect(x+1,y+1,step-2,step-2,PANEL)
  if walls&b~=0 then
   A.fill_rect(x+3,y+3,step-6,step-6,DIM);A.line(x+5,y+5,x+step-6,y+step-6,BG);A.line(x+step-6,y+5,x+5,y+step-6,BG)
  else
   for c=1,groups do
    if goals[c]&b~=0 then A.draw_rect(x+2,y+2,step-4,step-4,colors[c]);A.draw_rect(x+3,y+3,step-6,step-6,colors[c]) end
    if masks[c]&b~=0 then
     local r=step//3;A.fill_rect(cx-r,cy-r,2*r+1,2*r+1,colors[c]);A.fill_rect(cx-r+3,cy-r+3,2*r-5,2*r-5,BG)
     A.fill_rect(cx-r+3,cy+2,2*r-5,4,colors[c])
     if c==sel and not won then arrow(cx,cy-2,dir,INK) end
     if goals[c]&b~=0 then A.fill_rect(cx-2,cy+r-3,5,3,MINT) end
    end
   end
  end
 end
 txt(67,181,won and 'MOSAIC COMPLETE!' or flash<0 and 'BLOCKED' or 'MATCH COLOR TARGETS',won and MINT or INK,1)
 txt(5,195,'M:'..min(moves,9999),DIM);txt(130,195,won and ('STARS '..stars..'/3') or ('PAR '..par),DIM,2)
 A.fill_rect(5,210,125,26,PANEL);txt(67,213,won and 'BOTTOM: NEXT' or 'TOP DIR / BTM PULL',MINT,1,PANEL)
 txt(67,224,won and ('SCORE '..score) or 'HOLD TOP: COLOR',INK,1,PANEL)
 if state==0 then
  A.fill_rect(3,67,129,99,BG);A.draw_rect(3,67,129,99,MINT)
  txt(67,78,'MAGNETIC MOSAIC',MINT,1);txt(67,94,'PULL MATCHING TILES',INK,1)
  txt(67,109,'TOP DIR / HOLD COLOR',INK,1);txt(67,123,'BOTTOM PULL',INK,1)
  txt(67,145,'PRESS TO START',MINT,1)
 end
end
return {api_version=1,init=function(world,variant,s,b,_session)
 assert(world=='classic' and variant==0);seed=s%2147483646+1;best,dirty,held,age,blocked,clock=b,false,0,0,false,0;start();state=0
 end,input=input,tick=tick,render=render,snapshot=function() return state,score,best end,
 take_record=function() if not dirty then return nil end;dirty=false;return best end,export_session=function() return '' end}
