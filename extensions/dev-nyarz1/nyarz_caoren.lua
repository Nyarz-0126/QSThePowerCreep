-- 曹仁
nyarz_caoren = sgs.General(extension, "nyarz_caoren", "wei", 4, true, false, false)

nyarz_jushouX = sgs.CreateTriggerSkill{
	name = "nyarz_jushouX",
	events = {sgs.CardResponded,sgs.CardUsed},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_PLAY
		or sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_UNKNOWN then
			return false
		end
		
		local card
		local who
		if event == sgs.CardUsed then
			local use = data:toCardUse()
			card = use.card
			who = use.who
		else
			local response = data:toCardResponse()
			card = response.m_card
			who = response.m_who
		end
        if (not card) or (not who) or card:getTypeId() == sgs.Card_TypeSkill or card:isVirtualCard() then
        	return false
        end

		local count = 0
 		for _,p in sgs.qlist(room:getOtherPlayers(player)) do
 			if p:inMyAttackRange(player) then
				count = count + 1
			end
		end
 		local prompt = string.format("draw:%s::%s:",card:objectName(),count)
		if player:getHandcardNum() < who:getHandcardNum() and room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
			room:broadcastSkillInvoke(self:objectName())
			room:moveCardsToEndOfDrawpile(player, card:getSubcards(), self:objectName(), true)

			local log = sgs.LogMessage()
			log.type = "$PutCardEnd2"
			log.from = player
			log.card_str = table.concat(sgs.QList2Table(card:getSubcards()), "+")
			room:sendLog(log)
			room:drawCards(player, count, self:objectName())
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_jiewei = sgs.CreateTriggerSkill{
	name = "nyarz_jiewei",
	events = {sgs.TargetConfirmed},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		local use = data:toCardUse()
		if not (use.card:isNDTrick() or use.card:isKindOf("Slash")) then return false end

		local targets = sgs.SPlayerList()
		for _,p in sgs.qlist(use.to) do
			if p:getHandcardNum() < player:getHandcardNum() then
				targets:append(p)
			end
		end
		if targets:isEmpty() then return false end

		local target = room:askForPlayerChosen(player, targets, self:objectName(), "@nyarz_jiewei:"..use.card:objectName(), true, true)
		if target then
			local num = math.min(5, player:getHandcardNum() - target:getHandcardNum())
			room:broadcastSkillInvoke(self:objectName())
			room:addPlayerMark(player, "nyarz_jiewei-Clear", 1)
			room:drawCards(target, num, self:objectName(), false)
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:getMark("nyarz_jiewei-Clear") < 1 and not target:isKongcheng()
	end,
}

nyarz_caoren:addSkill(nyarz_jushouX)
nyarz_caoren:addSkill(nyarz_jiewei)

sgs.LoadTranslationTable{
	["nyarz_caoren"] = "群阴·曹仁",
	["&nyarz_caoren"] = "曹仁",
	["#nyarz_caoren"] = "固若金汤",
	["designer:nyarz_caoren"] = "Nyarz",

	["nyarz_jushouX"] = "据守",
	[":nyarz_jushouX"] = "当你为响应而使用或打出牌时，若你手牌少于目标，你可以将此牌置于牌堆底，然后摸X张牌。（X为攻击范围内含有你的角色数且至少为1）",
	["nyarz_jushouX:draw"] = "你可以将【%src】置于牌堆底并摸 %arg 张牌",
	["nyarz_jiewei"] = "解围",
	[":nyarz_jiewei"] = "每回合限一次，一名角色使用【杀】或普通锦囊指定目标后，你可以令此牌的其中一名除你以外的目标从牌堆底摸牌直到其手牌数与你相等（至多摸5张）。",
	["@nyarz_jiewei"] = "你可以令【%src】的其中一名除你以外的目标从牌堆底摸牌直到其手牌数与你相等（至多摸5张）",

	["$nyarz_jushouX1"] = "白马沉河共歃誓，怒涛没城亦不悔！",
	["$nyarz_jushouX2"] = "汉水溢流断归路，守城之志穷且坚！",
	["$nyarz_jushouX3"] = "山水速疾来去易，襄樊镇固永难开！",
	["$nyarz_jiewei1"] = "同袍之谊，断不可弃之！",
	["$nyarz_jiewei2"] = "贼虽势盛，若吾出马，亦可解之。",
	["~nyarz_caoren"] = "吾身可殉，然襄樊之地万不可落于吴蜀之手……",
}
-- AI
--据守

sgs.ai_skill_invoke.nyarz_jushouX = true

--解围

sgs.ai_skill_playerchosen.nyarz_jiewei = function(self, targets)
    local target = nil
    local min = 999
    for _, p in sgs.qlist(targets) do
        if self:isFriend(p) then
            if p:getHandcardNum() < min then
                target = p
                min = p:getHandcardNum()
            end
        end
    end
    return target
end

sgs.ai_playerchosen_intention.nyarz_jiewei = function(self, from, to)
    sgs.updateIntention(from, to, -80)
end
