
nyarz_lvbu_god = sgs.General(extension, "nyarz_lvbu_god", "god", 5, true, false, false)

nyarz_wumou_god = sgs.CreateTriggerSkill{
	name = "nyarz_wumou_god",
	events = {sgs.CardFinished},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local use = data:toCardUse()
		if (not use.card) or (not use.card:isNDTrick()) then return false end
		if player:isDead() then return false end
		local choices = "damaged"
		if player:getMark("&nyarz_baonu_god") > 0 then
			choices = "damaged+dismark"
		end
		room:sendCompulsoryTriggerLog(player, self:objectName(), true)
		local choice = room:askForChoice(player, self:objectName(), choices, data)
		if choice == "dismark" then
			room:broadcastSkillInvoke(self:objectName())
			room:removePlayerMark(player, "&nyarz_baonu_god", 1)
		else
			room:getThread():delay()
			room:damage(sgs.DamageStruct(self:objectName(), nil, player, 1, sgs.DamageStruct_Normal))
			if player:isAlive() then
				local tos = sgs.SPlayerList()
				local slash = sgs.Sanguosha:cloneCard("slash")
				slash:setSkillName("_nyarz_wumou_god")
				for _,to in sgs.qlist(use.to) do
					if to:objectName() ~= player:objectName()
					and (not player:isProhibited(to, slash)) then
						tos:append(to)
					end
				end
				if not tos:isEmpty() then
					room:useCard(sgs.CardUseStruct(slash, player, tos))
				else
					slash:deleteLater()
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_wuqian_god = sgs.CreateZeroCardViewAsSkill
{
	name = "nyarz_wuqian_god",
	tiansuan_type = "slash,fire_slash,thunder_slash,duel",
	view_as = function(self)
		local pattern = sgs.Self:getTag("nyarz_wuqian_god"):toString()
		local card = nyarz_wuqian_godCard:clone()
		card:setUserString(pattern)
		return card
	end,
	enabled_at_play = function(self, player)
		return player:usedTimes("#nyarz_wuqian_god") < 2
	end,
}

nyarz_wuqian_godCard = sgs.CreateSkillCard
{
	name = "nyarz_wuqian_god",
	will_throw = false,
	filter = function(self, targets, to_select)
		local pattern = self:getUserString() or "slash"

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_wuqian_god")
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
		local pattern = self:getUserString() or "slash"

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_wuqian_god")
		card:deleteLater()

		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		if card and card:canRecast() and #targets == 0 then
			return false
		end
		return card and card:targetsFeasible(qtargets, sgs.Self) --and card:isAvailable(sgs.Self)
	end,
	on_validate = function(self, card_use)
		local player = card_use.from
		local room = player:getRoom()

		local log = sgs.LogMessage()
		log.type = "#InvokeSkill"
		log.from = player
		log.arg =  self:objectName()
		room:sendLog(log)

		room:damage(sgs.DamageStruct(self:objectName(), nil, player, 1, sgs.DamageStruct_Normal))

		local pattern = self:getUserString() or "slash"

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("_nyarz_wuqian_god")
		room:setCardFlag(card, "RemoveFromHistory")
		return card
	end,
}

nyarz_wuqian_god_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_wuqian_god_buff",
	residue_func = function(self, from, card)
		if card:getSkillName() == "nyarz_wuqian_god" then return 1000 end
		return 0
	end,
}

nyarz_shenfen_godVS = sgs.CreateZeroCardViewAsSkill
{
	name = "nyarz_shenfen_god",
	response_pattern = "@@nyarz_shenfen_god",
	view_as = function(self)
		return nyarz_shenfen_godCard:clone()
	end,
	enabled_at_play = function(self, player)
		return (not player:hasUsed("#nyarz_shenfen_god")) and player:getMark("&nyarz_baonu_god") >= 6
	end,
}

