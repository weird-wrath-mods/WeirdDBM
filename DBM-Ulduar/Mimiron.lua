local mod	= DBM:NewMod("Mimiron", "DBM-Ulduar")
local L		= mod:GetLocalizedStrings()

mod:SetRevision("20260912230000")
mod:SetCreatureID(33432)
mod:SetEncounterID(754)
mod:SetUsedIcons(1, 2, 3, 4, 5, 6, 7, 8)
mod:SetHotfixNoticeRev(20220823000000)

mod:RegisterCombat("combat_yell", L.YellPull)
mod:RegisterCombat("yell", L.YellHardPull)
mod:RegisterKill("yell", L.YellKilled)

mod:RegisterEvents(
	"CHAT_MSG_MONSTER_YELL"
)

mod:RegisterEventsInCombat(
	"SPELL_CAST_START 63631 64529 62997 64570 64623 64383",
	"SPELL_CAST_SUCCESS 63027 63414 65192 64533 64444",
	"SPELL_AURA_APPLIED 63666 65026 64529 62997 64616 64533",
	"SPELL_AURA_REMOVED 63666 65026",
	"SPELL_DAMAGE 63041",
	"SPELL_MISSED 63041",
	"SPELL_SUMMON 63811",
	"UNIT_SPELLCAST_CHANNEL_STOP",
	"UNIT_SPELLCAST_START",
	"UNIT_SPELLCAST_SUCCEEDED",
	"CHAT_MSG_LOOT",
	"PARTY_LOOT_METHOD_CHANGED"
)

--General
local timerCombatStart				= mod:NewCombatTimer(8) -- AC: MK II selectable 8s after the normal pull yell, 13s after the self-destruct yell
local timerEnrage					= mod:NewBerserkTimer(900, nil, nil, nil, false) -- berserk default OFF
local timerP1toP2					= mod:NewTimer(42.75, "TimeToPhase2", nil, nil, nil, 6)
local timerP2toP3					= mod:NewTimer(17, "TimeToPhase3", nil, nil, nil, 6)
local timerP3toP4					= mod:NewTimer(26.8, "TimeToPhase4", nil, nil, nil, 6)

mod:AddRangeFrameOption("6")
mod:AddBoolOption("HealthFrame", true) -- phase 4: all three parts up at once
mod:AddBoolOption("HealthFrameAllPhases", false)

-- Stage One
mod:AddTimerLine(DBM_CORE_L.SCENARIO_STAGE:format(1)..": "..L.MobPhase1)
local warnNapalmShell				= mod:NewTargetNoFilterAnnounce(63666, 2, nil, "Healer")
local warnPlasmaBlast				= mod:NewTargetNoFilterAnnounce(64529, 4, nil, "Tank|Healer")

local specWarnShockBlast			= mod:NewSpecialWarningRun(63631, "Melee", nil, nil, 4, 2)
local specWarnPlasmaBlast			= mod:NewSpecialWarningDefensive(64529, nil, nil, nil, 1, 2)

local timerProximityMines			= mod:NewCDTimer(38, 63027, nil, false, nil, 3)
local timerShockBlast				= mod:NewCastTimer(4, 63631, nil, nil, nil, 2, nil, DBM_COMMON_L.DEADLY_ICON)
local timerNextShockBlast			= mod:NewNextTimer(30, 63631, nil, nil, nil, 2, nil, DBM_COMMON_L.DEADLY_ICON)
local timerNapalmShell				= mod:NewBuffActiveTimer(8, 63666, nil, "Healer", 2, 5, nil, DBM_COMMON_L.IMPORTANT_ICON..DBM_COMMON_L.HEALER_ICON)
local timerPlasmaBlastActive		= mod:NewTargetTimer(6, 64529, nil, nil, nil, 5, nil, DBM_COMMON_L.TANK_ICON) --6s per Spell.dbc
local timerPlasmaBlastCD			= mod:NewCDTimer(22, 64529, nil, nil, 2, 5, nil, DBM_COMMON_L.TANK_ICON)

mod:AddSetIconOption("SetIconOnNapalm", 63666, true, false, {1, 2, 3, 4, 5, 6, 7})
mod:AddSetIconOption("SetIconOnPlasmaBlast", 64529, false, false, {8})

