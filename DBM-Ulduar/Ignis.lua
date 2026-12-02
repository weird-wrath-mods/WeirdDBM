local mod	= DBM:NewMod("Ignis", "DBM-Ulduar")
local L		= mod:GetLocalizedStrings()

mod:SetRevision("20260524000000")
mod:SetCreatureID(33118)
mod:SetEncounterID(745)
mod:SetUsedIcons(8)

mod:RegisterCombat("combat")

mod:RegisterEventsInCombat(
	"SPELL_CAST_START 62680 63472 62488",
	"SPELL_CAST_SUCCESS 62546 63474",
	"SPELL_AURA_APPLIED 62717 63477 62382 67114",
	"SPELL_AURA_REMOVED 62717 63477",
	"CHAT_MSG_MONSTER_YELL"
)

local warnSlagPot				= mod:NewTargetNoFilterAnnounce(63477, 3)
local warnConstruct				= mod:NewCountAnnounce(62488, 2)

local specWarnFlameJetsCast		= mod:NewSpecialWarningCast(63472, "SpellCaster", nil, nil, 2, 2)
local specWarnFlameBrittle		= mod:NewSpecialWarningSwitch(62382, "Dps", nil, nil, 1, 2)

local timerFlameJetsCast		= mod:NewCastTimer(2.7, 63472, nil, nil, nil, 5, nil, DBM_COMMON_L.IMPORTANT_ICON)
local timerFlameJetsCooldown	= mod:NewCDTimer(40, 63472, nil, nil, nil, 2, nil, DBM_COMMON_L.IMPORTANT_ICON, true)

local timerActivateConstruct	= mod:NewCDCountTimer(40, 62488, nil, nil, nil, 1, nil, nil, true)

local timerScorchCast			= mod:NewCastTimer(3, 63474, nil, false)
local timerScorchCooldown		= mod:NewCDTimer(20, 63474, nil, false, nil, 5)


local timerSlagPot				= mod:NewTargetTimer(10, 63477, nil, nil, nil, 3, nil, DBM_COMMON_L.DEADLY_ICON)
local timerAchieve				= mod:NewAchievementTimer(240, 2930)

local soundAuraMastery			= mod:NewSound(63472, "soundConcAuraMastery")

mod:AddSetIconOption("SlagPotIcon", 63477, true, false, {8})

mod.vb.ConstructCount = 0

-- The bars replay boss_ignis.cpp's event map: nothing runs while Ignis casts (construct 1s, Flame Jets 2.7s,
-- Scorch a 3s channel), so a due event waits for the cast to end; each repeats from when it actually ran;
-- Grab repeats 24s, then DelayEvents(6s) pushes every event, Grab included. Each seen event re-anchors it.
local CAST = {construct = 1, jets = 2.7, scorch = 3, grab = 0}
local REPEAT = {scorch = 20, jets = 25, grab = 24}
local due, last, castEnd = {}, {}, 0

-- runs one event at t on the given state; returns when its cast ends
local function run(name, t, d, l)
	d[name] = t + REPEAT[name]
	if name == "grab" then
		for k, v in pairs(d) do
			if (l[k] or -1) < t then d[k] = v + 6 end -- only events that ran before the grab are pushed
		end
	end
	l[name] = t
	return t + CAST[name]
end

-- the next time each event will run, from the current state
local function predict()
	local d, l, ce, out = {}, {}, castEnd, {}
	for k, v in pairs(due) do d[k] = v end
	for k, v in pairs(last) do l[k] = v end
	for _ = 1, 12 do
		local name, t
		for k, v in pairs(d) do if not t or v < t then name, t = k, v end end
		t = math.max(t, ce)
		out[name] = out[name] or t
		ce = math.max(ce, run(name, t, d, l))
		if out.construct and out.scorch and out.jets and out.grab then break end
	end
	return out
end

