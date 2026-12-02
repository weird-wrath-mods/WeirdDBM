local mod	= DBM:NewMod("Thorim", "DBM-Ulduar")
local L		= mod:GetLocalizedStrings()

mod:SetRevision("20260823220131")
mod:SetCreatureID(32865)
mod:SetEncounterID(752)
mod:SetUsedIcons(7)
mod:SetHotfixNoticeRev(20260927000000)

mod:RegisterCombat("yell", L.YellPhase1) -- [2023-09-24]@[21:34:20]: do not use combat_yell, for some reason on Warmane, PRD triggered combat start on arena adds engage
mod:RegisterKill("yell", L.YellKill)

mod:RegisterEventsInCombat(
	"SPELL_CAST_START 62042 62597 62605 64390 62131",
	"SPELL_CAST_SUCCESS 62042 62466 62279 62130 62580 62604",
	"SPELL_AURA_APPLIED 62042 62507 62130 62526 62527 62279",
	"SPELL_AURA_APPLIED_DOSE 62279",
	"SPELL_DAMAGE 62017",
	"CHAT_MSG_MONSTER_YELL"
)

-- General
local enrageTimerStage1				= mod:NewBerserkTimer(320, nil, DBM_CORE_L.GENERIC_TIMER_BERSERK..": "..DBM_CORE_L.SCENARIO_STAGE:format(1), nil, false) -- berserk default OFF; server: arena starts 20s after the pull yell, then 5min to reach him
local enrageTimerStage2				= mod:NewBerserkTimer(300, nil, DBM_CORE_L.GENERIC_TIMER_BERSERK..": "..DBM_CORE_L.SCENARIO_STAGE:format(2), nil, false) -- berserk default OFF
mod:AddRangeFrameOption("8")

-- Stage One
mod:AddTimerLine(DBM_CORE_L.SCENARIO_STAGE:format(1))
local warnStormhammer				= mod:NewTargetNoFilterAnnounce(62042, 2)
local warnRuneDetonation			= mod:NewTargetNoFilterAnnounce(62526, 4)

local specWarnRuneDetonation		= mod:NewSpecialWarningClose(62526, nil, nil, nil, 1, 2)
local yellRuneDetonation			= mod:NewYell(62526)
local specWarnLightningShock		= mod:NewSpecialWarningMove(62017, nil, nil, nil, 1, 2)

local timerStormhammerCast			= mod:NewCastTimer(2, 62042, nil, nil, nil, 3)
local timerStormhammerCD 			= mod:NewCDTimer(16, 62042, nil, nil, nil, 3)
-- the arena opens 20s after the pull yell with a Dark Rune Warbringer jumping down from a balcony; it lands at about
-- 22s, 6s before the first Stormhammer (28s)
local timerFirstAdd				= mod:NewTimer(22, "TimerFirstAdd", "Interface\\Icons\\Ability_Warrior_Charge", nil, nil, 1)

mod:AddSetIconOption("SetIconOnRuneDetonation", 62527, false, false, {7})

-- Stage Two
mod:AddTimerLine(DBM_CORE_L.SCENARIO_STAGE:format(2))
local warnPhase2					= mod:NewPhaseAnnounce(2, 1, nil, nil, nil, nil, nil, 2)
local warnLightningCharge			= mod:NewSpellAnnounce(62466, 2)

local specWarnUnbalancingStrikeSelf	= mod:NewSpecialWarningDefensive(62130, nil, nil, nil, 1, 2)
local specWarnUnbalancingStrike		= mod:NewSpecialWarningTaunt(62130, nil, nil, nil, 1, 2)

local timerLightningCharge			= mod:NewVarTimer(10, 62466, "TimerLightningChargeCast", nil, nil, 3) -- ends as the wind-up starts (sign below)
local timerLightningChargeCast		= mod:NewCastTimer(5, 62466, nil, nil, nil, 3) -- the wind-up itself
local timerUnbalancingStrike		= mod:NewCDTimer(20, 62130, "TimerUnbalancingStrike", "Tank", nil, 5, nil, DBM_COMMON_L.TANK_ICON) --20s on AC
local timerChainLightning			= mod:NewNextTimer(15, 64390) --15s on AC

