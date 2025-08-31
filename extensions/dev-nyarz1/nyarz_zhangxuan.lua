-- 张嫙
nyarz_zhangxuan = sgs.General(extension, "nyarz_zhangxuan", "wu", 4, false, false, false)

nyarz_tongliVS = sgs.CreateViewAsSkill{
	name = "nyarz_tongli",
	n = 99,
	response_pattern = "@@nyarz_tongli",
	view_filter = function(self, selected, to_select)
		return to_select:getSuit() == sgs.Self:property("nyarz_tongli_suit"):toInt()
		and sgs.Self:getHandcards():contains(to_select)
		and sgs.Self:property("nyarz_tongli_selected"):toInt() == -1
	end,
	view_as = function(self, cards)
		local selected = sgs.Self:property("nyarz_tongli_selected"):toInt()
		if #cards == 0 and selected < 0 then return nil end
		if #cards > 1 then 
			local card = nyarz_WrapSelectCard:clone()
			for _, c in ipairs(cards) do
				card:addSubcard(c)
			end
			return card
		end

		if selected >= 0 then
			selected = sgs.Sanguosha:getCard(selected)
		else
			selected = cards[1]
		end
		local name = sgs.Self:property("nyarz_tongli_card"):toString()
		local card = sgs.Sanguosha:cloneCard(name, selected:getSuit(), selected:getNumber())
		card:setSkillName("nyarz_tongli")
		card:addSubcard(selected)
		return card
	end,
	enabled_at_play = function(self, player)
		return false 
	end,
}

nyarz_tongli = sgs.CreateTriggerSkill{
	name = "nyarz_tongli",
	events = {sgs.PreCardUsed, sgs.CardFinished},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_tongliVS,
	priority = 10,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.PreCardUsed then
			local use = data:toCardUse()
			if use.card:getSkillName() == "nyarz_tongli" then
				local mark = "&nyarz_tongli+:+"..use.card:getSuitString().."_char-PlayClear"
				if player:getMark("nyarz_tongli_draw-PlayClear") == 0 then
					room:setPlayerMark(player, "nyarz_tongli_draw-PlayClear", 1)
					room:setPlayerMark(player, mark, 1)
				end
				if player:getMark(mark) == 1 then
					room:sendCompulsoryTriggerLog(player, self:objectName())
					room:drawCards(player, 1, self:objectName())
				end
			end
		elseif event == sgs.CardFinished then
			local use = data:toCardUse()
			if use.card:getTypeId() == sgs.Card_TypeSkill
			or use.card:getTypeId() == sgs.Card_TypeEquip
			or use.from:objectName() ~= player:objectName() then
				return false 
			end
			local name = use.card:objectName()
			if name == "dongzhuxianji" then
				-- 降低上限 减少操作时间
				name = "ex_nihilo"
			end
			if name == player:property("nyarz_tongli_card"):toString() then
				return false 
			end

			room:setPlayerMark(player, "nyarz_tongli_limit", 0)
            player:setTag("nyarz_tongli_origin", ToData(use.card))
			local card = sgs.Sanguosha:cloneCard(name, use.card:getSuit(), use.card:getNumber())
			card:setSkillName("nyarz_tongli")
			while card:isAvailable(player) and player:isAlive() and cardsHasSuit(player:getHandcards(), card:getSuit()) do
				room:setPlayerProperty(player, "nyarz_tongli_card", sgs.QVariant(name))
				room:setPlayerProperty(player, "nyarz_tongli_suit", sgs.QVariant(card:getSuit()))
				room:setPlayerProperty(player, "nyarz_tongli_selected", sgs.QVariant(-1))
				room:addPlayerMark(player, "nyarz_tongli_limit")
				local prompt = string.format("nyarz_tongli_use:%s::%s:", card:getSuitString(), name)
				local selected = room:askForUseCardStruct(player, "@@nyarz_tongli", prompt)
				if not selected.card then
					break
				end

				if selected.card:objectName() ~= self:objectName() then
					local num = selected.card:subcardsLength()
					local see = sgs.SPlayerList()
					see:append(player)
					local log = sgs.LogMessage()
					log.type = "$nyarz_tongli_batch"
					log.from = player
					log.arg = self:objectName()
					log.arg2 = num
					log.arg3 = name
					log.card_str = table.concat(sgs.QList2Table(selected.card:getSubcards()), "+")
					room:sendLog(log, player)

					for i, id in sgs.qlist(selected.card:getSubcards()) do
						if not card:isAvailable(player) or player:isDead() then break end
						local owner = room:getCardOwner(id)
						if owner and owner:objectName() == player:objectName() and room:getCardPlace(id) == sgs.Player_PlaceHand then
							room:setPlayerProperty(player, "nyarz_tongli_card", sgs.QVariant(name))
							room:setPlayerProperty(player, "nyarz_tongli_suit", sgs.QVariant(card:getSuit()))
							room:setPlayerProperty(player, "nyarz_tongli_selected", sgs.QVariant(id))
							room:setPlayerMark(player, "&nyarz_tongli", num - i , see)
							local prompt = string.format("nyarz_tongli_use2:%s::%s:", sgs.Sanguosha:getCard(id):objectName(), name)
							if not room:askForUseCard(player, "@@nyarz_tongli", prompt) then
								break
							end
						end
					end
					room:setPlayerMark(player, "&nyarz_tongli", 0)
				end
			end
			card:deleteLater()
			room:setPlayerProperty(player, "nyarz_tongli_card", sgs.QVariant(""))
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill("nyarz_tongli")
	end,
}

