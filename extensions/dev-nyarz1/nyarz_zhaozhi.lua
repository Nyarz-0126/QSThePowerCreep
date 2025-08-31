nyarz_zhaozhi = sgs.General(extension, "nyarz_zhaozhi", "shu", 3, true, false, false)

nyarz_tongguanVS = sgs.CreateViewAsSkill{
	name = "nyarz_tongguan",
	n = 1,
	response_pattern = "@@nyarz_tongguan",
	expand_pile = "#nyarz_tongguan",
	view_filter = function(self, selected, to_select)
		return #selected < 1 and sgs.Self:getPile("#nyarz_tongguan"):contains(to_select:getId())
	end,
	view_as = function(self, cards)
		if #cards == 0 then return nil end
		local card = nyarz_tongguanCard:clone()
		card:addSubcard(cards[1])
		return card
	end,
	enabled_at_play = function(self, player)
		return false
	end
}

nyarz_tongguanCard = sgs.CreateSkillCard{
	name = "nyarz_tongguan",
	will_throw = false,
	filter = function(self, targets, to_select)
		return #targets < 1 and (not to_select:hasFlag("nyarz_tongguantarget"))
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		room:setPlayerFlag(effect.to, "nyarz_tongguandes")
	end
}

nyarz_tongguan = sgs.CreateTriggerSkill{
	name = "nyarz_tongguan",
	events = {sgs.CardUsed, sgs.CardResponded},
	frequency = sgs.Skill_NotFrequent,
	change_skill = true,
	view_as_skill = nyarz_tongguanVS,
	on_trigger = function(self, event, player, data, room)
		local card 
		if event == sgs.CardUsed then
			card = data:toCardUse().card
		else
			card = data:toCardResponse().m_card
		end
		if (not card) or (not card:isKindOf("BasicCard")) then return false end
		local card_ids
		local target
		if player:getChangeSkillState(self:objectName()) <= 1 then
			if not room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("view")) then return false end
			room:setChangeSkillState(player, self:objectName(), 2)
			card_ids = room:getNCards(4)
			room:returnToTopDrawPile(card_ids)

			local selflog = sgs.LogMessage()
			selflog.type = "$ViewDrawPile"
			selflog.from = player
			selflog.card_str = table.concat(sgs.QList2Table(card_ids), "+")
			room:sendLog(selflog, player)

			local otherlog = sgs.LogMessage()
			otherlog.type = "#ViewDrawPile"
			otherlog.from = player
			otherlog.arg = "4"
			room:sendLog(otherlog, room:getOtherPlayers(player))
		else
			local targets = sgs.SPlayerList()
			for _,p in sgs.qlist(room:getOtherPlayers(player)) do
				if not p:isKongcheng() then
					targets:append(p)
				end
			end
			if targets:length() == 0 then return false end
			target = room:askForPlayerChosen(player, targets, self:objectName(), "@nyarz_tongguan", true, true)
			if not target then return false end
			room:setChangeSkillState(player, self:objectName(), 1)

			card_ids = sgs.IntList()
			for _,card in sgs.qlist(target:getHandcards()) do
				card_ids:append(card:getEffectiveId())
			end

			local selflog = sgs.LogMessage()
			selflog.type = "$ViewAllCards"
			selflog.from = player
			selflog.to:append(target)
			selflog.card_str = table.concat(sgs.QList2Table(card_ids), "+")
			room:sendLog(selflog, player)

			local otherlog = sgs.LogMessage()
			otherlog.type = "#ViewAllCards"
			otherlog.from = player
			otherlog.to:append(target)
			room:sendLog(otherlog, room:getOtherPlayers(player))
		end

		if math.random(1,3) > 1 then room:broadcastSkillInvoke(self:objectName()) end

		if target then
			room:setPlayerFlag(target, "nyarz_tongguantarget")
		end

		local tag = sgs.QVariant()
		tag:setValue(card_ids)
		player:setTag("nyarz_tongguancards", tag)

		local place = room:getCardPlace(card_ids:first())
		room:notifyMoveToPile(player, card_ids, "nyarz_tongguan", place, true)
		local use = room:askForUseCard(player, "@@nyarz_tongguan", "nyarz_tongguanmove")
		room:notifyMoveToPile(player, card_ids, "nyarz_tongguan", place, false)

		if target then
			room:setPlayerFlag(target, "-nyarz_tongguantarget")
		end

		if use then
			local move_id = use:getSubcards():first()
			local des 
			for _,p in sgs.qlist(room:getAlivePlayers()) do
				if p:hasFlag("nyarz_tongguandes") then
					des = p
					room:setPlayerFlag(p, "-nyarz_tongguandes")
					break
				end
			end
			local move_card = sgs.Sanguosha:getCard(move_id)
			local choices = {"hand"}
			if move_card:isKindOf("DelayedTrick") then
				local name = move_card:objectName()
				if des:hasJudgeArea() and (not des:containsTrick(name)) then
					table.insert(choices,"judge")
				end
			elseif move_card:isKindOf("EquipCard") then
				local n = move_card:getRealCard():toEquipCard():location()
				if not des:getEquip(n) and player:canUse(move_card, des, true) then
					table.insert(choices, "equip")
				end
			end
			local choice = room:askForChoice(player, self:objectName(), table.concat(choices, "+"), sgs.QVariant(), nil, "nyarz_tongguanchoice")

			local log = sgs.LogMessage()
			log.type = "$nyarz_tongguanend"
			log.from = player
			log.to:append(des)
			log.arg = self:objectName()..":"..choice
			log.card_str = move_card:toString()
			room:sendLog(log)

			if choice == "hand" then
				room:obtainCard(des, move_card, false)
			elseif choice == "judge" then
				local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PUT, player:objectName(), self:objectName(), "")
				room:moveCardTo(move_card, nil, des, sgs.Player_PlaceDelayedTrick, reason)
			elseif choice == "equip" then
				local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PUT, player:objectName(), self:objectName(), "")
				room:moveCardTo(move_card, nil, des, sgs.Player_PlaceEquip, reason)
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}


