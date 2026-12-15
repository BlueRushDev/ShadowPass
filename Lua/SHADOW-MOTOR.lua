// A fraction of FLIB because I can
// Don't question it
rawset(_G, "collZCheck", function(m, n)
	return m.z < n.z+n.height and m.z+m.height > n.z
end)
rawset(_G, "cSpd", function(ang, spd, m)
	if m == nil then m = {scale=FRACUNIT} end
	spd = FixedMul(spd, m.scale)
	return FixedMul( cos(ang), spd ), FixedMul( sin(ang), spd )
	//returns x and y of calc
end)
rawset(_G, "cSpdEx", function(hang, vang, spd, m)
	if hang == nil then error("hAng missing", 2) end
	if vang == nil then error("vAng missing", 2) end
	if spd == nil then error("spd missing", 2) end
	if m == nil then m = {scale=FRACUNIT} end
	spd = FixedMul(spd, m.scale)
	local x = FixedMul( FixedMul( spd, cos(hang) ), cos(vang) )
	local y = FixedMul( FixedMul( spd, sin(hang) ), cos(vang) )
	local z = FixedMul( spd, sin(vang) )
	return x,y,z
	//returns x and y of calc
end)
rawset(_G, "vWrapSuper", function(n, min, max) // Wraps around even better (?)
	if min > max then
		min,max = max,min
	end
	local dist = abs(min - max)+1
	while n > max do n = n - dist end
	while n < min do n = n + dist end
	return n
end)
rawset(_G, "vApproach", function(n, target, step, overshoot) // Tries to reach target
	if step == 0 then return n end
	local dist = vDist(n, target)
	if step > 0 and abs(step) > dist and overshoot ~= true then step = dist end
	local tstep = step
	
	if n > target then tstep = -$ end
	
	return n + tstep
end)
rawset(_G, "vDist", function(v, t) // Returns numerical distance between two values
	return abs(v - t)
end)

-- & wuz here

if devparm then
	if not AddBikeTvInteraction then error("SOMETHING HORRIBLE HAS HAPPENED. EVACUATE") end
end
AddBikeTvInteraction("shadow", function(m, v1, v2, golden)
	local p = m.player
	if p.shadow then // Duh.
		p.shadow.bike = $ + 45*TICRATE
		if p.sbike and not golden then
			p.sbike.starttime = p.shadow.bike -- (extend)
		end
	end
end)

local ANHOURLOL = TICRATE*60*60
local ringBikeHeal = TICRATE -- time gain per ring, originally 12
local killBikeHeal = TICRATE -- time gain per kill, originally -18

local bikefile = "client/shadow/nutz.dat"
local maggyk = "Ive come to make an announcement Shadow the Hedgehogs a bitch-ass motherfucker He pissed on my fucking wife Thats right He took his hedgehog fuckin quilly dick out and he pissed on my FUCKING wife and"
local function magic(s) // minimal cypher because i suck at making one, also bc what's the point
	local xd = {}
	for i=1,#s do xd[#xd+1]=s:sub(i,i) end
	for i=1,#xd,2 do xd[i],xd[i+1]=xd[i+1] or "",xd[i] or "" end
	return table.concat(xd, "")
end
local function dothClientHathBikeFile()
	local f = io.openlocal(bikefile, "r")
	if not f then return end
	local r = f:read("*a")
	f:close()
	return r
end
local function dothClientHathBikeAbility(comp)
	return magic(maggyk) == comp
end
local function writeBikeFile(se)
	local f = io.openlocal(bikefile, "w")
	f:write(se)
	f:close()
end

local function VERDICT(p,r)
	if p._bkstat then
		--print("VERDICT ALREADY DEALT FOR THIS PLAYER")
	else
		if type(r) ~= "number" then error("NO",2);return end
		--print("NEW VERDICT "..r)
		p._bkstat = true
		p._bkresult = r
	end
end
COM_AddCommand("key", function(p,s)
	--print("KEY CALL")
	if s ~= nil then
		if s == "\116\097\099\116\105\099\097\108" then
			if p.sbike then p.sbike["\116\097\099\116\105\099\097\108"] = true;S_StartSound(p.mo,sfx_politi);S_ChangeMusic("BKMEME",true,p) end
		end
		if not p._bkstat then
			--print("INPUT")
			VERDICT(p,s == "-1" and -1 or magic(maggyk) == s and 1 or 0)
		else
			--print("BIT LATE INNIT")
		end
	else
		if p._bkstat then CONS_Printf(p,"VERDICT "..p._bkresult)
		else CONS_Printf(p,"AWAITING VERDICT") end
	end
end,0)

local cvFever
if CBW_Battle
	cvFever = CV_RegisterVar({"shadowfever", "Off", CV_NETVAR|CV_SHOWMODIF, CV_OnOff})
else
	cvFever = CV_RegisterVar({"shadowfever", "On", CV_NETVAR|CV_SHOWMODIF, CV_OnOff})
end

local TMPWARN = TICRATE*4

local CONTRELS = PF_ANALOGMODE|PF_DIRECTIONCHAR

local localcams = {}

local function Bikent(p)
	//print("bikent")
	p.viewrollangle = 0
	p.pflags = $ & ~(PF_FORCESTRAFE)
	P_RestoreMusic(p)
	p.sbike = nil -- Destroy bike info if not in one
end

local obamaDirective = {
	"up","up","down","down","left","right","left","right","spin","jump"
} -- Forward -  Forward - Back - Back - Left - Right - Left - Right - Spin - Jump

