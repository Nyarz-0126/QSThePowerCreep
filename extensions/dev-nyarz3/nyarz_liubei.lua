nyarz_liubei = sgs.General(extension, "nyarz_liubei$", "shu", 4, true, false, false)

nyarz_rende = sgs.CreateViewAsSkill
{
	name = "nyarz_rende",
	n = 999,
	view_filter = function(self, selected, to_select)
		return true
	end,
	view_as = function(self, cards)
		if #cards >= 2 then
			local card = nyarz_rendeCard:clone()
			for _,cc in ipairs(cards) do
				card:addSubcard(cc)
			end
			return card
		end
	end,
	enabled_at_play = function(self, player)
		return true
	end,
}

nyarz_rendeCard = sgs.CreateSkillCard
{
	name = "nyarz_rende",
	will_throw = false,
	filter = function(self, targets, to_select)
		return #targets < 1 and to_select:objectName() ~= sgs.Self:objectName()
		and to_select:getMark("nyarz_rende_give-PlayClear") == 0
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		room:setPlayerMark(effect.to, "nyarz_rende_give-PlayClear", 1)
		room:addPlayerMark(effect.from, "nyarz_rende_draw-Clear", 1)
		room:addPlayerMark(effect.from, "&nyarz_rende", 1)
		room:giveCard(effect.from, effect.to, self, self:objectName(), false)
		-- room:obtainCard(effect.to, self, false)
	end,
}