mod:AddBoolOption("AnnounceFails", false, "announce", nil, nil, nil, 62466)
mod:AddBoolOption("LightningChargeSign", true, "announce", nil, nil, nil, 62466)

-- AC: the charge event lights a pillar, whose orb gets Lightning Orb Charged (62186, 5s) and the charge lands when
-- it ends; the event recurs 10s after each charge (logs: 15.0s apart, first 17.5s into stage 2). Nothing before the
-- charge reaches the combat log, so the wind-up (cast bar and sign) is timed off the last charge.
local CHARGE_WINDUP, CHARGE_REPEAT = 5, 10
local chargeName, _, chargeIcon = GetSpellInfo(62466)
local function chargeWindup(self)
	timerLightningChargeCast:Start()
	if self.Options.LightningChargeSign then
		DBM.WarningSign:Show(chargeIcon, CHARGE_WINDUP, chargeName:upper())
	end
end
local function chargeLanded(self)
	self:Unschedule(chargeWindup)
	self:Schedule(CHARGE_REPEAT, chargeWindup, self)
end

-- Hard Mode
mod:AddTimerLine(DBM_COMMON_L.HEROIC_ICON..DBM_CORE_L.HARD_MODE)
local specWarnHardModeActivated		= mod:NewSpecialWarning("specWarnHardmode", nil, nil, nil, nil, nil, 3, "Interface\\Icons\\achievement_boss_thorim", "at3183") -- Lose Your Illusion (25 player)
local specWarnHardModeFailed		= mod:NewSpecialWarningEnd(62507, nil, nil, nil, 1, 2)

local timerHardmode					= mod:NewTimer(150, "TimerHardmode", "Interface\\Icons\\achievement_boss_thorim", nil, nil, 0, nil, nil, nil, nil, nil, nil, nil, "at3183") -- 25 man NM log review (2022/07/10), 2:30 from 62507 SPELL_AURA_APPLIED to SPELL_AURA_REMOVED
local timerFrostNova				= mod:NewCDTimer(25, 62605, nil, nil, nil, 2, nil, DBM_COMMON_L.MAGIC_ICON)
local timerFrostNovaCast			= mod:NewCastTimer(2.5, 62605, nil, false, nil, 2, nil, DBM_COMMON_L.MAGIC_ICON)
local timerFBVolley					= mod:NewCDTimer(13, 62604, nil, false) --13s on AC

--mod:GroupSpells(62042, 62470) -- Stormhammer, Deafening Thunder
mod:GroupSpells(62526, 62527) -- Rune of Detonation
mod:GroupSpells("at3183", 62507) -- Lose Your Illusion (25 player), Touch of Dominion

local lastcharge = {}
local strikeSlot, strikeDue, strikeSafe, lastChain = nil, 0, false, 0 -- slot is nil when stage 2's start wasn't seen
mod.vb.isHardMode = false

function mod:OnCombatStart()
	self:SetStage(1)
	self.vb.isHardMode = false
	strikeSlot = nil
	enrageTimerStage1:Start()
	timerStormhammerCD:Start(28)
	timerFirstAdd:Start()
	if self.Options.RangeFrame then
		DBM.RangeCheck:Show(8)
	end
	table.wipe(lastcharge)
end

local sortedFailsC = {}
local function sortFails1C(e1, e2)
	return (lastcharge[e1] or 0) > (lastcharge[e2] or 0)
end

-- AC: strikes are due 8s into stage 2, then every 20s, and land on the next swing (logs: 0-1.8s later). Chain Lightning
-- is due 13s in, then every 15s, so every third strike (28s, 88s, 148s) is due with one, and is lost, unlogged, if it
-- was queued first (27 of 88 lost; all 185 others landed). Nothing seen beforehand tells which. Once a strike lands
-- after its slot's Chain Lightning started, it runs behind Chain Lightning and later ones weren't lost.
local STRIKE_FIRST, STRIKE_EVERY = 8, 20
local function strikeBar(time)
	strikeDue = GetTime() + time
	timerUnbalancingStrike:Start(time)
	if not strikeSlot or (strikeSlot % 3 == 1 and not strikeSafe) then
		timerUnbalancingStrike:UpdateName(L.PossibleUnbalancingStrike)
	end
