

--Shadow Patch? - Mari0shi
-- Yes! - rush :)

local B = CBW_Battle

local burst_spears = CV_RegisterVar({
    name = "shadow_chaosburstspears",
    defaultvalue = "Off",
    value = 1,
    flags = CV_NETVAR|CV_CALL,
    PossibleValue = CV_OnOff,
    func = function(cv)
        if cv.value
           print("Shadow will now shoot Chaos Spears when using an overcharged Chaos Burst")
        else
            print("Shadow will no longer shoot Chaos Spears when using an overcharged Chaos Burst")
        end
    end
})

local chaos_thok = CV_RegisterVar({
    name = "shadow_chaosthok",
    defaultvalue = "Off",
    value = 1,
    flags = CV_NETVAR|CV_CALL,
    PossibleValue = CV_OnOff,
    func = function(cv)
        if cv.value
           print("Shadow will now have a secondary thok when using chaos snap")
        else
            print("Shadow will no longer have a secondary thok when using chaos snap")
        end
    end
})

if (B.VersionNumber < 10) and not(V9_INPUTPATCH) then --This is already a thing in v10

    B.GetInputAngle = function(player)
        local mo = player.mo
        if not mo
            mo = player.truemo
        end
        
        if mo and mo.valid
            if (mo.flags2&MF2_TWOD or twodlevel)
                return mo.angle
            end
            local fw = player.realforwardmove
            local sw = player.realsidemove
            -- 	local pang = player.cmd.angleturn << 16//is this netsafe?
            local analog = player.pflags&PF_ANALOGMODE
    
            local pang = mo.angle
    
            if fw == 0 and sw == 0 then
                return pang
            end
    
            if analog
                pang = player.realangleturn<<FRACBITS
            end
    
            local c0, s0 = cos(pang), sin(pang)
    
    
            local rx, ry = fw*c0 + sw*s0, fw*s0 - sw*c0
            local retangle = R_PointToAngle2(0, 0, rx, ry)
            return retangle
        end
    end
    
    local B_InputControl_old = B.InputControl

    B.InputControl = function(player) --Record inputs eaten by Stasis
        player.realbuttons = player.cmd.buttons
        player.realsidemove = player.cmd.sidemove
        player.realforwardmove = player.cmd.forwardmove
        player.realangleturn = player.cmd.angleturn
        B_InputControl_old(player)
    end

    rawset(_G, "V9_INPUTPATCH", true)
end

local loaded = false
local skin = "shadow"

local shouldntActionstate = function(player)
    return P_PlayerInPain(player) or player.tumble or player.gotflagdebuff
end

local teamSound = function(source, player, soundteam, soundenemy, vol, selfisenemy)
	for otherplayer in players.iterate do
		if player and otherplayer and B.MyTeam(player, otherplayer)
			and not (selfisenemy and source and source.player and source.player == player)
		then
			if not(S_SoundPlaying(source,soundteam)) then
				S_StartSoundAtVolume(source, soundteam, vol, otherplayer)
			end
		else
			if not(S_SoundPlaying(source,soundenemy)) then
				S_StartSoundAtVolume(source, soundenemy, vol, otherplayer)
			end
		end
	end
end

local charge_team = freeslot("sfx_shwch")
local charge_enemy = freeslot("sfx_shwce")
sfxinfo[charge_enemy].caption = "\x82".."SHADOW CHARGE".."\x80"
sfxinfo[charge_team].caption = "/"

local homing_flurry = freeslot("sfx_shwjp")
sfxinfo[homing_flurry].caption = "\x82".."FOLLOW-UP".."\x80"

local burst_team = freeslot("sfx_chbrsa")
local nightmare_team = freeslot("sfx_chngha")
sfxinfo[burst_team].caption = "Chaos Burst"
sfxinfo[nightmare_team].caption = "Chaos Nightmare"


local burst_enemy = freeslot("sfx_chbrse")
local nightmare_enemy = freeslot("sfx_chnghe")
sfxinfo[burst_enemy].caption = "\x81".."CHAOS BURST".."\x80"
sfxinfo[nightmare_enemy].caption = "\x81".."CHAOS NIGHTMARE".."\x80"


local overlayZ = function(mo, overlaytype, flip)
	if flip then
		return mo.z-(mo.height/2)
	else
		return mo.z
	end
end