-- Stage Two
mod:AddTimerLine(DBM_CORE_L.SCENARIO_STAGE:format(2)..": "..L.MobPhase2)
local specWarnP3Wx2LaserBarrage		= mod:NewSpecialWarningDodge(63274, nil, nil, nil, 3, 2) -- P3Wx2 Laser Barrage
local specWarnRocketStrike			= mod:NewSpecialWarningDodge(64402, nil, nil, nil, 2, 2)

local timerSpinUp					= mod:NewCastTimer(4, 63414, nil, nil, nil, 3, nil, DBM_COMMON_L.DEADLY_ICON)
local timerP3Wx2LaserBarrageCast	= mod:NewCastTimer(10, 63274, nil, nil, nil, 3, nil, DBM_COMMON_L.DEADLY_ICON)
local timerNextP3Wx2LaserBarrage	= mod:NewNextTimer(60, 63414, nil, nil, nil, 3, nil, DBM_COMMON_L.DEADLY_ICON)
local timerRocketStrikeCD			= mod:NewCDTimer(20, 64402, nil, nil, nil, 3) -- AC: Repeat 20s
local timerHeatWaveCD				= mod:NewCDCountTimer(10, 64533, nil, "Paladin|RaidLeader|RaidAssist", 2, 5, nil, DBM_COMMON_L.HEALER_ICON)

-- Stage Three
mod:AddTimerLine(DBM_CORE_L.SCENARIO_STAGE:format(3)..": "..L.MobPhase3)
local warnLootMagneticCore			= mod:NewAnnounce("MagneticCore", 1, 64444, nil, nil, nil, 64444)
local warnBombBotSpawn				= mod:NewAnnounce("WarnBombSpawn", 3, 63811, nil, nil, nil, 63811)

local timerBombBotSpawn				= mod:NewCDTimer(15, 63811, nil, false, nil, 1) --disabled by default to reduce clutter; not part of classic DBM

mod:AddBoolOption("AutoChangeLootToFFA", true, nil, nil, nil, nil, 64444)

-- Stage Four
mod:AddTimerLine(DBM_CORE_L.SCENARIO_STAGE:format(4)..": "..L.MobPhase4)
local timerSelfRepair				= mod:NewCastSourceTimer(15, 64383, nil, nil, nil, 7, nil, DBM_COMMON_L.IMPORTANT_ICON)

-- Hard Mode
mod:AddTimerLine(DBM_COMMON_L.HEROIC_ICON..DBM_CORE_L.HARD_MODE)
local warnFlamesSoon				= mod:NewSoonAnnounce(64566, 1)

local timerHardmode					= mod:NewTimer(600, "TimerHardmode", 64582, false, nil, 6, nil, nil, nil, nil, nil, nil, nil, 64582) -- AC: 10min from engage on both raid sizes
local timerNextFlames				= mod:NewNextTimer(30, 64566, nil, nil, nil, 7, nil, DBM_COMMON_L.IMPORTANT_ICON, nil, 1, 5)

-- Stage One
mod:AddTimerLine(DBM_CORE_L.SCENARIO_STAGE:format(1)..": "..L.MobPhase1)
local timerNextFlameSuppressantP1	= mod:NewCDTimer(60, 64570, DBM:GetSpellInfo(64570), false, nil, 3) -- exact, so no "CD" in the label

-- Stage Two
mod:AddTimerLine(DBM_CORE_L.SCENARIO_STAGE:format(2)..": "..L.MobPhase2)
local warnFrostBomb					= mod:NewSpellAnnounce(64623, 3)

local timerFrostBombExplosion		= mod:NewCastTimer(13.5, 65333, nil, false, nil, 3)
local timerNextFrostBomb			= mod:NewNextTimer(45, 64623, nil, false, nil, 3, nil, DBM_COMMON_L.HEROIC_ICON, true) --disabled by default to reduce clutter; not part of classic DBM
local timerNextFlameSuppressantP2	= mod:NewNextTimer(10, 65192, "Melee Flame Clear", false, nil, 3) --disabled by default to reduce clutter; not part of classic DBM

-- Stage Three
mod:AddTimerLine(DBM_CORE_L.SCENARIO_STAGE:format(3)..": "..L.MobPhase3)
local specWarnDeafeningSiren		= mod:NewSpecialWarningMove(64616, nil, nil, nil, 1, 2)

-- Stage Four
-- mod:AddTimerLine(DBM_CORE_L.SCENARIO_STAGE:format(4)..": "..L.MobPhase4)
-- nothing new to add