nyarz_tongli_distance = sgs.CreateTargetModSkill{
	name = "#nyarz_tongli_distance",
	pattern = "BasicCard,TrickCard",
	residue_func = function(self, from, card)
		if card:getSkillName() == "nyarz_tongli" then return 1000 end
		return 0
	end,
}

nyarz_shezhang = sgs.CreateTriggerSkill{
	name = "nyarz_shezhang",
	events = {sgs.Damaged},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
			if p:isAlive() and p:getMark("nyarz_shezhang-Clear") < 2 then
				local suits = {}
				for _,card in sgs.qlist(p:getHandcards()) do
					if not table.contains(suits, card:getSuitString()) then
						table.insert(suits, card:getSuitString())
					end
				end
				local prompt 
				if #suits >= 4 then
					prompt = "draw"
				else
					prompt = string.format("get:%s:", 4 - #suits)
				end
				if room:askForSkillInvoke(p, self:objectName(), sgs.QVariant(prompt)) then
					room:broadcastSkillInvoke(self:objectName())
					if #suits >= 4 then
						room:addPlayerMark(p, "nyarz_shezhang-Clear")
						room:drawCards(p, 1, self:objectName())
					else
						room:addPlayerMark(p, "nyarz_shezhang-Clear", 4 - #suits)
						local get = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
						for _,id in sgs.qlist(room:getDrawPile()) do
							local card = sgs.Sanguosha:getCard(id)
							if not table.contains(suits, card:getSuitString()) then
								table.insert(suits, card:getSuitString())
								get:addSubcard(card)
								if #suits >= 4 then break end
							end
						end
						room:obtainCard(p, get, self:objectName(), true)
						get:deleteLater()
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target 
	end,
}

nyarz_zhangxuan:addSkill(nyarz_tongli)
nyarz_zhangxuan:addSkill(nyarz_tongli_distance)
nyarz_zhangxuan:addSkill(nyarz_shezhang)
extension:insertRelatedSkills("nyarz_tongli", "#nyarz_tongli_distance")

sgs.LoadTranslationTable{
	["nyarz_zhangxuan"] = "群阴·张嫙",
	["&nyarz_zhangxuan"] = "张嫙",
	["#nyarz_zhangxuan"] = "涟漪夏梦",
	["designer:nyarz_zhangxuan"] = "Nyarz",

	["nyarz_tongli"] = "同礼",
	[":nyarz_tongli"] = "当你使用的牌结算后，你可以将一张相同花色的手牌当作这张牌使用，若花色为本阶段首次同礼的花色则摸一张牌。",
	["nyarz_tongli_use"] = "你可以将一张 【%src】 手牌当作 【%arg】 使用。",
	["nyarz_tongli_use2"] = "你可以将 【%src】 当作 【%arg】 使用。",
	["$nyarz_tongli_batch"] =  "%from 发动“%arg”将 %arg2 张牌当做 %arg3 依次使用 %card",
	["nyarz_shezhang"] = "奢葬",
	[":nyarz_shezhang"] = "任意角色受到伤害后，你可以从牌堆中获得各一张你手牌中缺少花色的牌；若你的手牌已包含全部四种花色，改为摸一张牌。若你因此法获得了两张牌，本回合你不能再发动此技能。",
	["nyarz_shezhang:draw"] = "你可以发动“奢葬”摸一张牌",
	["nyarz_shezhang:get"] = "你可以发动“奢葬”从牌堆获得你手牌中缺少的花色的牌各一张（共 %src 张）",

	["$nyarz_tongli1"] = "君或以妾替胞妹之所在，故以旧礼待我新人。",
	["$nyarz_tongli2"] = "昔日妾曾羡姊妹之仪，今日君待我礼同姊妹。",
	["$nyarz_shezhang1"] = "陛下以金玉饰思我之情，何不与我共长眠之？",
	["$nyarz_shezhang2"] = "九幽泉下黄金墓，黄金墓里断肠人。",
	["~nyarz_zhangxuan"] = "魂归九泉，繁华不再。",
}
-- AI
--同礼

sgs.ai_skill_use["@@nyarz_tongli"] = function(self, prompt)
    if self.player:getMark("nyarz_tongli_limit") > 20 then return "." end
    local suit = self.player:property("nyarz_tongli_suit"):toInt()
    local can = {}
    for _,card in sgs.qlist(self.player:getHandcards()) do
        if card:getSuit() == suit then
            table.insert(can, card)
        end
        if #can >= 5 then break end
    end
    if #can == 0 then return "." end
    self:sortByCardNeed(can)

    local name = self.player:property("nyarz_tongli_card"):toString()
    local origin = self.player:getTag("nyarz_tongli_origin"):toCard()
    for _,c in ipairs(can) do
        if self:getUseValue(c) <= self:getUseValue(origin) then
            local card = sgs.Sanguosha:cloneCard(name, suit, c:getNumber())
            card:setSkillName("nyarz_tongli")
            card:addSubcard(c)
            local use = self:aiUseCard(card)
            if use.card and use.to and use.to:length() > 0 then
                local tos = {}
                for _,p in sgs.qlist(use.to) do
                    table.insert(tos, p:objectName())
                end
                return card:toString().."->"..table.concat(tos,"+")
            end
            card:deleteLater()
        end
    end
    return "."
end

--奢葬

sgs.ai_skill_invoke.nyarz_shezhang = true