nyarz_rende_buff = sgs.CreateTriggerSkill{
	name = "#nyarz_rende_buff",
	events = {sgs.EventPhaseStart,sgs.GameStart,sgs.EventAcquireSkill,sgs.EventLoseSkill},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.EventPhaseStart then
			if player:getPhase() ~= sgs.Player_Finish then return false end
			for _,p in sgs.qlist(room:findPlayersBySkillName("nyarz_rende")) do
				if p:isAlive() and p:getMark("nyarz_rende_draw-Clear") > 0
				and p:getMark("nyarz_rende_used3_lun") < 4 then
					local prompt = string.format("draw:%s:", p:getMark("nyarz_rende_draw-Clear") + 1)
					if room:askForSkillInvoke(p, "nyarz_rende", sgs.QVariant(prompt)) then
						room:broadcastSkillInvoke("nyarz_rende")
						room:addPlayerMark(p, "nyarz_rende_used3_lun", 1)
						room:addPlayerMark(p, "nyarz_rende_used4-Clear", 1)
						p:drawCards(p:getMark("nyarz_rende_draw-Clear") + 1, "nyarz_rende")
					end
				end
			end
			if player:hasSkill("nyarz_rende") and player:getMark("nyarz_rende_used4-Clear") == 0
			and player:isAlive() then
				room:sendCompulsoryTriggerLog(player, "nyarz_rende", true, true)
				room:addPlayerMark(player, "&nyarz_rende", 1)
			end
		end
		if event == sgs.GameStart then
			if player:hasSkill("nyarz_rende")  then
				if player:getMark("&nyarz_rende") == 0 then
					room:addPlayerMark(player, "&nyarz_rende", 1)
				end
				if not player:hasSkill("nyarz_rendebasic") then
					room:attachSkillToPlayer(player, "nyarz_rendebasic")
				end
			end
		end
		if event == sgs.EventAcquireSkill then
			if data:toString() == "nyarz_rende" then
				if not player:hasSkill("nyarz_rendebasic") then
					room:attachSkillToPlayer(player, "nyarz_rendebasic")
				end
				if player:getMark("&nyarz_rende") == 0 then
					room:addPlayerMark(player, "&nyarz_rende", 1)
				end
			end
		end
		if event == sgs.EventLoseSkill then
			if data:toString() == "nyarz_rende" then
				room:detachSkillFromPlayer(player, "nyarz_rendebasic")
				room:setPlayerMark(player, "&nyarz_rende", 0)
			end
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_rendebasic = sgs.CreateZeroCardViewAsSkill
{
	name = "nyarz_rendebasic&",
	view_as = function(self)
		local pattern = sgs.Sanguosha:getCurrentCardUsePattern()
		if sgs.Sanguosha:getCurrentCardUseReason()==sgs.CardUseStruct_CARD_USE_REASON_PLAY then
			local card = sgs.Self:getTag("nyarz_rendebasic"):toCard()
			pattern = card:objectName()
		end
		local card = nyarz_rendebasicCard:clone()
		local names = pattern:split("+")
		if #names ~= 1 then pattern = names[1] end
		if pattern == "Slash" then pattern = "slash" end
		if pattern == "Jink" then pattern = "jink" end
		card:setUserString(pattern)
		return card
	end,
	enabled_at_play = function(self, player)
		if player:getMark("&nyarz_rende") == 0 then return false end
		if player:getMark("nyarz_rende_used2_lun") >= 4 then return false end
		if not player:hasSkill("nyarz_rende") then return false end
		return true
	end,
	enabled_at_response = function(self,player,pattern)
		if player:getMark("&nyarz_rende") == 0 then return false end
		if player:getMark("nyarz_rende_used2_lun") >= 4 then return false end
		if not player:hasSkill("nyarz_rende") then return false end
		--if sgs.Sanguosha:getCurrentCardUseReason()~=sgs.CardUseStruct_CARD_USE_REASON_RESPONSE_USE then return false end
		local basics = {"slash", "jink", "peach", "analeptic", "Jink", "Slash"}
		for _,basic in ipairs(basics) do
			if string.find(pattern, basic) then
				return true
			end
		end
		return false
	end
}
nyarz_rendebasic:setGuhuoDialog("l")

nyarz_rendebasicCard = sgs.CreateSkillCard
{
	name = "nyarz_rendebasic",
	will_throw = false,
	filter = function(self, targets, to_select)
		local pattern = self:getUserString()
		if pattern == "normal_slash" then pattern = "slash" end

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_rende")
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
		if pattern=="normal_slash" then pattern = "slash" end

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_rende")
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

		local pattern = self:getUserString()
		if pattern=="normal_slash" then pattern = "slash" end

		room:addPlayerMark(player, "nyarz_rende_draw-Clear", 1)
		room:addPlayerMark(player, "nyarz_rende_used2_lun", 1)
		room:removePlayerMark(player, "&nyarz_rende", 1)

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_rende")
		return card
	end,
	on_validate_in_response = function(self, player)
		local room = player:getRoom()

		local pattern = self:getUserString()
		if pattern=="normal_slash" then pattern = "slash" end

		room:addPlayerMark(player, "nyarz_rende_draw-Clear", 1)
		room:addPlayerMark(player, "nyarz_rende_used2_lun", 1)
		room:removePlayerMark(player, "&nyarz_rende", 1)

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_rende")
		return card
	end
}

nyarz_renwang = sgs.CreateTriggerSkill{
	name = "nyarz_renwang",
	events = {sgs.DamageInflicted},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.DamageInflicted then
			if player:getMark("nyarz_renwang-Clear") > 0 then return false end
			room:setTag("nyarz_renwang", data)
			local damage = data:toDamage()
			local log = sgs.LogMessage()
			log.type = "$nyarz_renwang_damage"
			log.from = player
			log.arg = self:objectName()
			log.arg2 = damage.damage
			room:sendLog(log)
			room:broadcastSkillInvoke(self:objectName())
			room:addPlayerMark(player, "nyarz_renwang-Clear", 1)

			if not damage.from then return true end

			if damage.from:getKingdom() == "shu" then
				local prompt = string.format("draw:%s:", player:getGeneralName())
				if room:askForSkillInvoke(damage.from, self:objectName(), sgs.QVariant(prompt), false) then
					player:drawCards(2, self:objectName())
					return true
				end
			else
				if room:askForSkillInvoke(damage.from, self:objectName(), sgs.QVariant("change"), false) then
					local log2 = sgs.LogMessage()
					log2.type = "$nyarz_renwang_change"
					log2.from = damage.from
					log2.arg = "shu"
					room:sendLog(log2)
					room:setPlayerProperty(damage.from, "kingdom", sgs.QVariant("shu"))
				end
			end
			damage.from:drawCards(1, self:objectName())
			return true
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_liubei_winmusic = sgs.CreateTriggerSkill{
	name = "#nyarz_liubei_winmusic",
	events = {sgs.GameOver},
	frequency = sgs.Skill_NotFrequent,
	global = true,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local winner = data:toString():split("+")
		for audio,target in sgs.qlist(room:getAlivePlayers()) do
			if (table.contains(winner, target:objectName()) or table.contains(winner, target:getRole())) 
			and target:getGeneralName() == "nyarz_liubei" then
				audio = "audio/system/nyarz_liubei-win.ogg"
				sgs.Sanguosha:playAudioEffect(audio)
				room:getThread():delay(500)
			end
		end
	end,
	can_trigger = function(self, target)
		return target 
	end,
}

nyarz_zhangwu = sgs.CreateTriggerSkill{
	name = "nyarz_zhangwu$",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_Limited,
	limit_mark = "@nyarz_zhangwu_mark",
	waked_skills = "nyarz_longnu",
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.EventPhaseStart then
			if player:getPhase() ~= sgs.Player_Start then return false end
			local can = false
			for _,p in sgs.qlist(room:getAllPlayers(true)) do
				if p:getRole() == "loyalist" and p:getKingdom() == "shu" and p:isDead() then
					can = true
					break
				end
			end

			if not can then return false end

			if room:askForSkillInvoke(player, self:objectName(), data) then
				room:broadcastSkillInvoke(self:objectName())
				room:setPlayerMark(player, "@nyarz_zhangwu_mark", 0)
				room:detachSkillFromPlayer(player, "nyarz_rende")
				room:gainMaxHp(player, 2, self:objectName())
				room:recover(player, sgs.RecoverStruct(self:objectName(), player, 2))
				room:acquireSkill(player, "nyarz_longnu")
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasLordSkill(self:objectName())
		and target:getMark("@nyarz_zhangwu_mark") > 0
	end,
}

nyarz_longnu = sgs.CreateViewAsSkill
{
	name = "nyarz_longnu",
	n = 99,
	view_filter = function(self, selected, to_select)
		if sgs.Sanguosha:getCurrentCardUseReason() ~= sgs.CardUseStruct_CARD_USE_REASON_PLAY then
			return to_select:isRed() and #selected < 1
		end
		return #selected < 1 and (to_select:isKindOf("TrickCard") or to_select:isRed())
	end,
	view_as = function(self, cards)
		if #cards == 1 then
			local card = nyarz_longnuCard:clone()
			card:addSubcard(cards[1])
			return card
		end
	end,
	enabled_at_play = function(self, cards)
		return true
	end,
	enabled_at_response = function(self,player,pattern)
		return string.find(pattern, "slash") or pattern == "Slash"
	end
}

nyarz_longnuCard = sgs.CreateSkillCard
{
	name = "nyarz_longnu",
	will_throw = false,
	filter = function(self, targets, to_select, player)
		local rcard = sgs.Sanguosha:getCard(self:getSubcards():at(0))
		if rcard:isBlack() then return false end

		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end
	
		local pattern = "slash"
		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:addSubcards(self:getSubcards())
		card:setSkillName(self:objectName())

		if card:targetFixed() then return false end

		card:deleteLater()
		return card and card:targetFilter(qtargets, to_select, player) and not player:isProhibited(to_select, card, qtargets)
	end,
	feasible = function(self, targets, player)
		local user_string = "slash"
		local use_card = sgs.Sanguosha:cloneCard(user_string, sgs.Card_SuitToBeDecided, -1)
		use_card:addSubcards(self:getSubcards())
		use_card:setSkillName(self:objectName())
		use_card:deleteLater()

		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end

		if #targets == 0 and sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_PLAY then
			local rcard = sgs.Sanguosha:getCard(self:getSubcards():at(0))
			return rcard:isKindOf("TrickCard")
		end
		if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_PLAY then
			if not use_card:isAvailable(player) then return false end
		end
		return use_card and use_card:targetsFeasible(qtargets, player) 
	end,
	on_validate = function(self, cardUse)
		local source = cardUse.from
		local room = source:getRoom()
		local player = source

		if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_PLAY
		and cardUse.to:length() == 0 then
			room:broadcastSkillInvoke(self:objectName())
			local skill_log = sgs.LogMessage()
			skill_log.type = "#InvokeSkill"
			skill_log.from = source
			skill_log.arg = self:objectName()
			room:sendLog(skill_log)

			local log = sgs.LogMessage()
			log.from = source
			log.type = "$RecastCard"
			log.card_str = table.concat(sgs.QList2Table(self:getSubcards()), "+")
			room:sendLog(log)

			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, source:objectName(), self:objectName(), "")
			room:moveCardTo(self, nil, nil, sgs.Player_DiscardPile, reason)

			source:drawCards(self:subcardsLength(), "recast")

			room:addPlayerMark(player, "nyarz_longnu_slash-PlayClear", 1)

			return nil
		end

		local choices = "slash+thunder_slash+fire_slash"
		local pattern = room:askForChoice(player, self:objectName(), choices)

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:addSubcards(self:getSubcards())
		card:setSkillName(self:objectName())

		room:setCardFlag(card, "nyarz_longnu")
		return card
	end,
	on_validate_in_response = function(self, source)
		local room = source:getRoom()
		local player = source

		local choices = "slash+thunder_slash+fire_slash"
		local pattern = room:askForChoice(player, self:objectName(), choices)

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:addSubcards(self:getSubcards())
		card:setSkillName(self:objectName())

		room:setCardFlag(card, "nyarz_longnu")
		return card
	end,
}

nyarz_longnu_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_longnu_buff",
	residue_func = function(self, from, card)
		return from:getMark("nyarz_longnu_slash-PlayClear")
	end,
	distance_limit_func = function(self, from, card)
		if card:getSkillName() == "nyarz_longnu" then return 1000 end
		return 0
	end,
}