mod:GroupSpells(63274, 63293) -- Spinning Up and P3Wx2 Laser Barrage
mod:GroupSpells(64623, 65333) -- Frost Bomb, Frost Bomb Explosion



local cachedLootmethod, _, masterlooterRaidID
mod.vb.hardmode = false
mod.vb.napalmShellIcon = 7
mod.vb.heatwaveCounter = 0
local spinningUp = DBM:GetSpellInfo(63414)
local spinUpIcon = select(3, GetSpellInfo(63414))
local lastSpinUp = 0
mod.vb.is_spinningUp = false
local napalmShellTargets = {}

local function ResetRange(self)
	if self.Options.RangeFrame then
		DBM.RangeCheck:DisableBossMode()
	end
end

local function Flames(self)	-- Flames -- UNIT_SPELLCAST_SUCCEEDED does not show on etrace
	timerNextFlames:Start()
	self:Schedule(30, Flames, self) -- AC: events.Repeat(30s)
	warnFlamesSoon:Schedule(20)
	warnFlamesSoon:Schedule(25)
end

-- Bomb Bot (63811) is flagged SPELL_ATTR0_DO_NOT_LOG, so the only signal is UNIT_SPELLCAST_SUCCEEDED on a client that has
-- the ACU as a unit (target/focus/mouseover). Sync it raid-wide, and keep the server's 15s repeat going when nobody saw it.
local function BombBotLoop(self, delay)
	delay = delay or 15 -- AC: events.Repeat(15s)
	timerBombBotSpawn:Start(("v%.1f-%.1f"):format(delay, delay + 3)) -- up to 3s late: the ACU's own casts can hold the summon
	self.vb.nextBombBot = GetTime() + delay
	self:Schedule(delay, BombBotLoop, self)
end

-- AC: the Magnetic Core casts its aura on the ACU 3s after it is summoned, and the ACU then delays all its events by 23s
local function MagneticCoreDelay(self)
	local left = (self.vb.nextBombBot or 0) - GetTime()
	if left > 0 then
		self:Unschedule(BombBotLoop)
		BombBotLoop(self, left + 23)
	end
end

local function warnNapalmShellTargets(self)
	warnNapalmShell:Show(table.concat(napalmShellTargets, "<, >"))
	table.wipe(napalmShellTargets)
	self.vb.napalmShellIcon = 7
end

local function show_warning_for_spinup(self)
	if self.vb.is_spinningUp then
		specWarnP3Wx2LaserBarrage:Show()
		if self.Options.SpecWarn63274dodge then DBM.WarningSign:Show(spinUpIcon, 4, spinningUp:upper(), "Interface\\AddOns\\DBM-Core\\sounds\\alarm1.wav") end
		specWarnP3Wx2LaserBarrage:Play("watchstep")
		specWarnP3Wx2LaserBarrage:ScheduleVoice(1, "keepmove")
	end
end

