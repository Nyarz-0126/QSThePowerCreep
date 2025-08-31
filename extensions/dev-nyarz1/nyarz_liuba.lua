-- 刘巴
nyarz_liuba = sgs.General(extension, "nyarz_liuba", "shu", 3, true, false, false)

nyarz_liuzhuan = sgs.CreateTriggerSkill{
	name = "nyarz_liuzhuan",
	events = {sgs.CardsMoveOneTime},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if room:getTag("FirstRound"):toBool() then return false end
		if player:getMark("nyarz_liuzhuan_used-Clear") > 0 then return false end
		local move = data:toMoveOneTime()
		if move.to and move.to:objectName() ~= player:objectName()
		and move.to:getPhase() ~= sgs.Player_Draw 
		and move.to_place == sgs.Player_PlaceHand then
			local target = room:findPlayerByObjectName(move.to:objectName())
			local prompt = string.format("draw:%s:", target:getGeneralName())
            player:setTag("nyarz_liuzhuan_target", ToData(target))
			if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
				room:broadcastSkillInvoke(self:objectName())
				room:setPlayerMark(player, "nyarz_liuzhuan_used-Clear", 1)
				room:setPlayerMark(target, "nyarz_liuzhuan-Clear", 1)
				room:setPlayerMark(target, "&nyarz_liuzhuan-Clear", 6)
				room:drawCards(target, 2, self:objectName())
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_liuzhuan_buff = sgs.CreateTriggerSkill{
	name = "#nyarz_liuzhuan_buff",
	events = {sgs.CardsMoveOneTime, sgs.Damage},
	frequency = sgs.Skill_NotFrequent,
	priority = 20,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.Damage then
			room:setPlayerMark(player, "&nyarz_liuzhuan-Clear", 6)
			return
		end

		local move = data:toMoveOneTime()
		if move.reason and move.reason.m_skillName == "nyarz_liuzhuan" then return false end
		if move.to and move.to:objectName() == player:objectName() and move.to_place == sgs.Player_PlaceHand and move.to:getMark("&nyarz_liuzhuan-Clear") > 0 then
			local log = sgs.LogMessage()
			log.type = "$nyarz_liuzhuan_discard"
			log.from = player
			log.arg = "nyarz_liuzhuan"
			log.card_str = table.concat(sgs.QList2Table(move.card_ids), "+")
			room:sendLog(log)
			room:broadcastSkillInvoke("nyarz_liuzhuan")
			room:removePlayerMark(player, "&nyarz_liuzhuan-Clear", 1)

			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PUT, move.to:objectName(), "nyarz_liuzhuan", "")
			local move = sgs.CardsMoveStruct(move.card_ids, nil, sgs.Player_DiscardPile, reason)
			room:moveCardsAtomic(move, true)
		end
	end,
	can_trigger = function(self, target)
		return target and target:getMark("nyarz_liuzhuan-Clear") == 1
	end,
}

nyarz_zhubi = sgs.CreateTriggerSkill{
	name = "nyarz_zhubi",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
			if p:isDead() then return false end

			local card = room:askForExchange(p, self:objectName(), 1, 1, true, "@@nyarz_zhubi", true)
			if card then
				card = sgs.Sanguosha:getCard(card:getSubcards():at(0))
				local log = sgs.LogMessage()
				log.type = "$nyarz_zhubi_recast"
				log.from = p
				log.arg = self:objectName()
				log.card_str = card:getId()
				room:sendLog(log)
				room:broadcastSkillInvoke(self:objectName())
				local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, p:objectName(), self:objectName(), "")
				room:moveCardTo(card, nil, nil, sgs.Player_DiscardPile, reason)
				room:drawCards(p, 1, "recast")

				if card:isBlack() then
					room:drawCards(p, 1, self:objectName())
				elseif card:isRed() and room:askForSkillInvoke(p, self:objectName(), sgs.QVariant("put"), false) then
					room:broadcastSkillInvoke(self:objectName())

					for _, id in sgs.qlist(room:getDrawPile()) do
						local c = sgs.Sanguosha:getCard(id)
						if c:objectName() == "ex_nihilo" or c:objectName() == "dongzhuxianji" then
							local llog = sgs.LogMessage()
							llog.type = "$nyarz_zhubi_put"
							llog.from = p
							llog.arg = self:objectName()
							llog.card_str = id
							room:sendLog(llog)
							local card_ids = sgs.IntList()
							card_ids:append(id)
							room:returnToTopDrawPile(card_ids)
							return
						end
					end
					for _, id in sgs.qlist(room:getDiscardPile()) do
						local c = sgs.Sanguosha:getCard(id)
						if c:objectName() == "ex_nihilo" or c:objectName() == "dongzhuxianji" then
							local llog = sgs.LogMessage()
							llog.type = "$nyarz_zhubi_put"
							llog.from = p
							llog.arg = self:objectName()
							llog.card_str = id
							room:sendLog(llog)
							local card_ids = sgs.IntList()
							card_ids:append(id)
							room:returnToTopDrawPile(card_ids)
							return
						end
					end
				end
			end
		end		
	end,
	can_trigger = function(self, target)
		return target ~= nil and target:getPhase() == sgs.Player_Start
	end,
}

nyarz_liuba:addSkill(nyarz_liuzhuan)
nyarz_liuba:addSkill(nyarz_liuzhuan_buff)
nyarz_liuba:addSkill(nyarz_zhubi)
extension:insertRelatedSkills("nyarz_liuzhuan", "#nyarz_liuzhuan_buff")

