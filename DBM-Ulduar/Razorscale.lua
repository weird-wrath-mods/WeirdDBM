local mod	= DBM:NewMod("Razorscale", "DBM-Ulduar")
local L		= mod:GetLocalizedStrings()

mod:SetRevision("20260508220131")
mod:SetCreatureID(33186)
mod:SetEncounterID(746)

mod:RegisterCombat("combat_yell", L.YellAir)

mod:RegisterEventsInCombat(
	"SPELL_CAST_START 63317 64021 63236 62666",
	"SPELL_AURA_APPLIED 64771",
	"SPELL_AURA_APPLIED_DOSE 64771",
	"SPELL_DAMAGE 64733 64704",
	"SPELL_MISSED 64733 64704",
	"CHAT_MSG_MONSTER_YELL",
	"CHAT_MSG_RAID_BOSS_EMOTE"
)

-- General
local enrageTimer					= mod:NewBerserkTimer(600, nil, nil, nil, false) -- berserk default OFF

-- Stage One
mod:AddTimerLine(DBM_CORE_L.SCENARIO_STAGE:format(1))
local warnTurretsReadySoon			= mod:NewAnnounce("warnTurretsReadySoon", 1, 48642)
local warnTurretsReady				= mod:NewAnnounce("warnTurretsReady", 3, 48642)
local warnDevouringFlame			= mod:NewTargetAnnounce(63236, 2, nil, false) -- Very spammy, requires turning on AND disabling target filter. Power user setting.

local specWarnDevouringFlame		= mod:NewSpecialWarningMove(64733, nil, nil, nil, 1, 2)
local specWarnDevouringFlameYou		= mod:NewSpecialWarningYou(64733, false, nil, nil, 1, 2)
local specWarnDevouringFlameNear	= mod:NewSpecialWarningClose(64733, false, nil, nil, 1, 2)
local yellDevouringFlame			= mod:NewYell(64733)

--Harpoons
local timerTurret1					= mod:NewTimer(34, "timerTurret1", 48642, nil, nil, 5, DBM_COMMON_L.IMPORTANT_ICON)
local timerTurret2					= mod:NewTimer(61, "timerTurret2", 48642, nil, nil, 5, DBM_COMMON_L.IMPORTANT_ICON)
local timerTurret3					= mod:NewTimer(88, "timerTurret3", 48642, nil, nil, 5, DBM_COMMON_L.IMPORTANT_ICON)
local timerTurret4					= mod:NewTimer(115, "timerTurret4", 48642, nil, nil, 5, DBM_COMMON_L.IMPORTANT_ICON)
local turretTimers = {timerTurret1, timerTurret2, timerTurret3, timerTurret4}
-- Seconds from the engineers starting work to each turret. The server builds them with repair ticks, not a
-- schedule, so these are measured from the pull yell (10 man: +31.04 and +58.09); 25 man is the older
-- estimate, never checked against a log.
local TURRETS = {normal10 = {31, 58}, normal25 = {34, 61, 88, 115}}
-- On a rebuild the engineers say "Fires out!" a flat 30s after take-off, but the harpoon fire (62696, 22s)
-- went up 2s before take-off (Firebolt) or at it, and the engineers re-check every 3s: they start 5 to 10s
-- before that yell.
local REBUILD_EARLY_MIN, REBUILD_EARLY_MAX = 5, 10