local function NextPhase(self)
	self:SetStage(0)
	if self.vb.phase == 1 then
		if self.Options.HealthFrame then
			if self.Options.HealthFrameAllPhases then
				DBM.BossHealth:Clear()
				DBM.BossHealth:AddBoss(33432, L.MobPhase1)
			else
				DBM.BossHealth:Hide() -- core opens it on pull; by default the bars wait for phase 4
			end
		end
	elseif self.vb.phase == 2 then
		timerNextShockBlast:Stop()
		timerProximityMines:Stop()
		timerNextFlameSuppressantP1:Stop()
		timerPlasmaBlastActive:Stop()
		timerPlasmaBlastCD:Stop()
		specWarnPlasmaBlast:Cancel()
		specWarnPlasmaBlast:CancelVoice()
		timerP1toP2:Start()
		timerNextP3Wx2LaserBarrage:Schedule(42.75, 30)
		timerHeatWaveCD:Start(52.75, 1)
		timerRocketStrikeCD:Start(58.75)
		if self.Options.HealthFrame and self.Options.HealthFrameAllPhases then
			DBM.BossHealth:Clear()
			DBM.BossHealth:AddBoss(33651, L.MobPhase2)
		end
		if self.Options.RangeFrame then
			DBM.RangeCheck:Hide()
		end
		if self.vb.hardmode then
			timerNextFrostBomb:Start(43.75)
			timerNextFlameSuppressantP2:Start(49.75)
		end
	elseif self.vb.phase == 3 then
		if self.Options.AutoChangeLootToFFA and DBM:GetRaidRank() == 2 and GetLootMethod() ~= "freeforall" then
			cachedLootmethod, _, masterlooterRaidID = GetLootMethod()
			SetLootMethod("freeforall")
		end
		timerP3Wx2LaserBarrageCast:Cancel()
		timerNextP3Wx2LaserBarrage:Cancel()
		timerNextFrostBomb:Cancel()
		timerHeatWaveCD:Cancel()
		timerRocketStrikeCD:Cancel()
		timerNextFlameSuppressantP2:Cancel()
		timerP2toP3:Start()
		-- AC: yell +17s ACU attacks, +15s summon cast starts, +2s cast finishes
		BombBotLoop(self, 34)
		if self.Options.HealthFrame and self.Options.HealthFrameAllPhases then
			DBM.BossHealth:Clear()
			DBM.BossHealth:AddBoss(33670, L.MobPhase3)
		end
	elseif self.vb.phase == 4 then
		-- Don't change loot if it was manually changed
		if self.Options.AutoChangeLootToFFA and DBM:GetRaidRank() == 2 and GetLootMethod() == "freeforall" and cachedLootmethod then
			if masterlooterRaidID then
				SetLootMethod(cachedLootmethod, "raid"..masterlooterRaidID)
			else
				SetLootMethod(cachedLootmethod)
			end
		end
		self:Unschedule(BombBotLoop)
		timerBombBotSpawn:Cancel()
		timerP3toP4:Start()
		timerProximityMines:Start(32.8)
		timerNextShockBlast:Start(46.8)
		timerRocketStrikeCD:Start(42.8)
		timerNextP3Wx2LaserBarrage:Start(56.8)
		if self.Options.HealthFrame then
			DBM.BossHealth:Show(L.name)
			DBM.BossHealth:AddBoss(33670, L.MobPhase3)
			DBM.BossHealth:AddBoss(33651, L.MobPhase2)
			DBM.BossHealth:AddBoss(33432, L.MobPhase1)
		end
		if self.vb.hardmode then
			timerNextFrostBomb:Start(27.8)
		end
	end
end

function mod:OnCombatStart()
	mod.vb.heatwaveCounter = 0
	self.vb.phase = 0
	self.vb.is_spinningUp = false
	self.vb.napalmShellIcon = 7
	mod.vb.heatwaveCounter = 0
	table.wipe(napalmShellTargets)
	NextPhase(self)
	-- Cache the loot method in case loot gets manually changed to ffa before Phase 3
	if DBM:GetRaidRank() == 2 then
		cachedLootmethod, _, masterlooterRaidID = GetLootMethod()
		if cachedLootmethod == "freeforall" then cachedLootmethod = nil end
	end
	if self.Options.RangeFrame then
		DBM.RangeCheck:Show(6)
	end
end

function mod:OnCombatEnd()
	self:Unschedule(Flames)
	if self.Options.HealthFrame then
		DBM.BossHealth:Hide()
	end
	if self.Options.RangeFrame then
		DBM.RangeCheck:Hide(true)	-- AC: force, else restoreRange left by SetBossRange re-shows the frame
	end
	-- Don't change loot if it was manually changed away from ffa
	if self.Options.AutoChangeLootToFFA and DBM:GetRaidRank() == 2 and GetLootMethod() == "freeforall" and cachedLootmethod then
		if masterlooterRaidID then
			SetLootMethod(cachedLootmethod, "raid"..masterlooterRaidID)
		else
			SetLootMethod(cachedLootmethod)
		end
	end
end

-- From the combat log, which needs no target; UNIT_SPELLCAST_START backs it up, since a log once missed a cast start
local function shockBlast(self)
	if not self:AntiSpam(3, 4) then return end
	specWarnShockBlast:Show()
	specWarnShockBlast:Play("runout")
	timerShockBlast:Start()
	timerNextShockBlast:Start()
	timerProximityMines:Start(8)
	if self.Options.RangeFrame then
		DBM.RangeCheck:SetBossRange(15, self:GetBossUnitByCreatureId(33432))
		self:Schedule(4.5, ResetRange, self)
	end
end

