pico-8 cartridge // http://www.pico-8.com
version 42
__lua__
-- main

-- Ideas
-- - Fuzzy fog of war (Qud-like, but for walls too, different classes have better memory)
-- - Alternate hunger mechanic? Maybe the level gets more fucked up or?
--
-- Token Cleanup
-- - Think I should make functions for things by default, like (is a wall?), and then later during
--   cleanup count the callers to see if we actually saved tokens. Can write a simple Python script
--   to automatically count callers for all functions, easy.
--
-- Todo
-- [ ] Redo tabs to update, draw, etc
-- [ ] dir{} trick
--
-- Flags
-- 0 wall (collidable)
-- 7 floor (randomly rotated)
--
-- Buttons
-- [x] [o] == [z] [x] keys
screenwidth=127
screenheight=127
t=1
dirx=split("-1,1,0,0")
diry=split("0,0,-1,1")

-- Game
cl=1 -- cur level
totalturns=0
levelturn=1
fupdate=update_game
fdraw=drawgame
-- Map
-- tt tile table
tt_floor=split("1,2,7,8,9,10,11,12,26")
tt_wall={16}
mw,mh=13,10
-- mw,mh=7,7
ft={} -- floor tiles
entrance={x=0,y=0}
exit={x=0,y=0}
distmap={} showdistmap=false
losmap={} -- line of sight
seenmap={} -- seen tiles
-- Player
px,py=2,2 -- world coords
pf=1 -- facing false=left, true=right
bx,by=0,0 -- bump xy, screen coords
btx,bty=0,0 -- bump target xy, screen coords
bumping=false
php,pmhp=10,10
patk=2 -- attack
pacc=66 -- accuracy
pi={} -- player inventory
-- Enemies
e={}
updenemies=false
-- Items
items={
	[1]=split("red orb,magical energy swirls around a warm glowing light"),
	[2]=split("green orb,emerald light pulses to some mysteriuos cadence"),
	[3]=split("blue orb,sharp glints of brilliant blue, always shifting. you can almost make out a snowflake...")
}
-- Effects
ef={}
-- Particles
p={}
-- Camera
cx,cy=0,0 -- visual position, world pixels
-- UI
-- player menu
pmenu={
	split("dstmap,dbg"), -- l
	split("bag"), -- r
	split("target"), -- u
	split("wait,cancel")  -- d
}
-- states: 0=closed, 1=open, 2=bag
pmenustate=0
pmenudir=0
pmenuidx=0
cancelpressed=false
event_log={} -- event log
event_log_maxlen=6
-- Speech
speech=''
-- Debug
bdrawdebug=false

-- Enums
-- Enemies
ETYPE_BLOB=1
ETYPE_GHOST=2
ETYPE_SHROOM=3
ETYPE_EYEBALL=4
-- States
ESTATE_IDLE=1
ESTATE_ALERTED=2
ESTATE_CHASING=3
-- Items
ITYPE_CHEST=1
-- Particles
PTYPE_WALL_BUMP=1
PTYPE_PE_FIGHT=2
PTYPE_PE_FIGHT_KILL=3

function _init()
	printh('','./log.txt',true)

	poke(0x5f2d,1) -- enable mouse

	fupdate=update_game
	fdraw=drawgame

	lock=false

	loadlevel()
end

function _update60()
	fupdate()
end

function _draw()
	fdraw()

	-- draw mouse pointer
	x,y=stat(32),stat(33)
	pset(x,y,9)
	pset(x-1,y,9)
	pset(x+1,y,9)
	pset(x,y-1,9)
	pset(x,y+1,9)
end

----------------------------
----------------------------
----------------------------
----------------------------
-- bb=100
-- parts={}
-- ramp={7,10,9,8,2}

-- function add_part(x,y,dx,dy,life,kind)
--  add(parts,{x=x,y=y,dx=dx,dy=dy,life=life,max=life,kind=kind})
-- end

-- -- call every frame for each orb (x,y = top-left of the 10x10 sprite)
-- function emit_orb(x,y)
--  if rnd()<.25 then
--   local a=rnd()
--   add_part(x+5+cos(a)*4,y+5+sin(a)*4,
--    (rnd()-.5)*.2,-.2-rnd(.3),20+rnd(15),0)
--  end
--  if rnd()<.03 then
--   add_part(x+1+rnd(8),y+1+rnd(8),0,0,8,1)
--  end
-- end

-- -- call when the orb is collected (cx,cy = orb center)
-- function burst(cx,cy,n)
--  for i=1,n do
--   local a,s=rnd(),.3+rnd(1.5)
--   add_part(cx,cy,cos(a)*s,sin(a)*s,10+rnd(10),0)
--  end
-- end

-- function update_parts()
--  for p in all(parts) do
-- 	local cx,cy=curl(p.x,p.y,t)
-- 	local k=2.2*(1-p.life/p.max)   -- swirl grows as the ember ages
--   -- p.x+=p.dx
--   -- p.y+=p.dy
-- 	p.x+=p.dx+cx*k
-- 	p.y+=p.dy+cy*k
--   p.dy-=.01
--   p.dx*=.96
--   p.life-=1
--   if p.life<=0 then del(parts,p) end
--  end
-- end

