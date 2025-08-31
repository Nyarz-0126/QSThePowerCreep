-- 钟琰
nyarz_zhongyan = sgs.General(extension, "nyarz_zhongyan", "jin", 3, false, true, false)

nyarz_xiaoyong = sgs.CreateTriggerSkill{
	name = "nyarz_xiaoyong",
	events = {sgs.CardFinished, sgs.EventPhaseEnd},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.CardFinished then
			if player:isAlive() and player:hasSkill(self:objectName()) and player:getMark("nyarz_xiaoyong") ==0 then
				local use = data:toCardUse()
				if use.card:getTypeId() == sgs.Card_TypeSkill then
					return false
				end
				local num = utf8len(sgs.Sanguosha:translate(use.card:objectName()))
				if use.card:isKindOf("Slash") then num = 1 end
				if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("view:"..num)) then
					room:broadcastSkillInvoke(self:objectName())
					room:setPlayerMark(player, "nyarz_xiaoyong", 1)
					room:askForGuanxing(player, room:getNCards(num))
				end
			end
		elseif event == sgs.EventPhaseEnd then
			for _,p in sgs.qlist(room:getAlivePlayers()) do
				room:setPlayerMark(p, "nyarz_xiaoyong", 0)
			end
		end

	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_guanguVS = sgs.CreateViewAsSkill{
	name = "nyarz_guangu",
	n = 99,
	expand_pile = "#nyarz_guangu",
	response_pattern = "@@nyarz_guangu",
	view_filter = function(self, selected, to_select)
		if (not sgs.Self:hasFlag("nyarz_guangu")) then return false end
		return sgs.Self:getPile("#nyarz_guangu"):contains(to_select:getEffectiveId())
		and #selected < 1 and to_select:isAvailable(sgs.Self)
	end,
	view_as = function(self, cards)
		if (not sgs.Self:hasFlag("nyarz_guangu")) then 
			return nyarz_guanguCard:clone() 
		else
			if #cards == 1 then
				local card = nyarz_guangu_useCard:clone()
				card:addSubcard(cards[1])
				return card
			end
		end
	end,
	enabled_at_play = function(self, player)
		return (player:getMark("&nyarz_guangu") == 0)
	end
}

