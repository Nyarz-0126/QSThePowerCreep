nyarz_wanglang = sgs.General(extension, "nyarz_wanglang", "wei", 3, true, false, false)

nyarz_gushe = sgs.CreateViewAsSkill{
	name = "nyarz_gushe",
	n = 0,
	view_filter = function(self, selected, to_select)
		return false
	end,
	view_as = function(self, cards)
		return nyarz_gusheCard:clone()
	end,
	enabled_at_play = function(self, player)
		return player:getMark("nyarz_gushe_failed-PlayClear") == 0 and player:getMark("&nyarz_jici") < 7
	end
}

nyarz_gusheCard = sgs.CreateSkillCard{
	name = "nyarz_gushe",
	filter = function(self, targets, to_select)
		return #targets < 3 and sgs.Self:canPindian(to_select) and to_select:getMark("nyarz_gushe_disable-Clear") == 0
	end,
	on_use = function(self, room, source, targets)
		local room = source:getRoom()
		--发送拼点信息
		local log = sgs.LogMessage()
		log.type = "#Pindian"
		log.from = source
		local to_names = {}
		for i,to in ipairs(targets)do
			log.to:append(to)
		end
		room:sendLog(log)
		--获取因技能获得的拼点牌
		local pd = sgs.PindianStruct()
		local pd_to_card = {}
		pd.from = source
		pd.reason = self:objectName()
		for data,to in ipairs(targets)do
			pd.to = to
			pd.to_card = nil
			data = sgs.QVariant()
			data:setValue(pd)
			room:getThread():trigger(sgs.AskforPindianCard,room,source,data)
			pd = data:toPindian()
			if pd.to_card then
				pd_to_card[to:objectName()]=pd.to_card
			end
		end
		--获取正常获得的拼点牌
		local pd_to_number = {}
		for c,to in ipairs(targets)do
			if not pd_to_card[to:objectName()] and (not pd.from_card) then
				c = room:askForPindianRace(source,to,self:objectName())
				if c:length()<2 then continue end
				pd.from_card = c:at(0)
				pd.from_number = c:at(0):getNumber()
				pd_to_card[to:objectName()] = c:at(1)
				pd_to_number[to:objectName()] = c:at(1):getNumber()
			elseif not pd.from_card then
				--pd.from_card = room:askForPindian(source, source, to, self:objectName())
				pd.from_card = room:askForPindian(source, to, self:objectName())
				pd.from_number = pd.from_card:getNumber()
			elseif not pd_to_card[to:objectName()] then
				--pd_to_card[to:objectName()] = room:askForPindian(to, source, to, self:objectName())
				pd_to_card[to:objectName()] = room:askForPindian(to, source, self:objectName())
				pd_to_number[to:objectName()] = pd_to_card[to:objectName()]:getNumber()
			end
		end
		--将拼点牌置于场上
		local moves = sgs.CardsMoveList()
		if pd.from_card then
			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PINDIAN,pd.from:objectName(),"",pd.reason,"pindian")
			moves:append(sgs.CardsMoveStruct(pd.from_card:getEffectiveId(),nil,sgs.Player_PlaceTable,reason))
		end
		for c,to in ipairs(targets)do
			c = pd_to_card[to:objectName()]
			if not c then continue end
			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PINDIAN,pd.from:objectName(),to:objectName(),pd.reason,"pindian")
			moves:append(sgs.CardsMoveStruct(c:getEffectiveId(),nil,sgs.Player_PlaceTable,reason))
		end
		room:moveCardsAtomic(moves,true)
		--展示拼点牌（消息）
		log.type = "$PindianResult"
		log.from = pd.from
		log.card_str = pd.from_card:getEffectiveId()
		room:sendLog(log)
		for c,to in ipairs(targets)do
			c = pd_to_card[to:objectName()]
			if not c then continue end
			log.type = "$PindianResult"
			log.from = to
			log.card_str = c:getEffectiveId()
			room:sendLog(log)
		end
		--允许技能改变拼点牌大小
		local fn
		for data,to in ipairs(targets)do
			pd.to_card = pd_to_card[to:objectName()]
			if not pd.to_card then continue end
			pd.to_number = pd_to_number[to:objectName()]
			pd.to = to
			data = sgs.QVariant()
			data:setValue(pd)
			room:getThread():trigger(sgs.PindianVerifying,room,source,data)
			pd = data:toPindian()
			fn = fn or pd.from_number
			pd_to_number[to:objectName()] = pd.to_number
			pd.from_number = pd.from_card:getNumber()
		end
		pd.from_number = fn or pd.from_number
		--比较拼点结果
		local will = true
		for c,to in ipairs(targets)do
			c = pd_to_card[to:objectName()]
			if not c then continue end
			local data = sgs.QVariant()
			pd.to_card = pd_to_card[to:objectName()]
			pd.to_number = pd_to_number[to:objectName()]
			pd.to = to
			if pd.from_number > pd_to_number[to:objectName()] then
				room:setEmotion(source,"success")
				room:setEmotion(to,"no-success")
				room:setPlayerMark(to, "nyarz_gushe_disable-Clear", 1)

				local log_1 = sgs.LogMessage()
				log_1.type = "#PindianSuccess"
				log_1.from = source
				log_1.to:append(to)
				room:sendLog(log_1)

				room:setPlayerMark(source, "&nyarz_jici", source:getMark("&nyarz_jici")+1)
				room:setPlayerFlag(source, "nyarz_gushetarget")
				if not room:askForDiscard(to, self:objectName(), 1, 1, true, false, "@nyarz_gushe:"..source:getGeneralName()) then
					source:drawCards(1)
				end
				room:setPlayerFlag(source, "-nyarz_gushetarget")

				pd.success = true
				will = false
			elseif pd.from_number == pd_to_number[to:objectName()] then
				room:setEmotion(source,"no-success")
				room:setEmotion(to,"no-success")

				local log_1 = sgs.LogMessage()
				log_1.type = "#PindianFailure"
				log_1.from = source
				log_1.to:append(to)
				room:sendLog(log_1)

				room:setPlayerFlag(source, "nyarz_gushetarget")
				if not room:askForDiscard(source, self:objectName(), 1, 1, true, false, "@nyarz_gushe:"..source:getGeneralName()) then
					source:drawCards(1)
				end
				if not room:askForDiscard(to, self:objectName(), 1, 1, true, false, "@nyarz_gushe:"..source:getGeneralName()) then
					source:drawCards(1)
				end
				room:setPlayerFlag(source, "-nyarz_gushetarget")

				pd.success = false
			elseif pd.from_number < pd_to_number[to:objectName()] then
				room:setEmotion(source,"no-success")
				room:setEmotion(to,"success")

				local log_1 = sgs.LogMessage()
				log_1.type = "#PindianFailure"
				log_1.from = source
				log_1.to:append(to)
				room:sendLog(log_1)

				room:setPlayerFlag(source, "nyarz_gushetarget")
				if not room:askForDiscard(source, self:objectName(), 1, 1, true, false, "@nyarz_gushe:"..source:getGeneralName()) then
					source:drawCards(1)
				end
				room:setPlayerFlag(source, "-nyarz_gushetarget")

				pd.success = false
			end
			data:setValue(pd)
			room:getThread():trigger(sgs.Pindian,room,source,data)
			room:getThread():delay(800)
		end
		--将拼点牌置入弃牌堆
		local moves = sgs.CardsMoveList()
		if pd.from_card and room:getCardPlace(pd.from_card:getEffectiveId())==sgs.Player_PlaceTable then
			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PINDIAN,pd.from:objectName(),"",pd.reason,"pindian")
			moves:append(sgs.CardsMoveStruct(pd.from_card:getEffectiveId(),nil,sgs.Player_DiscardPile,reason))
		end
		for c,to in ipairs(targets)do
			c = pd_to_card[to:objectName()]
			if not c or room:getCardPlace(c:getEffectiveId())~=sgs.Player_PlaceTable then continue end
			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PINDIAN,pd.from:objectName(),to:objectName(),pd.reason,"pindian")
			moves:append(sgs.CardsMoveStruct(c:getEffectiveId(), to, nil, sgs.Player_PlaceTable, sgs.Player_DiscardPile,reason))
		end
		room:moveCardsAtomic(moves,true)

		if will then
			local failed_log = sgs.LogMessage()
			failed_log.type = "$nyarz_gushe_allfailed"
			failed_log.from = source
			room:sendLog(failed_log)
			
			if source:isAlive() then
				room:setPlayerMark(source, "nyarz_gushe_failed-PlayClear", 1)
				room:setPlayerMark(source, "&nyarz_gushe", source:getMark("&nyarz_gushe")+1)
				room:loseHp(source, 1)
			end
		end
	end
}