local function monitorMapwise() -- header.shadowfever
	local t = mapheaderinfo[gamemap].shadowfever
	if t == nil then return true end
	t = t:lower()
	return not (t == "no" or t == "n" or t == "0")
end
local function monitorServerwise()
	return cvFever.value == 1
end
local function canPlayersLootMonitors()
	return monitorServerwise() and monitorMapwise()
end
local function notifyMonitorAvailability(p)
	local notinmap = not monitorMapwise()
	local notinserver = not monitorServerwise()
	if notinserver then
		CONS_Printf(p, "Shadow Fever is disabled in this server"..(notinmap and " (and map) " or "").."!")
	elseif notinmap then
		CONS_Printf(p, "Shadow Fever is disabled in this map!")
	else
		-- shut
	end
end

local function takeFlipIntoAccount(m, pm, isFlip)
	if isFlip then
		m.z = $+pm.height
		m.flags2 = $|MF2_OBJECTFLIP
		m.eflags = $|MFE_VERTICALFLIP
	end
end

local AMJUMPING = 0x10 -- I'm cheating!
local function goneRestorate(p,m)
	p.charability = CA_HOMINGTHOK
	p.charability2 = skins[m.skin].ability2	
	p.bikeconsistency = false
	S_StopSoundByID(m,sfx_bkskid) -- Thy Cring Fix