end
local function strikeCycle(self)
	strikeSlot = strikeSlot and strikeSlot + 1
	strikeBar(STRIKE_EVERY)
	self:Schedule(STRIKE_EVERY, strikeCycle, self)
end
local function strikeLanded(self)
	local now = GetTime()
	if not strikeSlot then -- no grid to run on, so go by the strikes
		self:Unschedule(strikeCycle)
		strikeCycle(self)
		return
	end
	-- the cycle has already moved on to the next slot, unless the strike beat it by a frame
	local due = strikeDue - now > STRIKE_EVERY / 2 and strikeDue - STRIKE_EVERY or strikeDue
	local slot = due == strikeDue and strikeSlot or strikeSlot - 1
	if slot % 3 == 1 and lastChain > due - 1 then strikeSafe = true end
end

function mod:OnCombatEnd()
	DBM.WarningSign:Hide(chargeIcon)
	if self.Options.RangeFrame then
		DBM.RangeCheck:Hide()
	end
	if self.Options.AnnounceFails and DBM:GetRaidRank() >= 1 then
		local lcharge = ""
		for k, _ in pairs(lastcharge) do
			table.insert(sortedFailsC, k)
		end
		table.sort(sortedFailsC, sortFails1C)
		for _, v in ipairs(sortedFailsC) do
			lcharge = lcharge.." "..v.."("..(lastcharge[v] or "")..")"
		end
		SendChatMessage(L.Charge:format(lcharge), "RAID")
		table.wipe(sortedFailsC)
	end
end

function mod:SPELL_CAST_START(args)
	local spellId = args.spellId
	if spellId == 62042 then
		timerStormhammerCast:Start()
		timerStormhammerCD:Start()
	elseif args:IsSpellID(62597, 62605) then	-- Frost Nova by Sif
		timerFrostNovaCast:Start()
		timerFrostNova:Start()
		-- the Nova delays Sif's pending Volley by 5s; with no Volley bar yet (her first Nova comes before her
		-- first Volley), AddTime would start a stray 5s bar
		if self:AntiSpam(5, 2) and timerFBVolley:GetRemaining() > 0 then
			timerFBVolley:AddTime(5)
		end
	elseif args:IsSpellID(64390, 62131) then	-- Chain Lightning by Thorim
		timerChainLightning:Start()
		lastChain = GetTime()
	end
end

function mod:SPELL_CAST_SUCCESS(args)
	local spellId = args.spellId
	if spellId == 62042 then		-- Stormhammer. Never fires on Warmane, nor existed on 2010 code
		DBM:AddMsg("Stormhammer unhidden from combat log. Notify Zidras on Discord or GitHub")
		timerStormhammerCD:Schedule(2)
	elseif args:IsSpellID(62466, 62279) then	-- Lightning Charge
		DBM:AddMsg("Lightning Charge unhidden from combat log. Notify Zidras on Discord or GitHub")
		warnLightningCharge:Show()
		timerLightningCharge:Start()
		chargeLanded(self)
	elseif spellId == 62130 then	-- Unbalancing Strike
		strikeLanded(self)
	elseif args:IsSpellID(62580, 62604) then	-- Frostbolt Volley by Sif
		timerFBVolley:Start()
	end
end