function mod:SPELL_CAST_START(args)
	local spellId = args.spellId
	if spellId == 63631 then	-- Shock Blast
		shockBlast(self)
	elseif args:IsSpellID(64529, 62997) then	-- Plasma Blast
		-- cast by the turret (34071), so the tank check needs the body; no boss1 here, so find it through raid targets
		local leviUnit = DBM:GetUnitIdFromCID(33432)
		if leviUnit and self:IsTanking("player", leviUnit, nil, true, nil, true) then
			-- a 3s cast; the call comes with 1.5s of it left (the debuff lands 2.8-3.2s after the cast starts)
			specWarnPlasmaBlast:Schedule(1.5)
			specWarnPlasmaBlast:ScheduleVoice(1.5, "defensive")
		end
		timerPlasmaBlastCD:Start()
	elseif spellId == 64623 then	-- Frost Bomb
		warnFrostBomb:Show()
		timerFrostBombExplosion:Start()
		timerNextFrostBomb:Start()
	elseif spellId == 64570 then	-- Flame Suppressant (phase 1, one-shot)
		timerNextFlameSuppressantP1:Stop()
	elseif spellId == 64383 then -- Self Repair (phase 4)
		timerSelfRepair:Start(args.sourceName)
	end
end

function mod:SPELL_CAST_SUCCESS(args)
	local spellId = args.spellId
	if spellId == 63027 then				-- Proximity Mines
		timerProximityMines:Stop()
	elseif spellId == 63414 then			-- Spinning Up (before Laser Barrage)
		self.vb.is_spinningUp = true
		timerSpinUp:Start()
		timerP3Wx2LaserBarrageCast:Schedule(4)
		timerNextP3Wx2LaserBarrage:Start("v60-62.7")	-- AC: Repeat(60s) cast-to-cast in P2 and P4; logs: 60.0-62.7s
		self:Schedule(0.15, show_warning_for_spinup, self)
		lastSpinUp = GetTime()
	elseif spellId == 64444 and self.vb.phase == 3 then	-- Magnetic Core summoned under the ACU
		self:Schedule(3, MagneticCoreDelay, self)
	elseif spellId == 65192 then	-- Flame Suppressant CD (phase 2)
		timerNextFlameSuppressantP2:Start()
	end
end

