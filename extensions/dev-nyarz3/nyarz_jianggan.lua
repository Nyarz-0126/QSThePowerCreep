nyarz_jianggan = sgs.General(extension, "nyarz_jianggan", "wei", 3, true, true, false)

nyarz_daoshu = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_daoshu",
	view_as = function(self)
		return nyarz_daoshuCard:clone()
	end,
	enabled_at_play = function(self, player)
		return true
	end
}

nyarz_daoshuCard = sgs.CreateSkillCard{
	name = "nyarz_daoshu",
	will_throw = false,
	filter = function(self, targets, to_select)
		return #targets < 1 and (to_select:objectName() ~= sgs.Self:objectName())
		and (not to_select:isNude()) and (to_select:getMark("couldnt_nyarz_daoshu_from"..sgs.Self:objectName()) == 0)
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		if (not effect.to:isNude()) then
			local names = effect.to:getMarkNames()
			local mark = nil
			for _,name in ipairs(names) do
				if effect.to:getMark(name) > 0 and name:startsWith("&nyarz_daoshu") then
					mark = name
					break
				end
			end

			local card = room:askForCardChosen(effect.from, effect.to, "he", self:objectName())

			if effect.from:getState() == "robot" then
				if mark and string.find(mark, sgs.Sanguosha:getCard(card):getSuitString()) then
					for _,oc in sgs.qlist(effect.to:getCards("he")) do
						if string.find(mark, oc:getSuitString()) then 
						else
							card = oc:getId()
							break
						end
					end
				end
			end

			room:showCard(effect.to, card)
			local givetos = room:getOtherPlayers(effect.to)
			local prompt = string.format("@@nyarz_daoshu:%s::%s:", sgs.Sanguosha:getCard(card):objectName(),effect.to:getGeneralName())
			local giveto = room:askForPlayerChosen(effect.from, givetos, self:objectName(), prompt, false, false)
			room:obtainCard(giveto, card, true)
			if giveto:objectName() ~= effect.from:objectName() and effect.from:isAlive() then
				effect.from:drawCards(1, self:objectName())
			end

			if effect.from:isDead() or effect.to:isDead() then return false end
			local suit = sgs.Sanguosha:getCard(card):getSuitString()

			if not mark then
				mark = "&nyarz_daoshu+:+"..suit.."_char-PlayClear"
				local only_viewers = sgs.SPlayerList()
				only_viewers:append(effect.from)
				room:setPlayerMark(effect.to, mark, 1, only_viewers)
			else
				if string.find(mark, suit) then
					room:setPlayerMark(effect.to, "couldnt_nyarz_daoshu_from"..effect.from:objectName(), 1)
					room:damage(sgs.DamageStruct(self:objectName(), effect.to, effect.from, 1, sgs.DamageStruct_Normal))
				else
					room:setPlayerMark(effect.to, mark, 0)
					mark = string.sub(mark,1,-11)
					mark = mark.."+"..suit.."_char-PlayClear"
					local only_viewers = sgs.SPlayerList()
					only_viewers:append(effect.from)
					room:setPlayerMark(effect.to, mark, 1, only_viewers)
				end
			end
		end
	end
}