nyarz_longnu_buff2 = sgs.CreateTriggerSkill{
	name = "#nyarz_longnu_buff2",
	events = {sgs.CardUsed,sgs.Death,sgs.EventPhaseStart},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.CardUsed then
			local use = data:toCardUse()
			if not use.card:hasFlag("nyarz_longnu") then return false end
			local no_respond_list = use.no_respond_list
			table.insert(no_respond_list, "_ALL_TARGETS")
			use.no_respond_list = no_respond_list
			data:setValue(use)
		end
		if event == sgs.Death then
			local death = data:toDeath()
			if death.damage and death.damage.from and
			death.damage.from:objectName() == player:objectName()
			and player:hasSkill("nyarz_longnu") then
				room:addPlayerMark(player, "nyarz_longnu_failed-Clear", 1)
			end
		end
		if event == sgs.EventPhaseStart then
			if player:getPhase() ~= sgs.Player_Finish then return false end
			if player:getMark("nyarz_longnu_failed-Clear") > 0 then return false end
			if not player:hasSkill("nyarz_longnu") then return false end
			room:addPlayerMark(player, "&nyarz_longnu", 1)
			room:sendCompulsoryTriggerLog(player, "nyarz_longnu", true, true)
			room:loseHp(player, player:getMark("&nyarz_longnu"))
			if player:isAlive() then
				player:drawCards(3*player:getMark("&nyarz_longnu"), "nyarz_longnu")
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_liubei:addSkill(nyarz_rende)
nyarz_liubei:addSkill(nyarz_rende_buff)
nyarz_liubei:addSkill(nyarz_renwang)
nyarz_liubei:addSkill(nyarz_liubei_winmusic)
nyarz_liubei:addSkill(nyarz_zhangwu)
extension:insertRelatedSkills("nyarz_rende", "#nyarz_rende_buff")
extension:insertRelatedSkills("nyarz_longnu","#nyarz_longnu_buff")
extension:insertRelatedSkills("nyarz_longnu","#nyarz_longnu_buff2")
if not sgs.Sanguosha:getSkill("nyarz_rendebasic") then skills:append(nyarz_rendebasic) end
if not sgs.Sanguosha:getSkill("nyarz_longnu") then skills:append(nyarz_longnu) end
if not sgs.Sanguosha:getSkill("#nyarz_longnu_buff") then skills:append(nyarz_longnu_buff) end
if not sgs.Sanguosha:getSkill("#nyarz_longnu_buff2") then skills:append(nyarz_longnu_buff2) end

sgs.LoadTranslationTable{
	["nyarz_liubei"] = "群阴·刘备",
	["&nyarz_liubei"] = "刘备",
	["#nyarz_liubei"] = "龙御天下",
	["designer:nyarz_liubei"] = "Nyarz",

	["nyarz_rende"] = "仁德",
	[":nyarz_rende"] = "这个技能的②③效果一轮各可以发动最多4次。\
	①出牌阶段，你可以将至少2张牌交给一名本阶段内未以此法获得过牌的角色，然后令②本局可用次数+1。\
	②每局游戏限1次，你可以视为使用或打出一张任意的基本牌。\
	③每个回合的结束阶段，若你本回合发动过此技能，你可以摸X+1张牌。（X为此技能本回合发动次数）\
	④③效果未使用的你的结束阶段，令②本局可用次数+1。",
	["nyarz_rende:draw"] = "你可以发动“仁德”摸 %src 张牌",
	["nyarz_rendebasic"] = "仁德",
	[":nyarz_rendebasic"] = "每局游戏限1次，你可以视为使用或打出一张任意的基本牌。",
	["nyarz_renwang"] = "仁望",
	[":nyarz_renwang"] = "锁定技，每回合限一次，你即将受到伤害时，防止此伤害，然后伤害来源摸一张牌。若伤害来源为蜀势力角色，其可以改为令你摸两张牌，否则其可以将势力改为蜀。",
	["nyarz_renwang:change"] = "你可以将势力改为“蜀”",
	["nyarz_renwang:draw"] = "你可以改为令 %src 摸两张牌",
	["$nyarz_renwang_damage"] = "%from 因 %arg 效果防止了即将受到的 %arg2 点伤害",
	["$nyarz_renwang_change"] = "%from 将势力改为 %arg",
	["nyarz_zhangwu"] = "章武",
	[":nyarz_zhangwu"] = "主公技，限定技，准备阶段，若场上存在已死亡的蜀势力忠臣，你可以失去“仁德”，获得“龙怒”，然后加2点体力上限并恢复2点体力。",
	["nyarz_longnu"] = "龙怒",
	[":nyarz_longnu"] = "①你可以将红色牌当作无距离限制且不可响应的【杀】使用或打出。\
	②你可以重铸一张锦囊牌并令你本阶段内使用【杀】次数上限+1。\
	③结束阶段，若你本回合未杀死角色，你失去X点体力并摸3X张牌。（X为此效果触发次数）",

	["$nyarz_rende1"] = "修德累仁，则汉道克昌！",
	["$nyarz_rende2"] = "迈仁树德，焘宇内无疆！",
	["$nyarz_renwang1"] = "以仁待民，民必不使其倾危！",
	["$nyarz_renwang2"] = "折而不挠，终不为人下！",
	["$nyarz_zhangwu1"] = "铸剑章武，昭朕肃烈之志！",
	["$nyarz_zhangwu2"] = "起誓鸣戎，决吾共死之意！",
	["$nyarz_longnu1"] = "神龙降天怒，雷火震仇雠。",
	["$nyarz_longnu2"] = "手足之伤，不共戴天。",
	["~nyarz_liubei"] = "朕躬德薄，望吾儿切勿效之……",
}