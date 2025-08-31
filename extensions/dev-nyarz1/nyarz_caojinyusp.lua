-- 金玉大帝
nyarz_caojinyusp = sgs.General(extension, "nyarz_caojinyusp", "wei", 3, false, false, false)

nyarz_spyuqiVS = sgs.CreateViewAsSkill{
	name = "nyarz_spyuqi",
	expand_pile = "#nyarz_spyuqi",
	response_pattern = "@@nyarz_spyuqi",
	n = 5,
	view_filter = function(self, selected, to_select)
		return sgs.Self:getPile("#nyarz_spyuqi"):contains(to_select:getId())
	end,
	view_as = function(self, cards)
		if #cards == 0 then return nil end
		local cc = nyarz_spyuqiCard:clone()
		for _,card in ipairs(cards) do
			cc:addSubcard(card)
		end
		return cc
	end,
	enabled_at_play = function(self, player)
		return false 
	end
}

nyarz_spyuqiCard = sgs.CreateSkillCard{
	name = "nyarz_spyuqi",
	will_throw = false,
	target_fixed = true,
	about_to_use = function(self,room,use)
		return
	end,
	on_use = function(self, room, source, targets)
		return false
	end
}

local function nyarz_spyuqi_use(room, player, target, num)
	local view_cards = room:getNCards(num)
	room:broadcastSkillInvoke("nyarz_spyuqi")
	room:returnToTopDrawPile(view_cards)

	local log1 = sgs.LogMessage()
	log1.type = "$nyarz_spyuqi_view1"
	log1.from = player
	log1.arg = "nyarz_spyuqi"
	log1.arg2 = num
	room:sendLog(log1, room:getOtherPlayers(player))
	local log2 = sgs.LogMessage()
	log2.type = "$nyarz_spyuqi_view2"
	log2.from = player
	log2.arg = "nyarz_spyuqi"
	log2.arg2 = num
	log2.card_str = table.concat(sgs.QList2Table(view_cards), "+")
	room:sendLog(log2, player)

	player:setTag("nyarz_spyuqi_target", ToData(target)) --ai
	player:setTag("nyarz_spyuqi_cards", ToData(view_cards)) --ai
	room:notifyMoveToPile(player, view_cards, "nyarz_spyuqi", sgs.Player_DrawPile, true)
	local card = room:askForUseCard(player, "@@nyarz_spyuqi", "@nyarz_spyuqi_give:"..target:getGeneralName())
	room:notifyMoveToPile(player, view_cards, "nyarz_spyuqi", sgs.Player_DrawPile, false)
	if card then
		local give = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
		for _,id in sgs.qlist(card:getSubcards()) do
			give:addSubcard(sgs.Sanguosha:getCard(id))
			view_cards:removeOne(id)
		end
		room:obtainCard(target, give, false)
		give:deleteLater()
	end

	if card and view_cards:length() > 0 then
		player:setTag("nyarz_spyuqi_target", ToData(player)) --ai
		player:setTag("nyarz_spyuqi_cards", ToData(view_cards)) --ai
		room:notifyMoveToPile(player, view_cards, "nyarz_spyuqi", sgs.Player_DrawPile, true)
		local card2 = room:askForUseCard(player, "@@nyarz_spyuqi", "@nyarz_spyuqi_give:"..player:getGeneralName())
		room:notifyMoveToPile(player, view_cards, "nyarz_spyuqi", sgs.Player_DrawPile, false)

		if card2 then
			local obtain = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
			for _,id in sgs.qlist(card2:getSubcards()) do
				obtain:addSubcard(sgs.Sanguosha:getCard(id))
				view_cards:removeOne(id)
			end
			room:obtainCard(player, obtain, false)
			obtain:deleteLater()
		end
	end
end

local function nyarz_spyuqi_init(room, player)
	local count = player:getMark("nyarz_spyuqi_count")
	if count == 0 then
		room:changeTranslation(player, "nyarz_spyuqi", 2)
		room:setPlayerMark(player, "nyarz_spyuqi_count", 1)
		player:setSkillDescriptionSwap("nyarz_spyuqi", "%arg1", 1)
	end
	local num = player:getMark("nyarz_spyuqi_num")
	if num == 0 then
		room:changeTranslation(player, "nyarz_spyuqi", 2)
		room:setPlayerMark(player, "nyarz_spyuqi_num", 3)
		player:setSkillDescriptionSwap("nyarz_spyuqi", "%arg2", 3)
	end
