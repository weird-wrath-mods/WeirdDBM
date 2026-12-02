local mod	= DBM:NewMod("Freya", "DBM-Ulduar")
local L		= mod:GetLocalizedStrings()

mod:SetRevision("20260810820131")

mod:SetCreatureID(32906)
mod:SetEncounterID(753)
mod:RegisterCombat("combat")
mod:RegisterKill("yell", L.YellKill)
mod:SetUsedIcons(4, 5, 6, 7, 8)

mod:RegisterEvents(
	"CHAT_MSG_MONSTER_YELL"
)
mod:RegisterEventsInCombat(
	"SPELL_CAST_START 62437 62859",
	"SPELL_CAST_SUCCESS 62678 62873 62619 63571 62589 64587 64650 63601 62451 62865 62467",
	"SPELL_AURA_APPLIED 62283 62438 62439 62861 62862 62930 62451 62865",
	"SPELL_AURA_REMOVED 62519 62861 62438 63571 62589",
	"UNIT_DIED",
	"CHAT_MSG_RAID_BOSS_EMOTE"
)

-- Trash: 33430 Guardian Lasher (flower)
-- 33355 (nymph)
-- 33354 (tree)

--
-- Elder Stonebark (ground tremor / fist of stone)
-- Elder Brightleaf (unstable sunbeam)

-- General
local warnSimulKill				= mod:NewAnnounce("WarnSimulKill", 1)

local timerEnrage				= mod:NewBerserkTimer(600, nil, nil, nil, false) -- berserk default OFF

-- Stage One
mod:AddTimerLine(DBM_CORE_L.SCENARIO_STAGE:format(1))
local warnNatureFury			= mod:NewTargetAnnounce(63571, 2)

local specWarnLifebinder		= mod:NewSpecialWarningSwitch(62584, "Dps", nil, nil, 1, 2) --actual spell id for the summon is 62869
local specWarnNatureFury		= mod:NewSpecialWarningMoveAway(63571, nil, nil, nil, 1, 2)
local yellNatureFury			= mod:NewYell(63571)

local timerAlliesOfNature		= mod:NewNextCountTimer(60, 62678, nil, nil, nil, 1, 62947, DBM_COMMON_L.IMPORTANT_ICON..DBM_COMMON_L.DAMAGE_ICON) --60s on AC
local timerSimulKill			= mod:NewTimer(11, "TimerSimulKill", nil, nil, nil, 5, DBM_COMMON_L.DAMAGE_ICON, nil, nil, nil, nil, nil, nil, 62678) -- AC: each member revives 11s after its own death
local timerNatureFury			= mod:NewTargetTimer(10, 63571, nil, nil, nil, 3) -- the debuff; the Conservator recasts every 14s
local timerLifebinderCD			= mod:NewNextTimer(45, 62584, nil, nil, nil, 1, nil, DBM_COMMON_L.IMPORTANT_ICON) -- AC: first 30s, then a fixed 45s

mod:AddRangeFrameOption(8, 63571)
mod:AddSetIconOption("SetIconOnFury", 63571, false, false, {7, 8})

-- Stage Two
mod:AddTimerLine(DBM_CORE_L.SCENARIO_STAGE:format(2))
local warnPhase2				= mod:NewPhaseAnnounce(2, 3, nil, nil, nil, nil, nil, 2)

local specWarnNatureBombSummon	= mod:NewSpecialWarningMove(64604) -- Nature Bomb (Summon) - Move away from area of effect when Nature Bomb is summoned

local timerNextNatureBombSummon	= mod:NewNextTimer(18, 64587, 34539, nil, nil, 2) -- 18s on AC
local timerNatureBombExplosion	= mod:NewCastTimer(6, 64587, 34539, false, nil, 2) -- AC: a bomb explodes 6s after it lands

-- Hard Mode
mod:AddTimerLine(DBM_COMMON_L.HEROIC_ICON..DBM_CORE_L.HARD_MODE)
local warnIronRoots				= mod:NewTargetNoFilterAnnounce(62438, 2) -- Hard mode Elder Ironbranch Alive
local yellIronRoots				= mod:NewYell(62438)
local timerIronRootsCD			= mod:NewCDTimer("v45-55", 62438, nil, nil, nil, 3) 		-- 45-55s variance on AC

local specWarnUnstableBeam		= mod:NewSpecialWarningMove(62865, nil, nil, nil, 1, 2)			-- Hard mode Elder Brightleaf Alive
local timerUnstableBeamCD		= mod:NewCDTimer("v38-48", 62865, nil, nil, nil, 3)	-- 38-48s variance on AC, first 60s

