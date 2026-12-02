local mod	= DBM:NewMod("YoggSaron", "DBM-Ulduar")
local L		= mod:GetLocalizedStrings()

mod:SetRevision("20261017000000")
mod:SetMinSyncRevision("20261017000000") -- ObservedHP went from absolute HP to percent
mod:SetCreatureID(33288)
mod:SetEncounterID(756)
mod:RegisterCombat("combat_yell", L.YellPull)
--The raid can drop combat during Sara's transform dialogue: boss_yoggsaron.cpp spawns the P2
--tentacles 18.5s after the lucid dream yell, and once the last Guardian dies nothing hostile touches
--anyone until then. The default 5s wipe confirm ended the fight there and P2 never started.
mod:SetWipeTime(18.5)
mod:SetUsedIcons(1, 2, 3, 4, 5, 6, 7, 8)
mod:AddBoolOption("HealthFrame", true) -- Brain and Crusher Tentacle bars from phase 2, shared across the raid
mod:SetBossHealthInfo() -- no Yogg-Saron bar on pull

mod:RegisterEventsInCombat(
	"SPELL_CAST_START 64059 64189 63138 63830 63802 63134 63147",
	"SPELL_CAST_SUCCESS 64144 64465", --64167 64163",
	"SPELL_SUMMON 62979",
	"SPELL_AURA_APPLIED 63802 63830 63881 64126 64125 63138 63894 64775 64163 64465",
	"SPELL_AURA_REFRESH 63138",
	"SPELL_MISSED 63138",
	"SPELL_AURA_REMOVED 63802 63894 64163 63830 63138 63881 64465 63988",
	"SPELL_AURA_REMOVED_DOSE 63050",
	"CHAT_MSG_MONSTER_YELL",
	"UNIT_HEALTH",
	"UNIT_DIED",
	"UPDATE_MOUSEOVER_UNIT",
	"UNIT_TARGET",
	"PLAYER_FOCUS_CHANGED"
--	"UNIT_SPELLCAST_START boss1"
)

--General
local enrageTimer					= mod:NewBerserkTimer(900, nil, nil, nil, false) -- berserk default OFF
local timerAchieve					= mod:NewAchievementTimer(420, 3012)

-- I have hidden most NPC TimerLines and only kept stage and brain TimerLines to prevent GUI clutter.
-- Stage One: The Lucid Dream
mod:AddTimerLine(L.S1TheLucidDream)
-- Sara
-- mod:AddTimerLine(L.Sara)
local warnFervor					= mod:NewTargetAnnounce(63138, 4)

local specWarnFervor				= mod:NewSpecialWarningYou(63138, nil, nil, nil, 1, 2)

local timerFervor					= mod:NewTargetTimer(15, 63138, nil, false, 2)

mod:AddSetIconOption("SetIconOnFervorTarget", 63138, false, false, {7})
mod:AddBoolOption("ShowSaraHealth", false)
mod:AddBoolOption("FervorGetOutSign", true, "announce", nil, nil, nil, 63138)

-- Guardian of Yogg-Saron
-- mod:AddTimerLine(L.GuardianofYoggSaron)
local warnGuardianSpawned			= mod:NewAnnounce("WarningGuardianSpawned", 3, 62979, nil, nil, nil, 62979)

local timerNextGuardian				= mod:NewTimer(10, "NextGuardian", 62979, nil, nil, 1, nil, nil, nil, nil, nil, nil, nil, 62979)
local timerGuardianAfter			= mod:NewTimer(20, "GuardianAfter", 62979, nil, nil, 1, nil, nil, nil, nil, nil, nil, nil, 62979)

local specWarnGuardianLow			= mod:NewSpecialWarning("SpecWarnGuardianLow", false, nil, nil, nil, nil, nil, 62979, 62979)

-- Stage Two: Descent Into Madness
mod:AddTimerLine(L.S2DescentIntoMadness)
local warnP2						= mod:NewPhaseAnnounce(2, 2, nil, nil, nil, nil, nil, 2)
local warnSanity					= mod:NewAnnounce("WarningSanity", 3, 63050, nil, nil, nil, 63050)

local specWarnSanity				= mod:NewSpecialWarning("SpecWarnSanity", nil, nil, nil, nil, nil, nil, 63050, 63050)--Warning, no voice pack support

mod:AddInfoFrameOption(63050)

-- Sara
-- mod:AddTimerLine(L.Sara)
local warnBrainLink					= mod:NewTargetAnnounce(63802, 3)

local specWarnBrainLink				= mod:NewSpecialWarningYou(63802, nil, nil, nil, 1, 2)
local specWarnMalady				= mod:NewSpecialWarningYou(63830, nil, nil, nil, 1, 2)
local specWarnMaladyNear			= mod:NewSpecialWarningClose(63830, nil, nil, nil, 1, 2)
local yellMalady					= mod:NewYell(63830)

local timerBrainLinkCD				= mod:NewCDTimer(30, 63802, nil, nil, nil, 3) --30s on AC
local timerMaladyCD					= mod:NewCDTimer(20, 63830, nil, nil, nil, 3) --20s on AC

mod:AddSetIconOption("SetIconOnBrainLinkTarget", 63802, true, false, {1, 2})
mod:AddSetIconOption("SetIconOnFearTarget", 63830, true, false, {6})
mod:AddArrowOption("MaladyArrow", 63830, true)

-- Crusher Tentacle
-- mod:AddTimerLine(L.CrusherTentacle)
local warnCrusherTentacleSpawned	= mod:NewAnnounce("WarningCrusherTentacleSpawned", 2, "Interface\\Icons\\achievement_boss_yoggsaron_01", nil, nil, nil, 64139)

-- Corruptor Tentacle
-- mod:AddTimerLine(L.CorruptorTentacle)

-- Constrictor Tentacle
-- mod:AddTimerLine(L.ConstrictorTentacle)
local warnSqueeze					= mod:NewTargetNoFilterAnnounce(64125, 3)

local yellSqueeze					= mod:NewYell(64125)  -- Constrictor Tentacle

