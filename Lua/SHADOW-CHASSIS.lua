-- & was here

freeslot(
	"SPR2_BIKE",
	"S_SHADOW_BIKE"
)

states[S_SHADOW_BIKE] = {
	sprite = SPR_PLAY,
	frame = SPR2_BIKE,
	tics = -1,
	--action = A_SetPAnim,
	--var2 = PA_ABILITY,
	nextstate = S_PLAY_STND,
}

local cool = {
	"sfx_notevn", "(gloat)",
	"sfx_nottof", "(gloat)",
	"sfx_ndefet", "(gloat)",
	"sfx_outway", "\"Out of my way!\"",
	"sfx_behold", "\"Behold, the ultimate power!\"",
	-- AMPERSAND DON'T FORGET TO ADD THEM GOD FUCKING DAMNIT
	
	"sfx_adios2", "Soft pillow sounds",
	"sfx_recbig", "Great ground reception",
	"sfx_recsml", "Ground reception",
	"sfx_bturbo", "Boosting!",
	"sfx_bkjump", "Swift upwards motion",
	"sfx_cgjump", "[Jump ready!]",
	"sfx_tmpwrn", "[HP Warning!]",
	"sfx_bkskid", "Drifting",
	"sfx_bkhit1", "Hitting a wall",
	"sfx_bkhit2", "Hit a wall way too hard",
	"sfx_bkpstl", "Rifle shot",
	"sfx_lzrdie", "Projectile is gone",
	
	"sfx_bikget", "Gunshot but Awesome",
	
	"sfx_exhst1", "Exhaust noise",
	"sfx_exhst2", "Exhaust noise",
	"sfx_exhst3", "Exhaust noise",
	"sfx_politi", "aieeeee",
}
for i = 1,#cool,2 do
	local sfx = cool[i]
	freeslot(sfx)
	sfxinfo[_G[sfx]].caption = cool[i+1]
end
sfxinfo[sfx_adios2].flags = SF_X2AWAYSOUND

// TVOWA0.lmp
freeslot(
	"SPR_LOZR",
	"MT_BOIKEBOOLET",
	"MT_BOIKEBOOLETEXHOOST",
	"S_BOIKEBOOLET"
)

mobjinfo[MT_BOIKEBOOLET] = {
	spawnstate = S_BOIKEBOOLET,
	spawnhealth = 69,
	radius = 12*FRACUNIT,
	height = 24*FRACUNIT,
	flags = mobjinfo[MT_TURRETLASER].flags,
} // remembering? ew
mobjinfo[MT_BOIKEBOOLETEXHOOST] = {
	spawnstate = S_BOIKEBOOLET,
	spawnhealth = 69,
	radius = 12*FRACUNIT,
	height = 24*FRACUNIT,
	flags = MF_NOCLIP|MF_NOCLIPHEIGHT|MF_NOGRAVITY,
} // remembering? ew
states[S_BOIKEBOOLET] = {
	sprite = SPR_LOZR,
	frame = A,
	tics = -1,
	nextstate = S_BOIKEBOOLET
}