function mod:SPELL_AURA_APPLIED(args)
	local spellId = args.spellId
	if args:IsSpellID(63666, 65026) and args:IsDestTypePlayer() then	-- Napalm Shell
		napalmShellTargets[#napalmShellTargets + 1] = args.destName
		timerNapalmShell:Start()
		if self.Options.SetIconOnNapalm and self.vb.napalmShellIcon > 0 then
			self:SetIcon(args.destName, self.vb.napalmShellIcon, 6)
		end
		self.vb.napalmShellIcon = self.vb.napalmShellIcon - 1
		self:Unschedule(warnNapalmShellTargets)
		self:Schedule(0.3, warnNapalmShellTargets, self)
	elseif args:IsSpellID(64529, 62997) then	-- Plasma Blast
		warnPlasmaBlast:Show(args.destName)
		timerPlasmaBlastActive:Start(args.destName)
		if self.Options.SetIconOnPlasmaBlast then
			self:SetIcon(args.destName, 8, 6)
		end
	elseif spellId == 64616 and args:IsPlayer() then	-- Deafening Siren (Hard Mode)
		specWarnDeafeningSiren:Show()
	elseif spellId == 64533 and args:IsPlayer() then
		if self:AntiSpam(3, 2) then
			self.vb.heatwaveCounter = self.vb.heatwaveCounter + 1
			timerHeatWaveCD:Start(10, self.vb.heatwaveCounter + 1)
		end
	end
end

function mod:SPELL_AURA_REMOVED(args)
	if args:IsSpellID(63666, 65026) then -- Napalm Shell
		if self.Options.SetIconOnNapalm then
			self:SetIcon(args.destName, 0)
		end
	end
end

function mod:SPELL_SUMMON(args)
	if args.spellId == 63811 then -- Bomb Bot, never fired on Warmane
		DBM:Debug("Bomb Bot unhidden from combat log. Notify Fivebuttons on Discord or GitHub")
		timerBombBotSpawn:Start()
		warnBombBotSpawn:Show()
	end
end

function mod:UNIT_SPELLCAST_CHANNEL_STOP(_, spellName)
	if spellName == spinningUp and GetTime() - lastSpinUp < 3.5 then
		self.vb.is_spinningUp = false
		self:SendSync("SpinUpFail")
	end
end

function mod:UNIT_SPELLCAST_START(_, spellName)
	if spellName == GetSpellInfo(63631) then -- Shock Blast
		shockBlast(self)
	end
end

local function cidFromGUID(guid)
	return guid and tonumber(guid:sub(9, 12), 16) or 0
end

function mod:UNIT_SPELLCAST_SUCCEEDED(uId, spellName)
	-- P2, P4 Rocket Strike: only clients with VX-001 as target/focus/mouseover see it, so it goes raid-wide
	if spellName == GetSpellInfo(64402) or spellName == GetSpellInfo(65034) then
		if self:AntiSpam(3, 7) then
			self:SendSync("RocketStrike")
		end
	elseif spellName == GetSpellInfo(63811) then	--Bomb Bot
		if cidFromGUID(UnitGUID(uId)) ~= 33670 then return end --to avoid double trigger
		if self:AntiSpam(3, 6) then
			self:SendSync("BombBot")
		end
	end
end
function mod:CHAT_MSG_MONSTER_YELL(msg)
	if msg == L.YellPull or msg:find(L.YellPull) then -- register Normal Mode
		self.vb.hardmode = false -- set this here instead of CombatStart to prevent possible overwrites
		timerCombatStart:Start()
		timerPlasmaBlastCD:Start(18)
		timerNextShockBlast:Start(28)
		timerProximityMines:Start(14)
		timerEnrage:Start()
	elseif msg == L.YellHardPull or msg:find(L.YellHardPull) then -- register HARD Mode
		self.vb.hardmode = true
		self:SetWipeTime(10)
		timerHardmode:Start(593) -- AC: berserk 10min from engage on both sizes; this yell comes 7s after engage
		timerCombatStart:Start(13)
		timerPlasmaBlastCD:Start(23)
		timerNextFlameSuppressantP1:Start(79)	-- AC schedules 60s after MK II engages (+13s intro) but it slips ~6s every pull; logs: 56.4s after the first Plasma Blast
		timerProximityMines:Start(19)
		timerNextShockBlast:Start(33)
		timerNextFlames:Start(7)
		self:Schedule(7, Flames, self)
		warnFlamesSoon:Schedule(2)
	elseif msg == L.YellPhase2 or msg:find(L.YellPhase2) then -- register Phase 2
		NextPhase(self)
	elseif msg == L.YellPhase3 or msg:find(L.YellPhase3) then -- register Phase 3
		NextPhase(self)
	elseif msg == L.YellPhase4 or msg:find(L.YellPhase4) then -- register Phase 4
		NextPhase(self)
	end
end

function mod:CHAT_MSG_LOOT(msg)
	local player, itemID = msg:match(L.LootMsg)
	if player and itemID and tonumber(itemID) == 46029 and self:IsInCombat() then
		player = DBM:GetUnitFullName(player) or UnitName("player") -- prevents nil string if the player is the one looting it: "You" receive loot...
		self:SendSync("LootMsg", player)
	end
end

-- Case where combat was started with the wrong loot and changed manually, and then put to ffa manually before Phase 3
-- This will not protect against misclicks before changing manually to ffa (loot will be returned to last misclicked type)
function mod:PARTY_LOOT_METHOD_CHANGED()
	if self.Options.AutoChangeLootToFFA and DBM:GetRaidRank() == 2 and self:GetStage(3, 1) and GetLootMethod() ~= "freeforall" then
		cachedLootmethod, _, masterlooterRaidID = GetLootMethod()
	end
end

function mod:OnSync(event, args)
	if event == "SpinUpFail" then
		self.vb.is_spinningUp = false
		timerSpinUp:Cancel()
		DBM.WarningSign:Hide(spinUpIcon)
		timerP3Wx2LaserBarrageCast:Cancel()
		timerNextP3Wx2LaserBarrage:Cancel()
		specWarnP3Wx2LaserBarrage:Cancel()
	elseif event == "BombBot" and self.vb.phase == 3 and self:AntiSpam(3, 5) then
		warnBombBotSpawn:Show()
		self:Unschedule(BombBotLoop)
		BombBotLoop(self)
	elseif event == "RocketStrike" and self:IsInCombat() and self:AntiSpam(3, 3) then
		specWarnRocketStrike:Show()
		specWarnRocketStrike:Play("watchstep")
		timerRocketStrikeCD:Start()
	elseif event == "LootMsg" and args and self:AntiSpam(2, 1) then
		warnLootMagneticCore:Show(args)
	end
end