nyarz_mengjie = sgs.CreateTriggerSkill{
	name = "nyarz_mengjie",
	events = {sgs.EventPhaseChanging, sgs.Damage, sgs.HpRecover, sgs.CardsMoveOneTime},
	on_trigger = function(self, event, player, data, room)
		if event == sgs.EventPhaseChanging then
			local change = data:toPhaseChange()
			if change.to ~= sgs.Player_NotActive then return false end

			local choices = {}
			local options = {"nyarz_mengjie_wuyong", "nyarz_mengjie_gangying", "nyarz_mengjie_duomou", "nyarz_mengjie_guojue", "nyarz_mengjie_renzhi"}
			for _, mark in ipairs(options) do
				if player:getMark(mark.."-Clear") ~= 0 then
					table.insert(choices, mark)
				end
			end
			for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
				if p:isDead() then return false end

				local choice = room:askForChoice(p, self:objectName(), table.concat(choices, "+"))
				if choice == "nyarz_mengjie_wuyong" then
					local target = room:askForPlayerChosen(p, room:getOtherPlayers(p), "tg_wuyong", "tg_wuyong0", true, true)
					if target then
						room:broadcastSkillInvoke(self:objectName())
						room:sendCompulsoryTriggerLog(p, self:objectName())
						room:doAnimate(1, p:objectName(), target:objectName())
						room:damage(sgs.DamageStruct("mengjie", p, target))
					end
				elseif choice == "nyarz_mengjie_gangying" then
					local targets = sgs.SPlayerList()
					for _, p in sgs.qlist(room:getAlivePlayers()) do
						if p:isWounded() then
							targets:append(p)
						end
					end
					local target = room:askForPlayerChosen(p, targets, "tg_gangying", "tg_gangying0", true, true)
					if target then
						room:broadcastSkillInvoke(self:objectName())
						room:sendCompulsoryTriggerLog(p, self:objectName())
						room:doAnimate(1, p:objectName(), target:objectName())
						room:recover(target, sgs.RecoverStruct(p))
					end
				elseif choice == "nyarz_mengjie_duomou" then
					local recast = room:askForExchange(p, "nyarz_mengjie_duomou", 5, 0, true, "@nyarz_mengjie_duomou", true)
					if recast and (recast:subcardsLength() > 0) then
						local log = sgs.LogMessage()
						log.from = p
						log.type = "$RecastCard"
						log.card_str = table.concat(sgs.QList2Table(recast:getSubcards()), "+")
						room:broadcastSkillInvoke(self:objectName())
						room:sendCompulsoryTriggerLog(p, self:objectName())
						room:sendLog(log)

						local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, p:objectName(), self:objectName(), "")
						room:moveCardTo(recast, nil, nil, sgs.Player_DiscardPile, reason)
						if p:isDead() then return false end
						room:drawCards(p, recast:subcardsLength(), "recast")
					end
				elseif choice == "nyarz_mengjie_guojue" then
					local targets = sgs.SPlayerList()
					for _, p in sgs.qlist(room:getAlivePlayers()) do
						if not p:isKongcheng() then
							targets:append(p)
						end
					end
					local target = room:askForPlayerChosen(p, targets, "nyarz_mengjie_guojue", "nyarz_mengjie_guojue0", true)
					if target then
						local num = math.max(target:getHandcardNum()-5, 2)
						room:broadcastSkillInvoke(self:objectName())
						room:sendCompulsoryTriggerLog(p, self:objectName())
						room:askForDiscard(target, self:objectName(), num, num, false, false)
					end
				elseif choice == "nyarz_mengjie_renzhi" then
					local target = room:askForPlayerChosen(p, room:getAlivePlayers(), "nyarz_mengjie_renzhi", "nyarz_mengjie_renzhi0", true)
					if target then
						room:broadcastSkillInvoke(self:objectName())
						room:sendCompulsoryTriggerLog(p, self:objectName())
						room:doAnimate(1, p:objectName(), target:objectName())
						room:drawCards(target, math.max(5-target:getHandcardNum(), 2), self:objectName())
					end
				end
			end
		elseif event == sgs.Damage then
			player:addMark("nyarz_mengjie_wuyong-Clear")
		elseif event == sgs.HpRecover then
			player:addMark("nyarz_mengjie_gangying-Clear")
		elseif event == sgs.CardsMoveOneTime then
			local move = data:toMoveOneTime()
			if move.reason.m_reason == sgs.CardMoveReason_S_REASON_DRAW then
				if player:getPhase() ~= sgs.Player_Draw
				and move.to_place == sgs.Player_PlaceHand
				and move.to:objectName() == player:objectName() then
					player:addMark("nyarz_mengjie_duomou-Clear")
				end
			elseif move.reason.m_reason == sgs.CardMoveReason_S_REASON_DISMANTLE
			and move.reason.m_playerId == player:objectName()
			and move.reason.m_targetId ~= player:objectName() then
				player:addMark("nyarz_mengjie_guojue-Clear")
			elseif move.reason.m_reason == sgs.CardMoveReason_S_REASON_GIVE
			and move.reason.m_playerId == player:objectName() then
				player:addMark("nyarz_mengjie_renzhi-Clear")
			end
		end

		return false
	end,
	can_trigger = function(self, target)
		return target and target:isAlive() and target:getPhase() ~= sgs.Player_NotActive
	end,
}

