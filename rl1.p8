pico-8 cartridge // http://www.pico-8.com
version 42
__lua__
-- main

-- Ideas
-- - Fuzzy fog of war (Qud-like, but for walls too, different classes have better memory)
--
-- Todo
-- [ ] Redo tabs to update, draw, etc
-- [ ] dir{} trick
--
-- Flags
-- 0 wall (collidable)
screenwidth=127
screenheight=127

t=0
-- Campaign
levels=4
cl=1
-- Map
tt_floor={1,2,7,8,9,10,11,12}
tt_wall={16}
mw,mh=14,8
m={}
entrance={x=0,y=0}
exit={x=0,y=0}
-- Player
px,py=2,2 --world coords
pf=1 --facing false=left, true=right
bx,by=0,0 -- bump xy, screen coords
btx,bty=0,0 -- bump target xy, screen coords
bumping=false
-- Enemies
e={}
-- Effects
ef={}
-- Particles
p={}
-- Camera
cx,cy=(px-1)*8,(py-1)*8   -- visual position, world pixels
-- UI
-- Speech
speech=''
-- Debug
lastdebug=''

-- Enums
PTYPE_WALL_BUMP=1
PTYPE_PE_FIGHT=2
PTYPE_PE_FIGHT_KILL=3

function _init()
	printh('','./log.txt',true)

	loadlevel()
end

function _update60()
	updateeffects()
	updateparticles()
	animate()
	input()
	t+=1
end

function _draw()
	cls(0)

	camera(flr(cx)-64,flr(cy)-64)
	drawmap()
	drawparticles()
	drawenemies()
	camera()

	-- camera(-(px-1)*8,-(py-1)*8)
	-- camera((px-1)*8-60-4,(py-1)*8-60-4)
	drawplayer()

	drawui()
	ef_drawflash()

	drawdebug()
end

-->8
-- update
function updateparticles()
	for cp in all(p) do
		cp.x+=cp.vx
		cp.y+=cp.vy
		cp.vx*=0.65
		cp.vy*=0.65
		cp.t-=1
		if cp.t<0 then del(p,cp) end
	end
end

function updateeffects()
	if ef.flash.on==true then
		ef.flash.t-=1
		if ef.flash.t==0 then ef.flash.on=false end
	end
end

-->8
-- draw
function drawmap()
	-- Tiles
	for x=1,mw do
		for y=1,mh do
			tile=m[x][y]
			-- -- floor
			-- if tile==0 then
			-- 	if not (x==exit.x and y==exit.y) then
			-- 		spr(tile,(x-1)*8,(y-1)*8)
			-- 	end
			-- -- wall
			-- elseif tile==1 then
			-- 	spr(16,(x-1)*8,(y-1)*8)
			-- end
			spr(tile,(x-1)*8,(y-1)*8)
		end
	end

	-- Exit
	-- print('>',(exit.x-1)*8+3,(exit.y-1)*8+1)
	spr(32,(exit.x-1)*8,(exit.y-1)*8)
end

function drawplayer()
	f=false
	if pf==0 then f=true else f=false end
	-- spr(3,(px-1)*8,(py-1)*8,1,1,f)
	-- spr(3,64,64,1,1,f)
	ospr(3,64+bx,64+by,0,1,1,f,false)
end

function drawenemies()
	for ce in all(e) do
		spr(ce.s,(ce.x-1)*8,(ce.y-1)*8)
	end
end

function ef_drawflash()
	if ef.flash.on==true then
		rectfill(0,0,127,127,ef.flash.c)
	end
end

function drawparticles()
	for c in all(p) do
		pset(c.x,c.y,c.c)
	end
end

function drawui()
	--tl,tr,bl,br
	spr(13,0,0)
	spr(13,120,0,1,1,true)
	spr(13,0,120,1,1,false,true)
	spr(13,120,120,1,1,true,true)

	print('level '..cl,10,2)

	drawspeech()
end