local spawnFlash = function(mo, tics, circle)


	mo.shadowpatch_mainflash = P_SpawnMobjFromMobj(mo, 0,0,0, MT_SHADOWFGHOST)
	local mainflash = mo.shadowpatch_mainflash
	mainflash.shadspawn = true
	--Toggle Colorized
	if mo.colorized then
		mainflash.colorized = false
	else
		mainflash.colorized = true
	end

	if mo.blendmode == AST_ADD then
		mainflash.blendmode = AST_COPY
	else
		mainflash.blendmode = AST_ADD
	end
	

	if circle then
		mo.shadowpatch_circle = P_SpawnMobj(mo.x, mo.y, mo.z+((P_MobjFlip(mo)*mo.height)/2), MT_SHADOWFGHOST)
		local circle = mo.shadowpatch_circle
		circle.renderflags = $|RF_ABSOLUTEOFFSETS
		circle.spritexoffset = 45*FRACUNIT
		circle.spriteyoffset = 45*FRACUNIT
		circle.shadspawn = true
		mainflash.fuse = tics or mobjinfo[MT_THOK].tics
	end

	return mainflash
end 

mobjinfo[freeslot("MT_SHADOWFGHOST")] = {
    doomednum = -1,
    spawnstate = S_INVISIBLE,
    radius = 0,
    height = 0,
    dispoffset = mobjinfo[MT_PLAYER].dispoffset-1, --Behind player
    flags = MF_NOBLOCKMAP|MF_NOGRAVITY|MF_NOCLIP|MF_NOCLIPHEIGHT|MF_SCENERY --Intangible
}
	
	

local function uncolorize(mo)
	local player = mo.player
	mo.colorized = false
	mo.color = player.skincolor
end

local CHARGE_MINIMUM = TICRATE/3
local CHARGE_STARTUP = TICRATE/4
local CHARGE_BONUS = CHARGE_MINIMUM+TICRATE-8
local CHARGE_EXHAUST = CHARGE_MINIMUM+(TICRATE/2)
local state_chaoscharge = 13 --lucky number
local cost = 10

local clearVars = function(mo)
	if mo.shadowpatch_flashing then
		mo.color = mo.player.skincolor
		mo.colorized = false
		if not(mo.shadowpatch_chaosabil) then
			mo.state = $
		end
		mo.player.normalspeed = skins[skin].normalspeed
		--mo.player.jumpfactor = skins[skin].jumpfactor
		mo.shadowpatch_flashing = nil
		mo.shadowpatch_thokked = true
	end
    if mo.shadowpatch_ghost and mo.shadowpatch_ghost.valid then
        P_RemoveMobj(mo.shadowpatch_ghost)
        mo.shadowpatch_ghost = nil
    end
	if mo.shadowpatch_mainflash and mo.shadowpatch_mainflash.valid then
		 P_RemoveMobj(mo.shadowpatch_mainflash)
		 mo.shadowpatch_mainflash = nil
	end
	if mo.shadowpatch_arrow and mo.shadowpatch_arrow.valid then
		P_RemoveMobj(mo.shadowpatch_arrow)
		mo.shadowpatch_arrow = nil
	end
end

addHook("PreThinkFrame", do
	if loaded then
		for player in players.iterate do
			if not(player.mo and player.mo.valid and player.shadow and player.mo.skin == skin and player.mo.shadowpatch_endlag) then
				continue
			end
			if player.cmd.buttons & BT_SPIN then
				player.mo.shadowpatch_invbuffer = true
			end
			player.cmd.buttons = $ & ~BT_SPIN
		end
	end
end)


