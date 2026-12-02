local mod	= DBM:NewMod("FlameLeviathan", "DBM-Ulduar")
local L		= mod:GetLocalizedStrings()

mod:SetRevision("20260506220131")

mod:SetCreatureID(33113)
mod:SetEncounterID(744)

mod:RegisterCombat("yell", L.YellPull)

mod:RegisterEventsInCombat(
	"SPELL_AURA_APPLIED 62396 62475 62374 62297 64482 65075 65076 65077",
	"SPELL_AURA_REFRESH 62374",
	"SPELL_AURA_REMOVED 62396",
	"SPELL_CAST_SUCCESS 62906",
	"SPELL_SUMMON 62907"
)

local warnHodirsFury			= mod:NewTargetAnnounce(62297, 3)
local warnPursueTarget			= mod:NewAnnounce("PursueWarn", 2, 62374, nil, nil, nil, 62374)
local warnNextPursueSoon		= mod:NewAnnounce("warnNextPursueSoon", 3, 62374, nil, nil, nil, 62374)

local specWarnSystemOverload	= mod:NewSpecialWarningSpell(62475, nil, nil, nil, 1, 12)
local specWarnPursue			= mod:NewSpecialWarning("SpecialPursueWarnYou", nil, nil, 2, 4, 2, nil, 62374, 62374)

local timerSystemOverload		= mod:NewBuffActiveTimer(20, 62475, nil, nil, nil, 6)
local timerFlameVents			= mod:NewCastTimer(10, 62396, nil, nil, nil, 2, nil, DBM_COMMON_L.INTERRUPT_ICON)
local timertFlameVentsCD		= mod:NewCDTimer(20, 62396, DBM:GetSpellInfo(62396), nil, nil, 2) -- exact, so no "CD" in the label
local timerPursued				= mod:NewTargetTimer(31, 62374, nil, nil, nil, 3)

-- Hard Mode
mod:AddTimerLine(DBM_COMMON_L.HEROIC_ICON..DBM_CORE_L.HARD_MODE)
local specWarnWardOfLife		= mod:NewSpecialWarning("warnWardofLife", nil, nil, nil, 1, 2, nil, 62907, 62907)

local timerNextWardOfLife		= mod:NewNextTimer(32.4, 62907, nil, nil, nil, 1) -- 32.4s on AC
-- AC: each tower that's up puts its aura on him at the pull and its event comes once that far in; only Storms repeats
-- (60-120s), but these show just the first
local timerHodirsFury			= mod:NewNextTimer(20, 62533, nil, nil, nil, 3)
local timerMimironsInferno		= mod:NewNextTimer(42, 62909, nil, nil, nil, 3)
local timerThorimsHammer		= mod:NewNextTimer(60, 62911, nil, nil, nil, 3)
local TOWER_BAR = {[65077] = timerHodirsFury, [65075] = timerMimironsInferno, [65076] = timerThorimsHammer}
for id, t in pairs({[62533] = 20, [62909] = 42, [62911] = 60}) do -- each tower acts once, so these bars are the first and only
	mod.localization.options["Timer" .. id .. "next"] = L.FirstTimerOption:format(id, t)
end
mod:AddBoolOption("WardOfLifeRepeat", false, "timer", nil, nil, nil, 62907)
mod.vb.wardWaves = 0

local guids = {}
local function buildGuidTable(self)
	table.wipe(guids)
	for uId in DBM:GetGroupMembers() do
		local name, server = GetUnitName(uId, true)
		local fullName = name .. (server and server ~= "" and ("-" .. server) or "")
		guids[UnitGUID(uId.."pet") or "none"] = fullName
	end
end

-- AC: Pursue every 31s, but no event fires while he channels Flame Vents (10s), so a Pursue due mid-channel
-- comes when the channel ends (logs: 0.1-0.4s after, interrupted channels too). Only a running channel holds it:
-- in our logs only 48 of 351 channels ran the full 10s (276 were kicked within 3s).
local pursueDue, pursueTarget, ventEnd = nil, nil, 0
local function updatePursue()
	local now = GetTime()
	local due = pursueDue
	if ventEnd > now and due < ventEnd then
		due = ventEnd
	end
	local t = due - now
	timerPursued:Stop() -- every target: after a kill he retargets early and the old bar would linger
	warnNextPursueSoon:Cancel()
	if t > 1 then
		timerPursued:Start(t, pursueTarget)
		if t > 5 then
			warnNextPursueSoon:Schedule(t - 5)
		end
	end