local specWarnGroundTremor		= mod:NewSpecialWarningCast(62859, "SpellCaster", nil, 2, 1, 2)	-- Hard mode Elder Stonebark Alive
local timerGroundTremorCD 		= mod:NewCDCountTimer("v25-35", 62859, nil, nil, nil, 2)  	-- 25-35s variance on AC



-- Each cast's roots get Square, Moon, Triangle in order (25-man roots 3 per cast); casts are 45s+ apart, so a gap
-- of 5s starts a new cast
local ROOT_ICONS = {6, 5, 4}
local ROOT_AURAS = {62283, 62438, 62439, 62861, 62862, 62930}
local rootIcons, rootCount, lastRootAt = {}, 0, 0
mod:AddSetIconOption("SetIconOnRoots", 62438, true, false, ROOT_ICONS)

mod:AddBoolOption("UnstableBeamSign", true, "announce", nil, nil, nil, 62865)

-- AC: the spots spawn with no cast, first 60s in, then a random 38-48s apart, so the sign covers the 10s in which they
-- can come (5s before the first, which is fixed) and goes when they spawn.
local BEAM_FIRST, BEAM_FIRST_LEAD, BEAM_MIN, BEAM_WINDOW = 60, 5, 38, 10
local beamIcon = select(3, GetSpellInfo(62865))
local function beamSign(self, duration)
	if self.Options.UnstableBeamSign then
		DBM.WarningSign:Show(beamIcon, duration, L.SunBeamsSoon, "Interface\\AddOns\\DBM-VPVEM\\scatter.ogg", true) -- "Spread!"; no countdown, as the spots can come at any point
	end
end

mod:GroupSpells(64587, 64604) -- Nature Bomb, internal Nature Bomb summon ID

local adds = {}
mod.vb.altIcon = true
mod.vb.waves = 0
mod.vb.tremorCount = 0
mod.vb.isHardMode = false

-- AC: a wave every 60s, but the next comes 5s after the current wave's lashers or Conservator are all dead,
-- and 16s after its trio is all down at once (each member gets back up 11s after it falls unless all three
-- are down; the wave then ends 11s later, and the next comes 5s after that).
local CONSERVATOR, LASHER = 33203, 32918
local TRIO = {[33202] = true, [32916] = true, [32919] = true}
local LASHERS_PER_WAVE, AFTER_CLEARED, AFTER_TRIO, TRIO_REVIVE = 10, 5, 16, 11
local waveType, lashersDead, trioDownAt = nil, 0, {}
-- AC: six waves; the tick after the sixth strips Attuned to Nature, so that bar is the start of stage 2.
-- The label is the bar's key, so every call on the running bar passes it.
local waveLabel
local function nextWaveLabel()
	return mod.vb.waves < 6 and (mod.vb.waves + 1) .. "/6" or DBM_CORE_L.SCENARIO_STAGE:format(2)
end

-- The server reschedules the next wave to exactly `after` from now, later as well as sooner, so the bar
-- moves both ways. A trio wipe only does so if the regular wave hasn't come during the 11s before its
-- wave end (the stale-set check), hence minLeft. Phase 2 has no more waves.
local function waveCleared(after, minLeft)
	local left = timerAlliesOfNature:GetRemaining(waveLabel)
	local apply = mod.vb.phase ~= 2 and left >= (minLeft or 0)
	if apply then
		if left > after then
			timerAlliesOfNature:RemoveTime(left - after, waveLabel) -- keeps the bar's length
		elseif left > 0 then
			timerAlliesOfNature:AddTime(after - left, waveLabel)
		else -- the wave is overdue (Freya was casting), so the reschedule still holds it back `after`
			timerAlliesOfNature:Start(after, waveLabel)
		end
	end
	waveType = nil
end
local function newWave(kind)
	waveType, lashersDead = kind, 0
	table.wipe(trioDownAt)
	mod.vb.waves = mod.vb.waves + 1
	waveLabel = nextWaveLabel()
	timerAlliesOfNature:Start(nil, waveLabel)
end

-- AC: each living Elder casts Drained of Power on itself 5s after engage; its ability follows from engage
local ELDER_ABILITY = {[32914] = {timerGroundTremorCD, 35, 1}, [32913] = {timerIronRootsCD, 20}, [32915] = {timerUnstableBeamCD, 60}}

