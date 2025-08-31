-- 钟会
nyarz_zhonghui = sgs.General(extension, "nyarz_zhonghui", "wei", 4, true, false, false)

nyarz_quanji = sgs.CreateTriggerSkill{
	name = "nyarz_quanji",
	events = {sgs.EventPhaseEnd,sgs.Damaged},
	frequency = sgs.Skill_Frequent,
	on_trigger = function(self, event, player, data, room)
		local num = 1
		if event == sgs.EventPhaseEnd then
			if player:getPhase() ~= sgs.Player_Play then
				return false
			end
		elseif event == sgs.Damaged then
			num = data:toDamage().damage
		end

		for i = 1, num, 1 do
			if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
			room:broadcastSkillInvoke(self:objectName())
			room:drawCards(player, 1, self:objectName())
			local card = room:askForExchange(player, self:objectName(), 1, 1, true, "@nyarz_quanji", false)
			if card then
				player:addToPile("nyarz_quan", card:getSubcards(), true)
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:isAlive() and target:hasSkill(self:objectName())
	end,
}

nyarz_quanji_max = sgs.CreateMaxCardsSkill{
	name = "#nyarz_quanji_max",
	extra_func = function(self, target)
		return target:getPile("nyarz_quan"):length()
	end,
}

nyarz_zili = sgs.CreateTriggerSkill{
	name = "nyarz_zili",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_Wake,
	waked_skills = "nyarz_paiyi",
	on_trigger = function(self, event, player, data, room)
		room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
		room:broadcastSkillInvoke(self:objectName())
		room:setPlayerMark(player, "nyarz_zili", 1)
		room:loseMaxHp(player, 1)
		room:acquireSkill(player, "nyarz_paiyi", true)

		local choices = {"draw"}
		if player:isWounded() then
			table.insert(choices,"recover")
		end
		local choice = room:askForChoice(player, self:objectName(), table.concat(choices,"+"))
		if choice == "draw" then
			room:drawCards(player, 2, self:objectName())
		else
			room:recover(player, sgs.RecoverStruct(player, nil, 1))
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) 
		and target:getPhase() == sgs.Player_Start 
		and (target:getPile("nyarz_quan"):length() >= 3)
		and target:getMark("nyarz_zili") == 0
	end,
}

nyarz_paiyi = sgs.CreateViewAsSkill{
	name = "nyarz_paiyi",
	expand_pile = "nyarz_quan",
	n = 1 ,
	view_filter = function(self, selected, to_select)
		return #selected < 1 and sgs.Self:getPile("nyarz_quan"):contains(to_select:getId())
	end,
	view_as = function(self, cards)
		if #cards == 0 then return nil end
		local cc = nyarz_paiyiCard:clone()
		for _,card in ipairs(cards) do
			cc:addSubcard(card)
		end
		return cc
	end,
	enabled_at_play = function(self, player)
		return not player:hasUsed("#nyarz_paiyi")
	end,
}

nyarz_paiyiCard = sgs.CreateSkillCard{
	name = "nyarz_paiyi",
	will_throw = true,
	filter = function(self, targets, to_select)
		return #targets < 1 
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		local draw = effect.from:getPile("nyarz_quan"):length()
		draw = math.min(draw,7)
		effect.to:drawCards(draw)
		if effect.to:getHandcardNum() > effect.from:getHandcardNum() then
			local damage = sgs.DamageStruct(self, effect.from, effect.to, 1, sgs.DamageStruct_Normal)
			room:damage(damage)
		end
	end,
}

nyarz_zhonghui:addSkill(nyarz_quanji)
nyarz_zhonghui:addSkill(nyarz_quanji_max)
nyarz_zhonghui:addSkill(nyarz_zili)
extension:insertRelatedSkills("nyarz_quanji","#nyarz_quanji_max")
if not sgs.Sanguosha:getSkill("nyarz_paiyi") then skills:append(nyarz_paiyi) end

sgs.LoadTranslationTable{
	["nyarz_zhonghui"] = "群阴·钟会",
	["&nyarz_zhonghui"] = "钟会",
	["#nyarz_zhonghui"] = "桀骜的野心家",
	["designer:nyarz_zhonghui"] = "Nyarz",

	["nyarz_quanji"] = "权计",
	[":nyarz_quanji"] = "出牌阶段结束时或当你受到1点伤害后，你可以摸一张牌并将一张牌置于你的武将牌上，称为“权”。你的手牌上限+X（X为“权”的数量）",
	["nyarz_quan"] = "权",
	["@nyarz_quanji"] = "请将一张牌置于武将牌上",
	["nyarz_zili"] = "自立",
	[":nyarz_zili"] = "觉醒技，准备阶段，若你已受伤且至少拥有3张“权”，你减一点体力上限并获得“排异”，然后你摸两张牌或回复一点体力。",
	["nyarz_zili:draw"] = "摸两张牌",
	["nyarz_zili:recover"] = "回复一点体力",
	["nyarz_paiyi"] = "排异",
	[":nyarz_paiyi"] = "出牌阶段限一次，你可以弃置一张“权”，然后令一名角色摸X张牌（X为你“权”的数量且至多为7)。若其手牌数大于你,你对其造成1点伤害。",

	["$nyarz_quanji1"] = "今日之举，不过权计！",
	["$nyarz_quanji2"] = "韬光养晦，再夺天时！",
	["$nyarz_zili1"] = "我们该，算算旧账！",
	["$nyarz_zili2"] = "我欲问鼎天下，试问谁与争锋？",
	["$nyarz_paiyi1"] = "今天，你可别怪我！",
	["$nyarz_paiyi2"] = "昨日之仇，如芒在背！",
	["~nyarz_zhonghui"] = "是谁？走漏了…风声…",
}