nyarz_shenfen_godCard = sgs.CreateSkillCard
{
	name = "nyarz_shenfen_god",
	target_fixed = true,
	on_use = function(self, room, source, targets)
		local room = source:getRoom()
		local player = source
		room:removePlayerMark(player, "&nyarz_baonu_god", 6)

		local flag = "nyarz_shenfen_god_"..player:objectName()
		if player:isDead() then flag = "nyarz_shenfen_god_dead_"..player:objectName() end

		local nextp = player:getNextAlive()
		while(true) do
			if nextp:objectName() == player:objectName() then break end
			if nextp:hasFlag(flag) then break end
			room:setPlayerFlag(nextp, flag)
			room:damage(sgs.DamageStruct(self:objectName(), player, nextp, 1, sgs.DamageStruct_Normal))
			nextp = nextp:getNextAlive()
		end
		for _,p in sgs.qlist(room:getAlivePlayers()) do
			room:setPlayerFlag(p, "-"..flag)
		end

		nextp = player:getNextAlive()
		while(true) do
			if nextp:objectName() == player:objectName() then break end
			if nextp:hasFlag(flag) then break end
			room:setPlayerFlag(nextp, flag)
			nextp:throwAllEquips()
			nextp = nextp:getNextAlive()
		end
		for _,p in sgs.qlist(room:getAlivePlayers()) do
			room:setPlayerFlag(p, "-"..flag)
		end

		nextp = player:getNextAlive()
		while(true) do
			if nextp:objectName() == player:objectName() then break end
			if nextp:hasFlag(flag) then break end
			room:setPlayerFlag(nextp, flag)
			room:askForDiscard(nextp, self:objectName(), 4, 4, false, false)
			nextp = nextp:getNextAlive()
		end
		for _,p in sgs.qlist(room:getAlivePlayers()) do
			room:setPlayerFlag(p, "-"..flag)
		end

		if player:isAlive() then
			player:turnOver()
		end
	end
}