local function startTurrets(self, early, delay)
	delay = delay or 0
	local times = TURRETS[self:IsDifficulty("normal10") and "normal10" or "normal25"]
	for i, t in ipairs(times) do
		turretTimers[i]:Start(early and ("v%d-%d"):format(t - REBUILD_EARLY_MAX, t - REBUILD_EARLY_MIN) or t - delay)
	end
	warnTurretsReadySoon:Schedule(times[#times] - (early and REBUILD_EARLY_MAX or 0) - 20 - delay)
end

-- Stage Two
mod:AddTimerLine(DBM_CORE_L.SCENARIO_STAGE:format(2))
local warnFuseArmor					= mod:NewStackAnnounce(64771, 2, nil, "Tank")

local specWarnFuseArmor				= mod:NewSpecialWarningStack(64771, nil, 2, nil, nil, 1, 6)
local specWarnFuseArmorOther		= mod:NewSpecialWarningTaunt(64771, nil, nil, nil, 1, 2)

local timerDeepBreathCooldown		= mod:NewCDTimer(21, 64021, nil, nil, nil, 5) -- 21s on AC, permanent ground phase only
local timerDeepBreathCast			= mod:NewCastTimer(2.5, 64021)
-- Grounded window, measured from the commander's yell, because her self-stun (62794) and the harpoon
-- spells all carry DO_NOT_LOG and never reach the combat log. Server: the commander yells as she sets off
-- for the landing spot (40 yd/s: 1.2s from the first hover point, 2.5s from the later one), she descends
-- at 4 yd/s (4.2s), Flame Breath comes 30.8s after touchdown, Wing Buffet 3.23s after that (longer than
-- the breath cast, so it cannot slip) and she is airborne 4s after the buffet. Wing Buffet logs, so it
-- snaps the bar to its exact tail.
local timerGrounded					= mod:NewTimer("v43-45", "timerGrounded", nil, nil, nil, 6)
local timerFuseArmorCD				= mod:NewCDTimer(12, 64771, nil, false, nil, 5, nil, DBM_COMMON_L.TANK_ICON)

mod:GroupSpells(63236, 64733) -- Devouring Flame (cast and damage)

local combattime = 0

function mod:FlameTarget(targetname)
	if not targetname then return end
	if targetname == UnitName("player") then
		specWarnDevouringFlameYou:Show()
		specWarnDevouringFlameYou:Play("targetyou")
		yellDevouringFlame:Yell()
	elseif self:CheckNearby(11, targetname) then
		specWarnDevouringFlameNear:Show(targetname)
		specWarnDevouringFlameNear:Play("runaway")
	else
		warnDevouringFlame:Show(targetname)
	end
end

function mod:OnCombatStart(delay)
	self:SetStage(1)
	enrageTimer:Start(-delay)
	combattime = GetTime()
	startTurrets(self, false, delay)
end

function mod:SPELL_CAST_START(args)
	if args:IsSpellID(63317, 64021) then	-- Flame Breath
		timerDeepBreathCast:Start()
		if self:GetStage() == 2 then
			timerDeepBreathCooldown:Start()	-- only the permanent ground phase repeats it
		end
	elseif args.spellId == 62666 and self:GetStage() ~= 2 then	-- Wing Buffet, she lifts off 4s after this cast begins
		timerGrounded:Start(4)
	elseif args.spellId == 63236 then		-- Devouring Flame
		self:BossTargetScanner(args.sourceGUID, "FlameTarget", 0.1, 12)
	end
end

function mod:SPELL_AURA_APPLIED(args)
	if args.spellId == 64771 then		-- Fuse Armor: the cast is never logged, only the debuff (and its stacks), every 12s
		timerFuseArmorCD:Start()
		local amount = args.amount or 1
		if amount >= 2 then
			if args:IsPlayer() then
				specWarnFuseArmor:Show(args.amount)
				specWarnFuseArmor:Play("stackhigh")
			else
				local _, _, _, _, _, _, expireTime = DBM:UnitDebuff("player", args.spellName)
				local remaining
				if expireTime then
					remaining = expireTime-GetTime()
				end
				if not UnitIsDeadOrGhost("player") and (not remaining or remaining and remaining < 12) then
					specWarnFuseArmorOther:Show(args.destName)
					specWarnFuseArmorOther:Play("tauntboss")
				else
					warnFuseArmor:Show(args.destName, amount)
				end
			end
		else
			warnFuseArmor:Show(args.destName, amount)
		end
	end
end
mod.SPELL_AURA_APPLIED_DOSE = mod.SPELL_AURA_APPLIED

function mod:SPELL_DAMAGE(_, _, _, destGUID, _, _, spellId)
	if (spellId == 64733 or spellId == 64704) and destGUID == UnitGUID("player") and self:AntiSpam() then
		specWarnDevouringFlame:Show()
		specWarnDevouringFlame:Play("runaway")
	end
end
mod.SPELL_MISSED = mod.SPELL_DAMAGE

function mod:CHAT_MSG_RAID_BOSS_EMOTE(emote)
	if emote == L.EmoteHarpoonReady or emote:find(L.EmoteHarpoonReady, nil, true) then
		warnTurretsReady:Show()
	elseif emote == L.EmotePhase2 or emote:find(L.EmotePhase2) then
		-- Phase 2: Razorscale grounded permanently.
		self:SetStage(2)
		timerTurret1:Stop()
		timerTurret2:Stop()
		timerTurret3:Stop()
		timerTurret4:Stop()
		timerGrounded:Stop()
		timerFuseArmorCD:Start(15)
		timerDeepBreathCooldown:Start()
	end
end

function mod:CHAT_MSG_MONSTER_YELL(msg)
	if (msg == L.YellAir or msg == L.YellAir2) and GetTime() - combattime > 30 then
		startTurrets(self, true)
	elseif msg == L.YellGround then
		timerGrounded:Start()
	end
end