nyarz_gushe_addnum = sgs.CreateTriggerSkill{
	name = "#nyarz_gushe_addnum",
	events = {sgs.PindianVerifying},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local pindian = data:toPindian()
		local can = false
		local n
		if pindian.from:objectName() == player:objectName() and player:getMark("&nyarz_gushe") > 0 and pindian.from_number < 13 then 
			pindian.from_number = pindian.from_number + 2*player:getMark("&nyarz_gushe")
			if pindian.from_number > 13 then pindian.from_number = 13 end
			can = true
			n = pindian.from_number
		elseif pindian.to:objectName() == player:objectName() and player:getMark("&nyarz_gushe") > 0 and pindian.to_number < 13 then 
			pindian.to_number = pindian.to_number + 2*player:getMark("&nyarz_gushe")
			if pindian.to_number > 13 then pindian.to_number = 13 end
			can = true
			n = pindian.to_number
		end
		if can then
			local log = sgs.LogMessage()
			log.type = "$nyarz_gushe_addnum"
			log.from = player
			log.arg = "nyarz_gushe"
			log.arg2 = n
			room:sendLog(log)

			data:setValue(pindian)
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill("nyarz_gushe")
	end,
}

nyarz_jici = sgs.CreateZeroCardViewAsSkill
{
	name = "nyarz_jici",
	juguan_type = "nullification,snatch,dismantlement,collateral,ex_nihilo,duel,fire_attack,amazing_grace,savage_assault,archery_attack,god_salvation,iron_chain",
	view_as = function(self)
		local card = sgs.Self:getTag("nyarz_jici"):toCard()
		if sgs.Sanguosha:getCurrentCardUseReason() ~= sgs.CardUseStruct_CARD_USE_REASON_PLAY then
			local pattern = sgs.Sanguosha:getCurrentCardUsePattern():split("+")
			card = sgs.Sanguosha:cloneCard(pattern[1], sgs.Card_SuitToBeDecided, -1)
		end
		if card then
			local cc = nyarz_jiciCard:clone()
			cc:setUserString(card:objectName())
			card:deleteLater()
			return cc
		end
	end,
	enabled_at_play = function(self, player)
		return player:getMark("&nyarz_jici") > player:getMark("&countjici_usedtimes-Clear")
	end,
	--[[enabled_at_nullification = function(self, player)
		return player:getMark("&nyarz_jici") > player:getMark("&countjici_usedtimes-Clear") 
		and player:getMark("nyarz_jici_juguan_remove_nullification") == 0
	end,]]
	enabled_at_response = function(self, player, pattern)
		return pattern == "nullification" and player:getMark("&nyarz_jici") > player:getMark("&countjici_usedtimes-Clear") 
		and player:getMark("nyarz_jici_juguan_remove_nullification") == 0
	end
}