function drawspeech()
	if speech~='' then
		local x,y,c=80,2,5
		rect(x,y,x+#speech*4+12,y+10,5)
		print(speech,x+12,y+3)
		pal(7,6)
		spr(19,x+2,y+1)
		pal()
	end
end

function drawdebug()
	print(lastdebug,0,106,7)
	print('p '..px..','..py,0,112,7)
end

function ospr(n,x,y,c,w,h,fx,fy)
  for i=1,15 do pal(i,c) end
  for dx=-1,1 do
    for dy=-1,1 do
      if dx!=0 or dy!=0 then
        spr(n,x+dx,y+dy,w or 1,h or 1,fx,fy)
      end
    end
  end
  pal()
  spr(n,x,y,w or 1,h or 1,fx,fy)
end

-->8
-- anim
function animate()
	-- camera
	local tx,ty=(px-1)*8,(py-1)*8
	cx+=(tx-cx)*0.5
	cy+=(ty-cy)*0.5
	if abs(tx-cx)<0.5 then cx=tx end
	if abs(ty-cy)<0.5 then cy=ty end

	-- player bump
	bx+=(btx-bx)*0.6
	by+=(bty-by)*0.6
	if bumping and abs(btx-bx)+abs(bty-by)<1 then
		btx,bty=0,0
		bumping=false
	end
	if not bumpinb and abs(bx)+abs(by)<0.5 then
		bx,by=0,0
	end
end

function createparticles(type)
	if type==PTYPE_WALL_BUMP then c=7 cnt=4
	elseif type==PTYPE_PE_FIGHT then c=8 cnt=6
	elseif type==PTYPE_PE_FIGHT_KILL then c=8 cnt=25
	end

	-- set particle origin
	ox,oy=0,0
	if dx==0 then ox=4 elseif dx==1 then ox=8 end
	if dy==0 then oy=4 elseif dy==1 then oy=8 end
	for i=0,cnt do
		-- directional velocity
		if dx==0 then pvx=rndrng(-2,2) else pvx=dx*rnd(7) end
		if dy==0 then pvy=rndrng(-2,2) else pvy=dy*rnd(7) end
		add(p,{x=(px-1)*8+ox,y=(py-1)*8+oy,vx=pvx,vy=pvy,t=9,c=c})
	end
end

function ef_bump()
	bumping=true
	btx=dx*3
	bty=dy*3
end

function ef_flash(c)
	ef.flash={on=true,t=2,c=c}
end

-->8
-- game
function loadlevel()
	generatemap()
	prettifymap()
	ef.flash={on=false,t=0}
end

function generatemap()
	-- make rooms
	for x=1,mw do
		m[x]={}
		s=''
		for y=1,mh do
			-- map edge
			if x==1 or x==mw or y==1 or y==mh then tile=16
			-- wall
			elseif flr(rnd(100))<20 then tile=16
			-- floor
			else
				tile=1
			end
			m[x][y]=tile
			s=s..' '..tile
		end
	end

	-- place enemies
	num=3
	e={}
	for i=1,num do
		enemy=newenemy()
		done=false
		while done==false do
			loc=rndmapcoord()
			if istileopen(loc.x,loc.y) and mapdist(loc.x,loc.y,px,py)> 3 then
				enemy.x,enemy.y=loc.x,loc.y
				done=true
			end
		end
		add(e,enemy)
	end

	-- place exit
	done=false
	-- try to place this many tiles away. reduce if it can't find a place.
	tdist=8
	cnt=0
	while done==false do
		exit=rndmapcoord()
		if istileopen(exit.x,exit.y)==true and mapdist(exit.x,exit.y,px,py)>tdist then
			done=true
		end
		cnt+=1
		if cnt>6 then tdist-=1 cnt=0 end
	end

	-- place spawn
	px,py=2,2
end

function prettifymap()
	for x=1,mw do
		for y=1,mh do
			tile=m[x][y]
			-- floor
			if tile==1 then
				if rndrng(1,100)<25 then
					ntile=rndpick(tt_floor)
				elseif rndrng(1,100)<30 then
					ntile=1
				else
					ntile=2
				end
				m[x][y]=ntile
			end
		end
	end
end

function istileopen(x,y)
	tile=m[x][y]
	-- invalid tile
	if tile==nil then return false end
	-- wall
	if fget(tile,0) then return false end
	-- player
	if x==px and y==py then return false end
	-- enemies
	for ce in all(e) do
		if x==ce.x and y==ce.y then return false end
	end

	return true
end

function mapdist(x1,y1,x2,y2)
	-- bounds
	if x1<1 or y1<1 or x1>mw or y1>mh then return nill end
	if x2<1 or y2<1 or x2>mw or y2>mh then return nill end

	distx,disty=abs(x1-x2),abs(y1-y2)
	dist=distx+disty
	logl(2,
		x1..','..y1..'  '..
		x2..','..y2..'  '..
		'dist '..distx..','..disty..'='..dist
	)
	return dist
end

function moveplayer(dir)
	-- get dir
	--dir 0u,1r,2d,3l
	dx,dy=0,0
	if dir==0 then dy-=1
	elseif dir==1 then dx+=1 pf=1
	elseif dir==2 then dy+=1
	elseif dir==3 then dx-=1 pf=0 end

	nx=px+dx
	ny=py+dy

	-- map edges
	if nx<1 or nx>mw or ny<1 or ny>mh then
		lastdebug='edge'
		return
	end

	-- enemies
	for ce in all(e) do
		if nx==ce.x and ny==ce.y then
			lastdebug='enemy'
			attack_pe(ce)
			ef_bump()
			return
		end
	end

	tile=m[nx][ny]
	-- wall
	if fget(tile,0) then
		lastdebug='wall'
		words={'ouch!','oof!','bam!','whyy?','=('}
		speech=rndpick(words)
		ef_bump()
		createparticles(PTYPE_WALL_BUMP)
		return
	-- exit
	elseif nx==exit.x and ny==exit.y then
		lastdebug='exit'
		speech='made it!'
		px,py=nx,ny
		return
	end

	if fget(m[nx][ny],0)==false then px,py=nx,ny end

	log('player moved '..px..','..py)
	lastdebug=''
	speech=''
end

function attack_pe(ce)
	atk=4
	ce.hp-=atk
	s='player hits enemy for '..atk
	if ce.hp<0 then
		createparticles(PTYPE_PE_FIGHT_KILL)
		ef_flash(6)
		del(e,ce)
		s=s..', enemy dies!'
		speech='die!!'
	else
		createparticles(PTYPE_PE_FIGHT)
		s=s..', '..ce.hp..'/'..ce.mhp..' remaining'
		speech='die!'
	end
	log(s)
end

function newenemy()
	sprs={48,49,50}
	enemy={mhp=10,hp=10,atk=2,s=sprs[frndrng(1,#sprs+1)]}
	log('sss='..enemy.s)
	return enemy
end

function input()
	if btnp(0) then moveplayer(3) end -- l
	if btnp(1) then moveplayer(1) end -- r
	if btnp(2) then moveplayer(0) end -- u
	if btnp(3) then moveplayer(2) end -- d
	if btnp(4) then loadlevel() end -- o
	if btnp(5) then button='x' end -- x
	if btnp() == 0 then button='' end -- d
end

-->8
-- tools
function log(s)
	printh(s, './log.txt')
end

function logl(ll,s)
	printh(s, './log'..ll..'.txt')
end

function rndrng(l,h)
	return rnd(h-l)+l
end

function frndrng(l,h)
	return (rnd(h-l)+l)\1
end

function rndpick(set)
	return set[flr(rnd(#set))+1]
end

function rndmapcoord()
	return {x=flr(rndrng(1,mw)),y=flr(rndrng(1,mh))}
end
__gfx__
00000000000000000000000000bbbb00033333000000000000000000000000000110100001100110000000000000000000000000aa999999aa99999900000000
0000000000000000000000000bbbbbbb033333330000000000000000000000001000001010000010011100000110100001110000a0000000a090004000000000
0070070000000000000000000bbbbbb00bbbbbb00000000000000000000000001001001000000000011010000100000001001000900000009494990000000000
0007700000000000000000000b71b7100b71b7100000000000000000000000000010100000010000010010000100000001000000900000009090000000000000
0007700000010000000000000bbbbbb00bbbbbb00000000000000000000000001001001010000010001110000000001000101000900000009090000000000000
0070070000000000000000000bbbbbb00bbbbbb00000000000000000011010001000001010000010000000000100001000000000900000009090000000000000
00000000000000000000000000b00b0000b00b000000000000000000000000000110111000001100000000000000101000000000900000009400000000000000
00000000000000000000000000bb0bb0006606600000000000000000000000000000000000000000000000000000000000000000900000009000000000000000
50555050700000077700007700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000070777707707aaa0707777770000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
555055507707707707a99a9070070707000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000770880770a97a49077707077000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
50555050708e88070a9aa49007777770000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000008e888800aa44a9000770000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
55505550088888807099990707000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000700000077700007700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
11111111000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
10000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
16600000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
16600000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
16606600000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
16606600000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
16606606000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
16606606000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00777700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
07777770000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
077070700000000000bbbb0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0770707000bbbb000bb0b0b000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
077777700bb0b0b0bbb0b0bb00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
077777700bb0b0bbbbbbbbbb00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
070070700bbbbbbbbbbbbbbb00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000bbbbb00bbbbbb000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__gff__
0000000000000000000000000000000001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
