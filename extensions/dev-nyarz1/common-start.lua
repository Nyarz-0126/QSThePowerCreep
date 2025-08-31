extension = sgs.Package("nyarz", sgs.Package_GeneralPack)
local skills = sgs.SkillList()


local nyarz_max_residue = 1000
local nyarz_max_distance = 1000

local function lognyarz(fmt, ...)
	local fp = io.open("nyarz.html", "ab")
	if type(fmt)=="boolean" then fmt = fmt and "true" or "false" end
	fp:write(string.format("<pre>"..fmt.."</pre>",...).."\r\n")
	fp:close()
end

local function getNextPlayers(room, current)
	local all_players = {}
	local players = room:getPlayers()
	local index = players:indexOf(current)
	local count = players:length() -1

	for i = index+1, count do
		local p = players:at(i)
		if p:isAlive() then
			table.insert(all_players, p)
		end
	end
	for i = 0, index - 1 do
		local p = players:at(i)
		if p:isAlive() then
			table.insert(all_players, p)
		end
	end
	return all_players
end


local function findCardByName(cards, name)
end
local function findCardBySuit(cards, name)
end
local function findCardByNumber(cards, name)
end
local function findCardByKind(cards, name)
    for _,card in sgs.qlist(cards) do
        if card:isKindOf(name) then 
        	return true
        end
    end
    return false
end

Table2IntList = function(theTable)
	local result = sgs.IntList()
	for i = 1, #theTable, 1 do
		result:append(theTable[i])
	end
	return result
end

local function findMoveTo(room, move_to)
	for _,target in sgs.qlist(room:getAlivePlayers()) do
		if target:objectName() == move_to:objectName() then
			return target
		end
	end
	return nil
end

local function chsize(tmp)
	if not tmp then
		return 0
    elseif tmp > 240 then
        return 4
    elseif tmp > 225 then
        return 3
    elseif tmp > 192 then
        return 2
    else
        return 1
    end
end

local function utf8len(str)
	local length = 0
	local currentIndex = 1
	while currentIndex <= #str do
		local tmp = string.byte(str, currentIndex)
		currentIndex  = currentIndex + chsize(tmp)
		length = length + 1
	end
	return length
end

local function getTypeString(card)
	local cardtype = nil
	local types = {"BasicCard","TrickCard","EquipCard"}
	for _,p in ipairs(types) do
		if card:isKindOf(p) then
			cardtype = p
			break
		end
	end
	return cardtype
end

local function CreateDamageLog(damage, changenum, reason, up)
	if up == nil then up = true end
	local log = sgs.LogMessage()
	if damage.from then
		log.type = "$nyarzdamagechange"
		log.from = damage.from
		log.arg5 = damage.to:getGeneralName()
	else
		log.type = "$nyarzdamagechangenofrom"
		log.from = damage.to
	end
	log.arg = reason
	log.arg2 = damage.damage
	if up then
		log.arg3 = "nyarzdamageup"
		log.arg4 = damage.damage + changenum
	else
		log.arg3 = "nyarzdamagedown"
		log.arg4 = damage.damage - changenum
	end
	return log
end

sgs.LoadTranslationTable{
	["$nyarzdamagechange"] = "%from 对 %arg5 造成的伤害因 %arg 的效果由 %arg2 点 %arg3 到了 %arg4 点。",
	["$nyarzdamagechangenofrom"] = "%from 受到的伤害因 %arg 的效果由 %arg2 点 %arg3 到了 %arg4 点。",
	["nyarzdamageup"] = "增加",
	["nyarzdamagedown"] = "减少",
}
sgs.LoadTranslationTable{
    ["nyarz"] = "群阴荟萃",
}


local function cardsHasSuit(cards, st)
    for _, card in sgs.qlist(cards) do
        if card:getSuit() == st then
        	return true
        end
    end
    return false
end



-- nyarz_spyuqi nyarz_qiaoshi nyarz_tongli
-- nyarz_chengxianggetCard
nyarz_WrapSelectCard = sgs.CreateSkillCard{
    name = "nyarz_WrapSelect",
    will_throw = false,
    target_fixed = true,
    -- on_use = function(self, room, source, targets)
    --     return false
    -- end,
	about_to_use = function(self,room,use)
	end,
}


