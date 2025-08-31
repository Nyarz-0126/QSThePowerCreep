-- 张媱
nyarz_zhangyao = sgs.General(extension, "nyarz_zhangyao", "wu", 3, false, false, false)

nyarz_yuanyu = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_yuanyu",
	view_as = function(self)
		return nyarz_yuanyuCard:clone()
	end,
	enabled_at_play = function(self, player)
		return not player:hasUsed("#nyarz_yuanyu")
	end,
}

nyarz_yuanyuCard = sgs.CreateSkillCard{
	name = "nyarz_yuanyu",
	target_fixed = true,
	will_throw = false,
	on_use = function(self, room, player, targets)
		local room = player:getRoom()
		room:drawCards(player, 1, self:objectName())
		if player:isAlive() and not player:isNude() then
			local card = room:askForExchange(player, self:objectName(), 1, 1, true, "nyarz_zhangyaoput:1", false)
			player:addToPile("nyarz_yuan", card)
			room:getThread():delay(300)
		end
		if player:isAlive() then
			local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), self:objectName(), "@nyarz_yuanyu", true, true)
			if target then
				if target:getMark("nyarz_yuanyu_from"..player:objectName()) > 0 then
					local targets = sgs.SPlayerList()
					targets:append(target)
					local log = sgs.LogMessage()
					log.type = "$nyarz_yuanyu_remove"
					log.from = player  
					log.to = targets
					log.arg = self:objectName()
					room:sendLog(log)
					room:removePlayerMark(target, "nyarz_yuanyu_from"..player:objectName())
					room:removePlayerMark(target, "&nyarz_yuanyu")
				else
					room:addPlayerMark(target, "nyarz_yuanyu_from"..player:objectName())
					room:addPlayerMark(target, "&nyarz_yuanyu")
				end
			end
		end
	end
}

nyarz_yuanyu_put = sgs.CreateTriggerSkill{
	name = "#nyarz_yuanyu_put",
	events = {sgs.CardUsed, sgs.CardResponded},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data, room)
		local card 
		if event == sgs.CardUsed then
			card = data:toCardUse().card
		elseif event == sgs.CardResponded then
			local response = data:toCardResponse()
			if response.m_isUse then
				card = response.m_card
			end
		end
		if (not card) or card:getTypeId() == sgs.Card_TypeSkill then return false end

		local st = card:getSuit()
		for _,p in sgs.qlist(room:findPlayersBySkillName("nyarz_yuanyu")) do
			if p:isDead() or player:isNude() then return false end
			if player:getMark("nyarz_yuanyu_from"..p:objectName()) > 0 then
				for _,id in sgs.qlist(p:getPile("nyarz_yuan")) do
					if sgs.Sanguosha:getCard(id):getSuit() == st then 
						room:sendCompulsoryTriggerLog(p, "nyarz_yuanyu", true, true)
						local card = room:askForExchange(player, "nyarz_yuanyu", 1, 1, true, "nyarz_zhangyaoput:1", false)
						p:addToPile("nyarz_yuan", card)
						room:getThread():delay(300)
						break
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:getMark("&nyarz_yuanyu") > 0 and not target:isNude() 
	end,
}

nyarz_xiyanVS = sgs.CreateViewAsSkill{
	name = "nyarz_xiyan",
	n = 5,
	expand_pile = "nyarz_yuan",
	response_pattern = "@@nyarz_xiyan",
	view_filter = function(self, selected, to_select)
		if sgs.Self:getPile("nyarz_yuan"):contains(to_select:getEffectiveId()) then
			for _, card in ipairs(selected) do
				if to_select:getSuit() == card:getSuit() then
					return false
				end
			end
			return true
		end
		return false
	end,
	enabled_at_play = function(self)
		return false 
	end,
	view_as = function(self, cards)
		if #cards == 0 then return nil end
		local card = nyarz_xiyanCard:clone()
		for _,cc in ipairs(cards) do
			card:addSubcard(cc)
		end
		return card
	end,
}

nyarz_xiyanCard = sgs.CreateSkillCard{
	name = "nyarz_xiyan",
	target_fixed = true,
	will_throw = false,
	on_use = function(self, room, player, targets)
		local room = player:getRoom()
		room:obtainCard(player, self, true)
	end
}

nyarz_xiyan = sgs.CreateTriggerSkill{
	name = "nyarz_xiyan",
	events = {sgs.TargetConfirmed, sgs.EventPhaseStart},
	frequency = sgs.Skill_Compulsory,
	view_as_skill = nyarz_xiyanVS,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.TargetConfirmed then
			local use = data:toCardUse()
			if player:hasSkill(self:objectName()) 
			and use.to:contains(player)
			and (use.card:isKindOf("Slash") or use.card:isKindOf("Duel"))
			and not use.from:isNude() then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				local card = room:askForExchange(use.from, self:objectName(), 1, 1, true, "nyarz_zhangyaoput:1", false)
				if card then
					player:addToPile("nyarz_yuan", card)
					room:getThread():delay(300)
				end
			end
		elseif event == sgs.EventPhaseStart then
			if player:getPhase() ~= sgs.Player_Start then
				return
			end
			for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
				if p:isDead() or p:getPile("nyarz_yuan"):isEmpty() then continue end
				room:askForUseCard(p, "@@nyarz_xiyan", "@nyarz_xiyan")
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:isAlive()
	end,
}