end

nyarz_spyuqi = sgs.CreateTriggerSkill{
	name = "nyarz_spyuqi",
	events = {sgs.Damaged},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_spyuqiVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
			if p:isDead() then continue end

			local count = p:getMark("nyarz_spyuqi_count")
			if count == 0 then
				nyarz_spyuqi_init(room, p)
				count = 1
			end
			if p:getMark("nyarz_spyuqi-Clear") < count then
				local num = p:getMark("nyarz_spyuqi_num")
				local prompt = string.format("view:%s::%s:",num,player:getGeneralName())
				if room:askForSkillInvoke(p, self:objectName(), sgs.QVariant(prompt)) then
					room:addPlayerMark(p, "nyarz_spyuqi-Clear", 1)
					nyarz_spyuqi_use(room, p, player, num)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target:isAlive()
	end,
}

nyarz_spxianjin = sgs.CreateTriggerSkill{
	name = "nyarz_spxianjin",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if room:askForSkillInvoke(player, self:objectName(), data) then
			room:broadcastSkillInvoke(self:objectName())

			nyarz_spyuqi_init(room, player)
			local num = player:getMark("nyarz_spyuqi_num")
			if num < 5 then
				room:addPlayerMark(player, "nyarz_spyuqi_num", 1)
				player:setSkillDescriptionSwap("nyarz_spyuqi", "%arg2", num+1)
			elseif num == 5 then
				local target = room:askForPlayerChosen(player, room:getAlivePlayers(), self:objectName(), "@nyarz_spyuqi_invoke", true, true)
				if target then
					nyarz_spyuqi_use(room, player, target, 5)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:getPhase() == sgs.Player_Start
	end,
}