-- function draw_parts()
--  for p in all(parts) do
--   local x,y=flr(p.x),flr(p.y)
--   if p.kind==1 then
--    if p.life>2 then
--     pset(x,y,7)
--     if p.life>4 then
--      pset(x-1,y,10) pset(x+1,y,10)
--      pset(x,y-1,10) pset(x,y+1,10)
--     end
--    end
--   else
--    local k=1-p.life/p.max
--    pset(x,y,ramp[1+flr(k*#ramp)])
--   end
--  end
-- end

-- function draw_glow(cx,cy,t,seed)
--  local p=sin((t+seed)/160)
--  local r=5+p*4
--  -- outer: 1 pixel in 8, dark purple
--  -- fillp(0b0111111111011111.1)
--  fillp(0b0111111111111111.1)
--  circfill(cx,cy,r+4,2)
--  -- middle: 1 pixel in 4, red (even grid)
--  -- fillp(0b0101111101011111.1)
--  fillp(0b0111111111011111.1)
--  circfill(cx,cy,r+2,8)
--  -- inner: checker, orange
--  -- fillp(0b1010010110100101.1)
--  fillp(0b0101111101011111.1)
--  circfill(cx,cy,r-1,9)
--  fillp()
-- end

-- function draw_glow_textured(cx,cy,t,seed)
--  local p=sin((t+seed)/90)
--  local r=8+p*1
--  -- outer: 1 pixel in 4, dark purple
--  fillp(0b0111110111110111.1)
--  circfill(cx,cy,r+4,2)
--  -- middle: 1 pixel in 4, offset, red
--  fillp(0b1101111101111101.1)
--  circfill(cx,cy,r+2,8)
--  -- inner: checker (1 in 2), orange
--  fillp(0b1010010110100101.1)
--  circfill(cx,cy,r-1,9)
--  fillp()
-- end

-- function pot(x,y,t)
--  return sin(x*.03+t*.002)*cos(y*.04-t*.003)
--       + sin((x+y)*.05+t*.004)*.5
-- end

-- function curl(x,y,t)
--  local e=1
--  local dx=(pot(x+e,y,t)-pot(x-e,y,t))/(2*e)
--  local dy=(pot(x,y+e,t)-pot(x,y-e,t))/(2*e)
--  return dy,-dx   -- vx,vy
-- end

-- function draw_sheen(x,y,t,seed,o)
--  local cycle=520   -- ticks between sheens
--  local s_end=56    -- small pass ends (matches g_start)
--  local s_spd=.4    -- small pass speed
--  local s_w=1       -- small pass half-width: 2 wide
--  local g_start=56  -- glint starts
--  local g_end=78    -- glint ends
--  local g_spd=1.2   -- glint speed
--  local g_w=2       -- glint half-width
--  local g_core=1.5  -- white core half-width: 3 wide
--  local gap=2.5     -- trailing line distance
--  local lead=2.5    -- leading dark line distance
--  local trail_w=.5  -- lead/trail line width
--  local core=7      -- core color
--  local edge=12     -- edge color
--  local lead_c=2    -- leading contrast color
--  local flash=66    -- whole orb white for 1 frame (1 tick past center)

--  local s=(t-o)%cycle
--  if s>=g_end or s>=s_end and s<g_start then return end
--  local b=s>=g_start
--  local fl=s==flash
--  local p,w=s*s_spd-2,s_w
--  if b then p,w=(s-g_start)*g_spd-2,g_w end
--  local f=flr((t+seed)/4)%6*10
--  for j=0,9 do for i=0,9 do
--   local d=i+j-p
--   if fl or abs(d)<w or b and (abs(d+gap)<trail_w or abs(d-lead)<trail_w) then
--    if sget(f+i,64+j)>(fl and 0 or 2) then
--     pset(x+i,y+j,fl and core or b and abs(d-lead)<trail_w and lead_c or b and abs(d)>=g_core and edge or core)
--    end
--   end
--  end end
-- end
----------------------------
----------------------------
----------------------------
----------------------------

-->8
--update / tick
function update_game()
	tick_effects()
	tick_particles()
	tick_camera_player()

	input()

	for ce in all(e) do
		ce.t+=1
	end

	t+=1
end

function tick_particles()
	for cp in all(p) do
		cp.x+=cp.vx
		cp.y+=cp.vy
		cp.vx*=0.65
		cp.vy*=0.65
		cp.t-=1
		if cp.t<0 then del(p,cp) end
	end
end

function tick_effects()
	if ef.flash.on==true then
		ef.flash.t-=1
		if ef.flash.t==0 then ef.flash.on=false end
	end
end

function tick_pmenu()
end

-->8
--draw
function drawgame()
	cls(0)

	-- update_back_buffer()
	-- Render back buffer
	-- memcpy(SCREEN,BACK,SIZE)

	camera(flr(cx)-64,flr(cy)-64)

	draw_map()
	-- draw_los_map()
	if showdistmap then drawdistmap() end
	drawparticles()
	drawenemies()
	camera()

	-- camera(-(px-1)*8,-(py-1)*8)
	-- camera((px-1)*8-60-4,(py-1)*8-60-4)
	-- f=(t\6)%6
	-- fx,fy=10,35
	-- fy+=3*sin(t/160)
	-- draw_glow(fx+5,fy+5,t,1256)
	-- circ(fx+4,fy+4,5,0)
	-- circ(fx+5,fy+5,5,0)
	-- circ(fx+4,fy+5,5,0)
	-- circ(fx+5,fy+4,5,0)
	-- -- circ(fx+5,fy+5,6,7)
	-- sspr(50-f*10,64,10,10,fx,fy,10,10)
	-- emit_orb(fx,fy)
	-- draw_sheen(fx,fy,t,0,0)
	-- draw_parts()
	-- update_parts()
	-- if bb<=0 then
	-- 	burst(fx+rndrng(3,6),fy+rndrng(3,6),20)
	-- 	bb=rndrng(30,400)
	-- else
	-- 	bb-=1
	-- end
	-- print('bb='..bb,40,40)

	drawplayer()

	draw_ui()
	if pmenustate==1 then drawpmenu() end
	if pmenustate==2 then drawbag() end
	ef_drawflash()

	drawdebug()
end

function draw_map()
	for x=1,mw do
		for y=1,mh do
			local seen,los=seenmap[x][y],losmap[x][y]
			if not seen then goto continue end

		  local tile=mget(x,y)
		  local floor=fget(tile,7)
			local sx,sy=0,0
			local fh,fv=false,false

		  -- randomly rotated floor
		  if floor then
			  f=ft[x][y]
			  fh,fv=f&1>0,f&2>0
			  if fh then sx=-1 end
			  if fv then sy=-1 end
			end

			if not los then
				for i=0,15 do pal(i,1) end
				-- if floor then fillp(0xaaaa.c) end
			end

			local wx,wy=tile_to_world(x,y)
			spr(tile,wx+sx,wy+sy,1,1,fh,fv)
			-- Exit
			if x==exit.x and y==exit.y then
				spr(32,wx,wy)
			end

			if not los then fillp() pal() end

			::continue::
		end
	end
end

-- function draw_los_map()
-- 	for x=1,mw do
-- 		for y=1,mh do
-- 			if not losmap[x][y] then
-- 		end
-- 	end
-- end

function drawplayer()
	if pf==0 then f=true else f=false end
	ps={3,4}
	ospr(3+flr((t)/40)%2,64+bx,64+by,0,1,1,f,false)
end

function drawenemies()
	for ce in all(e) do
		local x,y=tile_to_world(ce.x,ce.y)

		-- vis
		if not losmap[ce.x][ce.y] then goto continue end

		-- todo: cleanup tokens here
		-- shroom
		if ce.type==ETYPE_SHROOM then
			pal(1,ce.c)
			spr(ce.s[flr(ce.t/40)%#ce.s+1],x,y)
			pal()
		-- eyeball
		elseif ce.type==ETYPE_EYEBALL then
			spr(ce.s[flr(ce.t/40)%#ce.s+1],x,y)
			-- draw pupil that follows player
			vecx=px-ce.x
			vecy=py-ce.y
			ang=atan2(vecx,vecy)
			ox=cos(ang)*2.15
			oy=sin(ang)*2.15
			-- offset y by animation frame
			frame=flr(ce.t/40)%#ce.s
			if frame==0 then oy+=2
			elseif frame==1 then oy+=1
			elseif frame==2 then oy+=0
			elseif frame==3 then oy+=1 end
			circfill(x+3+ox,y+3+oy,2,0)
			pset(x+3+ox,y+3+oy,7)
		-- colored enemies
		else
			pal(7,ce.c)
			spr(ce.s[flr(ce.t/40)%#ce.s+1],x,y)
			pal()
		end

		::continue::

		if ce.state==ESTATE_ALERTED then print('!',x+3,y-8,10) end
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

function draw_ui()
	-- borders, tl,tr,bl,br
	spr(13,0,0)
	spr(13,120,0,1,1,true)
	spr(13,0,120,1,1,false,true)
	spr(13,120,120,1,1,true,true)

	-- hp
	hx,hy=4,3
	hp=php
	for heart=1,ceil(pmhp/2) do
		s=22+mid(0,hp,2)
		spr(s,hx+8*(heart-1),hy)
		hp-=2
	end
	outlinetext(php..'/'..pmhp,hx+2,hy+6,8,0)

	fillp(0x5a5a.c)
	line(0,117,128,117,6)
	fillp()
	outlinetext('level '..cl,3,120,8)
	outlinetext('turn '..levelturn,50,120,8)

	drawspeech()
	draw_event_log()
end

function drawpmenu()
	local x,y=63+4,63+4
	local w,h=50,30
	local halfw,halfh=w\2,h\2

	fillp(0x5a5a.c)
	rectfill(0,40,128,104,1)
	fillp()
	rect(-1,40,129,104,7)

	local hc=9
	outlinetext("⬆️",x-2,y-11,pmenudir==3 and hc or 7,0)
	outlinetext("⬇️",x-2,y+9,pmenudir==4 and hc or 7,0)
	outlinetext("⬅️",x-13,y-1,pmenudir==1 and hc or 7,0)
	outlinetext("➡️",x+8,y-1,pmenudir==2 and hc or 7,0)

	local pad,gap=20,4
	for i,pmenuarm in ipairs(pmenu) do
		local xdir,ydir=dirx[i],diry[i]
		local cx=xdir>0 and x+pad or x-pad+2
		local cy=ydir>0 and y+pad-2 or y-pad
		local mx,my=0,0
		for j,s in ipairs(pmenuarm) do
			local w=#s*4-1
			if xdir==1 then
				mx,my=cx,y-1
				cx+=w+gap
				s=s..' ['..get_bag_count()..']'
			elseif xdir==-1 then
				mx,my=cx-w,y-1
				cx-=w+gap
			elseif ydir==1 then
				mx,my=69-w/2,cy
				cy+=8
			elseif ydir==-1 then
				mx,my=69-w/2,cy
				cy-=8
			end
			if i==pmenudir and pmenuidx==j then c=9 else c=7 end
			outlinetext(s,mx,my,c,0)
		end
	end
end

function drawbag()
	local w,h=90,128
	local x,y=128-w,0
	local pad=4
	cc=split("0,7,0")

	-- background fill
	rectfill(x,y,x+w,y+h,5)
	-- concentric borders
	for i=0,3 do
		rect(x+i,y+i,x+w-i,y+h-i,cc[i])
	end
	outlinetext('bag',x+10,y,7,0)

	if #pi==0 then
		outlinetext('empty',74,57,7,0)
	else
		local ix,iy=x+4,y+0
		for idx,item in ipairs(pi) do
			local id,qty=item[1],item[2]
			local s=' '..qty..'X '..items[id][1]
			outlinetext(s,ix+pad,iy+idx*8,7,0)
			if pmenuidx==idx then
				outlinetext('>',ix+pad-2,iy+idx*8,8,0)
			end
		end
	end

	-- button prompts
	outlinetext('❎ close  🅾️ confirm',x+6,118,7,0)

	-- rounded corners
	pset(x+2,y+2,0)
	pset(x+w-2,y+2,0)
	pset(x+2,y+h-2,0)
	pset(x+w-2,y+h-2,0)
end

function drawspeech()
	if speech~='' then
		local x=118-(5*#speech)-10
		local y,c=8,5
		rect(x,y,x+#speech*4+12,y+10,5)
		print(speech,x+12,y+3)
		pal(7,6)
		spr(19,x+2,y+1)
		pal()
	end
end

function draw_event_log()
	-- works but is backwards lol
	-- local x,y,w,h=0,70,120,112
	-- local pad=2
	-- local cur_chars=0
	-- local char_width=5
	-- local chars_per_line=w\char_width
	-- rect(x,y,w,h,7)

	-- for cur_log in all(event_log) do
	-- 	local split_str=split(cur_log.s,' ',false)
	-- 	for idx,word in ipairs(split_str) do
	-- 		local is_last_word=idx==#split_str
	-- 		if is_last_word then word=word..'.' end
	-- 		if cur_chars+#word>chars_per_line then
	-- 			y+=6
	-- 			cur_chars=0
	-- 		end
	-- 		outlinetext(word,x+pad+cur_chars*char_width,y+pad,10,0)
	-- 		cur_chars+=#word
	-- 	end
	-- end

	local x,y,w,h=0,70,126,112
	local pad=2
	local pc,sc=10,13
	rect(x,y,w,h,7)

	for idx,cur_log in ipairs(event_log) do
		local ss='['..cur_log.turn..'] '..cur_log.s
		log('a='..cur_log.turn..',b='..totalturns+levelturn)
		local c=cur_log.turn==totalturns+levelturn-1 and pc or sc
		outlinetext(ss,x+pad,y+pad+(idx-1)*6,c,0)
	end
end

function drawgameover()
	cls(8)
	s='you died'
	outlinetext(s,centerx(s),60,7,0)
end

function drawwin()
	cls(11)
	s='you win!'
	outlinetext(s,centerx(s),60,7,0)
end

function drawdebug()
	if bdrawdebug then
		dl={
			't='..t,
			'cpu='..stat(),
			-- 'pmenudir='..pmenudir,
			-- 'pmenuidx='..pmenuidx
			'pmenustate='..pmenustate
		}
		local bx,by,w,h,c=4,20,4,4,6

		-- calc layout of background window
		for i,item in ipairs(dl) do
			nw=#item*4+i+1
			if nw>w then w=nw end
		end
		h+=#dl*6+#dl

		myrect(bx,by,w,h,false,6)
		myrect(bx+1,by+1,w-2,h-2,true,1)
		for i,item in ipairs(dl) do
			local x,y=bx+3,(by-1)+i*6
			print(item,x,y,c)
		end
		outlinetext('debug',bx+3,by-2,7,0)

		-- print(stat(),100,120)
	end
end

function drawdistmap()
	s="0123456789abcdefghijklmnopqrstuvwxyz"
	distpal={11,10,9,8,14,12,13}
	numperband=2
	for x=1,mw do
		for y=1,mh do
			if distmap[x][y] then
				d=distmap[x][y]
				local color=distpal[mid(1,ceil(d/numperband),#distpal)]
				print(s[distmap[x][y]+1],(x-1)*8+2,(y-1)*8+1,color)
			end
		end
	end
end

function myrect(x,y,w,h,f,c)
	if f then
		rectfill(x,y,x+w,y+h,c)
	else
		rect(x,y,x+w,y+h,c)
	end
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

function outlinetext(s,x,y,c,oc)
	print(s,x-1,y,oc)
	print(s,x+1,y,oc)
	print(s,x,y-1,oc)
	print(s,x,y+1,oc)
	print(s,x,y,c)
end

-->8
-- anim
function tick_camera_player()
	-- camera
	local tx,ty=tile_to_world(px,py)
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

function createparticles(type,dx,dy)
	if type==PTYPE_WALL_BUMP then c=7 cnt=4
	elseif type==PTYPE_PE_FIGHT then c=8 cnt=6
	elseif type==PTYPE_PE_FIGHT_KILL then c=8 cnt=25
	end

	-- set particle origin
	ox,oy=4+4*dx,4+4*dy

	for i=0,cnt do
		-- directional velocity
		if dx==0 then pvx=rndrng(-2,2) else pvx=dx*rnd(7) end
		if dy==0 then pvy=rndrng(-2,2) else pvy=dy*rnd(7) end
		local x,y=tile_to_world(px,py)
		add(p,{x=x+ox,y=y+oy,vx=pvx,vy=pvy,t=9,c=c})
	end
end

function ef_bump(dx,dy)
	bumping=true
	bty=dy*3
	btx=dx*3
end

function ef_flash(c)
	ef.flash={on=true,t=2,c=c}
end

-->8
--game
function loadlevel()
	generate_map()
	prettify_map()
	init_vis_maps()
	update_vis_maps()
	levelturn=1
	ef.flash={on=false,t=0}
end

function generate_map()
	-- make rooms
	for x=1,mw do
		ft[x]={}
		for y=1,mh do
			-- map edge
			if x==1 or x==mw or y==1 or y==mh then tile=16
			-- wall
			-- elseif flr(rnd(100))<25 then tile=16
			elseif flr(rnd(100))<11 then tile=16
			-- floor
			else
				tile=1
			end
			mset(x,y,tile)
			ft[x][y]=frnd(4)
		end
	end

	-- place enemies
	-- num=rndrng(5,9)
	num=4
	e={}
	for i=1,num do
		enemy=newenemy()
		willadd=true
		done=false
		cnt=0
		while done==false do
			loc=rndmapcoord()
			if map_istileopen(loc.x,loc.y) and map_distp(loc)> 3 then
				enemy.x,enemy.y=loc.x,loc.y
				done=true
			end
			cnt+=1
			if cnt>20 then
				log('no tile to put enemy, skipping')
				willadd=false
				done=true
			end
		end
		if willadd then add(e,enemy) end
	end

	-- place spawn
	px,py=2,2

	-- place exit
	done=false
	-- try to place this many tiles away. reduce if it can't find a place.
	tdist=8
	cnt=0
	while done==false do
		exit=rndmapcoord()
		if map_istileopen(exit.x,exit.y)==true and map_distp(exit)>tdist then
			done=true
		end
		cnt+=1
		if cnt>(mw-1)*(mh-1) then
			tdist-=1
			cnt=0
		end
	end

	generate_distmap()
end

function init_vis_maps()
	for x=0,mw+1 do
		losmap[x],seenmap[x]={},{}
		for y=0,mh+1 do
			losmap[x][y],seenmap[x][y]=false,false
		end
	end
end

function prettify_map()
	for x=1,mw do
		for y=1,mh do
			tile=mget(x,y)
			-- floor
			-- if tile==1 then
			-- 	if rndrng(1,100)<35 then
			-- 		ntile=rndpick(tt_floor)
			-- 	elseif rndrng(1,100)<60 then
			-- 		ntile=1
			-- 	else
			-- 		ntile=2
			-- 	end
			-- 	mset(x,y,ntile)
			-- end
		end
	end
end

function nextlevel()
	cl+=1

	if cl>=2 and cl<=4 then
		loadlevel()
	else
		win()
	end
end

-- returns true if vis can NOT see thru tile, false otherwise
function map_is_tile_solid(x,y)
	return fget(mget(x,y),0)
end

function map_istileopen(x,y,excludeplayer)
	tile=mget(x,y)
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

function map_moverandom(e)
	done,c=false,0
	d=frnd(4)+1
	while not done and c<4 do
		nx=e.x+dirx[d]
		ny=e.y+diry[d]
		if map_istileopen(nx,ny) then
			done=true
			e.x,e.y=nx,ny
		end
		d=d%4+1
		c+=1
	end
end

function map_isnexttoplayer(x,y)
	if x==px and (y==py+1 or y==py-1) or
		 y==py and (x==px+1 or x==px-1) then
		 	return true
	else
		return false
	end
end

function map_moveatplayer(e)
	-- build list of choices
	ex,ey=e.x,e.y
	choices={}
	for i=1,4 do
		local x,y=ex+dirx[i],ey+diry[i]
		if map_isinbounds(x,y) then
			if not fget(mget(x,y),0) then -- not wall
				if map_istileopen(x,y) then
					if distmap[ex] and distmap[ex][ey] then
					add(choices,{x=x,y=y})
					end
				end
			end
		end
	end

	-- no path to player, try to get closer
	if #choices==0 then
		log('nowhere to move enemy, will try to get closer')
		-- todo
	end

	-- choose lowest distance
	lowestv=999
	nx,ny=-1,-1
	for c in all(choices) do
		local x,y=c.x,c.y
		local d=distmap[x] and distmap[x][y]
		if d and d<lowestv then lowestv,nx,ny=distmap[x][y],x,y end
	end
	if nx~=-1 and ny~=-1 then
		log('should move enemy at '..ex..','..ey..' to '..nx..','..ny)
		e.x,e.y=nx,ny
	end
end

function map_distp(e)
	-- Chebyshev distance from enemy to player
	res=max(abs(px-e.x),abs(py-e.y))
	return res
end

-- function map_distcard(x1,y1,x2,y2)
--  res=-1
--  if y1==y2 then res=abs(x1-x2) end
--  if x1==x2 then res=abs(y1-y2) end
--  return res
-- end

function can_target_player(e)
	res=false
	dx,dy=abs(e.x-px),abs(e.y-py)
	tdist=1
	if e.type==ETYPE_EYEBALL then tdist=2 end
	-- log('tdist='..tdist..' dx,dy='..dx..','..dy)
	if dx<=tdist and dy==0 or dx==0 and dy<=tdist then
		res=true
	end
	return res
end

function map_isplayerattile(x,y)
	return x==px and y==py
end

function map_isinbounds(x,y)
	if x>0 and x<=mw and y>0 and y<=mh then return true else return false end
end

function generate_distmap()
	-- non recursive bfs dist map
	distmap={}
	for x=1,mw do
		distmap[x]={}
	end
	q={{x=px,y=py,d=0}} -- queue
	v={[py*mw+px]=1} -- visited
	depth=0
	done=false
	while not done do
		local tx,ty,td=q[1].x,q[1].y,q[1].d
		deli(q,1)
		for i=1,4 do
			local ntx,nty=tx+dirx[i],ty+diry[i]
			-- bounds check
			if map_isinbounds(ntx,nty) then
				-- visited check
				if not v[nty*mw+ntx] then
					-- wall check
					if not fget(mget(ntx,nty),0) then
						add(q,{x=ntx,y=nty,d=td+1})
					end
				end
				v[nty*mw+ntx]=1
			end
		end

		distmap[tx][ty]=td

		depth+=1
		if #q==0 then done = true end
	end
end

function update_vis_maps()
	local ttt={} -- tiles to trace

	-- range test
	-- todo: build set from quads or octants from player, instead of
	-- scanning whole map
	local vr=4 -- view radius in tiles
	for x=0,mw do
		for y=0,mh do
			local xd,yd=unpack(vec2_dist(px,py,x,y))
			local h=pythag_fast(xd,yd)
			local in_range=h<vr+0.5
			losmap[x][y]=in_range
			if in_range then
				-- seenmap[x][y]=true
				add(ttt,split(x..','..y))
			end
		end
	end

	-- for each tile in the vis set
	for tile in all(ttt) do
		local tx,ty=unpack(tile)
		-- problem: rays test middle of tiles, often blocked when visible
		-- solve by testing tile center + corners, using offsets
		-- if any ray is visible then its its visible
		local offsets={{0,0},{-.4,-.4},{.4,-.4},{-.4,.4},{.4,.4}}
		local visible=false
		for o in all(offsets) do
			visible=false
			local ox,oy=unpack(o)
			local dx,dy=tx-px+ox,ty-py+oy
			local major=max(abs(dx),abs(dy))
			local blocked=false

			-- trace ray from player to tile
			for i=0,major do
				-- for every int step over major, t=% of step to major
				local t=major==0 and 0 or i/major
				-- each ray is base + percent to max, 0.5 offset moves line to tile center
				local rx,ry=flr(px+dx*t+0.5),flr(py+dy*t+0.5)
				if map_is_tile_solid(rx,ry) and not (rx==tx and ry==ty) then
					blocked=true
					goto break1
				end
			end -- for raycast
			::break1::

			if not blocked then
				visible=true
				goto break2
			end
		end -- for each offset
		::break2::

		-- final vis
		losmap[tx][ty]=visible
		if visible then seenmap[tx][ty]=true end
		-- if not blocked then
			-- seenmap[tx][ty]=true
		-- end
		-- s=blocked and 1 or 0
		-- log('tile '..tx..','..ty..' blocked='..s)
	end -- for each tile in vis set
end

function turn(dx,dy)
	origturn=levelturn
	log('begin turn '..origturn)
	advanced=true
	if abs(dx)>0 or abs(dy)>0 then
		advanced=move_player(dx,dy)
	else
		speech='waiting...'
	end

	if advanced then
		if isplayeronexit() then nextlevel() return end

		generate_distmap()
		update_enemies()
		levelturn+=1
	end

	if php<=0 then
		gameover()
	end

	log('end turn '..origturn)
	log('')
end

function move_player(dx,dy)
	nx=px+dx
	ny=py+dy

	-- player face
	if dx<0 then pf=0 elseif dx>0 then pf=1 end

	-- map edges
	if nx<1 or nx>mw or ny<1 or ny>mh then
		lastdebug='edge'
		return false
	end

	-- enemies
	for ce in all(e) do
		if nx==ce.x and ny==ce.y then
			lastdebug='enemy'
			attack_pe(ce,dx,dy)
			ef_bump(dx,dy)
			return true
		end
	end

	tile=mget(nx,ny)
	-- wall
	if fget(tile,0) then
		lastdebug='wall'
		words=split("ouch!,oof!,bam!,whyy?,=(")
		speech=rndpick(words)
		ef_bump(dx,dy)
		createparticles(PTYPE_WALL_BUMP,dx,dy)
		return false
	-- exit
	elseif nx==exit.x and ny==exit.y then
		lastdebug='exit'
		speech='made it!'
		px,py=nx,ny
		return true
	end

	-- move to tile
	if fget(mget(nx,ny),0)==false then px,py=nx,ny end
	update_vis_maps()

	log('player moved '..px..','..py)
	lastdebug=''
	speech=''

	return true
end

function isplayeronexit()
	if px==exit.x and py==exit.y then return true else return false end
end

-- attack player to enemy
function attack_pe(ce,dx,dy)
	local hit=roll(66)
	if not hit then
		add_event_log('missed '..ce.sn)
		return
	end

	ce.hp-=patk
	local s='hit '..ce.sn..' for '..patk
	-- s='player hits enemy for '..patk
	if ce.hp<=0 then
		s=s..', killed!'
		createparticles(PTYPE_PE_FIGHT_KILL,dx,dy)
		ef_flash(6)
		lootenemy(ce)
		del(e,ce)
		-- dobrokenexplody(dx,dy)
		-- s=s..', enemy dies!'
		speech='woohoo!'
	else
		createparticles(PTYPE_PE_FIGHT,dx,dy)
		-- s=s..', '..ce.hp..'/'..ce.mhp..' remaining'
		speech='die!'
		speech='die '..ce.n..'!!'
	end

	add_event_log(s)
end

function newenemy()
	-- actturn=act every x turn
	choice=frnd(5)
	-- choice=3
	-- todo: cleanup tokens here
	if choice==0 then -- ghost
		ne={type=ETYPE_GHOST,n='ghost',mhp=4,hp=4,atk=1,s={48,49},c=7}
	elseif choice==1 then -- blob
		cs={8,11,12,10}
		c=cs[frnd(#cs)+1]
		ne={type=ETYPE_BLOB,n='blob',mhp=4,hp=4,atk=1,s={50,51},c=c}
	elseif choice==2 then -- shroom
		cs={8,11}
		c=cs[frnd(#cs)+1]
		ne={type=ETYPE_SHROOM,n='shroom',mhp=4,hp=4,atk=2,s={52,53},c=c}
	elseif choice==3 then -- eyeball
		ne={type=ETYPE_EYEBALL,n='eyeball',mhp=4,hp=4,atk=1,rng=2,s={54,55,56,57},c=0}
		-- ne={type=ETYPE_EYEBALL,n='eyeball',mhp=12,hp=12,atk=2,s={54,55},c=0}
	elseif choice==4 then -- bapple
		ne={type=ETYPE_BAPPLE,n='bapple',mhp=4,hp=4,atk=1,s={38,39},c=0}
	end
	if ne.sn==nil then ne.sn=ne.n end
	ne.gameupdate=update_enemy_basic
	ne.acc=50
	ne.attack=attack_ep_basic
	ne.t=frnd(25)
	ne.turn=1
	ne.state=ESTATE_IDLE
	return ne
end

function update_enemies()
	for ce in all(e) do
		if ce.gameupdate ~= nil then
			ce.gameupdate(ce)
		end

		::continue::
		ce.turn+=1
	end
end

-- basic enemy update for a single game turn
--  idle > alert > move towards player > attack
function update_enemy_basic(e)
	state=e.state
	if state==ESTATE_IDLE then
		map_moverandom(e)
		if map_distp(e)<4 then e.state=ESTATE_ALERTED end
	elseif state==ESTATE_ALERTED then
		e.state=ESTATE_CHASING
		state=e.state
	end

	if state==ESTATE_CHASING then
		if map_isnexttoplayer(e.x,e.y) then
			e.attack(e)
		else
			map_moveatplayer(e)
		end
	end
end

function attack_ep_basic(e)
	local hit=roll(e.acc)
	if not hit then
		add_event_log(e.sn..' missed')
		return
	end

	ef_flash(8)
	add_event_log(e.sn..' hit for '..e.atk)
	php-=e.atk
end

function lootenemy(e)
	-- local LT_ENEMY_BASIC=1
	-- lt={
	-- 	-- item id, qty
	-- 	LT_ENEMY_BASIC=split("1,2")
	-- }
	if frnd(100)<25 then
		add_to_bag(1,1)
	end
	-- add_to_bag(2,1)
	-- add(pi,split(itemid..','..qty))
end

function add_to_bag(id,qty)
	for i in all(pi) do
		if i[1]==id then
			i[2]+=qty
			return
		end
	end
	add(pi,{id,qty})
end

function get_bag_count()
	local r=0
	for i in all(pi) do
		r+=i[2]
	end
	return r
end

function open_bag()
	pmenustate=2
	pmenuidx=1
	if #pi==0 then return end
end

function use_item(id)
	for idx,i in ipairs(pi) do
		if i[1]==id then
			local qty=i[2]
			if qty>1 then
				i[2]-=1
			else
				deli(pi,idx)
			end
			apply_item(i[1])
			goto break1
		end
	end
	::break1::
end

function apply_item(id)
	local s=items[id][1]
	if id==1 then
		refill_hp(5)
	elseif id==2 then
		refill_hp(10)
	end
	log('used '..s)
end

function refill_hp(hp)
	php=min(php+hp,pmhp)
end

function gameover()
	fdraw=drawgameover
end

function win()
	fdraw=drawwin
end

-- roll 1-100, pct=% chance to return true
function roll(pct)
	local need=100-pct
	local r=frnd(100)+1
	-- log('rolled '..r..', needed '..need)
	return r<=pct
end

-->8
--input
function input()
	if not btn(5) then lock=false end
	if pmenustate==0 then
		gameinput()
	elseif pmenustate==1 then
		pmenuinput()
	elseif pmenustate==2 then
		baginput()
	end
end

function gameinput()
	for i=0,3 do
		if btnp(i) then turn(dirx[i+1], diry[i+1]) end
	end
	-- if btnp(4) and not lock then -- o
	-- 	turn(0,0)
	-- end
	if btn(5) and not lock then -- x
		pmenustate=1
		pmenudir=4
		pmenuidx=1
		lock=true
	end
end

function pmenuinput()
	for i=0,3 do -- dirs
		if btnp(i) then
			if pmenudir==0 then -- first dir choice
				pmenudir=i+1
				pmenuidx=1
			elseif i+1~=pmenudir then -- changed dir choice
				pmenudir=i+1
				pmenuidx=1
			elseif #pmenu[i+1]>pmenuidx then -- same dir choice
				pmenuidx+=1
			end
		end
	end

	-- execute selected menu item
	if not btn(5) then -- o
		local dir,idx=pmenudir,pmenuidx
		pmenudir,pmenustate,pmenustate=0,0,0

		-- left
		if dir==1 then
			if idx==1 then showdistmap=not showdistmap end
			if idx==2 then bdrawdebug=not bdrawdebug end
		end
		-- right
		if dir==2 then open_bag() end
		-- up
		if dir==3 then end
		-- down
		if dir==4 then
			-- wait
			if idx==1 then turn(0,0) end
		end
	end
end

function baginput()
	-- close
	if btnp(4) then
		pmenustate=0
		lock=true
	end

	if #pi==0 then return end

	-- nav
	if btnp(2) then
		pmenuidx=max(pmenuidx-1,1)
	elseif btnp(3) then
		pmenuidx=min(pmenuidx+1,#pi)
	end

	-- submit
	if btnp(5) then
		use_item(pi[pmenuidx][1])
		pmenustate=0
		lock=true
	end
end

-->8
--tools
function log(s)
	printh(s, './log.txt')
end

function logl(ll,s)
	printh(s, './log'..ll..'.txt')
end

function add_event_log(s)
	printh('cl: '..s, './log.txt')
	local entry={turn=totalturns+levelturn,s=s}
	add(event_log,entry)
	if #event_log>event_log_maxlen then deli(event_log,1) end
end

function frnd(h)
	return flr(rnd(h))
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

function tile_to_world(x,y)
	-- maps tile coords to world coords (pixels)
	return unpack({(x-1)*8,(y-1)*8})
end

function centerx(s)
	return 128/2-(#s*4)/2
end

function vec2_dist(x1,y1,x2,y2)
	return {abs(x1-x2),abs(y1-y2)}
end

function pythag_fast(x,y)
	-- alpha max + beta min algo
	return max(x,y)*0.9609+min(x,y)*0.3984
end

-- function vec2length(x,y)
-- 	return sqrt(x*x+y*y)
-- end

-- function vec2sub(x1,y1,x2,y2)
-- 	return {x1-x2,y1-y2}
-- end

-- function vec2normalize(x,y,h)
-- 	return {x/h,y/h}
-- end

-- broken drippy code, doesn't quite work but we can FIX IT
-- SCREEN = 0x6000
-- -- BACK = 0x8000
-- BACK = 0xA000
-- SIZE = 0x2000 -- 8k
-- sw = 128
-- sh = 128
-- ppx = sw/2
-- ppy = sh/2
-- ppx=64
-- ppy=64

-- function dobrokenexplody(dx,dy)
-- 	sn=4
-- 	poke(0x5F55, BACK>>8)
-- 	log('dx,dy='..dx..','..dy)
-- 	if rnd() < 1.4 then
-- 		cx=ppx+8
-- 		cy=ppy+4
-- 		rc=rnd()*7+3
-- 		for i=0,rc do
-- 			if dx==0 then
-- 				rx=rndrng(-25,25)
-- 				ry=dy*rndrng(20,64)
-- 			elseif dy==0 then
-- 				rx=dx*rndrng(20,64)
-- 				ry=rndrng(-25,25)
-- 			end
-- 			r=rnd()*5
-- 			line(cx, cy, ppx+rx, ppy+ry, 8)
-- 			circfill(ppx+rx, ppy+ry, r, 8)
-- 			circ(ppx+rx, ppy+ry, r+1, 2)
-- 			circ(ppx+rx, ppy+ry, r+2, 1)
-- 			circ(ppx+rx, ppy+ry, r+3, 0)
-- 		end
-- 	end
-- 	poke(0x5F55, SCREEN>>8)
-- end

-- function update_back_buffer()
-- 	ROW_BYTES=64
-- 	DRIP_CLEAR_RATE=0.4 -- chance drip will clear
-- 	DRIP_DARKEN_RATE=0.25 -- chance drip will darken

-- 	-- Constant dripppy, and tests drawing API after a remap
-- 	-- poke(0x5F55, BACK>>8)
-- 	-- line(ppx+4,ppy+4,ppx+11,ppy+4,rnd()*5)
-- 	-- poke(0x5F55, SCREEN>>8)

-- 	for i=1,160 do
-- 		bbx=rnd()*ROW_BYTES -- 0..63 (2 pixels per byte)
-- 		bby=rnd()*sh        -- 0..127
-- 		use_hi=rnd() < 0.5 -- pick hi or lo nibble

-- 		addr = BACK + bby * ROW_BYTES + bbx
-- 		c = peek(addr)
-- 		c_above = peek(addr - ROW_BYTES)

-- 		-- Clear pixel
-- 		if rnd() < 0.1 then
-- 			poke(addr, 0)
-- 		-- Drip, take color from above (or clear)
-- 		else
-- 			drip_len = rnd()*8
-- 			if rnd() < DRIP_CLEAR_RATE then c_above=0 end -- clear drip
-- 			if rnd() < DRIP_DARKEN_RATE and c_above>1 then c_above=1 end -- darken drip

-- 			-- High nibble (left pixel)
-- 			if rnd() < 0.5 then
-- 				for i=0,drip_len do
-- 					poke(addr + (ROW_BYTES*i), (c_above & 0xF0) | (c & 0x0F))
-- 				end
-- 			-- Low nibble (right pixel)
-- 			else
-- 				poke(addr, (c_above & 0x0F) | (c & 0xF0))
-- 				for i=0,drip_len do
-- 					poke(addr + (ROW_BYTES*i), (c_above & 0x0F) | (c & 0xF0))
-- 				end
-- 			end
-- 		end
-- 	end
-- end

-- function cleardrippy()
-- 	memset(BACK,0,SIZE)
-- end

__gfx__
00000000000000000000000000bbbb00000000000000000000000000000000000550500005500550555000005505000055500000aa999999aa99999900000000
0000000000000000000000000bbbbbbb00bbbb000000000000000000000000005000005050000050550500005000000050050000a0000000a090004000000000
0070070000000000000000000b71b7100bbbbbbb0000000000000000000000005005005000000000500500005000000050000000900000009494990000000000
0007700000050000000000000bbbbbb00b17b1700000000000000000000000000050500000050000055500000000050005050000900000009090000000000000
0007700000000000000000000bbb11b00bbbbbb00000000000000000000000005005005050000050000000005000050000000000900000009090000000000000
0070070000000000000000000bbbbbb00bbbbbb00000000000000000055050005000005050000050000000000005050000000000900000009090000000000000
00000000000000000000000000b00b0000b00b000000000000000000000000000550555000005500000000000000000000000000900000009400000000000000
00000000000000000000000000bb0bb000bb0bb00000000000000000000000000000000000000000000000000000000000000000900000009000000000000000
60666060700000077700007700000000155555100000000000000000000000000000000000000000555005000000000000000000000000000000000000000000
0000000070777707707aaa070777777054454450000000000e8088000e8088000e80880000000000500000000000000000000000000000000000000000000000
666066607707707707a99a90700707075445445000333330e0080080e8880080e888888000000000000000000000000000000000000000000000000000000000
00000000770880770a97a490777070775405045003344433e0000080e8800080e888888000000000500000000000000000000000000000000000000000000000
60666060708e88070a9aa4900777777054d5d4503340044380000080888000808888888000000000000005000000000000000000000000000000000000000000
0000000008e888800aa44a9000770000544544503400004308000800088008000888880000000000000050000000000000000000000000000000000000000000
66606660088888807099990707000000555555503470704300808000008080000088800000000000000000000000000000000000000000000000000000000000
00000000700000077700007700000000000000004000000400080000000800000008000000000000000000000000000000000000000000000000000000000000
11111110000000001111111100000000000000000000000000040b0000000000088744400f7644420000006c000444400000056700bb30000000000000000000
1000000000000000100000000000000000000000007777000004b00000b0400088877400fe86d200000007cc844400700000002600b030000007710000000000
16000000000000001660000000000000000000000777777000888800000b4000788870007882000000107cc0880007000000040500003bb00077011000000000
160000000000000016600000000000000000000077877787080808800088880077800000662000000017cc004000700000004000000030b00070101000000000
1606600000000000166066000000000000000000777668770888888008808080460000004d0000000011c00040070000d9840000000030000010101000000000
160660000000000016606600000000000000000078766777080f08800e8888e0440000004200000000d111004070000000480000000030000011011000000000
160660600000000016606606000000000000000007878770080008800880d0804000000040000000010000004700000098090000000444000001110000000000
000000000000000016606606000000000000000000778700008888000088880000000000200000001000000000000000090d0000004444400000000000000000
007777000000000000000000000000000071710000000000000000000000000000666600000000000000000000000000000a0000000000000000000000000000
077777700077770000000000000000000111117000717100000000000066660006877780006666000000000000000000a2a0a2a0000000000000000000000000
077070700777777000000000007777000717171001111170006666000687778067766876068777800000000000000000a4aaa4a0000000000000000000000000
0770707007707070007777000770707000f0f00007171710068777806776687668766775677668760006000000000000a4a8a4a0000000000000000000000000
0777777007707070077070707770707700ffff0000f0f00067766876687667750687875068766775005760000000000000000000000000000000000000000000
0777777007777770077070777777777700ff0ff00fffff00687667750687875000558500068787500005000000000000a00000a0000000000000000000000000
070070700777777007777777777777770fffff0000ff0ff0068787500055850000000000005585000000000000000000aaaaaaa0000000000000000000000000
0000000007007070007777700777777000ffff0000ffff0000558500000000000000000000000000000000000000000000000000000000000000000000000000
d666666dd666666dd666616dd666666dd666666dd665666d00000000000000000000000000000000000000000000000000000000000000000000000000000000
6dddddd56dddddd56ddd51655dddddd56dddddd56dd1ddd500000000000000000000000000000000000000000000000000000000000000000000000000000000
6dddddd56ddd6dd56ddd16d5616dddd56d56d6d56d516dd500000000000000000000000000000000000000000000000000000000000000000000000000000000
6dddddd56ddd16d56dd516d5651dddd56d1dd1d56d1016d500000000000000000000000000000000000000000000000000000000000000000000000000000000
6dddddd56ddd51d16d516dd56516ddd56ddd65d5651001d500000000000000000000000000000000000000000000000000000000000000000000000000000000
6dddddd56ddd15516d16ddd56d5116d56d651dd56100016500000000000000000000000000000000000000000000000000000000000000000000000000000000
6dddddd56dddd1106516ddd56dd551656dddddd56100001500000000000000000000000000000000000000000000000000000000000000000000000000000000
d5555551d5111000d5155551d5111111d5555551d555555100000000000000000000000000000000000000000000000000000000000000000000000000000000
00ffff00006666000077770000ffff0000ffff0000000000077aa20007766200077aa200077aa200077aa200077aa20000000000000000000000000000000000
082822f00515116003151170094944f00d2d22f00000000070002a207000262070002a2070002a2070002a2070002a2000000000000000000000000000000000
8fefe882d6c6cdd137b7b3319fafa994df6f6dd200000000a200292062002520a2002920a2002920a2002920a200292000000000000000000000000000000000
08ee88200dccdd1003bb331009aa99400d66dd20000000002a222920262225202a2229202a2229202a2229202a22292000000000000000000000000000000000
008e820000dcd100003b3100009a940000d6d200000000000297920002575200029e9200029c9200029b9200029c920000000000000000000000000000000000
000e2000000c1000000b1000000a40000006200000000000007772000077720000ef820000c6120000b6320000b1820000000000000000000000000000000000
0000000000000000000000000000000000000000000000000007200000072000000820000001200000032000000a200000000000000000000000000000000000
00000000000000000000000000000000000000000000000000020000000200000002000000020000000200000002000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0eeeee200ddddd100bbbbb100aaaaa40066666200000000009999992000000000000000000000000000000000000000000000000000000000000000000000000
0e88f8200dccfc100b33f3100a99f94006ddfd200000000049222942000000000000000000000000000000000000000000000000000000000000000000000000
0e8f88200dcfcc100b3f33100a9f994006dfdd200000000049999942000000000000000000000000000000000000000000000000000000000000000000000000
0ef88e200dfccd100bf33b100af99a4006fdd6200000000049994442000000000000000000000000000000000000000000000000000000000000000000000000
0e88ee200dccdd100b33bb100a99aa4006dd66200000000049444442000000000000000000000000000000000000000000000000000000000000000000000000
02222220011111100111111004444440022222200000000046777722000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000024444442000000000000000000000000000000000000000000000000000000000000000000000000
0007f4000007f4000007f4000007f4000007f4000007f40000000000000000000000000000000000000000000000000000000000000000000000000000000000
00744740007447400074474000744740007447400074474000244100002441000024410000244100000000000000000000000000000000000000000000000000
004f7440004f7440004f7440004f7440004f7440004f7440006d2d00006d2d00006d25000065dd00000000000000000000000000000000000000000000000000
000ff400000ff400000ff400000ff400000ff400000ff400006e8d00006b3d00006cd500006a9d00000000000000000000000000000000000000000000000000
007cdf40007b3f40007e8f40007a9f4000765f40007d5f40006e8d00006b3d00006cd500006a9d00000000000000000000000000000000000000000000000000
07cccdf407bbb3f407eee8f407aaa9f4076665f407ddd5f4006e8d00006b3d00006cd500006a9d00000000000000000000000000000000000000000000000000
0fc7dd740fb733740fe788740fa799740f6755740fd75574006e8d00006b3500005cd500006a9d00000000000000000000000000000000000000000000000000
04fff74404fff74404fff74404fff74404fff74404fff7440006d0000006d000000f60000006d000000000000000000000000000000000000000000000000000
00022220000002222000000222200000022220000002222000000222200000000000000000000000000000000000000000000000000000000000000000000000
022eee8220022eee8220022eee8220022eee8220022eee8220022eee822000000000000000000000000000000000000000000000000000000000000000000000
027fa98820027f9a9820027f899820027f888820027f888820027f98882000000000000000000000000000000000000000000000000000000000000000000000
2efa9888822ef8a989822ef89aa9822ef889a9822ef88ee8822efa88888200000000000000000000000000000000000000000000000000000000000000000000
2e897788222e887788222e887789222e98779a222ea977a9222e9a77982200000000000000000000000000000000000000000000000000000000000000000000
2e887798222e887788222e987788222ea97789222e9a779a222e8977a92200000000000000000000000000000000000000000000000000000000000000000000
288889a22228989a8222289aa98222289a988222288ee88222288888a22200000000000000000000000000000000000000000000000000000000000000000000
02889a22200289a92220028998222002888822200288882220028889222000000000000000000000000000000000000000000000000000000000000000000000
02282222200228222220022822222002282222200228222220022822222000000000000000000000000000000000000000000000000000000000000000000000
00022220000002222000000222200000022220000002222000000222200000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000e8088000e8088000e80880000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000e0080080e8880080e888888000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000e0000080e8800080e888888000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000080000080888000808888888000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000008000800088008000888880000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000808000008080000088800000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000080000000800000008000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000040b0000000000088744400f764442000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000004b00000b0400088877400fe86d200000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000888800000b40007888700078820000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000008080880008888007780000066200000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000888888008808080460000004d000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000080f08800e8888e04400000042000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000080008800880d0804000000040000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000888800008888000000000020000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000066660000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000006666000687778000666600000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000666600068777806776687606877780000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000006877780677668766876677567766876000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000067766876687667750687875068766775000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000068766775068787500055850006878750000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000006878750005585000000000000558500000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000558500000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__gff__
0080800000000080808080808000000001000000000000008000800000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__map__
0000000000000000000000000000000000000000001010101010101010101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000404040404040404044000000001000001000000000001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000004040434040400040004000404040000000001010100000000000001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
4040404040404340404040444040404040400000001000000000000000001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
4040414040404240404040404045404140400000001000000000000000001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000004040404440400044004000404040000000001000000000000000001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000404040404040404042000000001000000000000000001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0040414200000000000000000000000000000000001000000000000000001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000041004200000000000000001000000000000000001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000001000000000000000001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000001010101010101010101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000025000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