nyarz_zhangyao:addSkill(nyarz_yuanyu)
nyarz_zhangyao:addSkill(nyarz_yuanyu_put)
nyarz_zhangyao:addSkill(nyarz_xiyan)
extension:insertRelatedSkills("nyarz_yuanyu", "#nyarz_yuanyu_put")

sgs.LoadTranslationTable{
	["nyarz_zhangyao"] = "群阴·张媱",
	["&nyarz_zhangyao"] = "张媱",
	["#nyarz_zhangyao"] = "琼楼孤蒂",
	["designer:nyarz_zhangyao"] = "Nyarz",

	["nyarz_yuan"] = "怨",
	["nyarz_yuanyu"] = "怨语",
	[":nyarz_yuanyu"] = "出牌阶段限一次，你可以摸一张牌并将一张牌置于武将牌上，称为“怨”，然后你可以选择一名其他角色，令其获得或失去以下效果：使用与“怨”花色相同的牌时，须放置一张“怨”。",
	["$nyarz_yuanyu_remove"] = "%from 取消“%arg”，目标为 %to",
	["@nyarz_yuanyu"] = "你可以选择一名角色，使其受到或失去“怨语”影响。",
	["nyarz_xiyan"] = "夕颜",
	[":nyarz_xiyan"] = "锁定技，<font color=#008000><b>每个准备阶段，</b></font>你可以获得任意张花色各不相同的“怨”。当你成为【杀】或【决斗】的目标时，使用者须放置一张“怨”。",
	["nyarz_zhangyaoput"] = "请放置 %src 张“怨”",
	["@nyarz_xiyan"] = "你可以获得任意张花色各不相同的“怨”",

	["$nyarz_xiyan1"] = "及君偕老，老使我怨，弱水相阻，此生不见。",
	["$nyarz_xiyan2"] = "卿无渡河，卿竟渡河，河公溺我，当奈卿何。",
	["$nyarz_yuanyu1"] = "生为君眷，死为君伥，黄泉不改，九幽不妄。",
	["$nyarz_yuanyu2"] = "纵食珍馐，着金玉，居雕栋，亦不及得一人。",
	["~nyarz_zhangyao"] = "寻常良家妇，胜过君王妃。",
}
-- AI
--怨语

local nyarz_yuanyu_skill = {}
nyarz_yuanyu_skill.name = "nyarz_yuanyu"
table.insert(sgs.ai_skills, nyarz_yuanyu_skill)
nyarz_yuanyu_skill.getTurnUseCard = function(self, inclusive)
	if not self.player:hasUsed("#nyarz_yuanyu") then
		return sgs.Card_Parse("#nyarz_yuanyu:.:")
	end
end

sgs.ai_skill_use_func["#nyarz_yuanyu"] = function(card, use, self)
	use.card = card
end

sgs.ai_skill_playerchosen.nyarz_yuanyu = function(self, targets)
    for _,target in sgs.qlist(targets) do
		if self:isFriend(target) and target:getMark("nyarz_yuanyu_from"..self.player:objectName()) > 0 then
			return target
		end
	end
    for _,target in sgs.qlist(targets) do
		if self:isEnemy(target) and target:getMark("nyarz_yuanyu_from"..self.player:objectName()) == 0 then
			return target
		end
	end
    return nil
end

sgs.ai_use_priority.nyarz_yuanyu = 10

sgs.ai_playerchosen_intention.nyarz_yuanyu = function(self, from, to)
    if to:getMark("nyarz_yuanyu_from"..from:objectName()) > 0 then
	    sgs.updateIntention(from, to, -40)
    else
        sgs.updateIntention(from, to, 80)
    end
end

--夕颜

sgs.ai_skill_use["@@nyarz_xiyan"] = function(self, prompt)
    local card_ids = self.player:getPile("nyarz_yuan")
    local cards = {}
    local suits = {[0]=0,[1]=0,[2]=0,[3]=0,[6]=0}
    for _, id in sgs.qlist(card_ids) do
        local c = sgs.Sanguosha:getCard(id)
        table.insert(cards, c)
        if suits[c:getSuit()] < 2 then
        	suits[c:getSuit()] = suits[c:getSuit()] + 1
        end
    end


    local get = {}
    self:sortByCardNeed(cards)
    for _, c in ipairs(cards) do
    	if suits[c:getSuit()] > 1 then
    		suits[c:getSuit()] = 0
            table.insert(get, card:getEffectiveId())
    	end
    end
    if #get > 0 then
        return string.format("#nyarz_xiyan:%s:", table.concat(get, "+"))
    end
    return "."
end