function mod:OnCombatStart(delay)
	self.vb.altIcon = true
	table.wipe(rootIcons)
	rootCount, lastRootAt = 0, 0
	self.vb.waves = 0
	self.vb.tremorCount = 0
	self:SetStage(1)
	timerEnrage:Start(-delay)
	table.wipe(adds)
	waveType, lashersDead = nil, 0
	table.wipe(trioDownAt)
	waveLabel = nextWaveLabel()
	timerAlliesOfNature:Start(10-delay, waveLabel) -- 9.9
	timerLifebinderCD:Start(30-delay) -- first 30s on AC
end

function mod:OnCombatEnd(wipe)
	DBM.WarningSign:Hide(beamIcon)
	if not wipe then
		if DBT:GetBar(L.TrashRespawnTimer) then
			DBT:CancelBar(L.TrashRespawnTimer)
		end
	end
	if self.Options.HealthFrame then
		DBM.BossHealth:Hide()
	end
	if self.Options.RangeFrame then
		DBM.RangeCheck:Hide()
	end
end

function mod:SPELL_CAST_START(args)
	if args:IsSpellID(62437, 62859) then
		self.vb.tremorCount = self.vb.tremorCount + 1
		specWarnGroundTremor:Show()
		specWarnGroundTremor:Play("stopcast")
		timerGroundTremorCD:Start(nil, self.vb.tremorCount + 1)
	end
end

-- AC (boss_freya.cpp): the first volley is thrown 5s after Attuned to Nature comes off, then every 18s;
-- a bomb lands about 0.5s after it is thrown and explodes 6s after landing (logs: first explosion 11.4-12.5s
-- after phase 2). Warnings and bars are for the landing.
local BOMB_FIRST, BOMB_EVERY, BOMB_FUSE = 5.5, 18, 6


function mod:SPELL_CAST_SUCCESS(args)
	local spellId = args.spellId
	if args:IsSpellID(62678, 62873) then
		DBM:AddMsg("Summon Allies of Nature unhidden from combat log. Notify Zidras on Discord or GitHub") -- waves are counted from the yells
	elseif args.spellId == 62619 and self:GetUnitCreatureId(args.sourceName) == 33228 then
		DBM:AddMsg("Pheromones unhidden from combat log. Notify Zidras on Discord or GitHub")
		specWarnLifebinder:Show()
		specWarnLifebinder:Play("targetchange")
		timerLifebinderCD:Start()
	elseif args:IsSpellID(63571, 62589) then -- Nature's Fury
		if self.Options.SetIconOnFury then
			self.vb.altIcon = not self.vb.altIcon	--Alternates between Skull and X
			self:SetIcon(args.destName, self.vb.altIcon and 7 or 8, 10)
		end
		if args:IsPlayer() then -- only cast on players; no need to check destFlags
			specWarnNatureFury:Show()
			specWarnNatureFury:Play("runout")
			yellNatureFury:Yell()
			if self.Options.RangeFrame then
				DBM.RangeCheck:Show(8)
			end
		else
			warnNatureFury:Show(args.destName)
		end
		timerNatureFury:Start(args.destName)
	elseif args:IsSpellID(64587, 64650) then -- Nature Bomb explodes; the next ones land 12s later
		if self:AntiSpam(5, 64650) and self:IsInCombat() then
			specWarnNatureBombSummon:Cancel()
			specWarnNatureBombSummon:Schedule(BOMB_EVERY - BOMB_FUSE)
			timerNextNatureBombSummon:Start(BOMB_EVERY - BOMB_FUSE)
			timerNatureBombExplosion:Schedule(BOMB_EVERY - BOMB_FUSE)
		end
	elseif spellId == 62467 then -- Drained of Power: this Elder is alive, so its ability is coming
		local a = ELDER_ABILITY[self:GetCIDFromGUID(args.sourceGUID)]
		if a then a[1]:Start(a[2] - 5, a[3]) end
		if a and a[1] == timerUnstableBeamCD then
			self:Unschedule(beamSign)
			self:Schedule(BEAM_FIRST - 5 - BEAM_FIRST_LEAD, beamSign, self, BEAM_FIRST_LEAD)
		end
	elseif spellId == 63601 then -- Strengthened Iron Roots
		DBM:AddMsg("Strengthened Iron Roots unhidden from combat log. Notify Fivebuttons on Discord or GitHub")
		--if self.vb.phase == 2 then
		timerIronRootsCD:Start()
		--end
	end
end