addHook("ThinkFrame", do

if not CBW_Battle then 
		return 
	else
		if loaded then
			for player in players.iterate do
				if player.realmo and player.realmo.valid then
					if S_SoundPlaying(player.realmo, sfx_chnght) then
						teamSound(player.realmo, player, nightmare_team, nightmare_enemy, 255, false)
					else
						S_StopSoundByID(player.realmo, nightmare_team)
						S_StopSoundByID(player.realmo, nightmare_enemy)
					end
					
					if S_SoundPlaying(player.realmo, sfx_chbrst) then
						teamSound(player.realmo, player, burst_team, burst_enemy, 255, false)
					else
						S_StopSoundByID(player.realmo, burst_team)
						S_StopSoundByID(player.realmo, burst_enemy)
					end
					
					if player.realmo.shadowpatch_arrow and player.realmo.shadowpatch_arrow.valid and (player.actionstate ~= state_chaoscharge) then
						P_RemoveMobj(player.realmo.shadowpatch_arrow)
						player.realmo.shadowpatch_arrow = nil
					end
				
				end	   
									
			
				if not(player.mo and player.mo.valid and player.shadow and player.mo.skin == skin) then
					continue
				end
				
				if (player.shadow.snaps == 1) then
					player.pflags = $ & ~PF_THOKKED
				elseif (player.shadow.snaps == 2) then
					player.shadow.snaps = 1
					player.pflags = $ & ~PF_THOKKED
				end
				
				if P_IsObjectOnGround(player.mo) then
					player.mo.shadowpatch_thokked = nil
				end
				
				if ((player.shadow.warptype == 1) and player.shadow.grounded and (player.mo.state == S_SHADOW_WARP1 or player.mo.state == S_SHADOW_WARP2 or player.mo.state == S_SHADOW_WARP_EXIT))
					if not(player.mo.shadowpatch_endlag) and not(player.mo.shadowpatch_endlagmarker) then
						player.mo.shadowpatch_endlag = TICRATE/4
						S_StartSound(player.mo, sfx_s1bb)
					end
					player.mo.shadowpatch_endlagmarker = true
				else
					player.mo.shadowpatch_endlagmarker = nil
				end
				
				if (player.mo.shadowpatch_endlag) then
					player.canguard = false
					player.mo.state = S_PLAY_STND
					player.shadow.flags = 0
					player.mo.frame = 0
					player.mo.sprite2 = SPR2_SKID
					player.mo.frame = 0
					P_InstaThrust(player.mo,0,0)
					player.mo.shadowpatch_endlag = $-1
				elseif (player.mo.shadowpatch_endlag) == 0 then
					player.mo.state = $
					player.mo.shadowpatch_endlag = nil
				end
				
				if player.mo.shadowpatch_chaosboosts then
					if player.mo.shadowpatch_chaosabil or (player.actionstate == state_chaoscharge) then
						if player.actionstate == 1 and player.shadowsdumbburst and player.shadowsdumbburst.valid then
							if burst_spears.value then
								for k,v in ipairs({(ANG30 - ANG10), 0, -(ANG30 - ANG10)}) do
									local spear = P_SPMAngle(player.mo, MT_CHAOSSPEAR, player.mo.angle+v, 0, 0)
									if spear and spear.valid then
										spear.tracer = player.mo
										spear.colorized = true
										P_ColorTeamMissile(spear, player)
									end
								end
							end
							player.mo.shadowpatch_chaosboosts = nil
						elseif player.actionstate == 2 and player.actiontime == 37 then
							player.mo.shadowpatch_afterimages = TICRATE/4+(TICRATE/9)
							S_StartSound(player.mo, sfx_s1bc)
							P_InstaThrust(player.mo, player.mo.angle, min(player.mo.scale*50, player.speed+(player.mo.scale*50)))
							player.mo.shadowpatch_chaosboosts = nil
						end
					else
						player.mo.shadowpatch_chaosboosts = nil
						player.mo.shadowpatch_afterimages = nil
					end
				end
				
				if shouldntActionstate(player) then
					player.mo.shadowpatch_afterimages = nil
				end
					
				
				if player.mo.shadowpatch_afterimages then
					local ghost = P_SpawnGhostMobj(player.mo)
					ghost.color = ((player.skincolor == skins[skin].prefcolor) and SKINCOLOR_SHADOWAURA) or player.skincolor
					ghost.colorized = true
					ghost.renderflags = $|RF_FULLBRIGHT
					player.mo.shadowpatch_afterimages = ($ and $==1 and nil) or $-1
				end
			end
		end

		if loaded then
			return
		end

		if not(rawget(B.SkinVars, skin)) or not(B.SkinVars[skin].special) then
			return
		end
		
		mobjinfo[MT_CHAOSSPEAR].name = "Chaos Spear"
		
		sfxinfo[sfx_chnght].caption = "/"
		sfxinfo[sfx_chbrst].caption = "/"
		
		local oldPriority = B.SkinVars[skin].func_priority_ext
		
		B.SkinVars[skin].func_priority_ext = function(player)
			if player.actionstate == state_chaoscharge then
				B.SetPriority(player, 0, 0, nil, 0, 0, "charge aura")
				if shouldntActionstate(player) then
					player.actionsuper = false
				else
					player.actionsuper = true
				end
			elseif player.mo and player.mo.valid and (player.mo.shadowpatch_endlag) then
				B.SetPriority(player, 0, 0, nil, 0, 0, "end lag")
				if shouldntActionstate(player) then
					player.actionsuper = false
				else
					player.actionsuper = true
				end
			else
				oldPriority(player)
			end
		end
		
		B.SkinVars[skin].func_exhaust = function(player)
			if player.actionstate == state_chaoscharge then
				return true
			end
		end
		
		local oldSpecial = B.SkinVars[skin].special
		
		B.SkinVars[skin].special = function(mo, doaction)
			
			local player = mo.player
			local idle = ((doaction == 0) and (player.actionstate == 0))
			local didaction = ((doaction == 1) and (player.actionstate == 0))
			local charging = (player.actionstate == state_chaoscharge)
			local warping = (player.shadow and (player.shadow.flags & SHF_WARPING))
			local homing = (player.homing or (player.shadow and player.shadow.battlehoming))
			local interrupted = player.mo.shadowpatch_endlag or (player.tumble or P_PlayerInPain(player) or player.powers[pw_carry] or (mo.eflags & MFE_SPRUNG)) or player.guard
			local val = 26
			
			if mo.shadowpatch_chaosabil then
				
				clearVars(mo)
				if interrupted then
					mo.shadowpatch_chaosabil = nil
					mo.shadowpatch_afterimages = nil
					mo.shadowpatch_thokked = true
					return
				end
				if (player.actionstate == 0) then
					player.powers[pw_strong] = STR_NONE
					mo.momz = 0
					/*if P_IsObjectOnGround(mo) then
						mo.frame = 0
						mo.sprite2 = SPR2_BATB
					else
						mo.frame = 0
						mo.sprite2 = SPR2_BATN
						mo.frame = _G["A"]
					end*/
				end
				oldSpecial(mo, 1)
				mo.shadowpatch_thokked = true
				if player.actionstate == 0 then
					mo.shadowpatch_chaosabil = nil
				end
				return
			end
			
			if (mo.shadowpatch_endlag) or warping or homing then
				player.canguard = false
			end
			
			if mo.shadowpatch_invbuffer then
				if (doaction == 0) then
					mo.shadowpatch_invbuffer = nil
				else
					clearVars(mo)
					oldSpecial(mo, 0)
					return
				end
			end
			
			
			if idle or interrupted or warping or homing then
			
				if (homing) then
					mo.shadowpatch_invbuffer = true
				elseif (warping)
					mo.shadowpatch_buffer = true
				end
				clearVars(mo)
				oldSpecial(mo, 0)
				return
			end
			
			if (doaction == 2) and not(player.actionstate) then
				if (mo.shadowpatch_buffer) then
					didaction = true
					mo.shadowpatch_buffer = nil
				else
					oldSpecial(mo, 0)
					return
				end
			end
			
			if didaction or charging then
				mo.shadowpatch_buffer = nil
				player.drawangle = player.mo.angle
				player.canguard = false
				player.powers[pw_strong] = STR_NONE
				local coolflag = PF_THOKKED

				if P_IsObjectOnGround(mo) then
					coolflag = 0
				end
				player.pflags = $|coolflag & ~PF_SPINNING
				player.shadow.flags = $|SHF_SHIELDABILITY
				--player.jumpfactor = 0
				local angle = mo.angle
				local dist = 55
				if mo.shadowpatch_arrow and mo.shadowpatch_arrow.valid then
					mo.shadowpatch_arrow.angle = angle
					mo.shadowpatch_arrow.fuse = 1
					mo.shadowpatch_arrow.color = ((player.skincolor == skins[skin].prefcolor) and SKINCOLOR_SHADOWAURA) or player.skincolor
					P_MoveOrigin(mo.shadowpatch_arrow, mo.x+cos(angle)*dist, mo.y+sin(angle)*dist, sin(mo.z)*dist+mo.z+P_MobjFlip(mo)*(mo.height/2))
				else
					mo.shadowpatch_arrow = P_SpawnMobjFromMobj(mo, cos(angle)*dist, sin(angle)*dist, P_MobjFlip(mo)*(mo.height/2)+sin(mo.z)*dist, MT_THOK)
					mo.shadowpatch_arrow.fuse = 1
					mo.shadowpatch_arrow.colorized = true
					mo.shadowpatch_arrow.state = S_INVISIBLE
					mo.shadowpatch_arrow.color = ((player.skincolor == skins[skin].prefcolor) and SKINCOLOR_SHADOWAURA) or player.skincolor
					mo.shadowpatch_arrow.sprite = SPR_LCKN
					mo.shadowpatch_arrow.frame = _G["C"]|FF_PAPERSPRITE|FF_FULLBRIGHT
					mo.shadowpatch_arrow.angle = angle
					mo.shadowpatch_arrow.rollangle = ANGLE_90
				end
			end
			
			if didaction then
				player.actionstate = state_chaoscharge
				player.actiontime = 0
				player.actionrings = 10
				player.actiontext = "Chaos "..((P_IsObjectOnGround(mo) and "Burst") or "Nightmare")
				
				mo.shadowpatch_ghost = P_SpawnMobjFromMobj(mo, 0,0,0, MT_SHADOWFGHOST)
				mo.shadowpatch_ghost.frame = 0
				mo.shadowpatch_ghost.fuse = CHARGE_MINIMUM
				mo.shadowpatch_ghost.scale = 2*mo.scale
				mo.shadowpatch_ghost.destscale = mo.scale
				mo.shadowpatch_ghost.scalespeed = mo.scale/CHARGE_MINIMUM
				mo.state = S_PLAY_STND
				teamSound(mo, player, charge_team, charge_enemy, 255, true)
			end
			
			if charging then
				player.actiontext = "Chaos "..((P_IsObjectOnGround(mo) and "Burst") or "Nightmare")
				mo.shadowpatch_flashing = true
				
				if mo.shadowpatch_flashing then
					mo.colorized = true
					local color = ({SKINCOLOR_GREY, SKINCOLOR_YELLOW})[((leveltime/3)%2)+1]
					if G_GametypeHasTeams() then
						if player.ctfteam == 1 then
							color = ({SKINCOLOR_PINK, SKINCOLOR_GREY})[((leveltime/3)%2)+1]
						elseif player.ctfteam == 2 then
							color = ({SKINCOLOR_BLUEBELL, SKINCOLOR_GREY})[((leveltime/3)%2)+1]
						end
					end
					mo.color = color
				end
			
				
				player.normalspeed = skins[skin].normalspeed-(skins[skin].normalspeed/3)
			
				mo.momz = 0
				
				player.actiontime = $+1
				
				local neon = false
					
				if player.actiontime >= CHARGE_MINIMUM then
					if player.actiontime >= CHARGE_BONUS then
						if player.actiontime == CHARGE_BONUS then
							neon = true
							mo.shadowpatch_chaosboosts = true
							S_StartSound(mo,sfx_s1c3)
							for l = 0,8
								P_SpawnParaloop(mo.x,mo.y,mo.z+mo.height/2,256*mo.scale,16,MT_NIGHTSPARKLE,mo.angle+45*l*ANG1,nil,1)
							end
						end
						if P_IsObjectOnGround(mo) then
							val = 2
							if burst_spears.value then
								B.DrawAimLine(player,mo.angle+(ANG30 - ANG10))
								B.DrawAimLine(player,mo.angle)
								B.DrawAimLine(player,mo.angle-(ANG30 - ANG10))
							end
						end
					end
					player.exhaustmeter = max(0, $-(FRACUNIT/70))
					
					if not(doaction) then
						mo.shadowpatch_chaosabil = true
						player.actionstate = 0
						player.actiontime = 0
						return
					end
				end
				
				mo.momx = $-($/val)
				mo.momy = $-($/val)
				player.skidtime = 0
				
				if not(P_IsObjectOnGround(mo)) then
					mo.frame = 0
					mo.sprite2 = SPR2_BATN
					mo.frame = _G["A"]
				else
					if (mo.state == S_PLAY_WALK) or (mo.state == S_PLAY_RUN) or (mo.state == S_PLAY_SKID) or (mo.state == S_PLAY_EDGE) or (mo.state == S_PLAY_GASP) then
						if (val >= 26) then
							if (abs(player.cmd.forwardmove+player.cmd.sidemove)<40) then
								mo.frame = 0
								mo.sprite2 = SPR2_BATN
								mo.frame = _G["A"]
							else
								mo.frame = 0
								mo.sprite2 = SPR2_DASH
								mo.frame = ($ and $<(skins[skin].sprites[mo.sprite2].numframes-1) and $+1) or 0
							end
						else
							mo.frame = 0
							mo.sprite2 = SPR2_BATN
							mo.frame = _G["A"]
						end
					elseif (mo.state == S_PLAY_STND) then
						mo.frame = 0
						mo.sprite2 = SPR2_BATN
						mo.frame = _G["A"]
					end
					
				end
				
				if mo.shadowpatch_ghost and mo.shadowpatch_ghost.valid then
					mo.shadowpatch_ghost.sprite = mo.sprite
					mo.shadowpatch_ghost.skin = mo.skin
					mo.shadowpatch_ghost.color = ((player.skincolor == skins[skin].prefcolor) and SKINCOLOR_SHADOWAURA) or player.skincolor
					mo.shadowpatch_ghost.colorized = true
					mo.shadowpatch_ghost.renderflags = RF_FULLBRIGHT
					mo.shadowpatch_ghost.blendmode = AST_ADD
					mo.shadowpatch_ghost.frame = mo.frame
					mo.shadowpatch_ghost.sprite2 = mo.sprite2
					mo.shadowpatch_ghost.angle = player.drawangle
					mo.shadowpatch_ghost.spritexscale = mo.spritexscale
					mo.shadowpatch_ghost.spriteyscale = mo.spriteyscale
					mo.shadowpatch_ghost.spritexoffset = mo.spritexoffset
					mo.shadowpatch_ghost.spriteyoffset = mo.spriteyoffset-(FRACUNIT*8)
					P_MoveOrigin(mo.shadowpatch_ghost, mo.x, mo.y, ((mo.flags2 & MF2_OBJECTFLIP) and (mo.z+mo.height)) or mo.z)
				end
			
				
				if player.exhaustmeter == 0 then
					clearVars(mo)
					mo.shadowpatch_chaosboosts = nil
					mo.shadowpatch_chaosabil = nil
					B.ApplyCooldown(player, TICRATE*5/2)
					player.actionstate = 0
					player.actiontime = 0
					if not(P_IsObjectOnGround(mo)) then
						player.mo.state = S_PLAY_FALL
					end
					return
				end
			end
			
		end
	end	
		
	loaded = true
end)