end

function mod:OnCombatStart(delay)
	self.vb.wardWaves = 0
	pursueDue, pursueTarget, ventEnd = nil, nil, 0
	buildGuidTable(self)
	timertFlameVentsCD:Start(20-delay) -- 25 man log review (2022/07/10 || 25m Lordaeron 2022/10/30) - 20.0 || 20.0
	self.vb.nextVent = GetTime() + 20 - delay
end

function mod:OnTimerRecovery()
	buildGuidTable(self)
end

function mod:SPELL_AURA_APPLIED(args)
	local spellId = args.spellId
	if spellId == 62396 then		-- Flame Vents
		timerFlameVents:Start()
		timertFlameVentsCD:Start()
		self.vb.nextVent = GetTime() + 20
		ventEnd = GetTime() + 10
		if pursueDue then
			updatePursue()
		end
	elseif spellId == 62475 then	-- Systems Shutdown / Overload
		timerSystemOverload:Start()
		-- AC: the vent event keeps its 20s Repeat but can't cast through the 20s shutdown, so exactly one vent is lost
		if self.vb.nextVent then
			while self.vb.nextVent <= GetTime() do self.vb.nextVent = self.vb.nextVent + 20 end -- a vent the log missed
			self.vb.nextVent = self.vb.nextVent + 20
			timertFlameVentsCD:Start(self.vb.nextVent - GetTime())
		end
		-- a Pursue due during the 20s stun fails its cast and the event repeats 31s from then
		if pursueDue then
			local now = GetTime()
			if pursueDue < now + 20 then
				pursueDue = math.max(pursueDue, now) + 31
			end
			updatePursue()
		end
		specWarnSystemOverload:Show()
		specWarnSystemOverload:Play("attacktank")
	elseif spellId == 62374 then	-- Pursued; the same target picked again comes as a REFRESH
		local target = guids[args.destGUID] or args.destName
		pursueDue, pursueTarget = GetTime() + 31, target
		updatePursue()
		if target then
			warnPursueTarget:Show(target)
			if target == UnitName("player") then
				specWarnPursue:Show()
				specWarnPursue:Play("justrun")
			end
		end
	elseif spellId == 64482 then	-- Tower of Life, on him at the pull if it's up
		-- logs: the first wards land 32.6-37.7s in (26 of 35 by 33.1s, the rest ~2.4s later, with nothing in the
		-- log to tell them apart); their cast, 1.1s before they land, snaps the bar to the landing
		timerNextWardOfLife:Start("v32.6-37.7")
	elseif TOWER_BAR[spellId] then
		TOWER_BAR[spellId]:Start()
	elseif spellId == 62297 then	-- Hodir's Fury: freezes vehicles and players on foot alike
		local target = args:IsDestTypePlayer() and args.destName or guids[args.destGUID]
		if target then
			warnHodirsFury:CombinedShow(0.3, target)
		end
	end
end

mod.SPELL_AURA_REFRESH = mod.SPELL_AURA_APPLIED

function mod:SPELL_AURA_REMOVED(args)
	local spellId = args.spellId
	if spellId == 62396 then
		timerFlameVents:Stop()
		ventEnd = 0
		if pursueDue then -- the channel is over (or interrupted), so a held Pursue comes now
			updatePursue()
		end
	end
end

function mod:SPELL_CAST_SUCCESS(args)
	if args.spellId == 62906 and self:AntiSpam(3, 2) and (self.vb.wardWaves == 0 or self.Options.WardOfLifeRepeat) then	-- the wards' cast: they land 1.1s later
		timerNextWardOfLife:Start(1.1)
	end
end

function mod:SPELL_SUMMON(args)
	if args.spellId == 62907 and self:AntiSpam(3, 1) then		-- Ward of Life spawned (Creature id: 34275)
		self.vb.wardWaves = self.vb.wardWaves + 1
		if self.vb.wardWaves == 1 or self.Options.WardOfLifeRepeat then
			specWarnWardOfLife:Show()
			specWarnWardOfLife:Play("bigmob")
		end
		if self.Options.WardOfLifeRepeat then
			timerNextWardOfLife:Start()
		else
			timerNextWardOfLife:Stop()
		end
	end
end