nyarz_zhaozhi:addSkill(nyarz_tongguan)
nyarz_zhaozhi:addSkill(nyarz_mengjie)

sgs.LoadTranslationTable{
	["nyarz_zhaozhi"] = "群阴·赵直",
	["&nyarz_zhaozhi"] = "赵直",
	["#nyarz_zhaozhi"] = "仙踪晓梦",
	["designer:nyarz_zhaozhi"] = "Nyarz",

	["nyarz_tongguan"] = "统观",
	[":nyarz_tongguan"] = "转换技，在你使用或打出基本牌后，你可以观看：阳：牌堆顶的四张牌；阴：一名其他角色的手牌，然后你可以将其中一张牌移动至一名角色区域内的合理位置。",
	[":nyarz_tongguan1"] = "转换技，在你使用或打出基本牌后，你可以观看：阳：牌堆顶的四张牌；<font color=\"#01A5AF\"><s>阴：一名其他角色的手牌</s></font>，然后你可以将其中一张牌移动至一名角色区域内的合理位置。",
	[":nyarz_tongguan2"] = "转换技，在你使用或打出基本牌后，你可以观看：<font color=\"#01A5AF\"><s>阳：牌堆顶的四张牌</s></font>；阴：一名其他角色的手牌，然后你可以将其中一张牌移动至一名角色区域内的合理位置。",
	["$nyarz_tongguanend"] = "%from 选择了将 %card 置入 %to 的 %arg 。",
	["nyarz_tongguanchoice"] = "要移动到的区域",
	["nyarz_tongguan:hand"] = "手牌区",
	["nyarz_tongguan:judge"] = "判定区",
	["nyarz_tongguan:equip"] = "装备区",
	["nyarz_tongguanmove"] = "你可以将其中一张牌置入一名角色的合理区域内",
	["@nyarz_tongguan"] = "你可以发动“统观”观看一名其他角色的手牌",
	["nyarz_tongguan:view"] = "你可以发动“统观”观看牌堆顶的4张牌",
	["#nyarz_tongguan"] = "统观",
	["nyarz_mengjie"] = "梦解",
	[":nyarz_mengjie"] = "一名角色的回合结束时，若其本回合符合条件，你执行一项对应效果。"..
	"<br/>武勇-造成伤害，对一名其他角色造成1点伤害"..
	"<br/>刚硬-回复体力，使一名受伤角色回复1点体力"..
	"<br/>多谋-摸牌阶段外摸过牌，你重铸至多五张牌"..
	"<br/>果决-弃置过其他角色牌，令一名角色弃两张牌或将手牌弃至五张"..
	"<br/>仁智-交给过其他角色牌，令一名角色摸两张牌或将手牌摸至五张",
	["nyarz_mengjie_wuyong"] = "武勇",
	[":nyarz_mengjie_wuyong"] = "造成伤害->对一名其他角色造成1点伤害",
	["nyarz_mengjie_gangying"] = "刚硬",
	[":nyarz_mengjie_gangying"] = "回复体力->令一名角色回复1点体力",
	["nyarz_mengjie_duomou"] = "多谋",
	[":nyarz_mengjie_duomou"] = "摸牌阶段外摸过牌，你重铸至多五张牌",
	["nyarz_mengjie_guojue"] = "果决",
	[":nyarz_mengjie_guojue"] = "弃置过其他角色牌，令一名角色弃两张牌或将手牌弃至五张",
	["nyarz_mengjie_renzhi"] = "仁智",
	[":nyarz_mengjie_renzhi"] = "交给过其他角色牌，令一名角色摸两张牌或将手牌摸至五张",
	["@nyarz_mengjie_duomou"] = "多谋：你可以重铸至多五张牌",
	["nyarz_mengjie_guojue0"] = "果决：令一名角色弃两张牌或将手牌弃至五张",
	["nyarz_mengjie_renzhi0"] = "仁智：令一名角色摸两张牌或将手牌摸至五张",

	["$nyarz_tongguan1"] = "常怀敬畏于怪力，不坠清明于乱神。",
	["$nyarz_tongguan2"] = "壮、善、智、明、仁，人虽同而性各异。",
	["$nyarz_mengjie1"] = "角之字，刀于用上，头上有刀，大凶也。",
	["$nyarz_mengjie2"] = "井中生桑，桑字四十下八，君寿恐不过此。",
	["~nyarz_zhaozhi"] = "临渊解梦，何如直挂云帆？",
}
-- AI
--统观