nyarz_guanguCard = sgs.CreateSkillCard{
	name = "nyarz_guangu",
	filter = function(self, targets, to_select)
		return #targets < 1 and to_select:objectName() ~= sgs.Self:objectName() and not to_select:isKongcheng()
	end,
	feasible = function(self, targets, player)
		return true
	end,
	on_use = function(self, room, player, targets)
		player:removeTag("nyarz_guangu_to")
		player:removeTag("nyarz_guangu")
		if #targets > 0 then
			local target = targets[1]
			local max = math.min(4, target:getHandcardNum())
			local choice = {}
			for i = 1, max, 1 do
				table.insert(choice, i)
			end

			local data = sgs.QVariant()
			data:setValue(target)
			player:setTag("nyarz_guangu", data)

			local n = tonumber(room:askForChoice(player, self:objectName(), table.concat(choice, "+"), sgs.QVariant()))
			room:setPlayerMark(player, "&nyarz_guangu", n)
			local card_ids = sgs.IntList()
			local cards = sgs.QList2Table(target:getHandcards())
			for i = 1, n, 1 do
				local card = cards[math.random(1,#cards)]
				card_ids:append(card:getEffectiveId())
				table.removeOne(cards, card)
			end
			room:setPlayerFlag(player, "nyarz_guangu")
			room:notifyMoveToPile(player, card_ids, "nyarz_guangu", sgs.Player_PlaceHand, true)
			local use_card = room:askForUseCard(player, "@@nyarz_guangu", "@nyarz_guangu-use")
			room:notifyMoveToPile(player, card_ids, "nyarz_guangu", sgs.Player_PlaceHand, false)
			room:setPlayerFlag(player, "-nyarz_guangu")

			if (not use_card) then return false end
			local real_card = sgs.Sanguosha:getCard(use_card:getSubcards():at(0))
			local to = sgs.SPlayerList()
			local tos = player:getTag("nyarz_guangu_to"):toString():split("+")
			for _,p in ipairs(tos) do
				local tt = room:findPlayerByObjectName(p)
				to:append(tt)
			end
			room:useCard(sgs.CardUseStruct(real_card, player, to))
		else
			local max = math.min(4, room:getDrawPile():length())
			local choice = {}
			for i = 1, max, 1 do
				table.insert(choice, i)
			end
			local n = tonumber(room:askForChoice(player, self:objectName(), table.concat(choice, "+"), sgs.QVariant()))
			room:setPlayerMark(player, "&nyarz_guangu", n)
			local card_ids = sgs.IntList()
			for _,id in sgs.qlist(room:getDrawPile()) do
				card_ids:append(id)
				n = n - 1
				if n <= 0 then break end
			end
			local log = sgs.LogMessage()
			log.type = "$ViewDrawPile"
			log.from = player
			log.card_str = table.concat(sgs.QList2Table(card_ids), "+")
			room:sendLog(log, player)

			room:setPlayerFlag(player, "nyarz_guangu")
			room:notifyMoveToPile(player, card_ids, "nyarz_guangu", sgs.Player_DrawPile, true)
			local use_card = room:askForUseCard(player, "@@nyarz_guangu", "@nyarz_guangu-use")
			room:notifyMoveToPile(player, card_ids, "nyarz_guangu", sgs.Player_DrawPile, false)
			room:setPlayerFlag(player, "-nyarz_guangu")

			if (not use_card) then return false end
			local real_card = sgs.Sanguosha:getCard(use_card:getSubcards():at(0))
			local to = sgs.SPlayerList()
			local tos = player:getTag("nyarz_guangu_to"):toString():split("+")
			for _,p in ipairs(tos) do
				local tt = room:findPlayerByObjectName(p)
				to:append(tt)
			end
			room:useCard(sgs.CardUseStruct(real_card, player, to))
		end
	end
}

nyarz_guangu_useCard = sgs.CreateSkillCard{
	name = "nyarz_guangu_use",
	will_throw = false,
	filter = function(self, targets, to_select, player) 
		local card = self:getSubcards():first()
		card = sgs.Sanguosha:getCard(card)
		if card and card:targetFixed() then
			return false
		end

		local target = sgs.Self

		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		if card and card:targetFilter(qtargets, to_select, target) and not target:isProhibited(to_select, card, qtargets) then
			return true
		end
		return false 
	end,
	target_fixed = function(self)		
		local card = self:getSubcards():first()
		card = sgs.Sanguosha:getCard(card)
		if card and card:targetFixed() then
			return true
		end
		return false
	end,
	feasible = function(self, targets)	
		local card = self:getSubcards():first()
		card = sgs.Sanguosha:getCard(card)

		local target = sgs.Self

		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end
		if card and card:targetsFeasible(qtargets, target) then
			return true
		end
		return false
	end,
	about_to_use = function(self,room,use)
		room:broadcastSkillInvoke(self:objectName())
		local source = use.from
		local tos = {}
		for _,to in sgs.qlist(use.to) do
			table.insert(tos, to:objectName())
		end
		source:setTag("nyarz_guangu_to", sgs.QVariant(table.concat(tos, "+")))
	end,
}

nyarz_guangu = sgs.CreateTriggerSkill{
	name = "nyarz_guangu",
	events = {sgs.Damaged,sgs.CardUsed,sgs.EventPhaseEnd},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_guanguVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.Damaged then
			if player:isAlive() and player:hasSkill(self:objectName()) and player:getMark("&nyarz_guangu") == 0 then
				room:askForUseCard(player, "@@nyarz_guangu", "@nyarz_guangu-damaged")
			end
		elseif event == sgs.CardUsed then
			if player:isAlive() and player:hasSkill(self:objectName()) then
				local use = data:toCardUse()
				if use.card:getTypeId() == sgs.Card_TypeSkill then
					return false
				end

				local num = utf8len(sgs.Sanguosha:translate(use.card:objectName()))
				if use.card:isKindOf("Slash") then num = 1 end
				if num == player:getMark("&nyarz_guangu") then
					room:sendCompulsoryTriggerLog(player, self:objectName(), true)
					room:setPlayerMark(player, "&nyarz_guangu", 0)
				end
			end
		elseif event == sgs.EventPhaseEnd then
			for _,p in sgs.qlist(room:getAlivePlayers()) do
				room:setPlayerMark(p, "&nyarz_guangu", 0)
			end
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_zhongyan:addSkill(nyarz_xiaoyong)
nyarz_zhongyan:addSkill(nyarz_guangu)
nyarz_zhongyan:addSkill(nyarz_guanguVS)

sgs.LoadTranslationTable{
	["nyarz_zhongyan"] = "群阴·钟琰",
	["&nyarz_zhongyan"] = "钟琰",
	["#nyarz_zhongyan"] = "紫闼飞莺",
	["designer:nyarz_zhongyan"] = "Nyarz",

	["nyarz_xiaoyong"] = "啸咏",
	[":nyarz_xiaoyong"] = "每阶段限一次，你使用的牌结算后，可以观看牌堆顶牌名字数张牌，然后以任意顺序放回牌堆顶或牌堆底。",
	["nyarz_xiaoyong:view"] = "你可以发动“啸咏”观看牌堆顶的 %src 张牌",
	["nyarz_guangu"] = "观骨",
	["#nyarz_guangu"] = "观骨",
	[":nyarz_guangu"] = "每阶段限一次，出牌阶段或当你受到伤害后，你可以观看：①牌堆顶的至多4张牌；②一名其他角色的至多4张手牌，然后你可以使用其中一张牌。你使用牌名字数为X的牌后，重置“观骨”（X为本阶段上次“观骨”观看牌数）。",
	["@nyarz_guangu-damaged"] = "你可以发动“观骨”观看牌",
	["@nyarz_guangu-use"] = "你可以使用其中一张牌",

	["$nyarz_xiaoyong1"] = "凉风萧条，露沾我衣。",
	["$nyarz_xiaoyong2"] = "忧来多方，慨然永怀。",
	["$nyarz_guangu1"] = "此才拔萃，然观其形骨，恐早夭。",
	["$nyarz_guangu2"] = "绯衣者，汝所拔乎？",
	["~nyarz_zhongyan"] = "此间天下人，皆分一斗之才。",
}
-- AI
--啸咏

sgs.ai_skill_invoke.nyarz_xiaoyong = function(self, data)
    local prompt = data:toString()
    local num = tonumber(prompt:split(":")[2])
    if self.player:getPhase() ~= sgs.Player_Play then return true end
    return num > 1
end

--观骨

local function chsize(tmp)
	if not tmp then
		return 0
    elseif tmp > 240 then
        return 4
    elseif tmp > 225 then
        return 3
    elseif tmp > 192 then
        return 2
    else
        return 1
    end
end

local function utf8len(str)
	local length = 0
	local currentIndex = 1
	while currentIndex <= #str do
		local tmp = string.byte(str, currentIndex)
		currentIndex  = currentIndex + chsize(tmp)
		length = length + 1
	end
	return length
end

local nyarz_guangu_skill = {}
nyarz_guangu_skill.name = "nyarz_guangu"
table.insert(sgs.ai_skills, nyarz_guangu_skill)
nyarz_guangu_skill.getTurnUseCard = function(self, inclusive)
    if self.player:getMark("&nyarz_guangu") > 0 then return end
    return sgs.Card_Parse("#nyarz_guangu:.:")
end

sgs.ai_skill_use_func["#nyarz_guangu"] = function(card,use,self)
    local all = sgs.QList2Table(self.room:getOtherPlayers(self.player))
    self:sort(all, "defense")
    local touse = {"useBasicCard","useTrickCard","useEquipCard"}
    for _,p in ipairs(all) do
        if (not self:isFriend(p)) and (not p:isKongcheng()) then
            local cards = sgs.QList2Table(p:getHandcards())
            self:sortByUseValue(cards)
            local max = p:getHandcardNum()
            for _,cc in ipairs(cards) do
                local num = utf8len(sgs.Sanguosha:translate(cc:objectName()))
                if cc:isKindOf("Slash") then num = 1 end
                if num > 4 or num > max then continue end

                local usec = {isDummy=true,to=sgs.SPlayerList()}
			    self[touse[cc:getTypeId()]](self,cc,usec)
                if usec.card then
                    use.card = card
                    if use.to then use.to:append(p) end
                    return 
                end
            end
        end
    end

    local max = math.min(4, self.room:getDrawPile():length())
    if max <= 0 then return end

    for i = 1, max, 1 do
        local cards = {}
        for j = 0, i - 1, 1 do
            local cc = sgs.Sanguosha:getCard(self.room:getDrawPile():at(j))
            local num = utf8len(sgs.Sanguosha:translate(cc:objectName()))
            if cc:isKindOf("Slash") then num = 1 end
            if num == i then
                table.insert(cards, cc)
            end
        end
        if #cards > 0 then
            self:sortByUseValue(cards)
            for _,cc in ipairs(cards) do
                local usec = {isDummy=true,to=sgs.SPlayerList()}
			    self[touse[cc:getTypeId()]](self,cc,usec)
                if usec.card then
                    use.card = card
                    return 
                end
            end
        end
    end

    if self.player:getPhase() ~= sgs.Player_Play then return end

    for _,cc in sgs.qlist(self.player:getHandcards()) do
        local num = utf8len(sgs.Sanguosha:translate(cc:objectName()))
        if cc:isKindOf("Slash") then num = 1 end
        if num > 4 then continue end

        local usec = {isDummy=true,to=sgs.SPlayerList()}
        self[touse[cc:getTypeId()]](self,cc,usec)
        if usec.card then
            use.card = card
            return 
        end
    end
end

sgs.ai_use_priority.nyarz_guangu = 8
sgs.ai_use_value.nyarz_guangu = 8

sgs.ai_skill_choice.nyarz_guangu = function(self, choices)
    local tag = self.player:getTag("nyarz_guangu")
    local target = tag:toPlayer()
    local touse = {"useBasicCard","useTrickCard","useEquipCard"}
    if (not tag) or (not target) then
        if self.player:getHp() == 1 and self.player:isWounded()
        and self.player:getPhase() ~= sgs.Player_Play then
            local card = sgs.Sanguosha:getCard(self.room:getDrawPile():at(0))
            if card:isKindOf("Peach") then return tostring(1) end
            return tostring(4)
        end
        local max = math.min(4, self.room:getDrawPile():length())
        if max <= 0 then return end
    
        for i = 1, max, 1 do
            local cards = {}
            for j = 0, i - 1, 1 do
                local cc = sgs.Sanguosha:getCard(self.room:getDrawPile():at(j))
                local num = utf8len(sgs.Sanguosha:translate(cc:objectName()))
                if cc:isKindOf("Slash") then num = 1 end
                if num == i then
                    table.insert(cards, cc)
                end
            end
            if #cards > 0 then
                self:sortByUseValue(cards)
                for _,cc in ipairs(cards) do
                    local usec = {isDummy=true,to=sgs.SPlayerList()}
                    self[touse[cc:getTypeId()]](self,cc,usec)
                    if usec.card then
                        return tostring(i)
                    end
                end
            end
        end
    else
        if self.player:getHp() == 1 and self.player:isWounded()
        and self.player:getPhase() ~= sgs.Player_Play then
            for _,card in sgs.qlist(target:getHandcards()) do
                if card:isKindOf("Peach") then return tostring(1) end
            end
        end

        local cards = sgs.QList2Table(target:getHandcards())
        self:sortByUseValue(cards)
        local max = target:getHandcardNum()
        for _,cc in ipairs(cards) do
            local num = utf8len(sgs.Sanguosha:translate(cc:objectName()))
            if cc:isKindOf("Slash") then num = 1 end
            if num > 4 or num > max then continue end

            local usec = {isDummy=true,to=sgs.SPlayerList()}
            self[touse[cc:getTypeId()]](self,cc,usec)
            if usec.card then
                return tostring(num)
            end
        end
    end
    if self.player:getPhase() ~= sgs.Player_Play then return "1" end
    local items = choices:split("+")
    local max = #items

    for _,cc in sgs.qlist(self.player:getHandcards()) do
        local num = utf8len(sgs.Sanguosha:translate(cc:objectName()))
        if cc:isKindOf("Slash") then num = 1 end
        if num > 4 then continue end

        local usec = {isDummy=true,to=sgs.SPlayerList()}
        self[touse[cc:getTypeId()]](self,cc,usec)
        if usec.card and num <= max then
            return tostring(num)
        end
    end
    return tostring(max)
end

sgs.ai_skill_use["@@nyarz_guangu"] = function(self, prompt)
    local touse = {"useBasicCard","useTrickCard","useEquipCard"}
    if (not self.player:hasFlag("nyarz_guangu")) then
        if self.player:getPhase() ~= sgs.Player_Play
        and self.player:getHp() == 1 and self.player:isWounded() then
            for _,p in sgs.qlist(self.room:getOtherPlayers(self.player)) do
                if (not self:isFriend(p)) and (not p:isKongcheng()) then
                    for _,card in sgs.qlist(p:getHandcards()) do
                        if card:isKindOf("Peach") then
                            return "#nyarz_guangu:.:->"..p:objectName()
                        end
                    end
                end
            end
            for _,p in sgs.qlist(self.room:getOtherPlayers(self.player)) do
                if (self:isFriend(p)) and (not p:isKongcheng()) and (not self:isWeak(p)) then
                    for _,card in sgs.qlist(p:getHandcards()) do
                        if card:isKindOf("Peach") then
                            return "#nyarz_guangu:.:->"..p:objectName()
                        end
                    end
                end
            end
            local max = 4
            for _,id in sgs.qlist(self.room:getDrawPile()) do
                local card = sgs.Sanguosha:getCard(id)
                if card:isKindOf("Peach") then 
                    return "#nyarz_guangu:.:" 
                end
                max = max - 1
                if max <= 0 then break end
            end
        end

        local card = nyarz_guanguCard:clone()
        local usec = {isDummy=true,to=sgs.SPlayerList()}
        self["useSkillCard"](self,card,usec)
        if usec.card then
            if usec.to and (not usec.to:isEmpty()) then 
                return "#nyarz_guangu:.:->"..usec.to:at(0):objectName() 
            end
            return "#nyarz_guangu:.:"
        end
    else
        local tag = self.player:getTag("nyarz_guangu")
        local target = tag:toPlayer()
        local num = self.player:getMark("&nyarz_guangu")
        if (not tag) or (not target) then
            if self.player:getPhase() ~= sgs.Player_Play
            and self.player:getHp() == 1 and self.player:isWounded() then
                local max = num
                for _,id in sgs.qlist(self.room:getDrawPile()) do
                    local card = sgs.Sanguosha:getCard(id)
                    if card:isKindOf("Peach") then
                        return "#nyarz_guangu_use:"..card:getEffectiveId()..":"
                    end
                    max = max - 1
                    if max <= 0 then break end
                end
            end
            local max = num
            for _,id in sgs.qlist(self.room:getDrawPile()) do
                local cc = sgs.Sanguosha:getCard(id)
                local namenum = utf8len(sgs.Sanguosha:translate(cc:objectName()))
                if cc:isKindOf("Slash") then namenum = 1 end
                if namenum == num then
                    local usec = {isDummy=true,to=sgs.SPlayerList()}
                    self[touse[cc:getTypeId()]](self,cc,usec)
                    if usec.card then
                        if cc:targetFixed() then 
                            return "#nyarz_guangu_use:"..cc:getEffectiveId()..":" 
                        end
                        local tos = {}
                        for _,to in sgs.qlist(usec.to) do
                            table.insert(tos, to:objectName())
                        end
                        return "#nyarz_guangu_use:"..cc:getEffectiveId()..":->"..table.concat(tos, "+")
                    end
                end
                max = max - 1
                if max <= 0 then break end
            end
            max = num
            local cards = {}
            for _,id in sgs.qlist(self.room:getDrawPile()) do
                table.insert(cards, sgs.Sanguosha:getCard(id))
                max = max - 1
                if max <= 0 then break end
            end
            self:sortByUseValue(cards)
            for _,cc in ipairs(cards) do
                local usec = {isDummy=true,to=sgs.SPlayerList()}
                self[touse[cc:getTypeId()]](self,cc,usec)
                if usec.card then
                    if cc:targetFixed() then 
                        return "#nyarz_guangu_use:"..cc:getEffectiveId()..":" 
                    end
                    local tos = {}
                    for _,to in sgs.qlist(usec.to) do
                        table.insert(tos, to:objectName())
                    end
                    return "#nyarz_guangu_use:"..cc:getEffectiveId()..":->"..table.concat(tos, "+")
                end
            end
        else
            if self.player:getPhase() ~= sgs.Player_Play
            and self.player:getHp() == 1 and self.player:isWounded() then
                for _,card in sgs.qlist(target:getHandcards()) do
                    if card:isKindOf("Peach") then
                        return "#nyarz_guangu_use:"..card:getEffectiveId()..":"
                    end
                end
            end
            local cards = sgs.QList2Table(target:getHandcards())
            self:sortByUseValue(cards)
            for _,cc in ipairs(cards) do
                local namenum = utf8len(sgs.Sanguosha:translate(cc:objectName()))
                if cc:isKindOf("Slash") then namenum = 1 end
                if namenum == num then
                    local usec = {isDummy=true,to=sgs.SPlayerList()}
                    self[touse[cc:getTypeId()]](self,cc,usec)
                    if usec.card then
                        if cc:targetFixed() then 
                            return "#nyarz_guangu_use:"..cc:getEffectiveId()..":" 
                        end
                        local tos = {}
                        for _,to in sgs.qlist(usec.to) do
                            table.insert(tos, to:objectName())
                        end
                        return "#nyarz_guangu_use:"..cc:getEffectiveId()..":->"..table.concat(tos, "+")
                    end
                end
            end
            for _,cc in ipairs(cards) do
                local usec = {isDummy=true,to=sgs.SPlayerList()}
                self[touse[cc:getTypeId()]](self,cc,usec)
                if usec.card then
                    if cc:targetFixed() then 
                        return "#nyarz_guangu_use:"..cc:getEffectiveId()..":" 
                    end
                    local tos = {}
                    for _,to in sgs.qlist(usec.to) do
                        table.insert(tos, to:objectName())
                    end
                    return "#nyarz_guangu_use:"..cc:getEffectiveId()..":->"..table.concat(tos, "+")
                end
            end
        end
    end
end