nyarz_jiciCard = sgs.CreateSkillCard
{
	name = "nyarz_jici",
	will_throw = false,
	filter = function(self, targets, to_select, player)
		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end
	
		local pattern = self:getUserString()
		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_jici")

		if card:targetFixed() then return false end

		card:deleteLater()
		return card and card:targetFilter(qtargets, to_select, player) and not player:isProhibited(to_select, card, qtargets)
	end,
	feasible = function(self, targets, player)
		local user_string = self:getUserString()
		local use_card = sgs.Sanguosha:cloneCard(user_string, sgs.Card_SuitToBeDecided, -1)
		use_card:setSkillName("nyarz_jici")
		use_card:deleteLater()

		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end

		if use_card and use_card:canRecast() and #targets == 0 then
			return false
		end

		return use_card and use_card:targetsFeasible(qtargets, player) 
	end,
	on_validate = function(self, cardUse)
		local source = cardUse.from
		local room = source:getRoom()

		local pattern = self:getUserString()

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName(self:objectName())

		local n = source:getMark("&countjici_usedtimes-Clear") + 1
		room:setPlayerMark(source, "&nyarz_jici", source:getMark("&nyarz_jici")-n)

		local only = sgs.SPlayerList()
		only:append(source)
		room:setPlayerMark(source, "&countjici_usedtimes-Clear", n, only)
		room:setPlayerMark(source, "nyarz_jici_juguan_remove_"..pattern, 1)
		source:removeTag("nyarz_jici")
		return card
	end,
	on_validate_in_response = function(self, source)
		local room = source:getRoom()
		local pattern = self:getUserString()
		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName(self:objectName())

		local n = source:getMark("&countjici_usedtimes-Clear") + 1
		room:setPlayerMark(source, "&nyarz_jici", source:getMark("&nyarz_jici")-n)

		local only = sgs.SPlayerList()
		only:append(source)
		room:setPlayerMark(source, "&countjici_usedtimes-Clear", n, only)
		room:setPlayerMark(source, "nyarz_jici_juguan_remove_"..pattern, 1)

		return card
	end,
}