sgs.ai_skill_invoke.nyarz_tongguan = true

sgs.ai_skill_playerchosen.nyarz_tongguan = function(self, targets)
    if #self.enemies > 0 then
        self:sort(self.enemies, "defense")
        for _,p in ipairs(self.enemies) do
            if p:getHandcardNum() > 0 then
                return p
            end
        end
    end
    for _,p in sgs.qlist(targets) do
        if not self:isFriend(p) then return p end
    end
    for _,p in sgs.qlist(targets) do
        return p
    end
    return nil
end

sgs.ai_playerchosen_intention.nyarz_tongguan = function(self, from, to)
	sgs.updateIntention(from, to, 40)
end

sgs.ai_card_intention.nyarz_tongguan = function(self, card, from, tos)
    for _,to in ipairs(tos) do
		sgs.updateIntention(from, to, -60)
	end
end

sgs.ai_skill_use["@@nyarz_tongguan"] = function(self, prompt)
    local card_ids = self.player:getTag("nyarz_tongguancards"):toIntList()
    local cards = {}
    for _,id in sgs.qlist(card_ids) do
        table.insert(cards, sgs.Sanguosha:getCard(id))
    end
    --self:sortByCardNeed(cards)
    self:sortByKeepValue(cards)
    local get = cards[#cards]:getEffectiveId()
    local target = nil
    if math.random(1,3) == 1 then
        self:sort(self.friends, "defense")
        for _,p in ipairs(self.friends) do
            if not p:hasFlag("nyarz_tongguantarget") then
                target = p
                break
            end
        end
    elseif (not self.player:hasFlag("nyarz_tongguantarget")) then
        target = self.player
    end
    if get and target then
        local card_str = string.format("#nyarz_tongguan:%s:->%s", get, target:objectName())
        return card_str
    end
    return "."
end

sgs.ai_skill_choice["#nyarz_tongguan"] = function(self, choices, data)
    choices = choices:split("+")
    for _,p in ipairs(choices) do
        if string.find(p, "equip") then
            return p
        end
    end
    for _,p in ipairs(choices) do
        if string.find(p, "hand") then
            return p
        end
    end
    return choices[math.random(1, #choices)]
end

--梦解
sgs.ai_skill_choice["nyarz_mengjie"] = function(self, choices, data)
    local destlist = sgs.QList2Table(self.room:getAlivePlayers())
	if string.find(choices, "nyarz_mengjie_guojue") then
	    self:sort(destlist, "handcard", true)
	    for _,p in sgs.list(destlist)do
	        if self:isEnemy(p) and p:getHandcardNum() >= 10 then
	            return "nyarz_mengjie_guojue"
	        end
	    end
	end
	if string.find(choices, "nyarz_mengjie_renzhi") then
	    self:sort(destlist, "handcard")
	    for _,p in sgs.list(destlist) do
	        if self:isFriend(p) and p:getHandcardNum() < 2 then
	            return "nyarz_mengjie_renzhi"
	        end
	    end
	end
	if string.find(choices, "nyarz_mengjie_duomou") then
		if self.player:getHandcardNum()> 10 then
		    local cards = sgs.QList2Table(self.player:getHandcards())
		    self:sortByKeepValue(cards, true)
		    for i, card in ipairs(cards) do
		    	local name = card:objectName()
		    	if name == "nullification" or name == "peach" then
		    		break
		    	end
		    	if i == 4 then
					return "nyarz_mengjie_duomou"
		    	end
		    end
		end
	end

	self:sort(destlist, "defense")
    for _,p in sgs.list(destlist) do
    	if self:isFriend(p) and string.find(choices, "nyarz_mengjie_gangying") then
    		return "nyarz_mengjie_gangying"
    	elseif self:isEnemy(p) and string.find(choices, "nyarz_mengjie_wuyong") then
    		return "nyarz_mengjie_wuyong"
    	end
    end
end

sgs.ai_skill_discard.nyarz_mengjie_duomou = function(self, max, min)
    local recasts = {}
    local cards = sgs.QList2Table(self.player:getHandcards())
    self:sortByKeepValue(cards, true)
    for i, card in ipairs(cards) do
    	local name = card:objectName()
    	if i > max or name == "nullification" or name == "peach" then
    		break
    	end
        table.insert(recasts, card:getEffectiveId())
    end
    return recasts
end

sgs.ai_skill_playerchosen.nyarz_mengjie_guojue = function(self, players)
    local destlist = sgs.QList2Table(players) -- 将列表转换为表
    self:sort(destlist, "handcard", true)
    for _,p in sgs.list(destlist)do
        if self:isEnemy(p) and self:doDisCard(p) then
            return p
        end
    end
    return destlist[#destlist]
end

sgs.ai_skill_playerchosen.nyarz_mengjie_renzhi = function(self,players)
    local destlist = sgs.QList2Table(players) -- 将列表转换为表
    self:sort(destlist, "handcard")
    for _,p in sgs.list(destlist)do
        if self:isFriend(p) and self:canDraw(p) then
            return p
        end
    end
    return destlist[#destlist]
end