function mod:SPELL_AURA_APPLIED(args)
	if args:IsSpellID(unpack(ROOT_AURAS)) then
		warnIronRoots:CombinedShow(0.5, args.destName)
		if args:IsPlayer() then
			yellIronRoots:Yell()
		end
		local now = GetTime()
		if now - lastRootAt > 5 then
			rootCount = 0
			if args:IsSpellID(62438, 62861) then timerIronRootsCD:Start() end -- Freya's own; her cast is hidden from the combat log
		end
		lastRootAt = now
		rootCount = rootCount + 1
		local icon = ROOT_ICONS[rootCount]
		if self.Options.SetIconOnRoots and icon then
			rootIcons[args.destName] = icon
			self:SetIcon(args.destName, icon)
		end
	elseif args:IsSpellID(62451, 62865) then
		if self:AntiSpam(20, 62451) then
			timerUnstableBeamCD:Start()
			DBM.WarningSign:Hide(beamIcon)
			self:Unschedule(beamSign)
			self:Schedule(BEAM_MIN, beamSign, self, BEAM_WINDOW)
		end
		if args:IsPlayer() then
			specWarnUnstableBeam:Show()
			specWarnUnstableBeam:Play("runaway")
		end
	end
end

function mod:SPELL_AURA_REMOVED(args)
	if args.spellId == 62519 then
		warnPhase2:Show()
		warnPhase2:Play("ptwo")
		self:SetStage(2)
		timerAlliesOfNature:Stop() -- no more waves once Attuned to Nature is gone
		waveType = nil
		timerNextNatureBombSummon:Start(BOMB_FIRST)
		specWarnNatureBombSummon:Schedule(BOMB_FIRST)
		timerNatureBombExplosion:Schedule(BOMB_FIRST)
	elseif args:IsSpellID(unpack(ROOT_AURAS)) then
		if rootIcons[args.destName] then
			rootIcons[args.destName] = nil
			self:RemoveIcon(args.destName)
		end
	elseif args:IsSpellID(63571, 62589) then -- Nature's Fury
		if self.Options.SetIconOnFury then
			self:RemoveIcon(args.destName)
		end
		if args:IsPlayer() and self.Options.RangeFrame then
			DBM.RangeCheck:Hide()
		end
	end
end

function mod:UNIT_DIED(args)
	local cid = self:GetCIDFromGUID(args.destGUID)
	if cid == CONSERVATOR and waveType == "conservator" then
		waveCleared(AFTER_CLEARED)
	elseif cid == LASHER and waveType == "lashers" then
		lashersDead = lashersDead + 1
		if lashersDead >= LASHERS_PER_WAVE then waveCleared(AFTER_CLEARED) end
	elseif TRIO[cid] and waveType == "trio" then
		local now, down = GetTime(), 0
		trioDownAt[cid] = now
		for _, t in pairs(trioDownAt) do
			if now - t < TRIO_REVIVE then down = down + 1 end
		end
		if down >= 3 then
			timerSimulKill:Stop()
			waveCleared(AFTER_TRIO, TRIO_REVIVE)
		else -- the first still down is the next to get up, unless the rest fall before it does
			local first = now
			for _, t in pairs(trioDownAt) do
				if now - t < TRIO_REVIVE and t < first then first = t end
			end
			timerSimulKill:Start(first + TRIO_REVIVE - now)
			if down == 1 then
				warnSimulKill:Show()
			end
		end
	end
	if cid == 33202 or cid == 32916 or cid == 32919 then
		if self.Options.HealthFrame then
			DBM.BossHealth:RemoveBoss(cid)
		end
		adds[cid] = nil
	end
end

function mod:CHAT_MSG_MONSTER_YELL(msg)
	if msg == L.YellPullNormal then -- Yell fires before IEEU, so set HM variable here instead of OnCombatStart
		self.vb.isHardMode = false
	elseif msg == L.YellPullHard then
		self.vb.isHardMode = true -- the Elder bars start from each living Elder's Drained of Power
	elseif msg == L.SpawnYell then -- trio
		newWave("trio")
		if self.Options.HealthFrame then
			if not adds[33202] then DBM.BossHealth:AddBoss(33202, L.WaterSpirit) end -- ancient water spirit
			if not adds[32916] then DBM.BossHealth:AddBoss(32916, L.Snaplasher) end  -- snaplasher
			if not adds[32919] then DBM.BossHealth:AddBoss(32919, L.StormLasher) end -- storm lasher
		end
		adds[33202] = true
		adds[32916] = true
		adds[32919] = true
	elseif msg == L.YellAdds1 then -- Conservator
		newWave("conservator")
	elseif msg == L.YellAdds2 then -- lashers
		newWave("lashers")
	end
end

function mod:CHAT_MSG_RAID_BOSS_EMOTE(msg)
	if strmatch(msg, L.EmoteLGift) then
		specWarnLifebinder:Show()
		specWarnLifebinder:Play("targetchange")
		timerLifebinderCD:Start()
	end
end