nyarz_spshanshen = sgs.CreateTriggerSkill{
	name = "nyarz_spshanshen",
	events = {sgs.EnterDying},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
			if p:isDead() then continue end
			if p:getMark("nyarz_spshanshen_"..player:objectName()) > 0 then continue end
			if room:askForSkillInvoke(p, self:objectName(), data) then
				room:broadcastSkillInvoke(self:objectName())
				room:setPlayerMark(p, "nyarz_spshanshen_"..player:objectName(), 1)
				room:recover(p, sgs.RecoverStruct(self:objectName(), p, 1))

				nyarz_spyuqi_init(room, p)
				local count = p:getMark("nyarz_spyuqi_count")
				if count < 3 then
					room:addPlayerMark(p, "nyarz_spyuqi_count", 1)
					p:setSkillDescriptionSwap("nyarz_spyuqi", "%arg1", count+1)
				elseif count == 3 then
					local target = room:askForPlayerChosen(p, room:getAlivePlayers(), self:objectName(), "@nyarz_spyuqi_invoke", true, true)
					if target then
						nyarz_spyuqi_use(room, p, target, p:getMark("nyarz_spyuqi_num"))
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_caojinyusp:addSkill(nyarz_spyuqi)
nyarz_caojinyusp:addSkill(nyarz_spxianjin)
nyarz_caojinyusp:addSkill(nyarz_spshanshen)

sgs.LoadTranslationTable{
	["nyarz_caojinyusp"] = "群阴·金玉大帝",
	["&nyarz_caojinyusp"] = "金玉大帝",
	["#nyarz_caojinyusp"] = "瓷语青花",
	["designer:nyarz_caojinyusp"] = "Nyarz",

	["nyarz_spyuqi"] = "隅泣",
	["#nyarz_spyuqi"] = "隅泣",
	[":nyarz_spyuqi"] = "每回合限1次，一名角色受到伤害时，你可以观看牌堆顶的3张牌，然后你可以交给受伤角色其中任意张，最后你可以获得剩余牌中的任意张。",
	[":nyarz_spyuqi2"] = "每回合限%arg1次，一名角色受到伤害时，你可以观看牌堆顶的%arg2张牌，然后你可以交给受伤角色其中任意张，最后你可以获得剩余牌中的任意张。",
	["nyarz_spyuqi:view"] = "你可以发动“隅泣”观看牌堆顶的 %src 张牌，然后你可以交给 %arg 其中任意张，最后你可以获得剩余牌中的任意张。",
	["@nyarz_spyuqi_give"] = "请选择你要交给 %src 的牌",
	["@nyarz_spyuqi_invoke"] = "你可以对一名角色发动“隅泣”",
	["nyarz_spxianjin"] = "娴静",
	[":nyarz_spxianjin"] = "准备阶段，你可以令“隅泣”的观看数量+1。若已达到上限5张，你可以对一名角色发动一次不计次数“隅泣”。",
	["nyarz_spshanshen"] = "善身",
	[":nyarz_spshanshen"] = "每名角色限一次，一名角色进入濒死状态时，你可以回复一点体力并令“隅泣”每回合可用次数+1。若已达到上限3次，你可以对一名角色发动一次不计次数“隅泣”。",
	["$nyarz_spyuqi_view1"] = "%from 发动 %arg 观看了牌堆顶的 %arg2 张牌。",
	["$nyarz_spyuqi_view2"] = "%from 发动 %arg 观看了牌堆顶的 %arg2 张牌为 %card。",



	["$nyarz_spyuqi1"] = "酥雨湿青笺，薄雾笼珈蓝，我盼伊人、素瓷觅天蓝。",
	["$nyarz_spyuqi2"] = "烟雨顾江南，町芷孤芳怜，伊人遗我、青瓷落流年。",
	["$nyarz_spshanshen1"] = "青瓷捧青衫，竹梅二三，秋月春风换人间，未改朱颜。",
	["$nyarz_spshanshen2"] = "天青调淡蓝，素手烟雨，文君卿相未两全，西窗霜寒。",
	["$nyarz_spxianjin1"] = "春风栉芳，伞上落雨绘青花，一意望伊人。",
	["$nyarz_spxianjin2"] = "青瓷沐雨，伞下良人吐锦绣，桥畔盼良缘。",
	["~nyarz_caojinyusp"] = "我寄此情绘青瓷，青瓷犹在情已逝。",
}
-- AI
--隅泣

sgs.ai_skill_invoke.nyarz_spyuqi = true

sgs.ai_skill_use["@@nyarz_spyuqi"] = function(self, prompt)
    local card_ids = self.player:getTag("nyarz_spyuqi_cards"):toIntList()
    local getcards = {}
    local choices = {}
    for _,id in sgs.qlist(card_ids) do
        local card = sgs.Sanguosha:getCard(id)
        table.insert(choices,card)
    end
    self:sortByKeepValue(choices)
    local target = self.player:getTag("nyarz_spyuqi_target"):toPlayer()
    if (not self:isFriend(target)) then
        table.insert(getcards,choices[1]:getEffectiveId())
    elseif self:isFriend(target) and self.player:objectName() ~= target:objectName() then
        table.insert(getcards,choices[1]:getEffectiveId())
        table.insert(getcards,choices[2]:getEffectiveId())
    elseif self.player:objectName() == target:objectName() then
        for _,card in ipairs(choices) do
            table.insert(getcards,card:getEffectiveId())
        end
    end
    local card_str = "#nyarz_spyuqi:"..table.concat(getcards, "+")..":"
    return card_str
end

sgs.ai_skill_playerchosen.nyarz_spyuqi_invoke = function(self, targets)
    local min = 999
    for _,p in sgs.qlist(targets) do
        if self:isFriend(p) and p:getHandcardNum() < min then
            min = p:getHandcardNum()
        end
    end
    for _,p in sgs.qlist(targets) do
        if self:isFriend(p) and p:getHandcardNum() == min then
            return p
        end
    end
    return self.player
end

--娴静

sgs.ai_skill_invoke.nyarz_spxianjin = true

sgs.ai_playerchosen_intention.nyarz_spxianjin = function(self, from, to)
    sgs.updateIntention(from, to, -40)
end

--善身
sgs.ai_skill_invoke.nyarz_spshanshen = true

sgs.ai_playerchosen_intention.nyarz_spshanshen = function(self, from, to)
    sgs.updateIntention(from, to, -40)
end