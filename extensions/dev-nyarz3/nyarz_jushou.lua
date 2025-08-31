--沮授
nyarz_jushou = sgs.General(extension, "nyarz_jushou", "qun", 3, true, false, false)

nyarz_shibei = sgs.CreateTriggerSkill{
	name = "nyarz_shibei",
	events = {sgs.DamageInflicted,sgs.Damaged},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local damage = data:toDamage()
		if event == sgs.Damaged then
			if player:getMark("nyarz_shibei-Clear") == 0 then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				room:addPlayerMark(player, "nyarz_shibei-Clear", 1)
				if player:isWounded() then
					local n = math.min(damage.damage, player:getLostHp())
					room:recover(player, sgs.RecoverStruct(self:objectName(), player, n))
				end
			elseif player:getMark("nyarz_shibei-Clear") == 1 then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				room:addPlayerMark(player, "nyarz_shibei-Clear", 1)
				room:loseHp(player, 1)
			end
		end
		if event == sgs.DamageInflicted then
			if player:getMark("nyarz_shibei-Clear") <= 1 then return false end
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			room:loseHp(player, damage.damage)
			return true
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
		and target:isAlive()
	end,
}

nyarz_jianyingVS = sgs.CreateViewAsSkill
{
	name = "nyarz_jianying",
	n = 99,
	view_filter = function(self, selected, to_select)
		return #selected < 2
	end,
	view_as = function(self, cards)
		if #cards == 2 then
			local card = nyarz_jianyingCard:clone()
			card:addSubcard(cards[1])
			card:addSubcard(cards[2])
			return card
		end
	end,
	enabled_at_play = function(self, player)
		return true
	end
}

nyarz_jianyingCard = sgs.CreateSkillCard
{
	name = "nyarz_jianying",
	target_fixed = true,
	will_throw = true,
	on_use = function(self, room, source, targets)
		local room = source:getRoom()
		if source:isDead() then return false end
		local choice = room:askForChoice(source, self:objectName(), "number+suit")
		if choice == "number" then
			local n = 0
			for _,id in sgs.qlist(self:getSubcards()) do
				n = n + sgs.Sanguosha:getCard(id):getNumber()
			end
			while(n > 13) do
				n = n - 13
			end
			local ids = sgs.IntList()
			for _,id in sgs.qlist(room:getDrawPile()) do
				if sgs.Sanguosha:getCard(id):getNumber() == n then
					ids:append(id)
				end
				if ids:length() >= 2 then break end
			end
			if ids:length() < 2 then
				for _,id in sgs.qlist(room:getDiscardPile()) do
					if sgs.Sanguosha:getCard(id):getNumber() == n then
						ids:append(id)
					end
					if ids:length() >= 2 then break end
				end
			end
			if ids:isEmpty() then return false end
			room:fillAG(ids,source)
			local get = room:askForAG(source, ids, false, self:objectName())
			room:clearAG(source)
			room:obtainCard(source, get, false)
		else
			local suits = {}
			for _,id in sgs.qlist(self:getSubcards()) do
				table.insert(suits, sgs.Sanguosha:getCard(id):getSuitString())
			end
			local ids = sgs.IntList()
			for _,suit in ipairs(suits) do
				local find = false
				for _,id in sgs.qlist(room:getDrawPile()) do
					if (sgs.Sanguosha:getCard(id):getSuitString() == suit) and (not ids:contains(id)) then
						ids:append(id)
						find = true
						break
					end
				end
				if not find then
					for _,id in sgs.qlist(room:getDiscardPile()) do
						if sgs.Sanguosha:getCard(id):getSuitString() == suit and (not ids:contains(id)) then
							ids:append(id)
							find = true
							break
						end
					end 
				end
			end
			if ids:isEmpty() then return false end
			room:fillAG(ids,source)
			local get = room:askForAG(source, ids, false, self:objectName())
			room:clearAG(source)
			room:obtainCard(source, get, false)
		end
	end
}