-- nyarz_xiyanCard = sgs.CreateSkillCard{
-- 	name = "nyarz_xiyan",
-- 	target_fixed = true,
-- 	will_throw = false,
-- 	on_use = function(self, room, source, targets)
-- 		local room = source:getRoom()
-- 		room:obtainCard(source, self, true)
-- 	end
-- }


-- nyarz_linghui
nyarz_WrapTargetCard = sgs.CreateSkillCard{
	name = "nyarz_WrapTargetCard",
	will_throw = false,
	handling_method = sgs.Card_MethodNone,
	filter = function(self, targets, to_select)
		local card = sgs.Sanguosha:getCard(self:getSubcards():at(0))
		if card and card:targetFixed() then
			return false
		end

		local sp = sgs.PlayerList()
		for _, p in ipairs(targets) do
			sp:append(p)
		end
		return card and card:targetFilter(sp, to_select, sgs.Self) and not sgs.Self:isProhibited(to_select, card, sp)
	end,
	feasible = function(self, targets)
		local card = sgs.Sanguosha:getCard(self:getSubcards():at(0))
		if card and card:canRecast() and #targets == 0 and (not card:isKindOf("EquipCard")) then
			return false
		end
		local sp = sgs.PlayerList()
		for _, p in ipairs(targets) do
			sp:append(p)
		end
		return card and card:targetsFeasible(sp, sgs.Self)
	end,
	about_to_use = function(self,room,use)
	end,
}


nyarz_WrapSlashCard = sgs.CreateSkillCard{
	name = "nyarz_WrapSlashCard",
	will_throw = false,
	handling_method = sgs.Card_MethodNone,
	filter = function(self, targets, to_select)
		local card = sgs.Sanguosha:getCard(self:getSubcards():at(0))
		if card and card:targetFixed() then
			return false
		end

		if card:isKindOf("Slash") and sgs.Self:getPhase() == sgs.Player_Play and sgs.Self:getSlashCount() > sgs.Sanguosha:correctCardTarget(sgs.TargetModSkill_Residue, sgs.Self, card, to_select) then
			return false
		end
		local sp = sgs.PlayerList()
		for _, p in ipairs(targets) do
			sp:append(p)
		end
		return card and card:targetFilter(sp, to_select, sgs.Self) and not sgs.Self:isProhibited(to_select, card, sp)
	end,
	feasible = function(self, targets)
		local card = sgs.Sanguosha:getCard(self:getSubcards():at(0))
		if card and card:canRecast() and #targets == 0 and (not card:isKindOf("EquipCard")) then
			return false
		end
		local sp = sgs.PlayerList()
		for _, p in ipairs(targets) do
			sp:append(p)
		end
		return card and card:targetsFeasible(sp, sgs.Self)
	end,
	about_to_use = function(self,room,use)
	end,
}




nybeauty_winmusic = sgs.CreateTriggerSkill{
    name = "nybeauty_winmusic",
    events = {sgs.GameOver},
    frequency = sgs.Skill_NotFrequent,
    global = true,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local winner = data:toString():split("+")
        local nybeauty_heros = {"nyarz_zhugeguo","nyarz_sunhanhua"}
        for audio,target in sgs.qlist(room:getAlivePlayers()) do
            if (table.contains(winner, target:objectName()) or table.contains(winner, target:getRole())) 
            and table.contains(nybeauty_heros, target:getGeneralName()) then
                audio = "audio/system/"..target:getGeneralName().."-win.ogg"
                sgs.Sanguosha:playAudioEffect(audio)
                room:getThread():delay(500)
            end
        end
    end,
    can_trigger = function(self, target)
        return target 
    end,
}
if not sgs.Sanguosha:getSkill("nybeauty_winmusic") then skills:append(nybeauty_winmusic) end



nyarz_test01 = sgs.CreateTriggerSkill{
	name = "nyarz_test01",
	events = {sgs.TargetConfirmed},
	frequency = sgs.Skill_NotFrequent,
	priority = 10,
	global = true,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local use = data:toCardUse()
		if use.from == nil and use.card:objectName() ~= "lightning" then
			local fp = io.open("nyarz.html", "ab")
			fp:write("<pre>"..use.card:objectName().."</pre>\r\n")
			fp:write("<pre>"..debug.traceback("list调用栈如下：", 1).."</pre>\r\n")
			fp:close()
		end
	end,
}
skills:append(nyarz_test01)