-- Descent into Madness
mod:AddTimerLine(L.DescentIntoMadness)
local warnBrainPortalSoon			= mod:NewAnnounce("WarnBrainPortalSoon", 2, 57687, nil, nil, nil, 64027) -- 10 second pre-warn

local specWarnBrainPortalSoon		= mod:NewSpecialWarning("SpecWarnBrainPortalSoon", false, nil, nil, nil, nil, nil, 57687, 64027) -- 3 second special pre-warn

local timerBrainPortal				= mod:NewTimer(20, "NextPortal", 57687, nil, nil, 5, nil, nil, nil, nil, nil, nil, nil, 64027)

-- Influence Tentacle
-- mod:AddTimerLine(L.InfluenceTentacle)

-- Laughing Skull
-- mod:AddTimerLine(L.LaughingSkull)

-- Brain of Yogg-Saron
-- mod:AddTimerLine(L.BrainofYoggSaron)
local warnMadness					= mod:NewCastAnnounce(64059, 2)

local specWarnMadnessOutNow			= mod:NewSpecialWarning("SpecWarnMadnessOutNow", nil, nil, nil, nil, nil, nil, 64059, 64059)  -- Brain of Yogg-Saron. Warning, no voice pack support

local timerMadness					= mod:NewCastTimer(60, 64059, nil, nil, nil, 5, nil, DBM_COMMON_L.DEADLY_ICON, nil, 3)  -- Brain of Yogg-Saron

mod:AddBoolOption("MadnessGetOutSign", true, "announce", nil, nil, nil, 64059)

-- Stage Three: True Face of Death
mod:AddTimerLine(L.S3TrueFaceofDeath)
local warnP3						= mod:NewPhaseAnnounce(3, 2, nil, nil, nil, nil, nil, 2)

-- Yogg-Saron
-- mod:AddTimerLine(L.YoggSaron)
local specWarnLunaticGaze			= mod:NewSpecialWarningLookAway(64163, nil, nil, nil, 1, 2)

local timerLunaticGaze				= mod:NewCastTimer(4, 64163, nil, nil, nil, 2, nil, DBM_COMMON_L.IMPORTANT_ICON) -- Yogg-Saron's Gaze
local timerNextLunaticGaze			= mod:NewCDTimer("v9-18", 64163, nil, nil, nil, 2, nil, DBM_COMMON_L.IMPORTANT_ICON) -- server: 13-22s from the cast, less the 4s aura

mod:AddSetIconOption("SetIconOnBeacon", 64465, true, true, {1, 2, 3, 4, 5, 6, 7, 8})

-- Immortal Guardian
-- mod:AddTimerLine(L.ImmortalGuardian)
local warnEmpowerSoon				= mod:NewSoonAnnounce(64486, 4)

--64158 "Immortal Guardian" is the client's summon spell for NPC 33988, so it gives this its own
--options section the way 62979 does for the phase 1 waves. The server spawns the add with
--SummonCreature rather than casting it, so it never appears in the combat log.
local timerNextImmortalGuardian		= mod:NewTimer(10, "NextImmortalGuardian", 64158, "Tank", nil, 1, nil, nil, nil, nil, nil, nil, nil, 64158)

local timerEmpower					= mod:NewCDTimer(45.0, 64486, nil, nil, nil, 3) -- 45s on AC
local timerEmpowerDuration			= mod:NewBuffActiveTimer(10, 64486, nil, nil, nil, 3)

mod:GroupSpells(64486, 64465) -- Empowering Shadows, Shadow Beacon

-- Hard Mode
mod:AddTimerLine(DBM_COMMON_L.HEROIC_ICON..DBM_CORE_L.HARD_MODE)
-- Stage Three: True Face of Death
mod:AddTimerLine(L.S3TrueFaceofDeath)
local warnDeafeningRoarSoon			= mod:NewPreWarnAnnounce(64189, 5, 3)

local specWarnDeafeningRoar			= mod:NewSpecialWarningSpell(64189, nil, nil, nil, 1, 2)

local timerCastDeafeningRoar		= mod:NewCastTimer(2.3, 64189, nil, nil, nil, 2)
local timerNextDeafeningRoar		= mod:NewNextTimer(60, 64189, nil, nil, nil, 2) -- 60s on AC

local targetWarningsShown = {}
local brainLinkTargets = {}
local SanityBuff = DBM:GetSpellInfoNew(63050)
mod.vb.brainLinkIcon = 2
mod.vb.beaconIcon = 8
mod.vb.Guardians = 0
mod.vb.guardianWave = 0

--boss_yoggsaron.cpp: EVENT_SARA_P1_SUMMON comes due at the pull and repeats on a 20s interval that
--shrinks 2s per wave to a 10s floor (:919). Two things bend that schedule. Sara's UpdateAI returns
--early while she is casting (:906) and Repeat() runs off execution time, so a tick that comes due
--mid-cast is pushed to the end of that cast and every later wave inherits the shift permanently.
--Her P1 selector repeats every 4.9s (:939) and the spell it triggers casts for 4s, so most ticks do
--land mid-cast. Rather than assume that cycle we watch her casts live and push as each one starts.
--The informed cloud then trails its tick by a fixed delay: it takes 63031, whose Spell.dbc entry is
--a 10s periodic trigger (EffectAuraPeriod_1 = 10000) of 62979, the summon itself. So the guardian
--appears exactly GUARDIAN_CLOUD_DELAY after its tick executed, first wave included.
--That relation runs both ways, which is what keeps this honest: a stall is knife-edge (a 0.2s error
--in where a due time falls decides whether a 4s cast swallows it), and a free-running chain can
--never shed a boundary miss. So each spawn is read back as ground truth for when its tick really
--ran. Spawns nowhere near the prediction are players walking into a cloud (:1120), which summon
--without touching the server's schedule, and are ignored.
local GUARDIAN_CLOUD_DELAY = 10--63031 EffectAuraPeriod_1
--A tick can only ever run at one of two moments: when it came due, or at the end of the one cast
--that swallowed it. So a spawn is only believed when the tick it implies matches one of those two
--to within event jitter, rather than anywhere in a window. That rejects player-triggered clouds
--(:1120), which have no reason to land on either, and it still catches the case we got wrong: if
--we judged a cast boundary the other way to the server, the spawn matches the other candidate and
--pulls us straight. A cloud coinciding with a candidate can still fool it, but only by GUARDIAN_JITTER.
local GUARDIAN_JITTER = 0.4--event latency spread between the cast and summon we time this from
local SARA_P1_CAST = 4--63134/63138/63147 CastingTimeIndex 15 = 4000ms; the selector she casts is instant, this is the visible cast that holds her in UNIT_STATE_CASTING
--The server acts on whole update ticks, so a tick due just before a cast starts can still be
--swallowed by it. 23 Sep logs: one due 0.02s before a cast start slipped, one due 0.38s before ran.
--Wave 2 lands on this edge every pull (casts at 15 + 4.9n put one at ~19.9s, the tick at 20s).
local SERVER_SWALLOW = 0.1
local guardianGaps = {20, 18, 16, 14, 12}--gap after wave N, 10s from wave 6 on