nyarz_weicheng = sgs.CreateTriggerSkill{
	name = "nyarz_weicheng",
	events = {sgs.EventPhaseStart, sgs.Damage, sgs.TargetConfirmed, sgs.EventPhaseChanging, sgs.KingdomChanged},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.KingdomChanged then 
			for _,other in sgs.qlist(room:getOtherPlayers(player)) do
				if other:getMark("nyarz_weicheng") > 0 then
					room:removePlayerMark(other, "nyarz_weicheng", 1)
					room:removePlayerMark(player, "HandcardVisible_"..other:objectName(), 1)
				end
				if other:getKingdom() == player:getKingdom() then
					room:addPlayerMark(player, "HandcardVisible_"..other:objectName(), 1)
					room:addPlayerMark(other, "nyarz_weicheng", 1)
				end
			end
		end
		if event == sgs.EventPhaseChanging then
			local change = data:toPhaseChange()
			if change.from == sgs.Player_NotActive then
				if player:getMark("nyarz_weicheng_change") > 0 then
					room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
					room:setPlayerMark(player, "nyarz_weicheng_change", 0)
					room:setPlayerProperty(player, "kingdom", sgs.QVariant(player:getTag("nyarz_weicheng_oldkingdom"):toString()))

					local log = sgs.LogMessage()
					log.type = "#ChooseKingdom"
					log.from = player
					log.arg = player:getTag("nyarz_weicheng_oldkingdom"):toString()
					room:sendLog(log)
				end
				for _,other in sgs.qlist(room:getOtherPlayers(player)) do
					if other:getKingdom() == player:getKingdom() then
						room:addPlayerMark(player, "HandcardVisible_"..other:objectName().."-Clear", 1)
						room:addPlayerMark(other, "nyarz_weicheng-Clear", 1)
					end
				end
			end
		end
		if event == sgs.EventPhaseStart then
			--[[if player:getPhase() == sgs.RoundStart then
				if player:getMark("nyarz_weicheng_change") > 0 then
					room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
					room:setPlayerMark(player, "nyarz_weicheng_change", 0)
					room:setPlayerProperty(player, "kingdom", sgs.QVariant(player:getTag("nyarz_weicheng_oldkingdom"):toString()))

					local log = sgs.LogMessage()
					log.type = "#ChooseKingdom"
					log.from = player
					log.arg = player:getTag("nyarz_weicheng_oldkingdom"):toString()
					room:sendLog(log)
				end
				for _,other in sgs.qlist(room:getOtherPlayers(player)) do
					if other:getKingdom() == player:getKingdom() then
						room:addPlayerMark(player, "HandcardVisible_"..other:objectName().."-Clear", 1)
						room:addPlayerMark(other, "nyarz_weicheng-Clear", 1)
					end
				end
			end]]--
			if player:getPhase() == sgs.Player_Start then
				if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("change")) then
					room:broadcastSkillInvoke(self:objectName())
					local to = room:askForKingdom(player)

					local log = sgs.LogMessage()
					log.type = "#ChooseKingdom"
					log.from = player
					log.arg = to
					room:sendLog(log)

					player:setTag("nyarz_weicheng_oldkingdom", sgs.QVariant(player:getKingdom()))
					room:setPlayerProperty(player, "kingdom", sgs.QVariant(to))
					room:setPlayerMark(player, "nyarz_weicheng_change", 1)

					--[[for _,other in sgs.qlist(room:getOtherPlayers(player)) do
						if other:getMark("nyarz_weicheng-Clear") > 0 then
							room:removePlayerMark(other, "nyarz_weicheng-Clear", 1)
							room:removePlayerMark(player, "HandcardVisible_"..other:objectName().."-Clear", 1)
						end
						if other:getKingdom() == player:getKingdom() then
							room:addPlayerMark(player, "HandcardVisible_"..other:objectName().."-Clear", 1)
							room:addPlayerMark(other, "nyarz_weicheng-Clear", 1)
						end
					end]]
				end
			end
			--[[if player:getPhase() == sgs.Player_NotActive then
				for _,other in sgs.qlist(room:getOtherPlayers(player)) do
					if other:getMark("nyarz_weicheng-Clear") > 0 then
						room:removePlayerMark(other, "nyarz_weicheng-Clear", 1)
						room:removePlayerMark(player, "HandcardVisible_"..other:objectName().."-Clear", 1)
					end
				end
			end]]
		end
		if event == sgs.Damage then
			if player:getMark("nyarz_weicheng_change") == 0 then return end
			local damage = data:toDamage()
			if damage.to:getKingdom() == player:getKingdom() then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				room:setPlayerMark(player, "nyarz_weicheng_change", 0)
				room:setPlayerProperty(player, "kingdom", player:getTag("nyarz_weicheng_oldkingdom"))

				local log = sgs.LogMessage()
				log.type = "#ChooseKingdom"
				log.from = player
				log.arg = player:getTag("nyarz_weicheng_oldkingdom"):toString()
				room:sendLog(log)

				if player:getPhase() == sgs.Player_NotActive then return false end
				--[[for _,other in sgs.qlist(room:getOtherPlayers(player)) do
					if other:getMark("nyarz_weicheng") > 0 then
						room:removePlayerMark(other, "nyarz_weicheng", 1)
						room:removePlayerMark(player, "HandcardVisible_"..other:objectName(), 1)
					end
					if other:getKingdom() == player:getKingdom() then
						room:addPlayerMark(player, "HandcardVisible_"..other:objectName(), 1)
						room:addPlayerMark(other, "nyarz_weicheng", 1)
					end
				end]]
			end
		end
		if event == sgs.TargetConfirmed then
			if player:getPhase() ~= sgs.Player_NotActive then return false end
			local use = data:toCardUse()
			if use.from:getKingdom() == player:getKingdom()
			and use.to:contains(player) and (not use.card:isKindOf("SkillCard")) then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				player:drawCards(1, self:objectName())
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_jianggan:addSkill(nyarz_daoshu)
nyarz_jianggan:addSkill(nyarz_weicheng)

sgs.LoadTranslationTable{
	["nyarz_jianggan"] = "群阴·蒋干",
	["&nyarz_jianggan"] = "蒋干",
	["#nyarz_jianggan"] = "千帆征战",
	["designer:nyarz_jianggan"] = "Nyarz",

	["nyarz_daoshu"] = "盗书",
	[":nyarz_daoshu"] = "出牌阶段，你可以展示一名其他角色的一张牌，然后将其交给除该角色外的一名角色。若获得牌的角色不为你，你摸一张牌。\
	若你以此法于同一阶段内展示了同一角色的两张相同花色的牌，该角色对你造成1点伤害，然后你不能再对其发动“盗书”。",
	["@@nyarz_daoshu"] = "请将此【%src】交给除 %arg 之外的一名角色",
	["nyarz_weicheng"] = "伪诚",
	[":nyarz_weicheng"] = "准备阶段，你可以变更你的势力直到你的下个回合开始或你对势力相同的角色造成伤害后。\
	你的回合内，势力与你相同的角色手牌对你可见。你的回合外，势力与你相同的角色使用牌指定你为目标时，你摸一张牌。",
	["nyarz_weicheng:change"] = "你可以发动“伪诚”变更你的势力",

	["$nyarz_daoshu1"] = "赤壁之战，我军之患，不足为惧。",
	["$nyarz_daoshu2"] = "取此机密，简直易如反掌。",
	["$nyarz_weicheng1"] = "公瑾，吾之诚心，天地可鉴。",
	["$nyarz_weicheng2"] = "遥闻芳烈，故来叙阔。",
	["~nyarz_jianggan"] = "蔡张之罪，非我之过呀！",
}