function mod:SPELL_AURA_APPLIED(args)
	local spellId = args.spellId
	if spellId == 62042 and self:CheckBossDistance(args.sourceGUID, true, 34471) then	-- Stormhammer. Within range of Vial of the Sunwell (43) -- CheckBossDistance prone to fail since boss frame is only created on Stage 2 and the fallback would require raidtarget to be Thorim, which there is really no point in. Even if it fails 99% of the time, it returns true regardless so keep it
		warnStormhammer:Show(args.destName)
	elseif spellId == 62507 then				-- Touch of Dominion
		timerHardmode:Start()
	elseif spellId == 62130 then				-- Unbalancing Strike
		if args:IsPlayer() then
			specWarnUnbalancingStrikeSelf:Show()
			specWarnUnbalancingStrikeSelf:Play("defensive")
		else
			specWarnUnbalancingStrike:Show(args.destName)
			specWarnUnbalancingStrike:Play("tauntboss")
		end
	elseif args:IsSpellID(62526, 62527) then	-- Rune Detonation
		if args:IsPlayer() then
			yellRuneDetonation:Yell()
		elseif self:CheckNearby(10, args.destName) then
			specWarnRuneDetonation:Show(args.destName)
			specWarnRuneDetonation:Play("runaway")
		elseif self:CheckBossDistance(args.sourceGUID, true, 1180) then	--Within Scroll of Stamina range (33) -- CheckBossDistance prone to fail since boss frame is only created on Stage 2 and the fallback would require raidtarget to be Thorim, which there is really no point in. Even if it fails 99% of the time, it returns true regardless so keep it
			warnRuneDetonation:Show(args.destName)
		end
		if self.Options.SetIconOnRuneDetonation then
			self:SetIcon(args.destName, 7, 5)
		end
	elseif spellId == 62279 then	-- Lightning Charge
		warnLightningCharge:Show()
		timerLightningCharge:Start()
		chargeLanded(self)
	end
end

function mod:SPELL_AURA_APPLIED_DOSE(args)
	if args.spellId == 62279 then	-- Lightning Charge
		warnLightningCharge:Show()
		timerLightningCharge:Start()
		chargeLanded(self)
	end
end

function mod:SPELL_DAMAGE(_, _, _, _, destName, destFlags, spellId)
	if spellId == 62017 then -- Lightning Shock
		if bit.band(destFlags, COMBATLOG_OBJECT_AFFILIATION_MINE) ~= 0
		and bit.band(destFlags, COMBATLOG_OBJECT_TYPE_PLAYER) ~= 0
		and self:AntiSpam(5, 1) then
			specWarnLightningShock:Show()
			specWarnLightningShock:Play("runaway")
		end
	elseif spellId == 62466 and self.Options.AnnounceFails and DBM:GetRaidRank() >= 1 and DBM:GetRaidUnitId(destName) ~= "none" and destName then
		lastcharge[destName] = (lastcharge[destName] or 0) + 1
		SendChatMessage(L.ChargeOn:format(destName), "RAID")
	end
end

function mod:CHAT_MSG_MONSTER_YELL(msg)
	if msg == L.YellPhase2 or msg:find(L.YellPhase2) then		-- Bossfight (tank and spank)
		self:SendSync("Phase2")
	-- elseif msg == L.YellKill or msg:find(L.YellKill) then
	--	enrageTimer:Stop()
	elseif msg == L.YellHardModeFailed or msg:find(L.YellHardModeFailed) then -- Hard Mode failed
		self.vb.isHardMode = false
		specWarnHardModeFailed:Show()
	elseif msg == L.YellHardModeActive or msg:find(L.YellHardModeActive) then -- Hard Mode activated
		self.vb.isHardMode = true
		specWarnHardModeActivated:Show()
	end
end

function mod:OnSync(event)
	if event == "Phase2" and self.vb.phase < 2 then
		self:SetStage(2)
		warnPhase2:Show()
		warnPhase2:Play("ptwo")
		enrageTimerStage1:Stop()
		timerHardmode:Stop() -- Phase 2 detection happens before the yell, so keep this here
		timerStormhammerCD:Stop()
		enrageTimerStage2:Start(300)
		timerLightningCharge:Start(17.5 - CHARGE_WINDUP)
		self:Schedule(17.5 - CHARGE_WINDUP, chargeWindup, self)
		strikeSlot, strikeSafe, lastChain = 0, false, 0
		strikeBar(STRIKE_FIRST)
		self:Unschedule(strikeCycle)
		self:Schedule(STRIKE_FIRST, strikeCycle, self)
	end
end
