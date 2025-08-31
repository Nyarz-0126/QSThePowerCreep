nyarz_zhangzhi = sgs.General(extension, "nyarz_zhangzhi", "qun", 3, true, false, false)

nyarz_bixin = sgs.CreateZeroCardViewAsSkill
{
	name = "nyarz_bixin",
	view_as = function(self)
		local pattern
		local cc = nyarz_bixinCard:clone()
		if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_PLAY then
			pattern = sgs.Self:getTag("nyarz_bixin"):toCard():objectName()
			cc:setUserString(pattern)
		else
			pattern = sgs.Sanguosha:getCurrentCardUsePattern()
			cc:setUserString(pattern)
		end
		return cc
	end,
	enabled_at_play = function(self, player)
		return (not player:isKongcheng())
	end,
	enabled_at_response = function(self, player, pattern)
		if player:isKongcheng() then return false end
		local basics = {"slash", "jink", "peach", "analeptic", "Jink", "Slash"}
		for _,basic in ipairs(basics) do
			if string.find(pattern, basic) then
				return true
			end
		end
		return false
	end
		
}
nyarz_bixin:setGuhuoDialog("l")

nyarz_bixinCard = sgs.CreateSkillCard
{
	name = "nyarz_bixin",
	will_throw = false,
	filter = function(self, targets, to_select)
		local pattern = self:getUserString()
		if pattern == "normal_slash" then pattern = "slash" end
		if pattern == "Slash" then pattern = "slash" end
		if pattern == "Jink" then pattern = "jink" end
		if pattern == "peach+analeptic" then pattern = "peach" end

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_bixin")
		card:deleteLater()

		if card and card:targetFixed() then
			return false
		end
		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		return card and card:targetFilter(qtargets, to_select, sgs.Self) and not sgs.Self:isProhibited(to_select, card, qtargets)
	end,
	feasible = function(self, targets)
		local pattern = self:getUserString()
		if pattern == "normal_slash" then pattern = "slash" end
		if pattern == "Slash" then pattern = "slash" end
		if pattern == "Jink" then pattern = "jink" end
		if pattern == "peach+analeptic" then pattern = "peach" end

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_bixin")
		card:deleteLater()

		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		if card and card:canRecast() and #targets == 0 then
			return false
		end

		if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_PLAY
		and (not card:isAvailable(sgs.Self)) then return false end

		return card and card:targetsFeasible(qtargets, sgs.Self) --and card:isAvailable(sgs.Self)
	end,
	on_validate = function(self, card_use)
		local player = card_use.from
		local room = player:getRoom()

		local log = sgs.LogMessage()
		log.type = "#InvokeSkill"
		log.from = player
		log.arg = self:objectName()
		room:sendLog(log)

		local types = {"BasicCard","TrickCard","EquipCard"}
		local used = {}
		local n = 0
		for _,ctype in ipairs(types) do
			if player:getMark("nyarz_bixin_"..ctype.."_lun") == 0 then
				n = n + 1 
			else
				table.insert(used, ctype)
			end
		end

		local choices = {}
		for _,card in sgs.qlist(player:getHandcards()) do
			local ctype = types[card:getTypeId()]
			if ctype and (not table.contains(choices, ctype)) then
				table.insert(choices, ctype)
			end
		end
		local choice = room:askForChoice(player, self:objectName(), table.concat(choices, "+"), sgs.QVariant(), table.concat(used, "+"), "nyarz_bixin_prompt")
		room:setPlayerMark(player, "nyarz_bixin_"..choice.."_lun", 1)
		player:drawCards(n, self:objectName())

		local pattern = self:getUserString()
		if pattern == "normal_slash" then pattern = "slash" end

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName(self:objectName())

		for _,cc in sgs.qlist(player:getHandcards()) do
			if cc:isKindOf(choice) then
				card:addSubcard(cc)
			end
		end

		return card
	end,
	on_validate_in_response = function(self, player)
		local room = player:getRoom()

		local log = sgs.LogMessage()
		log.type = "#InvokeSkill"
		log.from = player
		log.arg = self:objectName()
		room:sendLog(log)

		local pattern = self:getUserString()
		if pattern == "normal_slash" then pattern = "slash" end
		if pattern == "Slash" then 
			pattern = room:askForChoice(player, "nyarz_bixin_slash", "slash+fire_slash+thunder_slash+ice_slash")
		end
		if pattern == "Jink" then pattern = "jink" end
		if pattern == "peach+analeptic" then 
			pattern = room:askForChoice(player, "nyarz_bixin_saveself", "peach+analeptic")
		end

		local types = {"BasicCard","TrickCard","EquipCard"}
		local used = {}
		local n = 0
		for _,ctype in ipairs(types) do
			if player:getMark("nyarz_bixin_"..ctype.."_lun") == 0 then
				n = n + 1 
			else
				table.insert(used, ctype)
			end
		end

		local choices = {}
		for _,card in sgs.qlist(player:getHandcards()) do
			local ctype = types[card:getTypeId()]
			if ctype and (not table.contains(choices, ctype)) then
				table.insert(choices, ctype)
			end
		end
		local choice = room:askForChoice(player, self:objectName(), table.concat(choices, "+"), sgs.QVariant(), table.concat(used, "+"), "nyarz_bixin_prompt")
		room:setPlayerMark(player, "nyarz_bixin_"..choice.."_lun", 1)
		player:drawCards(n, self:objectName())

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName(self:objectName())

		for _,cc in sgs.qlist(player:getHandcards()) do
			if cc:isKindOf(choice) then
				card:addSubcard(cc)
			end
		end

		return card
	end
}