nyarz_jianying = sgs.CreateTriggerSkill{
	name = "nyarz_jianying",
	events = {sgs.CardUsed,sgs.CardResponded,sgs.DrawNCards},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_jianyingVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		--若智红利摸牌
		if event == sgs.DrawNCards then
			local draw = data:toDraw()
			if draw.reason ~= self:objectName() then return false end
			if math.random(1, (player:getMaxHp() + 1)) > player:getHp() then
				local find = false
				local n = 0
				for _,id in sgs.qlist(room:getDrawPile()) do
					local card = sgs.Sanguosha:getCard(id)
					local mark = string.format("&nyarz_jianying+%s_char",card:getSuitString())
					if card:getNumber() == player:getMark("nyarz_jianying_number")
					or player:getMark(mark) > 0 then
						find = true
						break
					end
					n = n + 1;
					if n > 3*player:getMaxHp() then break end
				end
				if find then
					local tem1 = room:getNCards(n, false)
					local tem2 = room:getNCards(1, false)
					room:returnToTopDrawPile(tem1)
					room:returnToTopDrawPile(tem2)
				end
			end
		end

		if event == sgs.CardUsed or event == sgs.CardResponded then
			local card
			if event == sgs.CardUsed then
				card = data:toCardUse().card
			else
				card = data:toCardResponse().m_card
			end
			if (not card) or (card:isKindOf("SkillCard")) then return false end
			local last
			for _,mark in ipairs(player:getMarkNames()) do
				if player:getMark(mark) > 0 and (string.find(mark, "&nyarz_jianying")) then
					last = mark
					break
				end
			end
			if (not card:hasSuit()) or (card:getNumber() <= 0) then
				if last then room:setPlayerMark(player, last, 0) end
				room:setPlayerMark(player, "nyarz_jianying_number", 0)
				return false
			end

			local new = string.format("&nyarz_jianying+%s_char",card:getSuitString())
			if not last then
				room:setPlayerMark(player, "nyarz_jianying_number", card:getNumber())
				room:setPlayerMark(player, new, card:getNumber())
				return false
			end

			room:setPlayerMark(player, "nyarz_jianying_number", card:getNumber())
			if (player:getMark(new) > 0) or (player:getMark(last) == card:getNumber()) then
				room:setPlayerMark(player, last, 0)
				room:setPlayerMark(player, new, card:getNumber())
				if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw")) then
					room:broadcastSkillInvoke(self:objectName())
					player:drawCards(1, self:objectName())
				end
			else
				room:setPlayerMark(player, last, 0)
				room:setPlayerMark(player, new, card:getNumber())
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_jianying_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_jianying_buff",
	pattern = ".",
	residue_func = function(self, player, card)
		if not card then return 0 end
		if not player:hasSkill("nyarz_jianying") then return 0 end
		if (not card:hasSuit()) or (card:getNumber() <= 0) then return 0 end

		local new = string.format("&nyarz_jianying+%s_char",card:getSuitString())
		if (player:getMark(new) > 0) then return 1000 end

		local last
		for _,mark in ipairs(player:getMarkNames()) do
			if player:getMark(mark) > 0 and (string.find(mark, "&nyarz_jianying")) then
				last = mark
				break
			end
		end
		if not last then return 0 end
		if player:getMark(last) == card:getNumber() then return 1000 end

		return 0
	end,
	distance_limit_func = function(self, player, card)
		if not card then return 0 end
		if not player:hasSkill("nyarz_jianying") then return 0 end
		if (not card:hasSuit()) or (card:getNumber() <= 0) then return 0 end

		local new = string.format("&nyarz_jianying+%s_char",card:getSuitString())
		if (player:getMark(new) > 0) then return 1000 end

		local last
		for _,mark in ipairs(player:getMarkNames()) do
			if player:getMark(mark) > 0 and (string.find(mark, "&nyarz_jianying")) then
				last = mark
				break
			end
		end
		if not last then return 0 end
		if player:getMark(last) == card:getNumber() then return 1000 end

		return 0
	end,
}

nyarz_jushou:addSkill(nyarz_shibei)
nyarz_jushou:addSkill(nyarz_jianying)
nyarz_jushou:addSkill(nyarz_jianying_buff)
extension:insertRelatedSkills("nyarz_jianying", "#nyarz_jianying_buff")

sgs.LoadTranslationTable{
	["nyarz_jushou"] = "群阴·沮授",
	["&nyarz_jushou"] = "沮授",
	["#nyarz_jushou"] = "策胜珠玑",
	["designer:nyarz_jushou"] = "Nyarz",

	["nyarz_shibei"] = "矢北",
	[":nyarz_shibei"] = "锁定技，你每回合第一次受到伤害后回复等量体力，第二次受到伤害后失去1点体力，第三次及以后受到的伤害视作失去体力。",
	["nyarz_jianying"] = "渐营",
	[":nyarz_jianying"] = "你使用或打出牌时，若此牌与你使用或打出的上一张牌的点数或花色相同，则你可以摸一张牌，且使用此牌无次数和距离限制。\
	出牌阶段，你可以弃置两张牌，然后：\
	①从两张点数与弃置的牌的点数之和对13取余相等的牌中选择一张获得；\
	②从两张花色与弃置的牌的花色分别对应相同的牌中选择一张获得。",
	["nyarz_jianying:draw"] = "你可以发动“渐营”摸一张牌",
	["nyarz_jianying:suit"] = "从两张花色与弃置的牌的花色分别对应相同的牌中选择一张获得",
	["nyarz_jianying:number"] = "从两张点数与弃置的牌的点数之和对13取余相等的牌中选择一张获得",

	["$nyarz_shibei1"] = "只有杀身士，绝无降曹夫。",
	["$nyarz_shibei2"] = "心向袁氏，绝无背离可言。",
	["$nyarz_jianying1"] = "良谋百出，渐定决战胜势。",
	["$nyarz_jianying2"] = "佳策数成，破敌垂手可得。",
	["~nyarz_jushou"] = "授，无愧主公之恩。",
}