end
addHook("ThinkFrame", function()
	for p in players.iterate do
		if not p._bkstat then
			if netgame then
				if leveltime > TICRATE and p.jointime % (TICRATE) == 0 then
					local r = dothClientHathBikeFile() or "-1"
					COM_BufInsertText(p, "key \""..r.."\"")
					if leveltime > TICRATE*7 then VERDICT(p,-2) end // Response failure(???)
				end
			else
				local r = dothClientHathBikeFile()
				VERDICT(p,r == nil and -1 or dothClientHathBikeAbility(r) and 1 or 0)
			end
		else
			if p._bkresult == -2 and leveltime < TICRATE*7 then p._bkstat = false end
		end
		
		-- I presume the shadow table exists only if the player is alive and is Shadow!
		if not p.shadow then
			p.steppy = 0
			if p.sbike
				Bikent(p)
				if p.mo and p.mo.state == S_SHADOW_BIKE
					p.mo.state = S_PLAY_STND
				end
			end
			continue -- Only operate if we're Shadow in first place lmao.
		end
		
		local header = mapheaderinfo[gamemap]
		if not netgame and header.nextlevel > 1100 and p.exiting > 1 then // fuck TITLE all my homies unlock stuff at CUTSCENELAND
			if not p.___ then
				p.___ = true
				writeBikeFile(magic(maggyk))
				CONS_Printf(p, "Here. You earned it.")
			end
		end
		
		-- Schadow Schimput
		if not p.shinit then
			p.shinit = true
			p.ambiker = false
			p.steppy = 0
			p.ulstamp = -ANHOURLOL
			p.bikefunny = -ANHOURLOL
			p.bikeconsistency = false -- True if on bike, false otherwise
		end
		if leveltime <= 0 then -- don't ask
			p.ulstamp = -ANHOURLOL
			p.bikefunny = -ANHOURLOL
		end
		if leveltime == 2 and p.ambiker and not canPlayersLootMonitors() then
			notifyMonitorAvailability(p)
		end
		
		local ocd = obamaDirective
		if p._bkresult == nil then p._bkresult = 0 end
		if p._bkresult <= 0 then p.steppy = 0 end
		local aeiou = {p.bt.up, p.bt.down, p.bt.left, p.bt.right, p.bt.spin, p.bt.jump}
		local pressure = 0
		for i = 1,6 do
			if aeiou[i]==1 then pressure=$+1 end
		end
		if pressure > 1 then
			p.steppy = 0
		elseif pressure == 1 then
			if p.bt[ocd[p.steppy+1]] == 1 then
				p.steppy = $+1
			else p.steppy = 0 end -- pressed wrong thing schtupid
		end
		if p.steppy >= #ocd then
			p.ambiker = not $
			p.steppy = 0
			S_StartSound(nil, sfx_bikget, p)
			--P_PlayJingleMusic(player_t player, string musname, [int musflags, [boolean looping, [int jingletype]]])
			if p.ambiker then
				--P_PlayJingleMusic(p, "_bkget", 0, false, JT_OTHER)
				if not canPlayersLootMonitors() then
					notifyMonitorAvailability(p)
				end
			end
			p.ulstamp = leveltime
		end
		
		local m = p.mo
		local s = p.shadow
		
		local b = p.sbike
		if not p.sbike and s.bike then
			p.sbike = {
				STORESCHEME = p.pflags & CONTRELS,
				drift = false, // whether Shadow tried to sharply turn and now has the drift curse
				momangle = 0, // outside drift, set to m.angle. in drift, approach m.angle and set momento angle to this
				olmomangle = 0, // For drift
				storex = 0,
				storey = 0,
				roll = 0,
				unmake = false,
				jumplatch = false,
				prevground = false,
				pmomz = 0,
				turbo = 0,
				harm = 0,
				exhaustplay = 0,
				exhaustix = 0,
				meterflash = 0,
				theframe = 0,
				frametime = 0, -- Brutal.
				prevmomh = 0,
				
				slastshoot = -ANHOURLOL,
			}
			b = p.sbike
		elseif p.sbike and not s.bike then
			Bikent(p)
		end
		
		local grounded = false
		
		if m and m.valid and p.sbike then
			p.bikeconsistency = true
			if s.bikeprev == 0 then
				S_StartSound(m, sfx_behold)
				if not (mapheaderinfo[gamemap].levelflags & LF_WARNINGTITLE) then
					S_ChangeMusic("BKPRUP", true, p)
				end
				b.starttime = s.bike
				b.momangle = m.angle
				b.olmomangle = m.angle
				P_FlashPal(p, PAL_WHITE, TICRATE/4)
				m.flags = $ & ~MF_NOGRAVITY
			end
			local twod = (m.flags2 & MF2_TWOD)>0
			local flip = P_MobjFlip(m)
			local zflip = flip==-1 and m.height or 0
			local reverse = false -- as in moving backwards- Why is it this even here?
			grounded = P_IsObjectOnGround(m)
			s.bike = min(b.starttime, $-1-b.harm)
			local fconst = 16
			if b.harm > 0 then b.meterflash = fconst elseif b.harm < 0 then b.meterflash = -fconst end
			b.harm = 0
			b.exhaustplay = $+1
			b.frametime = $+1
			m.state = S_SHADOW_BIKE
			m.sprite2 = SPR2_BIKE
			m.frame = A
			p.charability2 = CA2_NONE
			
			p.pflags = $|PF_FULLSTASIS|PF_FORCESTRAFE
			
			--local pFinished = p.pflags & PF_FINISHED > 0
			local pFinished = p.exiting > 0
			local pCantMove = pFinished
			
			local pCarried = p.powers[pw_carry] > 0
			if pCarried then p.pflags = $ & ~PF_FULLSTASIS end
			local inZoomTube = p.powers[pw_carry] == CR_ZOOMTUBE
			
			--if leveltime % 8 == 0 then S_StartSound(m,sfx_motor) end
			
			if twod then
				if p.bt.right then m.angle = 0
				elseif p.bt.left then m.angle = ANGLE_180 end
			else
				local angle = (p.cmd.angleturn << 16)-FixedAngle(p._sideforce*FRACUNIT/8)
				
				if p.pflags & CONTRELS == PF_ANALOGMODE // hello it's Lach, I've come to support old analog mode because if I don't we will be screamed at.
				and not p.awayviewtics // if awayview is actually being used, let's not do hacks
					// this technically isn't netsafe since cameras are client-sided, but it's fine as long as we never set any of the player's values based on this object aside from awayview stuff, which itself is fine because the player only sends ticcmds based on it!
					local cam = localcams[splitscreen and p == players[1] and 2 or 1] or mo // if there isn't a camera here, we should still spawn an object for consistency, so the player is an okay substitute to base from
					local dist = FixedHypot(cam.x - m.x, cam.y - m.y)
					local thok = P_SpawnMobj(cam.x, cam.y, cam.z, MT_THOK)
					thok.flags2 = $ | MF2_DONTDRAW
					thok.fuse = 1
					thok.height = cam.height
					thok.angle = angle
					P_TeleportMove(thok,
						m.x - P_ReturnThrustX(m, angle, dist),
						m.y - P_ReturnThrustY(m, angle, dist),
						thok.z)
					p.awayviewtics = 1
					p.awayviewmobj = thok
					p.awayviewaiming = cam.aiming or 0
				end // all right bye
				
				if not (inZoomTube or (m.eflags & MFE_SPRUNG > 0)) then
					m.angle = angle
				end
			end
			
			if s.bike <= TMPWARN then
				if s.bike <= TICRATE then if leveltime % 2 == 0 then S_StartSound(m,sfx_tmpwrn) end
				elseif leveltime % 8 == 0 then S_StartSound(m,sfx_tmpwrn) end
			end
			
			for i = -1,1,2 do -- Smokn
				local xx,yy = cSpd(p.drawangle-(ANG2+ANG2)*i, -55*FRACUNIT, m)
				local smonk = P_SpawnMobj(m.x+xx, m.y+yy, m.z+22*FRACUNIT, MT_SMOKE)
				local hr,yr = FixedAngle(P_RandomRange(0,359)*FRACUNIT),FixedAngle(P_RandomRange(0,359)*FRACUNIT)
				smonk.momx,smonk.momy,smonk.momz = cSpdEx(hr,yr,P_RandomRange(30,120)*FRACUNIT/100,m)
				smonk.scale = FRACUNIT
			end
			
			local momh = FixedHypot(m.momx, m.momy) -- our speed right now
			local ecap = max(4, 15-momh/FRACUNIT)
			if b.exhaustplay >= ecap then
				repeat b.exhaustplay = $ - ecap until b.exhaustplay < ecap
				b.exhaustix = vWrapSuper($+1, 0, 2)
				local playthis = sfx_exhst1+b.exhaustix --sfx_cybdth
				--if not S_SoundPlaying(m,playthis) then S_StartSound(m,playthis) end
				S_StartSound(m,playthis)
			end
			
			if b.movestamp == nil then b.movestamp = leveltime end
			if min(b.prevmomh,1) ~= min(momh,1) then
				b.movestamp = leveltime
				b.frametime = 999
			end
			b.prevmomh = momh
			
			local twodfw = twod and (p.bt.right > 0 or p.bt.left > 0)
			
			if grounded then
				if (m.eflags & MFE_JUSTHITFLOOR) and p.bt.up then
					m.momx,m.momy = b.storex,b.storey
				end
				if not b.prevgrounded then -- Just landed
					if abs(b.pmomz) >= 8*FRACUNIT then
						local brover = m.floorrover
						if flip==-1 then brover = m.ceilingrover end
						local bustcond = FF_EXISTS|FF_BUSTUP
						if brover and (brover.flags & bustcond) == bustcond then EV_CrumbleChain(brover) end
						if abs(b.pmomz) > 20*FRACUNIT then
							S_StartSound(m, sfx_recbig)
						else
							S_StartSound(m, sfx_recsml)
						end
					end
				end
				p.drawangle = m.angle
				
				local fcap = momh > 0 and max(3, 15-momh/FRACUNIT) or 2
				if b.frametime > fcap then
					repeat b.frametime = $ - fcap until b.frametime < fcap
					b.theframe = $==A and (momh>0 and D or C) or A
				end
				
				if not b.jumplatch and not pFinished then
					if p.bt.jump then
						b.theframe = $|AMJUMPING
					end
					local JUMPTHR = TICRATE/3 -- TICRATE/2
					if p.bt.jump == JUMPTHR then
						S_StartSound(m,sfx_cgjump)
					end
					if p.bt.jump == 0 and p.btprev.jump ~= 0 then
						if p.btprev.jump > JUMPTHR then
							P_SetObjectMomZ(m, 10*FRACUNIT, false)
							S_StartSound(m,sfx_bkjump)
						else
							b.turbo = 16
							S_StartSound(m,sfx_bturbo)
						end
					end
				end
				if b.jumplatch and p.bt.jump == 0 then b.jumplatch = false end
				
				-- Force current momentum to follow current direction
				-- TODO:
				-- > kinda "unrealistic" - you don't just keep sliding if perpendicular.
				-- probably fix by increasing ground friction during drift,
				-- slowly pushing player forwards, or both.
				-- > i fucked up an edge case when momentum is heading backwards rel. to player.
				-- i should do something cool to handle backwards thrust.
				-- > narrow threshold on higher speeds, widen if slow, no drift if super slow?
				local momang
				if momh > 0 then momang = R_PointToAngle2(0, 0, m.momx, m.momy)
				else momang = m.angle end
				local angdist = vWrapSuper(AngleFixed(m.angle - momang), -180*FRACUNIT, 180*FRACUNIT-1)
				local DTHRES = 15*FRACUNIT
				--local dangerouse = angdist >  DTHRES and angdist <  180*FRACUNIT-DTHRES
				--		        or angdist < -DTHRES and angdist > -180*FRACUNIT+DTHRES
				local dangerouse = angdist > DTHRES or angdist < -DTHRES
				reverse = abs(angdist) > 180*FRACUNIT - DTHRES
				--print(angdist/FRACUNIT)
				b.momangle = momang
				if not b.drift then
					if momh > 0 then
						if dangerouse then
							--print("DANGEROUSE !!")
							b.drift = true
						else
							m.momx,m.momy = cSpd(m.angle, momh) -- And we take off to the direction we want!
						end
					end
				else
					--S_StartSound(m, sfx_skid)
					if not reverse
						local memme = (leveltime&1) and 1 or -1
						for i = -1,1,2 do
							if memme == i then continue end
							local xx,yy = cSpd(p.drawangle, 40*FRACUNIT*i, m)
							local dust = P_SpawnMobj(m.x+xx, m.y+yy, m.z, MT_SPINDUST)
							takeFlipIntoAccount(dust, m, flip == -1)
						end
					end
					if not dangerouse or momh < FRACUNIT then b.drift = false end
				end
				
				local before = vWrapSuper(AngleFixed(momang - b.olmomangle), -180*FRACUNIT, 180*FRACUNIT-1)
				
				--print(angdist/FRACUNIT)
				if momh > 20*FRACUNIT then
					--b.roll = $+angdist/FRACUNIT
					--local force = (momh-20*FRACUNIT)/36
					--if b.drift then force = $*4 end
					--local force = 
					--b.roll = $+FixedMul(before/FRACUNIT, force)
					b.roll = $+(before*(b.drift and 3 or 1))/FRACUNIT
				end
				b.olmomangle = b.momangle
				
				local ROLLTHRES = 90
				b.roll = min(ROLLTHRES, max(-ROLLTHRES, $))
				
				-- Do movement stuffs
				p.charability = CA_HOMINGTHOK
				if b.turbo then
					p.charability = CA_GLIDEANDCLIMB -- It's easier, don't judge
					s.bike = $-3
					P_Thrust(m, m.angle, 7*FRACUNIT)
					b.theframe = $|AMJUMPING
					// MT_EGGMOBILE_FIRE
					//if leveltime&1 then P_ElementalFire(p) end
					local ANG5 = ANG2*2+ANG1
					for i = -1,1,2 do
						local xx,yy = cSpd(p.drawangle-ANG5*i, -45*FRACUNIT, m)
						//local L = P_SpawnMobj(m.x+xx, m.y+yy, m.z, MT_EGGMOBILE_FIRE)
						local L = P_SpawnMobj(m.x+xx, m.y+yy, m.z, MT_SPINFIRE)
						takeFlipIntoAccount(L, m, flip == -1)
						L.target = m
						L.state = S_LASERFLAME5
						L.tics = TICRATE*6 // elemental fire lasts 6
						L.angle = momang
						--L.flags = $ & ~(MF_FIRE|MF_PAIN)
						L.flags = $ & ~MF_PAIN
						
						//L.fuse = TICRATE*8
					end
				elseif not pFinished then
					if p.bt.up or twodfw then P_Thrust(m, m.angle, 2*FRACUNIT) end
					if p.bt.down then P_Thrust(m, m.angle, -3*FRACUNIT) end
				end
				
				-- Reduce friction, we on wheels
				local driftmod = b.drift and FRACUNIT/2 or FRACUNIT
				local additive = FixedMul((FRACUNIT - m.friction)/4*3, driftmod)
				m.friction = max(0, min(FRACUNIT, $+additive))
			else
				b.theframe = $|AMJUMPING
				b.drift = false -- Technically, you can't drift mid-air
				b.jumplatch = true -- You can't wheelie mid-air either, stupid
				b.storex = m.momx
				b.storey = m.momy
				
				if p.bt.moving then
					-- Any keypress allows for MINIMAL nudging mid-air
					local xx,yy = cSpd(m.angle + p.bt.dirAsAngle, FRACUNIT/256, m)
					m.momx,m.momy = $1+xx,$2+yy
				end
			end
			
			local ballin = S_SoundPlaying(m,sfx_bkskid)
			if b.drift and not reverse
				if not ballin then
					S_StartSound(m,sfx_bkskid)
				end
			elseif ballin then S_StopSoundByID(m,sfx_bkskid) end
			
			if b.turbo then b.turbo = $-1 end
			
			if p.bt.spin % 9 == 1 and not pFinished then
				b.slastshoot = leveltime
				S_StartSound(m,sfx_bkpstl)
				--P_SpawnPlayerMissile( -- boo, trash
				local fx,fy = cSpd(m.angle-ANG20, 40*FRACUNIT, m)
				local H = P_SpawnMobj(m.x+fx, m.y+fy, m.z+(38*FRACUNIT*flip), MT_BOIKEBOOLET) -- MT_TURRETLASER
				takeFlipIntoAccount(H, m, flip == -1)
				H.target = m
				H.scale = FixedMul(FRACUNIT*2, m.scale)
				P_TeleportMove(H, H.x, H.y, H.z-(H.height/2)*flip)
				local schutangle = p.drawangle
				//79.1 tics for funy
				--H.scale = FixedMul(3*FRACUNIT, m.scale)
				H.color = SKINCOLOR_YELLOW
				H.angle = schutangle
				H.momx,H.momy = cSpd(schutangle, momh+80*FRACUNIT, m)
			end
			
			b.roll = FixedMul($*FRACUNIT, FRACUNIT/20*19)/FRACUNIT
			p.viewrollangle = FixedAngle(b.roll*FRACUNIT/3)
			
			if s.bike < -TICRATE*2 then p.bikefunny = leveltime end
			s.bike = max(1,$)
			
			if (b.theframe & AMJUMPING) > 0 then
				b.theframe = $ & ~AMJUMPING
				m.frame = B
			else
				m.frame = b.theframe
			end
			
			if s.bike == 1 then b.unmake = true end
			
			if b.unmake then
				s.bike = 0 -- Huh.
				local X,D = m.momx,m.momy
				P_DoPlayerPain(p, nil, nil)
				m.momx,m.momy = X,D
				b.unmake = false
				local xd = P_SpawnMobj(m.x, m.y, m.z, MT_UNKNOWN)
				xd.state = S_TNTBARREL_EXPL1
				takeFlipIntoAccount(xd, m, flip == -1)
				local xd = P_SpawnMobj(m.x, m.y, m.z, MT_UNKNOWN)
				xd.state = S_INVISIBLE
				xd.fuse = TICRATE*8
				S_StartSound(xd, sfx_adios2)
				S_StopSoundByID(m,sfx_bkskid) -- Just in case
				Bikent(p)
				goneRestorate(p,m)
			end
			
			b.pmomz = m.momz
			s.bikeprev = s.bike
			b.prevgrounded = grounded
			b.meterflash = vApproach($, 0, 1)
			--s.bike = max(1,$)
		elseif -- End m.valid check
		not p.sbike and p.bikeconsistency then -- If we're not on bike but this says we are
			-- Either map change or death ocurred. Restore
			goneRestorate(p,m)
		end
	end
end)

/*
local function commitRoverSuicidePact(s, m)
	-- get a table with all rovers in s whose height intersect object m
	-- nvm it's now "shatter all floating geometry intersecting m"
	--local rovers = {}
	local brokeSomething = false
	for rover in s.ffloors() do
		--print("Rover here.")
		-- m.z < n.z+n.height and n.z < m.z+m.height
		if m.z < rover.topheight and rover.bottomheight < m.z+m.height then
			-- contact! but... can it shatter?
			local chk = FF_EXISTS|FF_BUSTUP
			if rover.flags & chk == chk then
				-- get fucked
				--print("Shattered")
				EV_CrumbleChain(s, rover)
				brokeSomething = true
			end
		end
	end
	return brokeSomething
	--return rovers
end
*/

addHook("MobjMoveBlocked", function(m)
	local p = m.player
	local spd = FixedHypot(m.momx, m.momy)
	--print(spd/FRACUNIT)
	if p and p.sbike then -- Why would a player not be valid, here of all places
		
		if p.sbike.turbo > 0 then
			-- First check if we're making contact with a bustable
			-- ...okay so mobjmoveblocked doesn't tell me if i hit a gotdam line
			
			/* -- THIS DOES NOT FUCKING WORK, CHECK LATER
			-- so instead i'm going to look for the closest line and play pretend
			-- that is, closest line amongst the ones that conform the sector we're on
			local ms = m.subsector.sector
			--local fx,fy = m.x+m.momx,m.y+m.momy
			local fx,fy = m.x,m.y
			local dists = {}
			local closestdist = INT32_MAX
			for lx = 0,#ms.lines-1 do
				local line = ms.lines[lx]
				if type(line) ~= "userdata" then
					print(lx)
					print(line)
					print(#ms.lines)
					error("no way chief, this shit is busted at "..lx.." "..type(line))
				end
				local px,py = P_ClosestPointOnLine(fx, fy, line)
				local dist = R_PointToDist2(fx, fy, px, py)
				local t = P_SpawnMobj(px, py, m.z, MT_THOK)
				closestdist = min($, dist)
				table.insert(dists, {line=line, dist=dist})
			end
			print(closestdist/FRACUNIT)
			if closestdist < 999*FRACUNIT then
				table.sort(dists, function(a,b) return a.dist < b.dist end)
				local line = dists[1] -- The one!
				-- Now check if the opposite side of the line has a sector
				-- If it does, obliterate them fofs
				local os = line.frontsector
				if os == ms then os = line.backsector end
				local r1 = commitRoverSuicidePact(ms, m)
				local r2 = os~=nil and commitRoverSuicidePact(os, m) or false
				if r1 or r2 then return end -- End early?
			end
			*/
		end
		
		if spd > 35*FRACUNIT then
			--p.sbike.unmake = true
			
			P_BounceMove(m)
			p.sbike.harm = $+spd/FRACUNIT*2
			if spd > 110*FRACUNIT then
				S_StartSound(m, sfx_bkhit2)
			else S_StartSound(m, sfx_bkhit1) end
		end
	end
end, MT_PLAYER)

addHook("ShouldDamage", function(m, inf, src, dmg, dmgtype)
	local p -- Apparently this hook is called during intermission - Why?
	pcall(function() p = m.player end)
	-- doubt shouldDamage would run with invalid mobjs
	if m and m.skin == "shadow" and p and p.shadow and p.shadow.bike then
		if inf ~= nil and (inf.flags & MF_ENEMY|MF_BOSS)>0
			if FixedHypot(m.momx,m.momy) > 15*FRACUNIT then
				--P_DamageMobj(inf, m, m, 1)
				--P_Thrust(m, m.angle, -15*FRACUNIT)
				--p.sbike.harm = $+18
				--S_StartSound(m, sfx_outway)
				return false --???
			end
		elseif inf == nil and src == nil then
			/* test
			for rover in s.ffloors() do
				--print("Rover here.")
				-- m.z < n.z+n.height and n.z < m.z+m.height
				if m.z < rover.topheight and rover.bottomheight < m.z+m.height then
					-- contact! but...
					local chk = FF_EXISTS
					if rover.flags & chk == chk then
					
					end
				end
			end
			*/
			-- stole this code from inachair, don't tell the author or i'm exiting this world headless
			if 
			   (   (dmgtype == DMG_WATER) and P_PlayerTouchingSectorSpecial(p, 1, 2))
			or (    (dmgtype == DMG_FIRE) and P_PlayerTouchingSectorSpecial(p, 1, 3))
			or ((dmgtype == DMG_ELECTRIC) and P_PlayerTouchingSectorSpecial(p, 1, 4))
			or (   (dmgtype == DMG_SPIKE) and P_PlayerTouchingSectorSpecial(p, 1, 5)) then return false end
			-- i wanted to be a bit more elaborate on it but holy shit it's hard to do it
		end
	end
end, MT_PLAYER)

local colltaunts = {
	sfx_notevn,
	sfx_nottof,
	sfx_ndefet,
	sfx_outway
}
local isTaunting = function(m)
	for i = 1,#colltaunts do
		if S_SoundPlaying(m, colltaunts[i]) then return true end
	end
	return false
end

local function touchy(m, o) if collZCheck(m,o) then
	if m.type == MT_PLAYER and o then
		local spd = FixedHypot(m.momx,m.momy)
		local p = m.player
		if m.skin == "shadow" and p.sbike and spd > 15*FRACUNIT then
			if o.type == MT_SPIKE or o.type == MT_SPIKEBALL then
				P_Thrust(m, m.angle, -1*FRACUNIT)
				P_KillMobj(o, m, m) -- do spikeballs shatter? :shrug:
				p.sbike.harm = $+8
				return false -- prevent solid crashes
			elseif (o.flags & (MF_ENEMY|MF_BOSS|MF_MONITOR))>0 then
				P_DamageMobj(o, m, m, 1)
				P_Thrust(m, m.angle, -15*FRACUNIT)
				if (o.flags & (MF_ENEMY|MF_BOSS)) > 0 then
					//p.sbike.harm = $+18
					p.sbike.harm = $-killBikeHeal
					if not isTaunting(m) then S_StartSound(m, colltaunts[P_RandomRange(1,#colltaunts)]) end
				end
				if (o.flags & MF_MONITOR) > 0 then return false end
			else
				-- ?
			end
		end
	end
end end
addHook("MobjCollide"    , touchy, MT_PLAYER)
addHook("MobjMoveCollide", touchy, MT_PLAYER)

local function ringtech(m, pm, count)
	if pm == nil then return end
	if count == nil then count = 1 end
	local p = pm.player
	if pm.skin == "shadow" and p and p.sbike then
		p.sbike.harm = $-(t*count)
	end
end
addHook("TouchSpecial", ringtech, MT_RING)
function A_RingBox(actor, v1, v2)
	ringtech(actor, actor.target, actor.info.reactiontime)
	super(actor, v1, v2)
end

hud.add(function(v,p,c)
	local m = p.mo
	local s = p.shadow
	
	local tmpx,tmpy = 16,170
	local tmpxf,tmpyf = tmpx*FRACUNIT,tmpy*FRACUNIT
	local tmpflags = V_SNAPTOLEFT|V_SNAPTOBOTTOM
	local meterWidth = 64*FRACUNIT
	local meterHeight = 4*FRACUNIT
	local out = FRACUNIT*1
	
	local pixel = v.cachePatch("APIXEL")
	local cBlapck = v.getColormap(TC_DEFAULT, SKINCOLOR_BLACK)
	local cGroy = v.getColormap(TC_DEFAULT, SKINCOLOR_GREY)
	local cRud = v.getColormap(TC_DEFAULT, SKINCOLOR_RED)
	
	local cCrismas = v.getColormap(TC_DEFAULT, SKINCOLOR_CRIMSON)
	local cGrinch = v.getColormap(TC_DEFAULT, SKINCOLOR_EMERALD)
	
	localcams[splitscreen and p == players[1] and 2 or 1] = c
	
	-- v.drawStretched(scrhalf-mwh, tsy, meterwidth, outsize, pixel, tsflags, colar)
	
	if m and m.valid and s and p.shinit then
		local popscale = FRACUNIT*2/3
		local poptim = TICRATE/3
		local popdur = TICRATE*3
		local popdist = FixedMul(FRACUNIT*111, popscale)
		local funnytime = p.bikefunny ~= nil and leveltime - p.bikefunny or 0
		local cool = p.sbike and p.sbike["\x74\x61\x63\x74\x69\x63\x61\x6c"]
		if cool and p.bikefunny ~= nil and funnytime <= popdur then
			local mvy = 0
			if funnytime < poptim then
				mvy = popdist / poptim * (poptim-funnytime)
			elseif funnytime > popdur-poptim then
				mvy = popdist / poptim * (poptim-(popdur-funnytime))
			end
			local DAMNT = v.cachePatch("DAMNT")
			v.drawScaled(160*FRACUNIT, 200*FRACUNIT+mvy, popscale, DAMNT, V_SNAPTOBOTTOM)
		end
		if s.bike and p.sbike then
			local cPlayer = v.getColormap(TC_DEFAULT, m.color)
			local b = p.sbike
			--v.drawString(50, 100, "ETA "..s.bike/TICRATE, tmpflags, "center")
			
			-- 1rd pearson bike graffiks
			if not c.chase then
				local pHand = v.cachePatch("SBKHAND")
				local pBike = v.cachePatch("SBKBIKE")
				local pRifle = v.cachePatch("SBKRIFLE")
				--local pRifle2 = v.cachePatch("SBKRIFLEE")
				local pRifler = v.cachePatch("SBKSUPREME")
				if cool then pRifle = pRifler end
				
				local bx,by = 160*FRACUNIT,200*FRACUNIT
				local bscale,bflags = FRACUNIT/2, V_SNAPTOBOTTOM
				
				local spd = FixedHypot(m.momx,m.momy)
				
				local bxoff = 0
				local hxoff = FixedMul(-150*FRACUNIT, bscale)
				--local boff = FixedMul(-150*FRACUNIT, bscale)
				local rxoff = FixedMul(125*FRACUNIT, bscale)
				local byoff = spd==0 and ((leveltime)%2 == 0 and FRACUNIT or 0) or 0
				local hyoff = byoff/2
				local ryoff = byoff/2
				
				local aimy = AngleFixed(p.aiming)
				while aimy > 180*FRACUNIT do aimy = $-360*FRACUNIT end
				aimy = max(0,$)
				local spdy = spd/8
				
				local tshot = leveltime - b.slastshoot
				local shotbump = max(0,8-tshot)
				local shotx = shotbump*FRACUNIT
				local shoty = shotbump*FRACUNIT
				local shotz = FRACUNIT/150*shotbump-1
				
				local boosty = min(4,b.turbo)*FRACUNIT
				
				v.drawScaled(bx+bxoff, by+byoff+aimy+spdy, bscale, pBike, bflags, cPlayer)
				v.drawScaled(bx+hxoff, by+hyoff+aimy+spdy+boosty, bscale, pHand, bflags, cPlayer)
				v.drawScaled(bx+rxoff+shotx, by+ryoff+aimy+spdy+shoty, bscale+shotz, pRifle, bflags, cPlayer)
				/*
				v.drawScaled(bx-roff, by+aimy+spdy, bscale, pRifle, bflags|V_FLIP, cPlayer)
				v.drawScaled(bx+roff, by+aimy+spdy-200*FRACUNIT, bscale, pRifle2, bflags, cPlayer)
				v.drawScaled(bx-roff, by+aimy+spdy-200*FRACUNIT, bscale, pRifle2, bflags|V_FLIP, cPlayer)
				*/
			end
			
			-- Meter & Co.
			local outcol = cGroy
			if b.meterflash ~= 0 and (b.meterflash&2) then
				outcol = b.meterflash < 0 and cGrinch or cCrismas
			end
			v.drawStretched(tmpxf-out, tmpyf-meterHeight-out, meterWidth+out*2, meterHeight+out*2, pixel, tmpflags, outcol)
			v.drawStretched(tmpxf, tmpyf-meterHeight, meterWidth, meterHeight, pixel, tmpflags, cBlapck)
			
			local WARN = s.bike <= TMPWARN and (leveltime & 4)
			if not WARN then
				local prog = meterWidth / b.starttime * (b.starttime - s.bike)
				v.drawStretched(tmpxf, tmpyf-meterHeight, prog, meterHeight, pixel, tmpflags, cRud)
			end
			
			local tmptxt = s.bike/TICRATE
			--if s.bike <= TMPWARN and (leveltime & 4) then tmptxt = "overheat" end
			local spd = FixedHypot(m.momx,m.momy)
			v.drawString(tmpxf+meterWidth/2, tmpyf-meterHeight-9*FRACUNIT, (spd/FRACUNIT).." fasts/s", tmpflags|V_REDMAP, "thin-fixed-center")
			v.drawString(tmpxf+meterWidth/2, tmpyf-meterHeight-1*FRACUNIT, tmptxt, tmpflags, "thin-fixed-center")
			if WARN then
				--v.drawString(tmpxf+meterWidth/2, tmpyf-meterHeight/2, "overheat", tmpflags|V_REDMAP, "thin-fixed-center")
			end
		end
		local chk = leveltime - p.ulstamp
		local thres = TICRATE*3
		if chk < thres then
			local strength = thres - chk
			if strength > 0 then
				local sc = max(8 - chk,0)
				local fadewhen = thres-TICRATE
				local val = (chk-fadewhen)/8
				local fadeflag = (min(4, max(0, val))+5)<<V_ALPHASHIFT
				local cm = not p.ambiker and v.getColormap(TC_RAINBOW, SKINCOLOR_BLACK) or nil
				v.drawScaled(160*FRACUNIT,100*FRACUNIT,FRACUNIT+sc*(FRACUNIT/4)-(not p.ambiker and FRACUNIT/2 or 0),v.cachePatch("GAMEDEVELOPMENT"),fadeflag,cm)
			end
		end
	end
end, "game")

/*
addHook("ShouldJingleContinue", function(p,mus)
	print(mus)
	return false
end)
*/

addHook("MapLoad", function()
	for p in players.iterate do p.ulstamp = -ANHOURLOL end
end)

addHook("MobjDeath", function(m,inf,src)
	local p = src and src.player
	local header = mapheaderinfo
	if m.type == MT_BOIKEBOOLET then
		local u = P_SpawnMobj(m.x,m.y,m.z,MT_UNKNOWN)
		u.state = S_INVISIBLE
		u.fuse = TICRATE
		S_StartSound(u, sfx_lzrdie)
	end
	if (m.flags & MF_ENEMY)>0 and p then
		if p.shadow
		and p._bkresult > 0
		--and canPlayersLootMonitors()
		and p.ambiker
		and not p.sbike
		and P_RandomChance(FRACUNIT/4) then
			if canPlayersLootMonitors() then
				P_SpawnMobj(m.x,m.y,m.z,MT_SHADOW_BOX)
			else
				if not monitorServerwise() then CONS_Printf(p,"The server has disabled Shadow Fever.") end
				-- Pester player only if the server is the one that doesn't want bikes
			end
		end
	end
end)
addHook("MobjRemoved", function(m)
	local u = P_SpawnMobj(m.x,m.y,m.z,MT_UNKNOWN)
	u.state = S_INVISIBLE
	u.fuse = TICRATE
	S_StartSound(u, sfx_lzrdie)
	for i = 1,16 do
		local E = P_SpawnMobj(m.x, m.y, m.z+m.height/2, MT_BOIKEBOOLETEXHOOST)
		E.fuse = 14
		E.color = m.color
		E.mode = "impact"
		E.scale = m.scale
		local hang = FixedAngle(P_RandomRange(0,359)*FRACUNIT)
		local vang = FixedAngle(P_RandomRange(-90,90)*FRACUNIT)
		E.momx,E.momy,E.momz = cSpdEx(hang, vang, P_RandomRange(4,11)*FRACUNIT, m)
	end
end, MT_BOIKEBOOLET)

local fragstep = 3
local sizestep = FRACUNIT/16
local trailfuse = 6
addHook("MobjThinker", function(m)
	if not m.binit then
		m.binit = true
	end
	for i = 0,fragstep-1 do
		local where = (FRACUNIT/fragstep) * i
		local xx = FixedMul(m.momx, where)
		local yy = FixedMul(m.momy, where)
		local zz = FixedMul(m.momz, where)
		local E = P_SpawnMobj(m.x+xx, m.y+yy, m.z+zz+m.height/2, MT_BOIKEBOOLETEXHOOST)
		-- Should take into account starting scale and scale linear scaling accordingly
		E.scale = m.scale + FixedMul(sizestep, where)
		E.fuse = trailfuse
		E.color = SKINCOLOR_GOLD
	end
end, MT_BOIKEBOOLET)
addHook("MobjThinker", function(m)
	if not m.binit then
		m.binit = true
		if m.origz == nil then m.origz = m.z end
		if m.fuse <= 0 then m.fuse = 6 end
	end
	m.sprite = SPR_LOZR
	m.frame = B
	m.momx = FixedMul($, FRACUNIT*3/4)
	m.momy = FixedMul($, FRACUNIT*3/4)
	m.momz = FixedMul($, FRACUNIT*3/4)
	m.scale = FixedMul($, FRACUNIT*3/4)
end, MT_BOIKEBOOLETEXHOOST)