sgs.LoadTranslationTable{
	["nyarz_liuba"] = "群阴·刘巴",
	["&nyarz_liuba"] = "刘巴",
	["#nyarz_liuba"] = "清觞月澜",
	["designer:nyarz_liuba"] = "Nyarz",

	["nyarz_liuzhuan"] = "流转",
	[":nyarz_liuzhuan"] = "每回合限一次，一名其他角色于其摸牌阶段外获得牌时，你可以令其摸2张牌。然后本回合内当其获得牌时，将获得的牌置入弃牌堆。",
	[":nyarz_liuzhuan"] = "每回合限一次，当一名其他角色在其摸牌阶段外获得牌时，你可以令其摸两张牌。该角色本回合内接下来的六次获得牌时，获得的牌置入弃牌堆；其造成伤害后，重置此计数。",
	["nyarz_liuzhuan:draw"] = "你可以发动“流转”令 %src 摸2张牌",
	["$nyarz_liuzhuan_discard"] = "%from 因 %arg 的效果将 %card 置入了弃牌堆",
	-- 死循环: 流转 失牌摸牌
	["nyarz_zhubi"] = "铸币",
	[":nyarz_zhubi"] = "一名角色的准备阶段，你可以重铸一张牌。若为黑色，你摸一张牌；若为红色，你可以从牌堆或弃牌堆中将一张【无中生有】置于牌堆顶。",
	["@@nyarz_zhubi"] = "你可以发动“铸币”重铸一张牌",
	["nyarz_zhubi:put"] = "你可以发动“铸币”从牌堆或弃牌堆中将一张【无中生有】置于牌堆顶",
	["$nyarz_zhubi_recast"] = "%from 发动 %arg 重铸了 %card",
	["$nyarz_zhubi_put"] = "%from 发动 %arg 将 %card 置于牌堆顶",

	["$nyarz_liuzhuan1"] = "半生车马，轻舟劳顿，随波逐流不知何处归乡。",
	["$nyarz_liuzhuan2"] = "一路坎坷，流转八方，幸苍天怜我使风雨不侵。",
	["$nyarz_zhubi1"] = "安邦定国之谋，下者曰伐，上者曰商。",
	["$nyarz_zhubi2"] = "币同货值，货通有无，赢一钱可贾万物。",
	["~nyarz_liuba"] = "吾主知遇之恩，某来世衔环当报。",
}
-- AI
--流转

sgs.ai_skill_invoke.nyarz_liuzhuan = function(self, data)
  	local target = self.player:getTag("nyarz_liuzhuan_target"):toPlayer()
    if target then
        if self:isEnemy(target) then
            if target:getPhase() == sgs.Player_NotActive and self:isEnemy(self.room:getCurrent()) then return false end
            if target:getPhase() == sgs.Player_Start then return true end
            if target:getPhase() == sgs.Player_Play then
                local names = {"snatch","ex_nihilo","iron_chain","amazing_grace", "dongzhuxianji"}
                for _,card in sgs.qlist(target:getHandcards()) do
                    if table.contains(names, card:objectName()) then return true end
                end
                for _,skill in sgs.qlist(target:getVisibleSkillList()) do
                    if not skill:isAttachedLordSkill() then
                        local translation = sgs.Sanguosha:translate(":"..skill:objectName())
                        if string.find(translation, "摸") then
                            return true
                        end
                    end
                end
            end
        end
        if self:isFriend(target) then
            if target:getPhase() == sgs.Player_Start then return false end
            if target:getPhase() == sgs.Player_Play then
                local names = {"snatch","ex_nihilo","iron_chain","amazing_grace", "dongzhuxianji"}
                for _,card in sgs.qlist(target:getHandcards()) do
                    if table.contains(names, card:objectName()) then return false end
                end
            end
            for _,skill in sgs.qlist(target:getVisibleSkillList()) do
                if not skill:isAttachedLordSkill() then
                    local translation = sgs.Sanguosha:translate(":"..skill:objectName())
                    if string.find(translation, "摸") then
                        return false
                    end
                end
            end
            return true
        end
    end
    return false 
end

--铸币

sgs.ai_skill_invoke.nyarz_zhubi = function(self, data)
    local target
    for _,player in sgs.qlist(self.room:getAlivePlayers()) do
        if player:getPhase() == sgs.Player_Start then
            target = player
            break
        end
    end
    if target and self:isEnemy(target) then
        if target:getJudgingArea():isEmpty() then 
            return false
        else
            local cards = sgs.QList2Table(target:getJudgingArea())
            if cards[#cards]:objectName() == "supply_shortage" then
                return true
            end
            return false 
        end
    end
    if target and self:isFriend(target) then
        if target:getJudgingArea():isEmpty() then 
            return true
        else
            local cards = sgs.QList2Table(target:getJudgingArea())
            if cards[#cards]:objectName() == "supply_shortage" then
                return false
            end
            return true
        end
    end
    return false
end

sgs.ai_skill_discard.nyarz_zhubi = function(self,max,min)
    local cards = sgs.QList2Table(self.player:getCards("h"))
    self:sortByKeepValue(cards)
    local dis = {}
    if #cards == 0 then return dis end
    if (cards[1]:objectName() == "peach" or cards[1]:objectName() == "analeptic") and self.player:isWounded() then return dis end
    table.insert(dis, cards[1]:getEffectiveId())
    return dis
end