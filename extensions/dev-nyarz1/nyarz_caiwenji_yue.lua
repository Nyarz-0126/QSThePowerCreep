-- 乐蔡文姬
nyarz_caiwenji_yue = sgs.General(extension, "nyarz_caiwenji_yue", "qun", 3, false, false, false) 

nyarz_shuangjia = sgs.CreateTriggerSkill{
	name = "nyarz_shuangjia",
	events = {sgs.GameStart, sgs.EventPhaseChanging},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		if event == sgs.EventPhaseChanging and data:toPhaseChange().from ~= sgs.Player_NotActive then
			return
		end
		local room = player:getRoom()
		if not player:isAlive() then return false end
		room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)

		if player:getPile("nyarz_hujia"):length() > 0 then
			local dummy = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
			dummy:addSubcards(player:getPile("nyarz_hujia"))
			room:obtainCard(player, dummy, true)
			dummy:deleteLater()
		end

		local suits = {}
		local card_ids = sgs.IntList()
		for _,id in sgs.qlist(room:getDrawPile()) do
			local suit = sgs.Sanguosha:getCard(id):getSuitString()
			if not table.contains(suits, suit) then
				table.insert(suits, suit)
				card_ids:append(id)
			end
		end
		if card_ids:length() > 0 then
			player:addToPile("nyarz_hujia", card_ids)
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_shuangjia_distance = sgs.CreateDistanceSkill{
	name = "#nyarz_shuangjia_distance",
	correct_func = function(self, from, to)
		return to:getPile("nyarz_hujia"):length()
	end,
}

nyarz_shuangjia_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_shuangjia_buff",
	pattern = ".",
	residue_func = function(self, from, card)
		if from:hasSkill("nyarz_shuangjia")
		and from:getHandcardNum() > from:getPile("nyarz_hujia"):length()*2 then
			return nyarz_max_residue
		end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if from:hasSkill("nyarz_shuangjia")
		and from:getHandcardNum() > from:getPile("nyarz_hujia"):length()*2 then
			return nyarz_max_distance
		end
		return 0
	end,
}

nyarz_beifenVS = sgs.CreateViewAsSkill{
	name = "nyarz_beifen",
	expand_pile = "nyarz_hujia",
	n = 1,
	response_pattern = "@@nyarz_beifen",
	view_filter = function(self, selected, to_select)
		return #selected == 0 and sgs.Self:getPile("nyarz_hujia"):contains(to_select:getId())
	end,
	view_as = function(self, cards)
		if #cards == 0 then return nil end
		local card = nyarz_beifenCard:clone()
		card:addSubcard(cards[1])
		return card
	end,
	enabled_at_play = function(self, player)
		return false
	end
}

nyarz_beifenCard = sgs.CreateSkillCard{
	name = "nyarz_beifen",
	will_throw = false,
	filter = function(self, targets, to_select, player) 
		local target = player:property("nyarz_beifen_target"):toString()
		return target == "" or target == to_select:objectName()
	end,
	on_use = function(self, room, source, targets)
		local room = source:getRoom()
		local card_id = self:getSubcards():first()
		local card = sgs.Sanguosha:getCard(card_id)
		room:giveCard(source, targets[1], card, self:objectName(), true)
		room:setCardFlag(card_id, "nyarz_beifen")
		room:setCardTip(card_id, "nyarz_hujia")
		card:setTag("nyarz_beifen", ToData(source))
		card:setTag("nyarz_beifendraw", ToData(targets[1]))
	end
}

nyarz_beifen = sgs.CreateTriggerSkill{
	name = "nyarz_beifen",
	events = {sgs.EventPhaseStart, sgs.Damaged, sgs.CardsMoveOneTime},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_beifenVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.EventPhaseStart then
			if not player:hasSkill(self:objectName()) or player:getPhase() ~= sgs.Player_Play then return false end
			if player:getPile("nyarz_hujia"):length() > 0 then
				room:setPlayerProperty(player, "nyarz_beifen_target", sgs.QVariant(""))
				room:askForUseCard(player, "@@nyarz_beifen", "@nyarz_beifen")
			end
		elseif event == sgs.Damaged then
			for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
				if player:isDead() then return false end
				if p:getPile("nyarz_hujia"):length() > 0 then
					room:setPlayerProperty(p, "nyarz_beifen_target", sgs.QVariant(player:objectName()))
					room:askForUseCard(p, "@@nyarz_beifen", "nyarz_beifengive:"..player:getGeneralName())
				end
			end
		elseif event == sgs.CardsMoveOneTime then
			local move = data:toMoveOneTime()
			if (not move.from) then return false end
			if not move.from_places:contains(sgs.Player_PlaceHand) then return false end
			local cards = {}
			for _,id in sgs.qlist(move.card_ids) do
				local card = sgs.Sanguosha:getCard(id)
				if card:hasFlag("nyarz_beifen") or card:getTag("nyarz_beifendraw"):toPlayer() then
					table.insert(cards, card)
				end
			end
			for _,card in ipairs(cards) do
				local target = card:getTag("nyarz_beifendraw"):toPlayer()
				card:removeTag("nyarz_beifendraw")
				local source = card:getTag("nyarz_beifen"):toPlayer()
				card:removeTag("nyarz_beifen")
				if target and target:isAlive() then
					room:sendCompulsoryTriggerLog(source, "nyarz_beifen", true, true)
					local suits = {}
					table.insert(suits, card:getSuitString())
					local get = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
					for _,id in sgs.qlist(room:getDrawPile()) do
						local cc = sgs.Sanguosha:getCard(id)
						if not table.contains(suits, cc:getSuitString()) then
							table.insert(suits, cc:getSuitString())
							get:addSubcard(cc)
						end
					end
					room:obtainCard(target, get, true)
					get:deleteLater()
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target 
	end,
}