nyarz_shenfen_god = sgs.CreateTriggerSkill{
	name = "nyarz_shenfen_god",
	events = {sgs.Death},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_shenfen_godVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local death = data:toDeath()
		if death.who:objectName() == player:objectName() then
			room:askForUseCard(player, "@@nyarz_shenfen_god", "@nyarz_shenfen_god")
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_kuangbao_god = sgs.CreateTriggerSkill{
	name = "nyarz_kuangbao_god",
	events = {sgs.Damage,sgs.Damaged,sgs.MarkChanged},
	frequency = sgs.Skill_Compulsory,
	waked_skills = "nyarz_wushuang_god,nyarz_shenji_god,nyarz_shenwei_god",
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.Damage or event == sgs.Damaged then
			if player:isDead() then return false end
			local num = data:toDamage().damage
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			room:addPlayerMark(player, "&nyarz_baonu_god", num)
			room:getThread():delay()
		end
		if event == sgs.MarkChanged then
			local has = {}
			local hast = {}
			if player:getMark("&nyarz_baonu_god") < 3 then
				hast = {"nyarz_wushuang_god","nyarz_shenji_god","nyarz_shenwei_god"}
			elseif player:getMark("&nyarz_baonu_god") >= 3 and player:getMark("&nyarz_baonu_god") < 6 then
				has = {"nyarz_wushuang_god"}
				hast = {"nyarz_shenji_god","nyarz_shenwei_god"}
			elseif player:getMark("&nyarz_baonu_god") >= 6 and player:getMark("&nyarz_baonu_god") < 9 then
				has = {"nyarz_wushuang_god","nyarz_shenji_god"}
				hast = {"nyarz_shenwei_god"}
			else
				has = {"nyarz_wushuang_god","nyarz_shenji_god","nyarz_shenwei_god"}
			end
			for _,skill in ipairs(has) do
				if (not player:hasSkill(skill)) then
					room:acquireSkill(player, skill, true)
				end
			end
			for _,skill in ipairs(hast) do
				if (player:hasSkill(skill)) then
					room:detachSkillFromPlayer(player, skill)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_wushuang_god = sgs.CreateTriggerSkill{
	name = "nyarz_wushuang_god",
	events = {sgs.DamageCaused,sgs.TargetConfirmed},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.DamageCaused then
			local damage = data:toDamage()
			if damage.card and damage.card:hasFlag("nyarz_wushuang_god_"..damage.to:objectName()) then
				local log = CreateDamageLog(damage, 1, "nyarz_wushuang_god", true)
				room:sendLog(log)
				damage.damage = damage.damage + 1
				data:setValue(damage)
			end
		end
		if event == sgs.TargetConfirmed then
			local use = data:toCardUse()
			if use.card:isKindOf("Slash") or use.card:objectName() == "duel" then else return false end
			local choices = string.format("no=%s+up=%s", use.card:objectName(),use.card:objectName())
			if use.from:objectName() == player:objectName() then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				room:getThread():delay()
				local no_respond_list = use.no_respond_list

				for _,to in sgs.qlist(use.to) do
					local choice = room:askForChoice(to, self:objectName(), choices, data)
					if string.find(choice, "no") then
						table.insert(no_respond_list, to:objectName())
					else
						room:setCardFlag(use.card, "nyarz_wushuang_god_"..to:objectName())
					end
				end

				use.no_respond_list = no_respond_list
				data:setValue(use)
			elseif use.from:objectName() ~= player:objectName() and use.to:contains(player) and use.card:objectName() == "duel" then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				room:getThread():delay()
				local no_respond_list = use.no_respond_list

				local choice = room:askForChoice(use.from, self:objectName(), choices, data)
				if string.find(choice, "no") then
					table.insert(no_respond_list, use.from:objectName())
				else
					room:setCardFlag(use.card, "nyarz_wushuang_god_"..use.from:objectName())
				end

				use.no_respond_list = no_respond_list
				data:setValue(use)
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_shenji_god = sgs.CreateTargetModSkill{
	name = "nyarz_shenji_god",
	pattern = "Slash,Duel",
	distance_limit_func = function(self, from, card)
		if from:hasSkill("nyarz_shenji_god") then return 1000 end
		return 0
	end,
	extra_target_func = function(self, from, card)
		if from:hasSkill("nyarz_shenji_god") then return 2 end
		return 0
	end,
}

nyarz_shenji_god_audio = sgs.CreateTriggerSkill{
	name = "#nyarz_shenji_god_audio",
	events = {sgs.CardUsed},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local use = data:toCardUse()
		if use.card:isKindOf("Slash") or use.card:objectName() == "duel" then
			if player:hasSkill("nyarz_shenji_god") and use.to:length() > 1 then
				room:broadcastSkillInvoke("nyarz_shenji_god")
				room:getThread():delay()
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}





nyarz_shenwei_god = sgs.CreateTriggerSkill{
	name = "nyarz_shenwei_god",
	events = {sgs.DrawNCards},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local draw = data:toDraw()
		if draw.reason~="draw_phase" then return end

		local room = player:getRoom()
		room:broadcastSkillInvoke(self:objectName()) 
		room:sendCompulsoryTriggerLog(player, self:objectName())

		local num = room:alivePlayerCount()
		local prompt = string.format("@nyarz_shenwei_draw:%s", player:objectName())
		for _, p in sgs.qlist(room:getOtherPlayers(player)) do
			if p:getHandcardNum() > 0 then
				if room:askForCard(p, ".", prompt, sgs.QVariant(), self:objectName()) then
					num = num - 1
				end
			end
		end

		draw.num = draw.num + num
		room:setPlayerMark(player, "nyarz_shenwei_cards", num)
		data:setValue(draw)
	end,
}

nyarz_shenwei_god_max = sgs.CreateMaxCardsSkill{
	name = "#nyarz_shenwei_god_max" ,
	extra_func = function(self, player)
		return player:getMark("nyarz_shenwei_cards")
	end
}

nyarz_lvbu_god:addSkill(nyarz_wumou_god)
nyarz_lvbu_god:addSkill(nyarz_wuqian_god)
nyarz_lvbu_god:addSkill(nyarz_wuqian_god_buff)
nyarz_lvbu_god:addSkill(nyarz_shenfen_god)
nyarz_lvbu_god:addSkill(nyarz_shenfen_godVS)
nyarz_lvbu_god:addSkill(nyarz_kuangbao_god)
extension:insertRelatedSkills("nyarz_wuqian_god", "#nyarz_wuqian_god_buff")
extension:insertRelatedSkills("nyarz_shenji_god", "#nyarz_shenji_god_audio")
extension:insertRelatedSkills("nyarz_shenwei_god", "#nyarz_shenwei_god_max")
if not sgs.Sanguosha:getSkill("nyarz_wushuang_god") then skills:append(nyarz_wushuang_god) end
if not sgs.Sanguosha:getSkill("nyarz_shenji_god") then skills:append(nyarz_shenji_god) end
if not sgs.Sanguosha:getSkill("#nyarz_shenji_god_audio") then skills:append(nyarz_shenji_god_audio) end
if not sgs.Sanguosha:getSkill("nyarz_shenwei_god") then skills:append(nyarz_shenwei_god) end
if not sgs.Sanguosha:getSkill("#nyarz_shenwei_god_max") then skills:append(nyarz_shenwei_god_max) end

sgs.LoadTranslationTable{
	["nyarz_lvbu_god"] = "群阴·神吕布",
	["&nyarz_lvbu_god"] = "吕布",
	["#nyarz_lvbu_god"] = "戾火浮屠",
	["designer:nyarz_lvbu_god"] = "Nyarz",

	["nyarz_wumou_god"] = "无谋",
	[":nyarz_wumou_god"] = "锁定技，在你使用的普通锦囊牌结算后，你选择一项：①弃置一枚“暴怒”标记；②受到1点无来源的伤害，然后视为对此牌目标包含的所有其他角色使用了一张【杀】。",
	["nyarz_wumou_god:damaged"] = "受到1点无来源的伤害，然后视为对此牌目标包含的所有其他角色使用了一张【杀】",
	["nyarz_wumou_god:dismark"] = "弃置一枚“暴怒”标记",
	["nyarz_wuqian_god"] = "无前",
	[":nyarz_wuqian_god"] = "出牌阶段限两次，你可以受到1点无来源的伤害，视为你使用了一张【杀】或【决斗】。",
	["nyarz_wuqian_god:slash"] = "杀",
	["nyarz_wuqian_god:fire_slash"] = "火杀",
	["nyarz_wuqian_god:thunder_slash"] = "雷杀",
	["nyarz_wuqian_god:duel"] = "决斗",
	["nyarz_shenfen_god"] = "神愤",
	[":nyarz_shenfen_god"] = "出牌阶段限一次，你可以弃6枚“暴怒”标记，然后对所有其他角色各造成1点伤害，这些角色先各弃置装备区里的所有牌，再弃置四张手牌，最后你翻面。你死亡时，也可以如此做。",
	["@nyarz_shenfen_god"] = "你可以发动“神愤”，令所有其他角色与你共渡黄泉",
	["nyarz_kuangbao_god"] = "狂暴",
	[":nyarz_kuangbao_god"] = "锁定技，你造成或受到伤害后，你获得1枚“暴怒”标记。若“暴怒”标记：不小于3，你视为拥有“无双”；不小于6，你视为拥有“神戟”；不小于9，你视为拥有“神威”。",
	["nyarz_baonu_god"] = "暴怒",
	["nyarz_wushuang_god"] = "无双",
	[":nyarz_wushuang_god"] = "锁定技，你使用【杀】或【决斗】指定目标后，或当你成为【决斗】的目标后，令对方选择一项：①无法响应此牌；②此牌对其造成的伤害+1。",
	["nyarz_wushuang_god:no"] = "不能响应【%src】",
	["nyarz_wushuang_god:up"] = "【%src】对你造成的伤害+1",
	["nyarz_shenji_god"] = "神戟",
	[":nyarz_shenji_god"] = "锁定技，你使用【杀】或【决斗】无距离限制且可以额外指定两个目标。",
	["nyarz_shenwei_god"] = "神威",
	[":nyarz_shenwei_god"] = "锁定技，摸牌阶段，所有玩家选择弃一张手牌或者令你摸牌数量和手牌上限+1。",
	["@nyarz_shenwei_draw"] = "请弃一张手牌，否则 %src 摸牌数量和手牌上限+1。",

	["$nyarz_wumou_god1"] = "暗行鬼域，言惑魍魉，非英雄哉。",
	["$nyarz_wumou_god2"] = "既已以武立身，何须与鼠谋皮！",
	["$nyarz_wuqian_god1"] = "此身独霸天下，试问天下武夫谁可当之。",
	["$nyarz_wuqian_god2"] = "横戟征天，凭此间气力、可斩太上神佛。",
	["$nyarz_shenfen_god1"] = "区区肉胎凡夫，何堪修罗之怒。",
	["$nyarz_shenfen_god2"] = "神魔之怒，上折不周之柱，下涸九幽之泉。",
	["$nyarz_kuangbao_god1"] = "我有滔天之怒，可使四海潮立、八荒陆沉！",
	["$nyarz_kuangbao_god2"] = "吾怒如燎原之火，欲焚九州为炼狱。",
	["$nyarz_wushuang_god1"] = "赤兔踏幽冥，烈戟扫神魔！",
	["$nyarz_wushuang_god2"] = "我本纵横天下，何惧万世轮回。",
	["$nyarz_shenji_god1"] = "断轮回，笑忘川，招旧部，战黄泉！",
	["$nyarz_shenji_god2"] = "化修罗，修战矛，斩三尸，征九天！",
	["$nyarz_shenwei_god1"] = "百战轮回锻神躯，我以修罗张天魔！",
	["$nyarz_shenwei_god2"] = "六道何须论因果，独霸炼狱斩阎罗！",
	["~nyarz_lvbu_god"] = "此去黄泉，当再斩阎罗。",
}
-- AI

sgs.ai_skill_cardask["@nyarz_shenwei_draw"] = function(self, data, pattern, target) 
	if self:isEnemy(self.player, target) then
		-- from sgs.ai_skill_cardask["double-sword-card"]
		local cards = self.player:getHandcards()
		for _,card in sgs.list(cards)do
			if (card:isKindOf("Slash") and self:getCardsNum("Slash")>1)
				or (card:isKindOf("Jink") and self:getCardsNum("Jink")>2)
				or card:isKindOf("Disaster")
				or (card:isKindOf("EquipCard") and not self:hasSkills(sgs.lose_equip_skill))
				or (not self.player:hasSkills("nosjizhi|jizhi") and (card:isKindOf("Collateral") or card:isKindOf("GodSalvation")
				or card:isKindOf("FireAttack") or card:isKindOf("IronChain") or card:isKindOf("AmazingGrace"))) then
				return "$"..card:getEffectiveId()
			end
		end
	end
	return "."
end