-- a Grab with nobody to take shows nothing but still delays everything; run any such past grab on time
local function catchUp(now)
	for _ = 1, 4 do
		local name, t
		for k, v in pairs(due) do if not t or v < t then name, t = k, v end end
		t = math.max(t, castEnd)
		if name ~= "grab" or t > now - 3 then return end -- a real grab shows its yell at once and its pot within 2.3s
		castEnd = math.max(castEnd, run("grab", t, due, last))
	end
end

local function observe(self, name, t)
	local now = GetTime()
	catchUp(now)
	if name == "grab" and last.grab and t - last.grab < 10 then return end -- already counted (yell, then its pot)
	castEnd = math.max(castEnd, run(name, t, due, last))
	local p = predict()
	timerScorchCooldown:Start(p.scorch - now)
	timerFlameJetsCooldown:Start(p.jets - now)
	if self.vb.ConstructCount < 20 then
		timerActivateConstruct:Start(p.construct - now, self.vb.ConstructCount + 1)
	end
end

local function isBuffOwner(uId, spellId)
	if not uId and not spellId then return end
	local _, _, _, _, _, _, _, unitCaster = DBM:UnitBuff(uId, spellId)
	if unitCaster == uId then
		return true
	else
		return false
	end
end

function mod:OnCombatStart(delay)
	self.vb.ConstructCount = 0
	timerAchieve:Start()
	local t = GetTime() - delay
	REPEAT.construct = self:IsDifficulty("normal10") and 40 or 30 -- server: RAID_MODE(40s, 30s)
	due = {construct = t + REPEAT.construct, scorch = t + 10, jets = t + 32, grab = t + 25}
	last, castEnd = {}, 0
	timerActivateConstruct:Start(REPEAT.construct - delay, 1)
	timerScorchCooldown:Start(10-delay)
	timerFlameJetsCooldown:Start(32-delay)
end

function mod:SPELL_CAST_START(args)
	if args:IsSpellID(62680, 63472) then			-- Flame Jets
		timerFlameJetsCast:Start()
		specWarnFlameJetsCast:Show()
		if self.Options.soundConcAuraMastery and isBuffOwner("player", 19746) then
			soundAuraMastery:Play("Interface\\AddOns\\DBM-Core\\sounds\\PlayerAbilities\\AuraMastery.ogg")
		else
			specWarnFlameJetsCast:Play("stopcast")
		end
		observe(self, "jets", GetTime())
	elseif args.spellId == 62488 then				-- Activate Construct
		self.vb.ConstructCount = self.vb.ConstructCount + 1
		warnConstruct:Show(self.vb.ConstructCount)
		if self.vb.ConstructCount >= 20 then timerActivateConstruct:Stop() end
		observe(self, "construct", GetTime())
	end
end

function mod:SPELL_CAST_SUCCESS(args)
	if args:IsSpellID(62546, 63474) then		-- Scorch: a channel, so it logs only a cast success; the server repeats it 20s from the cast
		timerScorchCast:Start()
		observe(self, "scorch", GetTime())
	end
end

function mod:SPELL_AURA_APPLIED(args)
	if args:IsSpellID(62717, 63477) then			-- Slag Pot
		observe(self, "grab", GetTime() - 2) -- fallback when the yell was missed: the pot lands 1.8-2.3s after the grab
		warnSlagPot:Show(args.destName)
		timerSlagPot:Start(args.destName)
		if self.Options.SlagPotIcon then
			self:SetIcon(args.destName, 8, 10)
		end
	elseif args:IsSpellID(62382, 67114) and self:AntiSpam(5, 1) then	-- Flame Brittle (10, 25)
		specWarnFlameBrittle:Show()
		specWarnFlameBrittle:Play("killmob")
	end
end

function mod:SPELL_AURA_REMOVED(args)
	if args:IsSpellID(62717, 63477) then			-- Slag Pot
		if self.Options.SlagPotIcon then
			self:SetIcon(args.destName, 0)
		end
	end
end

function mod:CHAT_MSG_MONSTER_YELL(msg)
	if msg == L.YellGrab or msg:find(L.YellGrab, 1, true) then -- said as the Grab runs, only when it has a target
		observe(self, "grab", GetTime())
	end
end