nyarz_caiwenji_yue:addSkill(nyarz_shuangjia)
nyarz_caiwenji_yue:addSkill(nyarz_shuangjia_distance)
nyarz_caiwenji_yue:addSkill(nyarz_shuangjia_buff)
nyarz_caiwenji_yue:addSkill(nyarz_beifen)
nyarz_caiwenji_yue:addSkill(nyarz_beifenVS)
extension:insertRelatedSkills("nyarz_shuangjia", "#nyarz_shuangjia_distance")
extension:insertRelatedSkills("nyarz_shuangjia", "#nyarz_shuangjia_buff")

sgs.LoadTranslationTable{
	["nyarz_caiwenji_yue"] = "群阴·乐蔡文姬",
	["&nyarz_caiwenji_yue"] = "乐蔡文姬",
	["#nyarz_caiwenji_yue"] = "姝丽风华",
	["designer:nyarz_caiwenji_yue"] = "Nyarz",

	["nyarz_shuangjia"] = "霜笳",
	[":nyarz_shuangjia"] = "锁定技，<font color=#008000><b>游戏开始或回合开始时，</b></font>你获得所有武将牌上的“胡笳”，然后从牌堆中将四张不同花色的牌置于你的武将牌上，称为“胡笳”；"..
	"其他角色计算与你的距离+X；若你的手牌数大于2X，你使用牌无距离与次数限制。（X为“胡笳”牌数）。",
	["nyarz_hujia"] = "胡笳",
	["nyarz_beifen"] = "悲愤",
	[":nyarz_beifen"] = "出牌阶段开始时或一名角色受到伤害后，你可以令一名角色/受伤角色获得一张“胡笳”；"..
	"当该角色失去“胡笳”时，其从牌堆中获得三张花色各不相同且与失去的“胡笳”花色不同的牌。",
	["@nyarz_beifen"] = "你可以令一名角色获得一张“胡笳”",
	["nyarz_beifengive"] = "你可以令 %src 获得一张“胡笳”",

	["$nyarz_shuangjia1"] = "暮云深锁归乡路，南不见长安，唯叹笳声肃。",
	["$nyarz_shuangjia2"] = "昔年行兰舟，芦花妆橹，今遗霜泪染胡笳。",
	["$nyarz_beifen1"] = "残雪碎珠玉，望断南归路，不知春在谁家。",
	["$nyarz_beifen2"] = "红萼向边庭，空有慧剑，难斩千缕离愁。",
	["~nyarz_caiwenji_yue"] = "一生坎坷诉霜雪，一曲断肠付笳声。",
}
-- AI
--悲愤

sgs.ai_skill_use["@@nyarz_beifen"] = function(self, prompt)
    local target = nil
    local name = self.player:property("nyarz_beifen_target"):toString()
    if name ~= "" then
        for _,p in sgs.qlist(self.room:getAlivePlayers()) do
            if p:objectName() == name then
                if not self:isFriend(p) then return "." end
                target = p
                break
            end
        end
    end

    if not target then
        self:sort(self.friends, "defense")
        target = self.friends[1]
    end 

    if target then
        local usecard = {}
        local cards = {}
        local card_ids = self.player:getPile("nyarz_hujia")
        for _,id in sgs.qlist(card_ids) do
            local card = sgs.Sanguosha:getCard(id)
            table.insert(cards, card)
        end
        self:sortByCardNeed(cards)
        usecard = cards[#cards]
        return string.format("#nyarz_beifen:%s:->%s", usecard:getEffectiveId(), target:objectName())
    end
    return "."
end

sgs.ai_card_intention.nyarz_beifen = function(self, card, from, tos)
    for _,to in ipairs(tos) do
		sgs.updateIntention(from, to, -80)
	end
end