nyarz_ximo = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_ximo",
	view_as = function(self)
		return nyarz_ximoCard:clone()
	end,
	enabled_at_play = function(self, player)
		return player:getMark("nyarz_ximo-PlayClear") == 0
	end
}

nyarz_ximoCard = sgs.CreateSkillCard{
	name = "nyarz_ximo",
	filter = function(self, targets, to_select)
		return #targets < 1 and not to_select:isNude()
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		local card = room:askForCardChosen(effect.from, effect.to, "he", self:objectName())

		local log = sgs.LogMessage()
		log.from = effect.to
		log.type = "$RecastCard"
		log.card_str = card
		room:sendLog(log)

		local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, effect.from:objectName(), self:objectName(), "")
		local move = sgs.CardsMoveStruct(card, nil, sgs.Player_DiscardPile, reason)
		room:moveCardsAtomic(move, true)

		if effect.to:isAlive() then
			room:drawCards(effect.to, 1, "recast")
		end
		if not sgs.Sanguosha:getCard(card):isBlack() then
			local prompt = string.format("@nyarz_ximo:%s",sgs.Sanguosha:getCard(card):objectName())
			local target = room:askForPlayerChosen(effect.from, room:getAlivePlayers(), self:objectName(), prompt, false, true)
			room:obtainCard(target, card, true)
			if effect.from:isAlive() then
				room:setPlayerMark(effect.from, "nyarz_ximo-PlayClear", 1)
			end
		end
	end
}

nyarz_feibai = sgs.CreateTriggerSkill{
	name = "nyarz_feibai",
	events = {sgs.DamageCaused, sgs.PreHpRecover},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.DamageCaused then
			local damage = data:toDamage()
			if player:hasSkill(self:objectName())
			and damage.card
			and damage.card:getTypeId() ~= sgs.Card_TypeSkill
			and damage.card:getColor() == sgs.Card_Colorless then
				room:sendLog(CreateDamageLog(damage, 1, self:objectName(), true))
				room:broadcastSkillInvoke(self:objectName())
				damage.damage = damage.damage + 1
				data:setValue(damage)
			end
		end
		if event == sgs.PreHpRecover then
			local recover = data:toRecover()
			if recover.who
			and recover.who:hasSkill(self:objectName())
			and recover.card
			and recover.card:getColor() == sgs.Card_Colorless then
				local log = sgs.LogMessage()
				log.type = "$nyarz_feibai_recover"
				log.from = recover.who
				log.to:append(player)
				log.arg = self:objectName()
				log.arg2 = recover.recover
				log.arg3 = recover.recover + 1
				room:sendLog(log)
				room:broadcastSkillInvoke(self:objectName())
				recover.recover = recover.recover + 1
				data:setValue(recover)
			end
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_zhangzhi:addSkill(nyarz_bixin)
nyarz_zhangzhi:addSkill(nyarz_ximo)
nyarz_zhangzhi:addSkill(nyarz_feibai)

sgs.LoadTranslationTable{
	["nyarz_zhangzhi"] = "群阴·张芝",
	["&nyarz_zhangzhi"] = "张芝",
	["#nyarz_zhangzhi"] = "墨书清流",
	["designer:nyarz_zhangzhi"] = "Nyarz",

	["nyarz_bixin"] = "笔心",
	["nyarz_bixin_prompt"] = "请选择要转化的类型，灰色部分为本轮已转化过的类型",
	[":nyarz_bixin"] = "你可以将手牌中一种类型的全部牌当作任意基本牌使用或打出。若如此做，你先摸X张牌（X为本轮未以此法转换过类型数）。",
	["nyarz_bixin_slash"] = "笔心",
	["nyarz_bixin_saveself"] = "笔心",
	["nyarz_ximo"] = "洗墨",
	[":nyarz_ximo"] = "出牌阶段，你可以重铸一名角色的一张牌。若不为黑色，你将此牌交给任意一名角色，然后此技能于本阶段内失效。",
	["@nyarz_ximo"] = "请将此【%src】交给一名角色",
	["nyarz_feibai"] = "飞白",
	[":nyarz_feibai"] = "锁定技，你使用无色牌造成的伤害和回复+1。",
	["$nyarz_feibai_recover"] = "%from 对 %to 的回复量因 %arg 由 %arg2 点增加到了 %arg3 点",

	["$nyarz_bixin1"] = "论年鬓已斑，落笔心犹壮！",
	["$nyarz_bixin2"] = "雄文念当序，举笔心先扬。",
	["$nyarz_ximo1"] = "池水尽墨,布帛余残。",
	["$nyarz_ximo2"] = "笔耕不辍，以待功成。",
	["$nyarz_ximo3"] = "苦练数十寒暑，皆为此时风采。",
	["$nyarz_feibai1"] = "习前人之法，因而变之，以成今草。",
	["$nyarz_feibai2"] = "若清涧长源，流而无限。",
	["~nyarz_zhangzhi"] = "墨有干涸之时，人有寿尽之日。",
}