addHook("JumpSpecial", function(player)
	if loaded then
		if player.mo and player.mo.valid and player.shadow and player.mo.skin == skin then
			if player.mo.shadowpatch_flashing or player.mo.shadowpatch_endlag then
				return true
			end
		end
	end
end)

addHook("AbilitySpecial", function(player)
	if loaded then
	if CBW_Battle then		
	
	if chaos_thok.value then	
		if player.mo and player.mo.valid and player.shadow and player.mo.skin == skin then
			if ((player.shadow.snaps == 0) and not(player.mo.state == S_SHADOW_WARP1)) and not(player.homing or player.shadow.battlehoming) then
				if not(player.mo.shadowpatch_thokked) then
					player.pflags = $ & ~PF_JUMPED
					local actionspd = FixedMul(player.mo.scale, FRACUNIT*23) / B.WaterFactor(player.mo)
					if (abs(player.cmd.forwardmove+player.cmd.sidemove)<1) then
						
						local speed = max((player.mo.scale*18)/ B.WaterFactor(player.mo), player.speed-(player.speed/3))
						if player.cmd.buttons & BT_SPIN then
							speed = max((player.mo.scale*14)/ B.WaterFactor(player.mo), player.speed-(player.speed/3)) 
							speed = -$
						end
						P_InstaThrust(player.mo, 0,0)
						P_SetObjectMomZ(player.mo, speed-(speed/3), false)
					else
						P_InstaThrust(player.mo, player.mo.angle, max(actionspd, (player.speed-player.mo.momz)/2))
						P_SetObjectMomZ(player.mo, 0, false)
					end
					player.mo.state = ((player.mo.momz > 0) and S_PLAY_SPRING) or S_PLAY_FALL
					local ghost = P_SpawnGhostMobj(player.mo)
					if ghost and ghost.valid then
						ghost.color = ((player.skincolor == skins[skin].prefcolor) and SKINCOLOR_SHADOWAURA) or player.skincolor
						ghost.colorized = true
					end
					S_StartSound(player.mo, sfx_thok)
					player.mo.shadowpatch_thokked = true
				end
				return true
			end
		end
	end
end
end
end)

addHook("SpinSpecial", function(player)
	if loaded then
		if player.mo and player.mo.valid and player.shadow and player.mo.skin == skin then
			if player.mo.shadowpatch_flashing then
				return true
			end
		end
	end
end)
		
		
		