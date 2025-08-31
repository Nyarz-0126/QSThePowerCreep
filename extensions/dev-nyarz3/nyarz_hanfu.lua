
nyarz_hanfu = sgs.General(extension, "nyarz_hanfu", "qun", 4, true, false, false)

nyarz_jieyingZ = sgs.CreateTriggerSkill{
	name = "nyarz_jieyingZ",
	events = {sgs.Damage},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if player:getMark("nyarz_jieyingZ_damage-PlayClear") > 0 then return false end
		room:setPlayerMark(player, "nyarz_jieyingZ_damage-PlayClear", 1)
		for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
			if p:getMark("nyarz_jieyingZ_lun") == 0 then
				if room:askForSkillInvoke(p, self:objectName(), sgs.QVariant("end:"..player:getGeneralName())) then
					room:broadcastSkillInvoke(self:objectName())
					room:setPlayerMark(p, "nyarz_jieyingZ_lun", 1)
					room:damage(sgs.DamageStruct(self:objectName(), p, player, 1, sgs.DamageStruct_Normal))
					if player:isAlive() then
						player:endPlayPhase()
						return false
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:getPhase() == sgs.Player_Play
		and target:isAlive()
	end,
}

nyarz_weipo = sgs.CreateTriggerSkill{
	name = "nyarz_weipo",
	events = {sgs.TargetConfirmed,sgs.Damaged},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.TargetConfirmed then
			if player:getMark("nyarz_weipo-Clear") > 0 then return false end
			local use = data:toCardUse()
			if (not use.card:isKindOf("SkillCard")) and (use.to:contains(player)) then
				room:setPlayerMark(player, "nyarz_weipo-Clear", 1)
				if room:askForSkillInvoke(player, self:objectName(), data) then
					room:broadcastSkillInvoke(self:objectName())
					local card = room:askForExchange(player, self:objectName(), 9999, 1, true, "@nyarz_weipo", true)
					if card and card:getSubcards():length() > 0 then

						local log = sgs.LogMessage()
						log.type = "$RecastCard"
						log.from = player
						log.card_str = table.concat(sgs.QList2Table(card:getSubcards()), "+")
						room:sendLog(log)
			
						local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, player:objectName(), self:objectName(), "")
						local move = sgs.CardsMoveStruct(card:getSubcards(), nil, sgs.Player_DiscardPile, reason)
						room:moveCardsAtomic(move, true)
						if player:isAlive() then player:drawCards(card:subcardsLength(), "recast") end
					elseif player:getHandcardNum() < player:getMaxHp() then
						local n = player:getMaxHp() - player:getHandcardNum()
						player:drawCards(n, self:objectName())
					end
				end
			end
		end
		if event == sgs.Damaged then
			if room:askForSkillInvoke(player, self:objectName(), data) then
				room:broadcastSkillInvoke(self:objectName())
				local card = room:askForExchange(player, self:objectName(), 9999, 1, true, "@nyarz_weipo", true)
				if card and card:getSubcards():length() > 0 then

					local log = sgs.LogMessage()
					log.type = "$RecastCard"
					log.from = player
					log.card_str = table.concat(sgs.QList2Table(card:getSubcards()), "+")
					room:sendLog(log)
		
					local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, player:objectName(), self:objectName(), "")
					local move = sgs.CardsMoveStruct(card:getSubcards(), nil, sgs.Player_DiscardPile, reason)
					room:moveCardsAtomic(move, true)
					if player:isAlive() then player:drawCards(card:subcardsLength(), "recast") end
				elseif player:getHandcardNum() < player:getMaxHp() then
					local n = player:getMaxHp() - player:getHandcardNum()
					player:drawCards(n, self:objectName())
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:isAlive()
	end,
}

nyarz_hanfu:addSkill(nyarz_jieyingZ)
nyarz_hanfu:addSkill(nyarz_weipo)

sgs.LoadTranslationTable{
	["nyarz_hanfu"] = "群阴·韩馥",
	["&nyarz_hanfu"] = "韩馥",
	["#nyarz_hanfu"] = "怀玺其虞",
	["designer:nyarz_hanfu"] = "Nyarz",

	["nyarz_jieyingZ"] = "节应",
	[":nyarz_jieyingZ"] = "每轮限一次，一名角色于其出牌阶段内首次造成伤害后，你可以对其造成1点伤害，然后令其结束此阶段。",
	["nyarz_jieyingZ:end"] = "你可以对 %src 造成1点伤害，然后令其结束出牌阶段",
	["nyarz_weipo"] = "危迫",
	[":nyarz_weipo"] = "你每回合首次成为牌的目标后，或当你受到伤害后，你可以将手牌摸至体力上限或重铸任意张牌。",
	["@nyarz_weipo"] = "你可以重铸任意张牌或点击取消以将手牌摸至体力上限",

	["$nyarz_jieyingZ1"] = "食君禄当秉臣节，今自举州以应伐董之义。",
	["$nyarz_jieyingZ2"] = "诸君只须奋力冲杀，馥当为卿等应而援之。",
	["$nyarz_weipo1"] = "千里冀州已入君手，为何不留我三尺容身？",
	["$nyarz_weipo2"] = "先取我州郡，再夺我官爵，今欲害我性命乎？",
	["~nyarz_hanfu"] = "今日若夺我冀州，他日复有人夺汝冀州。",
}