nyarz_jici_new = sgs.CreateTriggerSkill{
	name = "#nyarz_jici_new",
	events = {sgs.Damaged},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local damage = data:toDamage()
		if damage.from and damage.from:objectName() ~= player:objectName() then else return false end
		room:sendCompulsoryTriggerLog(player, "nyarz_jici", true, true)
		room:askForDiscard(damage.from, "nyarz_jici", 1, 1, false, true)
		if player:isAlive() then
			for _,name in sgs.list(player:getMarkNames())do
				if player:getMark(name) > 0 and name:startsWith("nyarz_jici_juguan_remove_") then
					local n = string.len("nyarz_jici_juguan_remove_")+1
					local pattern = string.sub(name,n)
					local log = sgs.LogMessage()
					log.type = "$nyarz_jici_renew"
					log.from = player
					log.arg = "nyarz_jici"
					log.arg2 = pattern
					room:sendLog(log)
					room:removePlayerMark(player, name, player:getMark(name))
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:isAlive()
	end,
}

nyarz_wanglang:addSkill(nyarz_gushe)
nyarz_wanglang:addSkill(nyarz_gushe_addnum)
nyarz_wanglang:addSkill(nyarz_jici)
nyarz_wanglang:addSkill(nyarz_jici_new)
extension:insertRelatedSkills("nyarz_gushe", "#nyarz_gushe_addnum")
extension:insertRelatedSkills("nyarz_jici", "#nyarz_jici_new")

sgs.LoadTranslationTable{
	["nyarz_wanglang"] = "群阴·王朗",
	["&nyarz_wanglang"] = "王朗",
	["#nyarz_wanglang"] = "骧龙御宇",
	["designer:nyarz_wanglang"] = "Nyarz",

	["nyarz_gushe"] = "鼓舌",
	[":nyarz_gushe"] = "出牌阶段，若你的“激词”标记数小于七，你可以用一张手牌与至多三名其他角色拼点。\
	若你赢，你获得一枚“激词”标记；若你输，本回合不能与该角色拼点。\
	没赢的角色须选择一项：①令你摸一张牌；②弃置一张手牌。\
	若你均拼点输，你令此技能于本阶段内失效，然后你失去1点体力，令你此于本局游戏内拼点牌点数+2。",
	["@nyarz_gushe"] = "请弃置一张手牌，否则%src摸一张牌",
	["$nyarz_gushe_allfailed"] = "%from 于拼点中大获全败。",
	["$nyarz_gushe_addnum"] = "%from 的拼点牌点数因 %arg 的效果增加到了 %arg2 点。",
	["nyarz_jici"] = "激词",
	[":nyarz_jici"] = "你可以弃置X枚“激词”标记，视为你使用了一张未以此法使用过的普通锦囊牌。（X为此技能本回合发动的次数）\
	当你受到其他角色造成的伤害后，伤害来源弃置一张牌，然后重置你使用过的牌名。",
	["countjici_usedtimes"] = "激词已用",
	["$nyarz_jici_renew"] = "%from 重置了 %arg 使用过的牌名【%arg2】。",

	["$nyarz_gushe1"] = "承寇贼之要，相时而后动，择地而后行，一举更无余事。",
	["$nyarz_gushe2"] = "春秋之义，求诸侯莫如勤王。今天王在魏都，宜遣使奉承王命。",
	["$nyarz_jici1"] = "天数有变，神器更易，而归于有德之人，此自然之理也。",
	["$nyarz_jici2"] = "王命之师，囊括五湖，席卷三江，威取中国，定霸华夏。",
	["~nyarz_wanglang"] = "我本东海弄墨客，如何枉做沙场魂。",
}