local guardianWave--forward declaration, SaraCastStall reschedules it

local GET_OUT_SOUND = "Interface\\AddOns\\DBM-Core\\sounds\\alarm1.wav"
--Sara never moves: her spawn (creature 62016) is boss_yoggsaron.cpp's Middle, 1980.28 -25.59. She
--stands on DungeonMap.dbc 71, the Prison of Yogg-Saron floor (DBM-RangeCheck's Ulduar level 3),
--whose bounds are Y 594.75 to -315.75 left to right and X 2219 to 1612 top to bottom.
local PRISON_FLOOR, PRISON_W, PRISON_H = 3, 910.5, 607
local SARA_MAP_X, SARA_MAP_Y = (594.75 + 25.5868) / PRISON_W, (2219 - 1980.28) / PRISON_H
local FERVOR_GET_OUT = 20
local fervorName, _, fervorIcon = GetSpellInfo(63138)
--conditions.sql limits Induce Madness to players carrying Illusion Room, which the portal down
--applies and the way back up cancels (63993), so the buff is the brain room check
local illusionRoom = GetSpellInfo(63988)
local madnessIcon = select(3, GetSpellInfo(64059))
local MADNESS_CAST, MADNESS_GET_OUT = 60, 5

local function playerNearSara()
	--an open world map may be showing another floor; leave it be and read whatever it gives
	if not (WorldMapFrame and WorldMapFrame:IsShown()) then SetMapToCurrentZone() end
	if GetCurrentMapDungeonLevel() - (DungeonUsesTerrainMap() and 1 or 0) ~= PRISON_FLOOR then return false end
	local x, y = GetPlayerMapPosition("player")
	if x == 0 and y == 0 then return false end
	local dx, dy = (x - SARA_MAP_X) * PRISON_W, (y - SARA_MAP_Y) * PRISON_H
	return dx * dx + dy * dy <= FERVOR_GET_OUT * FERVOR_GET_OUT
end

local fervorSignEnds = 0 -- when the Fervor sign we put up runs out; 0 once it is down

local function fervorDebuffLeft()
	local _, _, _, _, _, _, expires = UnitDebuff("player", fervorName)
	return expires and expires - GetTime()
end

--left: from the cast scan, before the debuff is there to read; quiet: the alarm already sounded for this one
--early: the cast is still going, so no countdown yet (left only takes it down if the debuff never comes);
--but a recast while we still carry Fervor keeps that countdown running until the refresh lands
--Once our sign is up, what follows it skips the range check (the warning is what sent melee out) and is silent,
--except a recast our current debuff won't outlast: back to the cast sign, with the alarm, to say stay out
local function fervorGetOut(self, left, quiet, early)
	local now = GetTime()
	local alreadyUp = now < fervorSignEnds
	if not self.Options.FervorGetOutSign or self:IsTank() or not (quiet or alreadyUp or playerNearSara()) then return end
	local debuffLeft = fervorDebuffLeft()
	if early and debuffLeft and debuffLeft >= left then
		left, early = debuffLeft, nil
	elseif not left then
		left = debuffLeft or 15
	end
	if alreadyUp and not early then quiet = true end
	if left > 0 then
		DBM.WarningSign:Show(fervorIcon, left, L.GetOut, not quiet and GET_OUT_SOUND or nil, early)
		fervorSignEnds = now + left
		return true
	end
end
local fervorWarned -- the scan put the sign up for the cast now landing
local fervorCast -- {guid, start} while a Fervor cast's target is still unknown
local fervorCalled -- the early read already played "Fervor on you" for this cast; the landing stays quiet
local fervorCasts = 0 -- Fervor casts seen; tags the shared mouseover read so DBM's 8s sync de-dup can't drop a recast

local function madnessGetOut(self)
	if not UnitBuff("player", illusionRoom) then return end
	specWarnMadnessOutNow:Show()
	if self.Options.MadnessGetOutSign then DBM.WarningSign:Show(madnessIcon, MADNESS_GET_OUT, L.GetOut, GET_OUT_SOUND) end
end

--The pending wave is done; advance to the next. exec is when its tick actually ran, read back from
--the spawn; without one we fall back to where we predicted it would run.
function guardianWave(self, exec)
	local gap = guardianGaps[self.vb.guardianWave] or 10
	self.vb.guardianWave = self.vb.guardianWave + 1
	--guardianDue is where the tick runs if nothing stalls it; guardianStalled is the one cast end it
	--slips to if one does. Both stay live so a spawn can tell us which the server picked.
	local due = (exec or self.vb.guardianStalled or self.vb.guardianDue) + gap
	self.vb.guardianDue = due
	--A cast already running when the tick comes due swallows it just the same, and only this catches
	--that: once the gap is down to 10s it equals the cloud delay, so the next tick comes due the very
	--instant this guardian appears and no later SPELL_CAST_START can ever speak for it.
	local castEnd = self.vb.saraCastEnd
	self.vb.guardianStalled = (castEnd and castEnd > due and due >= castEnd - SARA_P1_CAST - SERVER_SWALLOW) and castEnd or nil
	local nextIn = (self.vb.guardianStalled or due) + GUARDIAN_CLOUD_DELAY - GetTime()
	timerNextGuardian:Start(nextIn)
	timerGuardianAfter:Start(nextIn + (guardianGaps[self.vb.guardianWave] or 10))
	self:Unschedule(guardianWave)
	--the spawn normally advances us; this only fires if it never arrives
	self:Schedule(nextIn + SARA_P1_CAST + GUARDIAN_JITTER, guardianWave, self)
end

--A guardian appeared. Believe it only if the tick it implies is one the server could have run.
--The chain is kept on the spawn's own time, not the matched candidate: candidates start from the
--pull yell, which reaches us with a different latency than the combat log, and against a knife-edge
--stall that offset alone decides the call. Spawns and casts share the combat log's latency.
local function guardianSpawned(self)
	local exec = GetTime() - GUARDIAN_CLOUD_DELAY
	--Wave 1 comes before any cloud can have been touched, so it is taken as is to anchor the chain.
	if self.vb.guardianWave == 1 then return guardianWave(self, exec) end
	local stalled, due = self.vb.guardianStalled, self.vb.guardianDue
	if (stalled and math.abs(exec - stalled) <= GUARDIAN_JITTER) or (due and math.abs(exec - due) <= GUARDIAN_JITTER) then
		guardianWave(self, exec)
	end
end

--Sara started a P1 cast: if the pending tick is due inside it, it slips to the end of the cast.
--Recorded separately from guardianDue so the spawn can still vouch for either reading.
local function saraCastStall(self)
	local castEnd = GetTime() + SARA_P1_CAST
	self.vb.saraCastEnd = castEnd--remembered so a tick coming due mid-cast can see it too
	local due = self.vb.guardianDue
	if not due or self.vb.guardianStalled or due <= GetTime() - SERVER_SWALLOW or due >= castEnd then return end
	timerNextGuardian:AddTime(castEnd - due)
	timerGuardianAfter:AddTime(castEnd - due)--the whole chain is relative to due, so the wave after next shifts with it
	self.vb.guardianStalled = castEnd
	self:Unschedule(guardianWave)
	self:Schedule(castEnd + GUARDIAN_CLOUD_DELAY - GetTime() + GUARDIAN_JITTER, guardianWave, self)
end

--Sara drops to 1 health and says this in the same breath as events.SetPhase(EVENT_PHASE_TWO) (:787),
--which masks EVENT_SARA_P1_SUMMON off for good: no further tick can run, so nothing more is armed.
--The wave after the pending one is now impossible, so that bar goes at once. The pending one is left
--to run out, since a cloud already carrying the aura can still tick until ACTION_UNSUMMON_CLOUDS
--strips it 4s later (:879).
local function guardianStop(self)
	self:Unschedule(guardianWave)
	timerGuardianAfter:Stop()
	self.vb.guardianDue = nil--also stops a spawn or a cast from arming anything further
	self.vb.guardianStalled = nil
end

--The bar marks the summon itself. The add is rooted and passive for SPAWN_STASIS_TIME after it
--(:2001), but it is there and attackable throughout, and hitting one releases it early via
--JustEngagedWith, so there is nothing to wait for: raid logs have each add taking its first damage
--1.5-3.6s after its tick, which is just how long it takes someone to reach it.

--Lunatic Gaze is channeled (64163 carries SPELL_ATTR1_CHANNELED_2 with a 4000ms duration), so it
--holds Yogg in UNIT_STATE_CASTING and his UpdateAI returns early for all of it (:1338). A summon
--tick due inside the channel runs only when it ends, and Repeat(10s) measures from execution, so
--every later add inherits that shift. He rolls the gaze on Repeat(13s, 22s), which is not
--predictable, so the channel is watched live the way Sara's casts are in phase 1.
local LUNATIC_GAZE_CHANNEL = 4

local immortalGuardianWave--forward declaration, lunaticGazeStall reschedules it

--Fired as an add spawns; arm the bar for the one after it. immortalDue is the tick, absolute, so a
--stall can move it without the chain drifting.
function immortalGuardianWave(self)
	self.vb.immortalDue = self.vb.immortalDue + 10
	local nextIn = self.vb.immortalDue - GetTime()
	timerNextImmortalGuardian:Start(nextIn)
	self:Unschedule(immortalGuardianWave)--Phase3 is synced by every raider who sees the aura drop
	self:Schedule(nextIn, immortalGuardianWave, self)
end

--Yogg started channeling: a tick due inside it slips to the end of the channel.
local function lunaticGazeStall(self)
	local channelEnd = GetTime() + LUNATIC_GAZE_CHANNEL
	local due = self.vb.immortalDue
	if not due or due <= GetTime() or due >= channelEnd then return end
	timerNextImmortalGuardian:AddTime(channelEnd - due)
	self.vb.immortalDue = channelEnd
	self:Unschedule(immortalGuardianWave)
	self:Schedule(channelEnd - GetTime(), immortalGuardianWave, self)
end

function mod:CHAT_MSG_MONSTER_YELL(msg)
	if msg == L.YellLucidDream or msg:find(L.YellLucidDream) then
		guardianStop(self)
	end
end

-- Brain of Yogg-Saron and Crusher Tentacle health. Part of the raid is in the brain while the rest
-- fights tentacles, so each side rarely has the other's targets. Neither ever regains health
-- (boss_yoggsaron.cpp: no regeneration, nothing heals them), so the lowest percent anyone has read
-- off a unit is the current one: clients share new lows and keep the lowest. Each client reads only
-- its own target, focus and mouseover; everything else comes by addon message. Percent, not HP: a
-- client with partial data on a unit can be handed health as a percent of 100.
local BRAIN_GUID, CRUSHER_GUID = "0xF130008462", "0xF1300084AE" -- 33890, 33966
local CRUSHER_ROWS, OBSERVED_SYNC_EVERY = 3, 1
local observed = {} -- guid -> {pct, dead, row, new}: lowest percent seen; new = our own low, not yet sent
local crusherRows = {} -- up to 3 bars, each only while it has a crusher (row.guid); a crusher keeps its row
local brainBar -- the brain bar's function, which is its id in BossHealth
local brainGUID
local lastObservedSync = 0

local function isBrain(guid) return guid:sub(1, #BRAIN_GUID) == BRAIN_GUID end
local function isCrusher(guid) return guid:sub(1, #CRUSHER_GUID) == CRUSHER_GUID end

local function observedPct(guid, unseen)
	local rec = guid and observed[guid]
	if not rec or rec.pct == math.huge then return unseen end
	if rec.dead then return 0 end
	return rec.pct
end

-- A row's bar exists only while it shows a crusher. In phase 3 the frame goes when the last one does,
-- and a crusher nobody had noticed until then brings it back.
local function ensureRowBar(row)
	if row.bar then return end
	if not DBM.BossHealth:IsShown() then
		if mod.vb.phase ~= 3 then return end -- phase 2: closed by hand, leave it closed
		DBM.BossHealth:Show(L.name)
	end
	row.bar = function() return observedPct(row.guid, 0) end
	DBM.BossHealth:AddBoss(row.bar, L.CrusherBar)
end

-- A crusher takes the first free row; any beyond 3 wait, oldest (lowest GUID) first
local function fillCrusherRows()
	for _, row in ipairs(crusherRows) do
		if row.guid and observed[row.guid].dead then row.guid = nil end
		if not row.guid then
			local pick
			for guid, rec in pairs(observed) do
				if isCrusher(guid) and not rec.dead and not rec.row and (not pick or guid < pick) then pick = guid end
			end
			if pick then
				row.guid, observed[pick].row = pick, row
				ensureRowBar(row)
			elseif row.bar then
				DBM.BossHealth:RemoveBoss(row.bar)
				row.bar = nil
			end
		end
	end
end

-- pct 0 is a death. mine: read by this client, so others may not have it yet.
local function observe(guid, pct, mine)
	local rec = observed[guid]
	if not rec then
		rec = {pct = math.huge}
		observed[guid] = rec
		if isBrain(guid) then brainGUID = guid end
	end
	if rec.dead then return end
	if pct <= 0 then
		rec.dead = true
		if mine then rec.new = true end
	elseif pct < rec.pct then
		rec.pct = pct
		if mine then rec.new = true end
	end
	fillCrusherRows()
end

-- only units this client has itself: a raid member's target seen from the brain is not one of them
local OWN_UNITS = {target = true, focus = true, mouseover = true}

local function readObserved(uId)
	if not OWN_UNITS[uId] then return end
	local guid, max = UnitGUID(uId), UnitHealthMax(uId)
	if not guid or not (isBrain(guid) or isCrusher(guid)) or max == 0 then return end
	observe(guid, UnitIsDead(uId) and 0 or UnitHealth(uId) / max * 100, true)
end

local function readAllObserved()
	for uId in pairs(OWN_UNITS) do readObserved(uId) end
end

local function sendObserved(now)
	local parts = {}
	for guid, rec in pairs(observed) do
		if rec.new then
			parts[#parts + 1] = guid:sub(7) .. ":" .. (rec.dead and "0" or ("%.2f"):format(rec.pct))
			rec.new = nil
		end
	end
	if parts[1] then
		lastObservedSync = now
		mod:SendSync("ObservedHP", table.concat(parts, ","))
	end
end

-- Phase 3 starts when the brain drops below 30% (boss_yoggsaron.cpp HealthBelowPctDamaged(30); every
-- logged pull that got there stopped at 29.9-30.5%), so that part of the bar is yellow
local BRAIN_P3_PCT = 30
local GREEN, YELLOW = {0.2, 0.8, 0.2}, {0.95, 0.8, 0.15}

local function brainBarValue()
	local pct = observedPct(brainGUID, 100) -- full until someone sees it hit
	local low = math.min(pct, BRAIN_P3_PCT)
	return pct, nil, {segs = {
		{0, low, YELLOW[1], YELLOW[2], YELLOW[3]},
		{BRAIN_P3_PCT, pct, GREEN[1], GREEN[2], GREEN[3]},
	}}
end

local function showObservedBars()
	DBM.BossHealth:Show(L.name)
	brainBar = brainBarValue
	DBM.BossHealth:AddBoss(brainBar, L.BrainBar)
	for i = 1, CRUSHER_ROWS do crusherRows[i] = {} end -- bars come with the crushers
	fillCrusherRows()
end

-- Phase 3: the brain no longer matters, so only living crushers stay up
local function trimForPhase3()
	if brainBar then DBM.BossHealth:RemoveBoss(brainBar) brainBar = nil end
	for _, row in ipairs(crusherRows) do
		if row.bar then return end
	end
	DBM.BossHealth:Hide()
end

-- registered per pull: EndCombat drops it
local function onUpdate(self)
	-- reading and sharing run with the frame off too, so a player who hides it still feeds the raid
	if not self:IsInCombat() or self.vb.phase < 2 then return end
	local now = GetTime()
	readAllObserved()
	if now - lastObservedSync >= OBSERVED_SYNC_EVERY then sendObserved(now) end
	if self.Options.HealthFrame and self.vb.phase == 3 and DBM.BossHealth:IsShown() then trimForPhase3() end
end

function mod:OnCombatStart()
	fervorWarned, fervorCast, fervorCalled, fervorCasts = nil, nil, nil, 0
	self:SetStage(1)
	table.wipe(observed)
	table.wipe(crusherRows)
	brainGUID, brainBar, lastObservedSync = nil, nil, 0
	self:RegisterOnUpdateHandler(onUpdate, 0.5)
	self.vb.brainLinkIcon = 2
	self.vb.beaconIcon = 8
	self.vb.Guardians = 0
	--Wave 1 comes due with the aggro yell itself, so the bar opens on the cloud delay alone.
	self.vb.guardianWave = 1
	self.vb.guardianDue = GetTime()
	self.vb.guardianStalled = nil
	self.vb.saraCastEnd = nil
	timerNextGuardian:Start(GUARDIAN_CLOUD_DELAY)
	timerGuardianAfter:Start(guardianGaps[1] + GUARDIAN_CLOUD_DELAY)
	self:Schedule(GUARDIAN_CLOUD_DELAY + SARA_P1_CAST + GUARDIAN_JITTER, guardianWave, self)
	enrageTimer:Start()
	timerAchieve:Start()
	table.wipe(targetWarningsShown)
	table.wipe(brainLinkTargets)
	if self.Options.InfoFrame then
		DBM.InfoFrame:SetHeader(SanityBuff)
		DBM.InfoFrame:Show(30, "playerdebuffstacks", SanityBuff, 2)--Sorted lowest first (highest first is default of arg not given)
	end
	-- DBM-Core opened the frame (empty) if HealthFrame is on
	if self.Options.ShowSaraHealth then
		if not DBM.BossHealth:IsShown() then DBM.BossHealth:Show(L.name) end
		DBM.BossHealth:AddBoss(33134, L.Sara)
	elseif self.Options.HealthFrame then
		DBM.BossHealth:Hide() -- nothing to show until phase 2
	end
end

function mod:OnCombatEnd()
	DBM.WarningSign:Hide(fervorIcon)
	fervorSignEnds = 0
	DBM.WarningSign:Hide(madnessIcon)
	if self.Options.InfoFrame then
		DBM.InfoFrame:Hide()
	end
end

--Sara faces and targets her victim through the 4s cast, so the scan can call it out early: the sign goes up then
--with no countdown, and the debuff landing gives it its real time and sweep
-- the scan, a mouseover or a target change, whichever sees her target first; once per cast
-- saraUnit: the unit Sara was seen through. A mouseover (the event or the scan) or focus is only this player's
-- view, so its name goes to the raid for the target; once per cast, as this runs once per cast
function mod:FervorTarget(targetname, _, saraUnit, scanTime)
	if not fervorCast then return end
	self:BossTargetScannerAbort(fervorCast.guid, "FervorTarget")
	fervorCast = nil
	if (saraUnit == "mouseover" or saraUnit == "focus") and targetname and targetname ~= UnitName("player") then
		self:SendSync("FervorTarget", targetname .. ":" .. fervorCasts)
	end
	if not targetname or targetname ~= UnitName("player") then return end
	if not fervorDebuffLeft() and self:AntiSpam(4, 1) then -- a recast while we carry it is not called again
		specWarnFervor:Show()
		specWarnFervor:Play("targetyou")
		fervorCalled = true
	end
	-- untimed until the debuff lands (4.0-4.1s after the cast starts); gone 1s after the cast if it never does
	fervorWarned = fervorGetOut(self, SARA_P1_CAST - (scanTime or 0) + 1, false, true)
end

local function warnBrainLinkWarning(self)
	warnBrainLink:Show(table.concat(brainLinkTargets, "<, >"))
	table.wipe(brainLinkTargets)
	self.vb.brainLinkIcon = 2
end

function mod:SPELL_CAST_START(args)
	local spellId = args.spellId
	if spellId == 64059 then	-- Induce Madness
		timerMadness:Start()
		warnMadness:Show()
		timerBrainPortal:Schedule(60) -- Log reviewed [60 schedule + 20 timer] (25 man NM log 2022/07/10 || S3 HM log 2022/07/21) - 80.0 || 80.0, 80.1 ; 80.0, 80.0, 80.0
		warnBrainPortalSoon:Schedule(70)
		specWarnBrainPortalSoon:Schedule(77)
		self:Schedule(MADNESS_CAST - MADNESS_GET_OUT, madnessGetOut, self)
	elseif spellId == 64189 then		--Deafening Roar
		timerNextDeafeningRoar:Start()
		warnDeafeningRoarSoon:Schedule(55)
		timerCastDeafeningRoar:Start()
		specWarnDeafeningRoar:Show()
		specWarnDeafeningRoar:Play("silencesoon")
	elseif spellId == 63138 then		--Sara's Fervor
		fervorCast, fervorWarned, fervorCalled = {guid = args.sourceGUID, start = GetTime()}, nil, nil
		fervorCasts = fervorCasts + 1
		self:BossTargetScanner(args.sourceGUID, "FervorTarget", 0.1, SARA_P1_CAST / 0.1, nil, nil, nil, nil, true) -- the whole cast
	elseif spellId == 63830 then	-- Malady of the Mind
		timerMaladyCD:Start()
	elseif spellId == 63802 then	-- Brain Link
		timerBrainLinkCD:Start()
	end
	if self.vb.phase == 1 and (spellId == 63138 or spellId == 63134 or spellId == 63147) then	-- Sara's Fervor/Blessing/Anger
		saraCastStall(self)
	end
end

function mod:SPELL_CAST_SUCCESS(args)
	local spellId = args.spellId
	if spellId == 64144 and self:GetUnitCreatureId(args.sourceGUID) == 33966 then -- Never fires on Warmane
		DBM:AddMsg("Erupt unhidden from combat log. Notify Zidras on Discord or GitHub")
		warnCrusherTentacleSpawned:Show()
	elseif spellId == 64465 then -- Shadow Beacon
		timerEmpower:Start()
		timerEmpowerDuration:Start()
		warnEmpowerSoon:Schedule(40)
--	elseif args:IsSpellID(64167, 64163) and self:AntiSpam(3, 3) then	-- Lunatic Gaze, not needed since it's running below on SAA/SAR
--		timerLunaticGaze:Start()
--		timerBrainPortal:Start(60) -- Why?
--		warnBrainPortalSoon:Schedule(50) -- Why?
	end
end

function mod:SPELL_SUMMON(args)
	if args.spellId == 62979 then
		self.vb.Guardians = self.vb.Guardians + 1
		warnGuardianSpawned:Show(self.vb.Guardians)
		if self.vb.phase == 1 then
			guardianSpawned(self)
		end
	end
end

function mod:SPELL_AURA_APPLIED(args)
	local spellId = args.spellId
	if spellId == 63802 then		-- Brain Link
		self:Unschedule(warnBrainLinkWarning)
		brainLinkTargets[#brainLinkTargets + 1] = args.destName
		if self.Options.SetIconOnBrainLinkTarget then
			self:SetIcon(args.destName, self.vb.brainLinkIcon)
		end
		self.vb.brainLinkIcon = self.vb.brainLinkIcon - 1
		if args:IsPlayer() then
			specWarnBrainLink:Show()
			specWarnBrainLink:Play("linegather")
		end
		if #brainLinkTargets == 2 then
			warnBrainLinkWarning(self)
		else
			self:Schedule(0.5, warnBrainLinkWarning, self)
		end
--		if self:AntiSpam(5, 2) then
--			timerBrainLinkCD:Start()
--		end
	elseif args:IsSpellID(63830, 63881) then   -- Malady of the Mind (Death Coil)
		if self.Options.SetIconOnFearTarget then
			self:SetIcon(args.destName, 6, 30)
		end
		if args:IsPlayer() then
			specWarnMalady:Show()
			specWarnMalady:Play("targetyou")
			yellMalady:Yell()
		elseif self:CheckNearby(11, args.destName) then
			specWarnMaladyNear:Show(args.destName)
			specWarnMaladyNear:Play("runaway")
			if self.Options.MaladyArrow then
				local uId = DBM:GetRaidUnitId(args.destName)
				if uId then
					local x, y = GetPlayerMapPosition(uId)
					if x == 0 and y == 0 then
						SetMapToCurrentZone()
						x, y = GetPlayerMapPosition(uId)
					end
					DBM.Arrow:ShowRunAway(x, y, 12, 5)
				end
			end
		end
--		timerMaladyCD:Start() -- malady jumps would refire this and mess with the timer. Revert to cast_start
	elseif args:IsSpellID(64126, 64125) then	-- Squeeze
		warnSqueeze:Show(args.destName)
		if args:IsPlayer() then
			yellSqueeze:Yell()
		end
	elseif spellId == 63138 then	-- Sara's Fervor
		warnFervor:Show(args.destName)
		timerFervor:Start(args.destName)
		if self.Options.SetIconOnFervorTarget then
			self:SetIcon(args.destName, 7, 15)
		end
		if args:IsPlayer() then
			if not fervorCalled and self:AntiSpam(4, 1) then -- it lands 4.0-4.1s after the cast starts, past the 4s anti-spam
				specWarnFervor:Show()
				specWarnFervor:Play("targetyou")
			end
			fervorCalled = nil
			fervorGetOut(self, nil, fervorWarned)
			fervorWarned = nil
		end
	elseif args:IsSpellID(63894, 64775) and self.vb.phase < 2 then	-- Shadowy Barrier of Yogg-Saron (this is happens when p2 starts, ~1s after IEEU, so correction factor is needed). Bugged on Warmane, 63894 is never applied (only removed), instead 64775 is applied to Sara
		self:SetStage(2)
		self:Unschedule(guardianWave)
		self.vb.guardianDue = nil
		self.vb.guardianStalled = nil
		self.vb.immortalDue = nil
		timerNextGuardian:Stop()
		timerGuardianAfter:Stop()
		timerMaladyCD:Start(12)	-- 12s AC
		timerBrainLinkCD:Start(18)	--  18s AC
		timerBrainPortal:Start(60)	-- 60s AC
		warnBrainPortalSoon:Schedule(50)
		specWarnBrainPortalSoon:Schedule(56)
		warnP2:Show()
		warnP2:Play("ptwo")
		if self.Options.HealthFrame then
			showObservedBars() -- replaces Sara's bar
		elseif self.Options.ShowSaraHealth then
			DBM.BossHealth:Hide()
		end
	elseif spellId == 64163 then	-- Lunatic Gaze phase 3 (reduces sanity) ; 64167 Lunatic Gaze is related to Laughing Skulls, which is not important
		specWarnLunaticGaze:Show(args.sourceName)
		specWarnLunaticGaze:Play("turnaway")
		timerLunaticGaze:Start()
		lunaticGazeStall(self)
	elseif spellId == 64465 then -- Shadow Beacon
		if self.Options.SetIconOnBeacon then
			self:ScanForMobs(args.destGUID, 2, self.vb.beaconIcon, 1, nil, 6, "SetIconOnBeacon", true, nil, nil, true)
		end
		self.vb.beaconIcon = self.vb.beaconIcon - 1
		if self.vb.beaconIcon == 0 then
			self.vb.beaconIcon = 8
		end
	end
end

--Sara can recast Fervor on someone who still has it (about a quarter of casts in our logs), which only
--refreshes the debuff: their bar and marker restart, and our sign goes again for the new duration, alarm
--and all, as it is unexpected. SetIcon drops the marker's pending 15s clear before arming a new one.
function mod:SPELL_AURA_REFRESH(args)
	if args.spellId == 63138 then
		timerFervor:Start(args.destName)
		if self.Options.SetIconOnFervorTarget then
			self:SetIcon(args.destName, 7, 15)
		end
		if args:IsPlayer() then
			fervorGetOut(self, nil, fervorWarned)
			fervorWarned = nil
		end
	end
end

function mod:SPELL_MISSED(args) -- resisted: the scan's sign was for nothing, unless the last Fervor is still on us
	if args.spellId == 63138 and args:IsPlayer() and fervorWarned then
		fervorWarned = nil
		if fervorDebuffLeft() then
			fervorGetOut(self, nil, true)
		else
			DBM.WarningSign:Hide(fervorIcon)
			fervorSignEnds = 0
		end
	end
end

function mod:SPELL_AURA_REMOVED(args)
	local spellId = args.spellId
	if spellId == 63802 and self.Options.SetIconOnBrainLinkTarget then		-- Brain Link
		self:SetIcon(args.destName, 0)
	elseif spellId == 63138 then	-- Sara's Fervor
		if self.Options.SetIconOnFervorTarget then
			self:SetIcon(args.destName, 0)
		end
		if args:IsPlayer() then
			DBM.WarningSign:Hide(fervorIcon)
			fervorSignEnds = 0
		end
	elseif spellId == 63988 and args:IsPlayer() then	-- Illusion Room: out of the brain room
		DBM.WarningSign:Hide(madnessIcon)
	elseif spellId == 63894 then		-- Shadowy Barrier removed from Yogg-Saron (start p3)
		-- "<298.03 19:54:54> [CLEU] SPELL_AURA_REMOVED:0xF150008208000F6B:Yogg-Saron:0xF150008208000F6B:Yogg-Saron:63894:Shadowy Barrier:BUFF:nil:", -- [15528]
		self:SendSync("Phase3")			-- Sync this because you don't get it in your combat log if you are in brain room.
	elseif spellId == 64163 then	-- Lunatic Gaze phase 3 ; 64167 Lunatic Gaze is related to Laughing Skulls, which is not important
		timerNextLunaticGaze:Start()
	elseif args:IsSpellID(63830, 63881) and self.Options.SetIconOnFearTarget then   -- Malady of the Mind (Death Coil)
		self:SetIcon(args.destName, 0)
	elseif spellId == 64465 then -- Shadow Beacon
		if self.Options.SetIconOnBeacon then
			self:ScanForMobs(args.destGUID, 2, 0, 1, nil, 6, "SetIconOnBeacon", true, nil, nil, true)
		end
		self.vb.beaconIcon = 8
	end
end

function mod:SPELL_AURA_REMOVED_DOSE(args)
	if args.spellId == 63050 and args.destGUID == UnitGUID("player") then
		local amount = args.amount or 1
		if amount == 50 then
			warnSanity:Show(args.amount)
		elseif amount == 35 or amount == 25 or amount == 15 then
			specWarnSanity:Show(amount)
		end
	end
end

function mod:UNIT_HEALTH(uId)
	if self.vb.phase >= 2 then readObserved(uId) end
	if self.vb.phase == 1 and uId == "target" and self:GetUnitCreatureId(uId) == 33136 and UnitHealth(uId) / UnitHealthMax(uId) <= 0.3 and not targetWarningsShown[UnitGUID(uId)] then
		targetWarningsShown[UnitGUID(uId)] = true
		specWarnGuardianLow:Show()
	end
end

--[[function mod:UNIT_SPELLCAST_START(_, spellName)
	if spellName == GetSpellInfo(64189) then
		timerNextDeafeningRoar:Start()
		warnDeafeningRoarSoon:Schedule(53)
		timerCastDeafeningRoar:Start()
		specWarnDeafeningRoar:Show()
		specWarnDeafeningRoar:Play("silencesoon")
	end
end]]

--Yogg arms EVENT_YS_SUMMON_GUARDIAN at 0ms as the Shadowy Barrier comes off and repeats it flat
--every 10s (:1290, :1361), so the first add lands on the phase change itself and the bar counts to
--the one after. SummonImmortalGuardian spawns the add directly rather than through a spell (:1199),
--so it is there on the tick with no delay -- and with no combat log event either, which is why this
--runs open loop with nothing to resync against. Safe here: of his phase 3 casts only Deafening Roar
--has a cast time to stall a tick on, and that one is hard mode only (:1297).
function mod:UNIT_DIED(args)
	if self.vb.phase >= 2 and isCrusher(args.destGUID) then
		observe(args.destGUID, 0, true)
	end
end

-- saraUnit is Sara here: read her target at once instead of waiting for the next scan tick
local function fervorFrom(self, saraUnit)
	if not fervorCast then return end
	local elapsed = GetTime() - fervorCast.start
	if elapsed > SARA_P1_CAST then fervorCast = nil return end
	if UnitGUID(saraUnit) ~= fervorCast.guid then return end
	local name = DBM:GetUnitFullName(saraUnit .. "target")
	if name then self:FervorTarget(name, nil, saraUnit, elapsed) end
end

-- Seen the moment it is moused over or targeted, not on the next 0.5s scan
function mod:UPDATE_MOUSEOVER_UNIT()
	if self.vb.phase >= 2 then readObserved("mouseover") else fervorFrom(self, "mouseover") end
end

function mod:UNIT_TARGET(uId)
	if uId == "player" and self.vb.phase >= 2 then readObserved("target") end
	if self.vb.phase == 1 then fervorFrom(self, uId .. "target") end -- anyone in the raid turning to Sara
end

function mod:PLAYER_FOCUS_CHANGED()
	if self.vb.phase >= 2 then readObserved("focus") end
end

function mod:OnSync(msg, payload, sender)
	if msg == "FervorTarget" then -- someone moused over Sara mid-cast; only her target acts on it
		local name = payload and payload:match("^(.-):%d+$")
		if name == UnitName("player") and fervorCast then
			self:FervorTarget(name, nil, nil, GetTime() - fervorCast.start)
		end
	elseif msg == "ObservedHP" then
		if not payload or sender == UnitName("player") then return end
		for tail, pct in payload:gmatch("(%x+):([%d.]+)") do
			observe("0xF130" .. tail, tonumber(pct), false)
		end
	elseif msg == "Phase3" then
		self:SetStage(3)
		if self.Options.HealthFrame and DBM.BossHealth:IsShown() then trimForPhase3() end
		timerBrainPortal:Cancel()
		warnBrainPortalSoon:Cancel()
		timerMaladyCD:Cancel()
		timerBrainLinkCD:Cancel()
		timerEmpower:Start(45.0) -- (S3 HM log 2022/07/21) - 45.0
		--The first add is summoned by the phase change itself, so the bar opens on the one after it.
		self:Unschedule(immortalGuardianWave)
		self.vb.immortalDue = GetTime()
		immortalGuardianWave(self)
		warnP3:Show()
		warnP3:Play("pthree")
		warnEmpowerSoon:Schedule(40)
		timerNextDeafeningRoar:Start(30) -- 30s AC
		warnDeafeningRoarSoon:Schedule(25)
		timerNextLunaticGaze:Start(7) -- 7s AC
	end
end
