-- AI

local function lognyarz(fmt, ...)
	local fp = io.open("nyarz.html", "ab")
	if type(fmt)=="boolean" then fmt = fmt and "true" or "false" end
	fp:write(string.format("<pre>"..fmt.."</pre>",...).."\r\n")
	fp:close()
end
--奇制
sgs.ai_skill_playerchosen.nyarz_qizhi = function(self,targets)
	self:updatePlayers()

	if self.player:getJudgingArea():length() > 0 then return self.player end
	local targets = sgs.QList2Table(targets)
	for _,target in ipairs(targets)do
		if self:isFriend(target) and target:getJudgingArea():length() > 0 then return target end
	end
	return sgs.ai_skill_playerchosen.qizhi(self,targets)
end

--进趋

sgs.ai_skill_invoke.nyarz_jinqu = function(self, data)
	local player = self.player
    if (player:getMark("&nyarz_qizhi-Clear") > 0) and (player:getMark("&nyarz_qizhi-Clear") >= player:getHandcardNum()) then return true end
    return false 
end

--劫营

sgs.ai_skill_invoke.nyarz_jieyingX = function(self, data)
	local player = self.player
    local target = player:getTag("nyarz_jieyingXtarget"):toPlayer()
    if self:isEnemy(target) then 
        return true
    else
        return false 
    end
end

sgs.ai_skill_playerchosen.nyarz_jieyingX = function(self, targets)
	if self.player:getMark("&Godying") < 2 then return nil end
	for _,target in sgs.qlist(targets) do
		if self:isFriend(target) then
			return target
		end
	end
	if self.player:getMark("&Godying") < 3 then return nil end
	for _,target in sgs.qlist(targets) do
		if self:isEnemy(target) then
			return target
		end
	end
	return nil
end

--魄袭

local nyarz_poxi_skill = {}
nyarz_poxi_skill.name = "nyarz_poxi"
table.insert(sgs.ai_skills, nyarz_poxi_skill)
nyarz_poxi_skill.getTurnUseCard = function(self, inclusive)
	if not self.player:hasUsed("#nyarz_poxi") then
		return sgs.Card_Parse("#nyarz_poxi:.:")
	end
end

sgs.ai_skill_use_func["#nyarz_poxi"] = function(card, use, self)
	self:updatePlayers()
	if #self.enemies <= 0 then return end
	local target = nil
	self:sort(self.enemies, "handcard")
	self.enemies = sgs.reverse(self.enemies)
	for _,p in ipairs(self.enemies) do
		--if self:doNotDiscard(p, "h") then continue end
		if p:getHandcardNum() == 0 then continue end
		target = p
		break
	end
	if not target then return end
	if target then
		local card_str = "#nyarz_poxi:.:->"..target:objectName()
		local acard = sgs.Card_Parse(card_str)
		assert(acard)
		use.card = acard
		if use.to then
			use.to:append(target)
		end
	end
end

sgs.ai_skill_use["@@nyarz_poxi"] = function(self, prompt)
	local target = self.player:getTag("godpoxi"):toPlayer()
	if target then
		local target_handcards = sgs.QList2Table(target:getCards("h"))
		self:sortByUseValue(target_handcards, inverse)
		local handcards = sgs.QList2Table(self.player:getCards("h"))
		local discard_cards = {}
		local spade_check = true
		local heart_check = true
		local club_check = true
		local diamond_check = true
		local target_discard_count = 0
		
		for _, c in ipairs(target_handcards) do
			if spade_check and c:getSuit() == sgs.Card_Spade then
				spade_check = false
				table.insert(discard_cards, c:getEffectiveId())
			elseif heart_check and c:getSuit() == sgs.Card_Heart then
				heart_check = false
				table.insert(discard_cards, c:getEffectiveId())
			elseif club_check and c:getSuit() == sgs.Card_Club then
				club_check = false
				table.insert(discard_cards, c:getEffectiveId())
			elseif diamond_check and c:getSuit() == sgs.Card_Diamond then
				diamond_check = false
				table.insert(discard_cards, c:getEffectiveId())
			end
			target_discard_count = #discard_cards
		end
		
		for _, c in ipairs(handcards) do
			if not c:isKindOf("Peach")
			and not c:isKindOf("Duel")
			and not c:isKindOf("Indulgence")
			and not c:isKindOf("SupplyShortage")
			and not (self:getCardsNum("Jink") == 1 and c:isKindOf("Jink"))
			and not (self:getCardsNum("Analeptic") == 1 and c:isKindOf("Analeptic"))
			then
				if spade_check and c:getSuit() == sgs.Card_Spade then
					spade_check = false
					table.insert(discard_cards, c:getEffectiveId())
				elseif heart_check and c:getSuit() == sgs.Card_Heart then
					heart_check = false
					table.insert(discard_cards, c:getEffectiveId())
				elseif club_check and c:getSuit() == sgs.Card_Club then
					club_check = false
					table.insert(discard_cards, c:getEffectiveId())
				elseif diamond_check and c:getSuit() == sgs.Card_Diamond then
					diamond_check = false
					table.insert(discard_cards, c:getEffectiveId())
				end
			end
		end
		
		--if target_discard_count == 4 and not self.player:isWounded() then return "." end
		if ((4 - target_discard_count) == 0) and self.player:getHandcardNum() > self.player:getMaxCards() then return "." end
		
		if #discard_cards == 4 then
			return "#nyarz_poxidisCard:"..table.concat(discard_cards, "+")..":"
			--string.format("#nyarz_poxidisCard:%s:.:", table.concat(discard_cards, "+"))
		end
	end
	return "."
end

sgs.ai_use_priority.nyarz_poxi = 3
sgs.ai_use_value.nyarz_poxi = 3
sgs.ai_card_intention.nyarz_poxi = 50




--评鉴

local nyarz_pingjian_skill = {}
nyarz_pingjian_skill.name = "nyarz_pingjian"
table.insert(sgs.ai_skills, nyarz_pingjian_skill)
nyarz_pingjian_skill.getTurnUseCard = function(self, inclusive)
	if not self.player:hasUsed("#nyarz_pingjian") then
		return sgs.Card_Parse("#nyarz_pingjian:.:")
	end
end

sgs.ai_skill_use_func["#nyarz_pingjian"] = function(card, use, self)
	use.card = card
end

sgs.ai_skill_invoke.nyarz_pingjian = function(self, data)
	return true
end

--图射

sgs.ai_skill_invoke.nyarz_tushe = function(self, data)
	if self.player:getPhase() == sgs.Player_NotActive then return true end
	if self.player:getMark("dtushe") >= 2 then return true end
	local can = true
	local cards = sgs.QList2Table(self.player:getCards("h"))
	self:sortByUseValue(cards,true)
	for _, card in ipairs(cards) do
		if card:isKindOf("BasicCard") then 
			can = false 
			break
		end
	end
	local slash = 0
	local more = 0
	local mm = {"amazing_grace", "savage_assault", "archery_attack", "god_salvation"}
	for _, card in ipairs(cards) do
		if card:isKindOf("Slash") then 
			slash = slash + 1
		end
		if table.contains(mm,card:objectName()) then
			more = more + 1
		end
	end
	if slash == 0 and more == 0 then return true end
	return can
end

--立牧

sgs.ai_skill_invoke.nyarz_limu = true

local nyarz_limu_skill = {}
nyarz_limu_skill.name = "nyarz_limu"
table.insert(sgs.ai_skills, nyarz_limu_skill)
nyarz_limu_skill.getTurnUseCard = function(self, inclusive)
	local cards = sgs.QList2Table(self.player:getCards("he"))
	self:sortByUseValue(cards,true)
	local slash = 0
	local red = 0
	local black = 0
	for _, card in ipairs(cards) do
		if card:isKindOf("Slash") then 
			slash = slash + 1
		end
		if card:isRed() then
			red = red + 1
		end
		if card:isBlack() then
			black = black + 1
		end
	end
	if (slash >= 2 and (not self.player:containsTrick("supply_shortage")) and black > 0)  then
		return sgs.Card_Parse("#nyarz_limu:.:")
	elseif self.player:getHp() == 1 and red > 0 and (not self.player:containsTrick("indulgence")) 
	or ((not self.player:containsTrick("indulgence")) and slash >= 4 and red > 0 and (not self.player:containsTrick("supply_shortage"))) then
		return sgs.Card_Parse("#nyarz_limu:.:")
	end
end

sgs.ai_skill_use_func["#nyarz_limu"] = function(card, use, self)
	local cards = sgs.QList2Table(self.player:getCards("he"))
	self:sortByUseValue(cards,true)
	local slash = 0
	local red = 0
	local black = 0
	for _, cc in ipairs(cards) do
		if cc:isKindOf("Slash") then 
			slash = slash + 1
		end
		if cc:isRed() then
			red = red + 1
		end
		if cc:isBlack() then
			black = black + 1
		end
	end
	local usecard = nil
	if slash >= 2 and (not self.player:containsTrick("supply_shortage")) and black > 0 then
		for _, cc in ipairs(cards) do
			if cc:isBlack() then
				usecard = cc
				break
			end
		end
	elseif (self.player:getHp() == 1 and red > 0 and (not self.player:containsTrick("indulgence"))) 
	or ((not self.player:containsTrick("indulgence")) and slash >= 4 and red > 0 and (not self.player:containsTrick("supply_shortage")))then
		for _, cc in ipairs(cards) do
			if cc:isRed() then
				usecard = cc
				break
			end
		end
	end
	if usecard then
		local target = self.player
		local card_str = string.format("#nyarz_limu:%d:->%s", usecard:getId(), target:objectName())
		local acard = sgs.Card_Parse(card_str)
		assert(acard)
		use.card = acard
		if use.to then
			use.to:append(target)
		end
	end
end

sgs.ai_use_priority.nyarz_limu = 7

--夺锐

sgs.ai_skill_invoke.nyarz_duorui = function(self, data)
	local ta = self.player:getTag("nyarz_duoruito"):toPlayer()
	if self:isEnemy(ta) then return true end
	return false
end

--锋影

sgs.ai_skill_use["@@nyarz_fengying"] = function(self, prompt)
	if self.player:getHandcardNum() < 2 then return "." end
	local handcards = self.player:getCards("he")
	handcards = sgs.QList2Table(handcards)
	self:sortByKeepValue(handcards)
	local card = handcards[1] 
	self:sort(self.enemies, "defense")
	local target = nil
	for _,enemy in ipairs(self.enemies) do
		if enemy:isAlive() then 
			target = enemy
			break
		end
	end
	if target then
		local card_str = string.format("#nyarz_fengying:%d:->%s", card:getId(), target:objectName())
		return card_str
	else
		return "."
	end
end

sgs.ai_card_intention.nyarz_fengying = function(self, card, from, tos)
	for _,to in ipairs(tos) do
		sgs.updateIntention(from, to, 40)
	end
end

--虚尊

sgs.ai_skill_invoke.nyarz_xuzun = function(self, data)
	if self.player:getHandcardNum() <= self.player:getMaxHp() then return true end
	return false
end

--余怨

sgs.ai_skill_use["@@nyarz_yuyuan"] = function(self, prompt)
	if self.player:getHandcardNum() <= self.player:getMaxCards() then return "." end
	local handcards = self.player:getCards("h")
	handcards = sgs.QList2Table(handcards)
	if #handcards == 0 then return "." end
	if self.player:getPhase() == sgs.Player_Play then
		self:sortByUseValue(handcards, true)
		if #handcards == 1 then return "." end
	else
		self:sortByKeepValue(handcards, true)
	end
	local card = handcards[1] 

	self:sort(self.friends, "defense")
	local target = nil
	for _,friend in ipairs(self.friends) do
		if friend:isAlive() and friend:getMark("nyarz_yuyuan") == 0 and (self.player:objectName() ~= friend:objectName()) then 
			target = friend
			break
		end
	end

	if not target and self.player:getHandcardNum() > 3 and self.player:getPhase() == sgs.Player_Play then
		self:sort(self.enemies, "defense")
		for _,enemy in ipairs(self.enemies) do
			if enemy:isAlive() and enemy:getMark("nyarz_yuyuan") == 0 and (enemy:getMark("nyarz_yuyuan"..self.player:objectName()) < enemy:getHp()) then 
				target = enemy
				break
			end
		end
	end

	if target then
		if self:isEnemy(target) then
			local card_str = string.format("#nyarz_yuyuan:%d:->%s", card:getId(), target:objectName())
			return card_str
		elseif self:isFriend(target) then
			if (self.player:getHandcardNum() > (self.player:getMaxCards() + 1)) and (#handcards >= 2) then
				local cards = {}
				table.insert(cards, handcards[1]:getEffectiveId())
				table.insert(cards, handcards[2]:getEffectiveId())
				local card_str = string.format("#nyarz_yuyuan:%s:->%s", table.concat(cards,"+"), target:objectName())
				return card_str
			else
				local card_str = string.format("#nyarz_yuyuan:%d:->%s", card:getId(), target:objectName())
				return card_str
			end
		end
	else
		return "."
	end
end

sgs.ai_skill_playerchosen.nyarz_yuyuan = function(self, targets)
	local max = -1
	local target = nil
	for _,p in sgs.qlist(targets) do
		if self:isEnemy(p) and p:getMark("nyarz_yuyuan"..self.player:objectName()) > max then 
			max = p:getMark("nyarz_yuyuan"..self.player:objectName())
			target = p
		end
	end
	return target
end

--烈弓（神黄忠）

sgs.ai_skill_playerchosen.Gliegong = function(self, targets)
	for _,p in sgs.qlist(targets) do
		if self:isEnemy(p) then return p end
	end
	return nil
end

sgs.ai_playerchosen_intention.Gliegong = function(self, from, to)
	sgs.updateIntention(from, to, 200)
end

--破势

sgs.ai_skill_invoke.Gposhi = function(self, data)
	local ta = self.player:getTag("Gposhi"):toPlayer()
	if self:isEnemy(ta) then 
		return true
	else
		return false
	end
end

--权计

sgs.ai_skill_invoke.nyarz_quanji = true

--自立

sgs.ai_skill_choice["nyarz_zili"] = function(self, choices, data)
	if self.player:getLostHp() > 1 then 
		return "recover"
	else
		return "draw"
	end
end

--排异

sgs.ai_skill_invoke.nyarz_paiyi = true

local nyarz_paiyi_skill = {}
nyarz_paiyi_skill.name = "nyarz_paiyi"
table.insert(sgs.ai_skills, nyarz_paiyi_skill)
nyarz_paiyi_skill.getTurnUseCard = function(self, inclusive)
	if (not self.player:hasUsed("#nyarz_paiyi")) and (self.player:getPile("nyarz_quan"):length() > 0 )  then
		return sgs.Card_Parse("#nyarz_paiyi:.:")
	end
end

sgs.ai_skill_use_func["#nyarz_paiyi"] = function(card, use, self)
	local card_ids = self.player:getPile("nyarz_quan")
	local usecard = nil
	for _,id in sgs.qlist(card_ids) do
		usecard = sgs.Sanguosha:getCard(id)
		break
	end

	local target = nil
	if self.player:getPile("nyarz_quan"):length() <= 2 then
		self:sort(self.enemies, "defense")
		self.enemies = sgs.reverse(self.enemies)
		for _,enemy in ipairs(self.enemies) do
			if (enemy:getHandcardNum() + self.player:getPile("nyarz_quan"):length() - 1) > self.player:getHandcardNum() then
				target = enemy
				break
			end
		end
	end
	if not target then
		self:sort(self.friends, "defense")
		self.friends = sgs.reverse(self.friends)
		for _,friend in ipairs(self.friends) do
			if (friend:getHandcardNum() + self.player:getPile("nyarz_quan"):length() - 1) <= self.player:getHandcardNum() then
				target = friend
				break
			end
		end
	end
	if not target then target = self.player end
	local card_str = string.format("#nyarz_paiyi:%d:->%s", usecard:getId(), target:objectName())
	local acard = sgs.Card_Parse(card_str)
	assert(acard)
	use.card = acard
	if use.to then
		use.to:append(target)
	end
end

sgs.ai_card_intention["#nyarz_paiyi"] = function(self, card, from ,tos)
	for _,to in sgs.qlist(tos) do
		if from:getPile("nyarz_quan"):length() <= 2 then
			sgs.updateIntention(from, to, 30)
		else
			sgs.updateIntention(from, to, -50)
		end
	end
end

sgs.ai_use_priority["#nyarz_paiyi"] = 3

--力激

local Diyliji_skill = {}
Diyliji_skill.name = "Diyliji"
table.insert(sgs.ai_skills, Diyliji_skill)
Diyliji_skill.getTurnUseCard = function(self, inclusive)
	if (self.player:getMark("&Diyliji-Clear") > 0) and (self.player:canDiscard(self.player, "he")) then
		return sgs.Card_Parse("#DiylijiCard:.:")
	end
end

sgs.ai_skill_use_func["#DiylijiCard"] = function(card, use, self)
	local handcards = self.player:getCards("he")
	handcards = sgs.QList2Table(handcards)
	self:sortByKeepValue(handcards)
	local usecard = nil
	usecard = handcards[1]
	self:sort(self.enemies, "defense")
	local target = self.enemies[1]
	local card_str = string.format("#DiylijiCard:%d:->%s", usecard:getId(), target:objectName())
	local acard = sgs.Card_Parse(card_str)
	assert(acard)
	use.card = acard
	if use.to then
		use.to:append(target)
	end
end

sgs.ai_use_priority.Diyliji = 5

--涉猎

sgs.ai_skill_invoke.nyarz_shelie = true

sgs.ai_skill_discard.nyarz_shelie = function(self,max,min)
	local player = self.player
	local cards = sgs.QList2Table(self.player:getCards("he"))
	self:sortByKeepValue(cards)
	local dis = {}
	if #cards >= 2 then
		table.insert(dis, cards[1]:getEffectiveId())
		table.insert(dis, cards[2]:getEffectiveId())
	end
	return dis
end

sgs.ai_skill_choice["nyarz_shelie"] = function(self, choices, data)
	if self.player:getHandcardNum() > 3 then 
		return "play"
	else
		return "draw"
	end
end

--攻心

local nyarz_gongxin_skill = {}
nyarz_gongxin_skill.name = "nyarz_gongxin"
table.insert(sgs.ai_skills, nyarz_gongxin_skill)
nyarz_gongxin_skill.getTurnUseCard = function(self, inclusive)
	if not self.player:hasUsed("#nyarz_gongxin") then
		return sgs.Card_Parse("#nyarz_gongxin:.:")
	end
end

sgs.ai_skill_use_func["#nyarz_gongxin"] = function(card, use, self)
	self:updatePlayers()
	if #self.enemies <= 0 then return end
	local target = nil
	self:sort(self.enemies, "handcard")
	self.enemies = sgs.reverse(self.enemies)
	for _,p in ipairs(self.enemies) do
		--if self:doNotDiscard(p, "h") then continue end
		target = p
		break
	end
	if not target then return end
	if target then
		local card_str = "#nyarz_gongxin:.:->"..target:objectName()
		local acard = sgs.Card_Parse(card_str)
		assert(acard)
		use.card = acard
		if use.to then
			use.to:append(target)
		end
	end
end

sgs.ai_skill_use["@@nyarz_gongxin"] = function(self, prompt)
	local target = self.player:getTag("nyarz_gongxin"):toPlayer()
	if target then
		local target_handcards = sgs.QList2Table(target:getCards("h"))
		self:sortByUseValue(target_handcards, inverse)
		local discard_cards = {}
		local color = nil
		local n = 0
		for _,card in ipairs(target_handcards) do
			if n == 0 then
				table.insert(discard_cards,card:getEffectiveId())
				if card:isRed() then 
					color = "red"
				elseif card:isBlack() then
					color = "black"
				end
				n = n + 1
			elseif card:isRed() and color == "red" then
				table.insert(discard_cards,card:getEffectiveId())
				n = n + 1
			elseif card:isBlack() and color == "black" then
				table.insert(discard_cards,card:getEffectiveId())
				n = n + 1
			end
			if n == 2 then break end
		end
		if n > 0 then
			return "#nyarz_gongxindisCard:"..table.concat(discard_cards, "+")..":"
		end
	end
	return "."
end

sgs.ai_use_priority.nyarz_gongxin = 3
sgs.ai_use_value.nyarz_gongxin = 3
sgs.ai_card_intention.nyarz_gongxin = 50

--推锋

local nyarz_tuifeng_skill = {}
nyarz_tuifeng_skill.name = "nyarz_tuifeng"
table.insert(sgs.ai_skills, nyarz_tuifeng_skill)
nyarz_tuifeng_skill.getTurnUseCard = function(self, inclusive)
	if self.player:canDiscard(self.player, "he") and self.player:getMark("&nyarz_tuifeng") > 0 then
		return sgs.Card_Parse("#nyarz_tuifengCard:.:")
	end
end

sgs.ai_skill_use_func["#nyarz_tuifengCard"] = function(card, use, self)
	local cards = self.player:getCards("he")
	cards = sgs.QList2Table(cards)
	self:sortByKeepValue(cards)
	if #cards > 0 then
		local card_str = string.format("#nyarz_tuifengCard:%d:", cards[1]:getEffectiveId())
		local acard = sgs.Card_Parse(card_str)
		assert(acard)
		use.card = acard
	end
end




--激昂

sgs.ai_skill_invoke.nyarz_jiang = true

local nyarz_jiang_skill = {}
nyarz_jiang_skill.name = "nyarz_jiang"
table.insert(sgs.ai_skills, nyarz_jiang_skill)
nyarz_jiang_skill.getTurnUseCard = function(self, inclusive)
	if (self.player:getHandcardNum() > 1) and (not self.player:hasUsed("#nyarz_jiang")) and ((self.player:getHp() > 1 and self.player:getMark("nyarz_hunzi") > 0) or (self.player:getMark("nyarz_hunzi") ==0)) then
		return sgs.Card_Parse("#nyarz_jiang:.:")
	end
end

sgs.ai_skill_use_func["#nyarz_jiang"] = function(card, use, self)
	if #self.enemies == 0 then return end

	local handcards = self.player:getCards("h")
	handcards = sgs.QList2Table(handcards)
	self:sortByKeepValue(handcards)
	local usecard = {}
	local n = self.player:getHandcardNum()
	n = math.ceil(n/2)
	for _,card in ipairs(handcards) do
		table.insert(usecard,card:getEffectiveId())
		n = n - 1
		if n <= 0 then break end
	end
	self:sort(self.enemies, "defense")
	local target = self.enemies[1]
	local card_str = string.format("#nyarz_jiang:%s:->%s", table.concat(usecard,"+"), target:objectName())
	local acard = sgs.Card_Parse(card_str)
	assert(acard)
	use.card = acard
	if use.to then
		use.to:append(target)
	end
end

sgs.ai_use_priority.nyarz_jiang = 4

--英姿

sgs.ai_skill_invoke.nyarz_yingzi = true

--英魂

sgs.ai_skill_playerchosen.nyarz_yinghun = function(self, targets)
	if self.player:getLostHp() <= 1 then
		for _,p in sgs.qlist(targets) do
			if self:isFriend(p) and p:getHandcardNum() >= 1 then
				return p
			end
		end
	end
	if self.player:getLostHp() > 1 then
		local n = -1
		local target = nil
		for _,p in sgs.qlist(targets) do
			if self:isFriend(p) and ((p:getHandcardNum() < n) or n < 0) then
				n = p:getHandcardNum()
				target = p
			end
		end
		if target then return target end
		n = -1
		for _,p in sgs.qlist(targets) do
			if self:isEnemy(p) and ((p:getHandcardNum() < n) or n < 0) then
				n = p:getHandcardNum()
				target = p
			end
		end
		if target then return target end
		return self.player
	end
end

sgs.ai_skill_choice["nyarz_yinghun"] = function(self, choices, data)
	local target = self.player:getTag("nyarz_yinghun"):toPlayer()
	choices = choices:split("+")
	if self:isFriend(target) then 
		for _,choice in ipairs(choices) do
			if string.find(choice,"draw") then
				return choice
			end
		end
	elseif self:isEnemy(target) then
		for _,choice in ipairs(choices) do
			if string.find(choice,"dis") then
				return choice
			end
		end
	elseif self.player:objectName() == target:objectName() then
		for _,choice in ipairs(choices) do
			if string.find(choice,"draw") then
				return choice
			end
		end
	end
end

--方统

local function fangtongca(tasum, card_ids)
	local sum = 0
	local usecards = {}
	if card_ids:length() > 30 then
		for _,id in sgs.qlist(card_ids) do
			local card = sgs.Sanguosha:getCard(id)
			if (card:getNumber() + sum) <= tasum then
				table.insert(usecards,id)
				sum = sum + card:getNumber()
			end
		end
	else
		local n = card_ids:length()
		local allcards = {}
		for _,id in sgs.qlist(card_ids) do
			table.insert(allcards, id)
		end
		for i = 1, 2^n, 1 do
			sum = 0
			usecards = {}
			for j = 1, n, 1 do
				if bit32.band(i,(2^j)) ~= 0 then
					table.insert(usecards,allcards[j])
				end
			end
			for _,id in ipairs(usecards) do
				sum = sum + sgs.Sanguosha:getCard(id):getNumber()
			end
			if sum == tasum then break end
		end
	end

	if sum == tasum then 
		return usecards
	else
		return {}
	end
end

sgs.ai_skill_use["@@nyarz_fangtong"] = function(self, prompt)
	if self.player:isNude() then return "." end
	local card_ids = self.player:getPile("exfang")
	local allcards = {}
	local sum = 0
	local n = 0
	for _,id in sgs.qlist(card_ids) do
		sum = sum + sgs.Sanguosha:getCard(id):getNumber()
		table.insert(allcards,id)
		n = n + 1
	end
	if sum < 23 then return "." end

	self:sort(self.enemies, "defense")
	local target = nil
	for _,enemy in ipairs(self.enemies) do
		if enemy:isAlive() then 
			target = enemy
			break
		end
	end

	if not target then return "." end

	local cards = self.player:getCards("he")
	cards = sgs.QList2Table(cards)
	self:sortByKeepValue(cards)
	local usecards = {}
	for _,card in ipairs(cards) do
		sum = 0
		local tem = 36 - card:getNumber()
		usecards = fangtongca(tem,card_ids)
		if #usecards > 0 then
			table.insert(usecards,card:getEffectiveId())
		end
		for _,c in ipairs(usecards) do
			sum = sum + sgs.Sanguosha:getCard(c):getNumber()
		end
		if sum == 36 then break end
	end
	
	if sum ~= 36 then return "." end

	local card_str = "#nyarz_fangtongCard:"..table.concat(usecards, "+")..":->"..target:objectName()
	return card_str
end

--极略

local nyarz_jilve_skill = {}
nyarz_jilve_skill.name = "nyarz_jilve"
table.insert(sgs.ai_skills, nyarz_jilve_skill)
nyarz_jilve_skill.getTurnUseCard = function(self, inclusive)
	if (not self.player:hasUsed("#nyarz_jilve")) and (self.player:getMark("&spren") > 0) then
		return sgs.Card_Parse("#nyarz_jilve:.:")
	end
end

sgs.ai_skill_use_func["#nyarz_jilve"] = function(card, use, self)
	use.card = card
end

sgs.ai_use_priority.nyarz_jilve = 6
sgs.ai_use_value.nyarz_jilve = 6

sgs.ai_skill_playerchosen.nyarz_jilve = function(self, targets)
	for _,p in sgs.qlist(targets) do
		if self:isFriend(p) and (not p:faceUp()) then
			return p
		end
	end
	self:sort(self.enemies, "defense")
	self.enemies = sgs.reverse(self.enemies)
	for _,p in ipairs(self.enemies) do
		if p:faceUp() then return p end
	end
	return nil
end

sgs.ai_playerchosen_intention.nyarz_jilve = function(self, from, to)
	if to:faceUp() then
		sgs.updateIntention(from, to, 80)
	else
		sgs.updateIntention(from, to, -80)
	end
end

sgs.ai_skill_invoke.nyarz_jilve = function(self,data)
	if self.player:getMark("nyarz_jilvejudge") > 0 then
		if self.player:getMark("&spren") < 3 then return false end
		local judge = self.player:getTag("nyarz_jilvejudge"):toJudge()
		local can = false
		if judge.reason == "indulgence" then
			if self:isFriend(judge.who) and judge.card:getSuitString() ~= "heart" then
				can = true
			elseif self:isEnemy(judge.who) and judge.card:getSuitString() == "heart" then
				can = true
			end
		elseif judge.reason == "supply_shortage" then
			if self:isFriend(judge.who) and judge.card:getSuitString() ~= "club" then
				can = true
			elseif self:isEnemy(judge.who) and judge.card:getSuitString() == "club" then
				can = true
			end
		elseif judge.reason == "lightning" then
			if self:isFriend(judge.who) and judge.card:getSuitString() == "spade" and judge.card:getNumber() >= 2 and judge.card:getNumber() <= 9 then
				can = true
			elseif self:isEnemy(judge.who) and ((judge.card:getSuitString() ~= "spade") or (judge.card:getSuitString() == "spade" and (judge.card:getNumber() < 2 and judge.card:getNumber() > 9))) then
				can = true
			end
		elseif judge.reason == "eight_diagram" then
			if self:isFriend(judge.who) and judge.card:isBlack() then
				can = true
			elseif self:isEnemy(judge.who) and judge.card:isRed() then
				can = true
			end
		end
		return can 
	end

	for _,p in sgs.qlist(self.room:getAlivePlayers()) do
		if p:getHp() <= 0 and self:isEnemy(p) then
			return true
		end
	end
	return false
end

sgs.ai_skill_choice["nyarz_jilve"] = function(self, choices, data)
	local judge = self.player:getTag("nyarz_jilvejudge"):toJudge()

	if judge.reason == "indulgence" then
		if self:isFriend(judge.who) and string.find(choices,"heart") then
			return "heart"
		elseif self:isEnemy(judge.who) and string.find(choices,"heart") then
			return "diamond"
		end
	elseif judge.reason == "supply_shortage" then
		if self:isFriend(judge.who) and string.find(choices,"club") then
			return "club"
		elseif self:isEnemy(judge.who) and string.find(choices,"club") then
			return "diamond"
		end
	elseif judge.reason == "lightning" then
		if self:isFriend(judge.who) and string.find(choices,"club") then
			return "diamond"
		elseif self:isEnemy(judge.who) and string.find(choices,"club") then
			return "spade"
		elseif self:isEnemy(judge.who) and string.find(choices,"5") then
			return "5"
		end
	elseif judge.reason == "eight_diagram" then
		if self:isFriend(judge.who) and string.find(choices,"diamond") then
			return "diamond"
		elseif self:isEnemy(judge.who) and string.find(choices,"club") then
			return "club"
		end
	end

	local canchoose = choices:split("+")
	return canchoose[1]
end

sgs.ai_need_damaged.nyarz_jilve = function (self, attacker, player)
	if not player:hasSkill("nyarz_jilve") then return end

	local will = false
	for _, p in ipairs(self.enemies) do
		if p:faceUp() then
			will = true
			break
		end
	end
	for _,p in ipairs(self.friends) do
		if not p:faceUp() then
			will = true
			break
		end
	end
	local n = self.player:getHp() + self:getCardsNum("Analeptic") + self:getCardsNum("Peach")

	return n > 2 and will
end

--忍戒

function SmartAI:needBear(player)
	player = player or self.player
    return player:hasSkills("nyarz_renjie+nyarz_baiyin") and player:getMark("nyarz_baiyin") == 0 and player:getMark("&spren") < 4
end

--连破

sgs.ai_skill_choice["nyarz_lianpo"] = function(self, choices, data)
	if self.player:getHp() == 1 then return "redr" end
	local canchoose = choices:split("+")
	return canchoose[1]
end

--平襄

local nyarz_pingxiang_skill = {}
nyarz_pingxiang_skill.name = "nyarz_pingxiang"
table.insert(sgs.ai_skills, nyarz_pingxiang_skill)
nyarz_pingxiang_skill.getTurnUseCard = function(self, inclusive)
	if self.player:getMark("nyarz_pingxiang") == 0 and self.player:getMaxHp() >= 10 then
		return sgs.Card_Parse("#nyarz_pingxiang:.:")
	elseif self.player:getMaxHp() > 4 and (not self.player:hasUsed("#nyarz_pingxiangSlash")) and self.player:getMark("nyarz_pingxiang") > 0 then
		return sgs.Card_Parse("#nyarz_pingxiangSlash:.:")
	end
end

sgs.ai_skill_use_func["#nyarz_pingxiang"] = function(card, use, self)
	use.card = card
end

sgs.ai_skill_use_func["#nyarz_pingxiangSlash"] = function(card, use, self)
	local qtargets = sgs.PlayerList()
    
    local slash = sgs.Sanguosha:cloneCard("fire_slash", sgs.Card_SuitToBeDecided, -1)
    slash:setSkillName("nyarz_pingxiang")

	self:sort(self.enemies, "defense")
	local target = {}
	for _,enemy in ipairs(self.enemies) do
		if enemy:isAlive() and slash:targetFilter(qtargets, enemy, self.player) and (not self.player:isProhibited(enemy, slash, qtargets)) then 
			qtargets:append(enemy)
			table.insert(target,enemy:objectName())
		end
	end
	slash:deleteLater()
	if #target > 0 then
		local card_str = string.format("#nyarz_pingxiangSlash:.:->%s", table.concat(target,"+"))
		local acard = sgs.Card_Parse(card_str)
		assert(acard)
		use.card = acard
		if use.to then
			use.to = qtargets
		end
	end
end

sgs.ai_skill_use["@@nyarz_pingxiang"] = function(self, prompt)
	local qtargets = sgs.PlayerList()
    
    local slash = sgs.Sanguosha:cloneCard("fire_slash", sgs.Card_SuitToBeDecided, -1)
    slash:setSkillName("nyarz_pingxiang")

	self:sort(self.enemies, "defense")
	local target = {}
	for _,enemy in ipairs(self.enemies) do
		if enemy:isAlive() and slash:targetFilter(qtargets, enemy, self.player) and (not self.player:isProhibited(enemy, slash, qtargets)) then 
			qtargets:append(enemy)
			table.insert(target,enemy:objectName())
		end
	end
	slash:deleteLater()
	if #target > 0 then
		local card_str = string.format("#nyarz_pingxiangSlash:.:->%s", table.concat(target,"+"))
		return card_str
	else 
		return "."
	end
end

--九伐

sgs.ai_skill_invoke.nyarz_jiufa = true

--[[sgs.ai_skill_use["@@nyarz_jiufa"] = function(self, prompt)
	local qtargets = sgs.PlayerList()
	local card_ids = self.player:getTag("nyarz_jiufalist"):toIntList()
	local target = {}
    
	for _,id in sgs.qlist(card_ids) do
		local cc = sgs.Sanguosha:getCard(id)
		if cc:isAvailable(self.player) then
			if cc:isKindOf("EquipCard") then
				local card_str = string.format("#nyarz_jiufa:%s:", id)
				return card_str
			elseif cc:isKindOf("BasicCard") then
				if cc:objectName() == "peach" or cc:objectName() == "analeptic" then
					local card_str = string.format("#nyarz_jiufa:%s:", id)
					return card_str
				elseif cc:isKindOf("Slash") then
					self:sort(self.enemies, "defense")
					for _,enemy in ipairs(self.enemies) do
						if enemy:isAlive() and cc:targetFilter(qtargets, enemy, self.player) and (not self.player:isProhibited(enemy, cc, qtargets)) then 
							qtargets:append(enemy)
							table.insert(target,enemy:objectName())
						end
					end
					if #target > 0 then
						local card_str = string.format("#nyarz_jiufa:%s:->%s", id, table.concat(target,"+"))
						return card_str
					end
					qtargets = sgs.PlayerList()
					target = {}
				end
			elseif cc:isKindOf("TrickCard") then
				if not cc:isNDTrick() then
					self:sort(self.enemies, "defense")
					for _,enemy in ipairs(self.enemies) do
						if enemy:isAlive() and cc:targetFilter(qtargets, enemy, self.player) and (not self.player:isProhibited(enemy, cc, qtargets)) then 
							qtargets:append(enemy)
							table.insert(target,enemy:objectName())
						end
					end
					if #target > 0 then
						local card_str = string.format("#nyarz_jiufa:%s:->%s", id, table.concat(target,"+"))
						return card_str
					end
					qtargets = sgs.PlayerList()
					target = {}
				elseif cc:objectName() == "ex_nihilo" then
					local card_str = string.format("#nyarz_jiufa:%s:", id)
					return card_str
				elseif cc:targetFixed() then
					local card_str = string.format("#nyarz_jiufa:%s:", id)
					return card_str
				else
					self:sort(self.enemies, "defense")
					for _,enemy in ipairs(self.enemies) do
						if enemy:isAlive() and cc:targetFilter(qtargets, enemy, self.player) and (not self.player:isProhibited(enemy, cc, qtargets)) then 
							qtargets:append(enemy)
							table.insert(target,enemy:objectName())
						end
					end
					if #target > 0 then
						local card_str = string.format("#nyarz_jiufa:%s:->%s", id, table.concat(target,"+"))
						return card_str
					end
				end
			end
		end
	end

	return "."
end]]

sgs.ai_skill_use["@@nyarz_jiufa"] = function(self, prompt)
	local card_ids = self.player:getTag("nyarz_jiufalist"):toIntList()
	local canuse = {}
    for _,id in sgs.qlist(card_ids) do
        local card = sgs.Sanguosha:getCard(id)
        if card:isAvailable(self.player) then
            table.insert(canuse, card)
        end
    end
    if #canuse == 0 then return "." end
    --self:sortByCardNeed(canuse, true, true)
	self:sortByUseValue(canuse)
    for _,card in ipairs(canuse) do
        --local use = self:aiUseCard(card)
		local use = {isDummy=true,to=sgs.SPlayerList()}
		self:useCardByClassName(card, use)
        if use.card then
            if use.to and use.to:length() > 0 then
                local tos = {}
                for _,p in sgs.qlist(use.to) do
                    table.insert(tos, p:objectName())
                end
                --return card:toString().."->"..table.concat(tos,"+")
				return string.format("#nyarz_jiufa:%s:->%s", card:getId(), table.concat(tos,"+"))
            end
        end
    end
    return "."
end

--密运

sgs.ai_skill_playerchosen.nyarz_miyun = function(self, targets)
	if self.player:hasFlag("miyunget") then
		for _,p in sgs.qlist(targets) do
			if self:isEnemy(p) then
				return p
			end
		end
	elseif self.player:hasFlag("miyungive1") then
		for _,p in sgs.qlist(targets) do
			if self:isFriend(p) then
				return p
			end
		end
	elseif self.player:hasFlag("miyungive2") then
		for _,p in sgs.qlist(targets) do
			if self:isFriend(p) then
				return p
			end
		end
		return nil
	end
	for _,p in sgs.qlist(targets) do
		return p
	end
end

--[[sgs.ai_use_revises.nyarz_miyun = function(self,card,use)
	if card:hasFlag("miyunsafe") and self.player:getHp() > 1 then
		return false 
	end
end]]--

sgs.ai_cardneed.nyarz_miyun = function(to,card,self)
	return card:hasFlag("miyunsafe")
end

--昊宠

sgs.ai_skill_invoke.nyarz_haochong = function(self, data)
	if self.player:getHandcardNum() == 0 then return true end
	if self.player:getPhase() ~= sgs.Player_NotActive then return true end
	local n = 0
	local cards = {"peach", "jink", "analeptic", "nullification"}
	for _,p in sgs.qlist(self.player:getHandcards()) do
		if table.contains(cards, p:objectName()) then
			n = n + 1
		end
	end
	if n < 2 then return true end
    return false 
end

--矜谨

sgs.ai_skill_invoke.nyarz_jinjin = function(self, data)
	if self.player:getHandcardNum() < self.player:getMaxCards() then return true end
	local target = nil
	for _,p in sgs.qlist(self.room:getAlivePlayers()) do
		if p:hasFlag("nyarz_jinjintarget") then
			target = p
			break
		end
	end
	local save = self:getCardsNum("Analeptic") + self:getCardsNum("peach")
	local n = self.player:getHandcardNum() - self.player:getMaxCards()
	if self.player:isWounded() then
		if n <= 1 then return true end
		if self.player:getMaxCards() + 1 >= save then return true end
		if self.player:containsTrick("indulgence") and self.player:getHp() <= 1 and self:getCardsNum("Nullification") < 1 then return true end
	end
	if not target then
		return false 
	elseif target then
		if self:isEnemy(target) and n <= 2 then return true end
	end
	return false
end

sgs.ai_skill_choice["nyarz_jinjin"] = function(self, choices, data)
	local target = nil
	for _,p in sgs.qlist(self.room:getAlivePlayers()) do
		if p:hasFlag("nyarz_jinjintarget") then
			target = p
			break
		end
	end
	if target and self:isEnemy(target) and target:getHp() <= 1 and self.player:getLostHp() < 2 then
		for _,choice in ipairs(choices:split("+")) do
			if string.find(choice, "damage") then
				return choice
			end
		end
	end
	if (self.player:getLostHp() >= 2) or (not target) then
		for _,choice in ipairs(choices:split("+")) do
			if string.find(choice, "recover") then
				return choice
			end
		end
	end
	if target and self:isEnemy(target) then
		for _,choice in ipairs(choices:split("+")) do
			if string.find(choice, "damage") then
				return choice
			end
		end
	end
	for _,choice in ipairs(choices:split("+")) do
		return choice
	end
end

--固势

local nyarz_gushi_skill = {}
nyarz_gushi_skill.name = "nyarz_gushi"
table.insert(sgs.ai_skills, nyarz_gushi_skill)
nyarz_gushi_skill.getTurnUseCard = function(self, inclusive)
	local card = nil
	if self.player:getMark("&nyarz_gushi-PlayClear") == 0 then
		card = sgs.Sanguosha:cloneCard("peach", sgs.Card_SuitToBeDecided, -1)
	elseif self.player:getMark("&nyarz_gushi-PlayClear") == 1 then
		card = sgs.Sanguosha:cloneCard("ex_nihilo", sgs.Card_SuitToBeDecided, -1)
	elseif self.player:getMark("&nyarz_gushi-PlayClear") == 2 then
		card = sgs.Sanguosha:cloneCard("duel", sgs.Card_SuitToBeDecided, -1)
	end
	if card then card:setSkillName("nyarz_gushi")
	else return end
	card:deleteLater()
	if card and card:isAvailable(self.player) then
		local card_str = nil
		if self.player:getMark("&nyarz_gushi-PlayClear") == 0 then
			card_str = string.format("peach:nyarz_gushi[%s:%s]=.", "no_suit", 0)
		elseif self.player:getMark("&nyarz_gushi-PlayClear") == 1 then
			card_str = string.format("ex_nihilo:nyarz_gushi[%s:%s]=.", "no_suit", 0)
		elseif self.player:getMark("&nyarz_gushi-PlayClear") == 2 then
			card_str = string.format("duel:nyarz_gushi[%s:%s]=.", "no_suit", 0)
		end
		local usec = sgs.Card_Parse(card_str)
		return usec
	end
end

sgs.ai_card_priority.nyarz_gushi = function(self,card)
	if card:getSkillName() == "nyarz_gushi"
	then
		if self.useValue
		then return 1 end
		return 0.08
	end
end

sgs.ai_use_priority.nyarz_gushi = sgs.ai_use_priority.Peach + 0.1

--狼顾

sgs.ai_skill_askforag["nyarz_langgu"] = function(self, card_ids)
	local target = nil
	for _,p in sgs.qlist(self.room:getAlivePlayers()) do
		if p:hasFlag("nyarz_langgutarget") then
			target = p
			break
		end
	end
	local can = false
	for _,id in ipairs(card_ids) do
		local card = sgs.Sanguosha:getCard(id)
		if card:getSuitString() == "spade" and card:getNumber() >= 2 and card:getNumber() <= 9 then
			can = true
		end
	end
	if not can  then
		local choosecards = {}
		for _,id in ipairs(card_ids) do
			local card = sgs.Sanguosha:getCard(id)
			table.insert(choosecards,card)
		end

		--self:sortByCardNeed(choosecards)
		self:sortByKeepValue(choosecards, true)
    	return choosecards[#choosecards]:getEffectiveId()
	else 
		if self:isEnemy(target) then
			for _,id in ipairs(card_ids) do
				local card = sgs.Sanguosha:getCard(id)
				if card:getSuitString() == "spade" and card:getNumber() >= 2 and card:getNumber() <= 9 then
				else return id end
			end
		else
			for _,id in ipairs(card_ids) do
				local card = sgs.Sanguosha:getCard(id)
				if card:getSuitString() == "spade" and card:getNumber() >= 2 and card:getNumber() <= 9 then
					return id 
				end
			end
		end
	end
end

--义争

local nyarz_yizheng_skill = {}
nyarz_yizheng_skill.name = "nyarz_yizheng"
table.insert(sgs.ai_skills, nyarz_yizheng_skill)
nyarz_yizheng_skill.getTurnUseCard = function(self, inclusive)
	if self.player:hasUsed("#nyarz_yizheng") then return end
	return sgs.Card_Parse("#nyarz_yizheng:.:")
end

sgs.ai_skill_use_func["#nyarz_yizheng"] = function(card, use, self)
	local max_card = self:getMaxCard()
	if not max_card then return end
	local point = max_card:getNumber()
	if self.player:hasSkill("tianbian") and max_card:getSuit() == sgs.Card_Heart then point = 13 end
	if (((self.player:getHp() <= 2) or (self.room:getTag("SwapPile"):toInt() ~= 0)) and point >=10) or point >= 7 or (self.player:getHp() > 2 and self.room:getTag("SwapPile"):toInt() == 0) then
		self:sort(self.enemies, "handcard")
		for _, p in ipairs(self.enemies) do
			if not self.player:canPindian(p) --[[or self:doNotDiscard(p, "h")]] then continue end
			local card_str = string.format("#nyarz_yizheng:.:->%s",p:objectName())
			local acard = sgs.Card_Parse(card_str)
			assert(acard)
			use.card = acard
			if use.to then
				use.to:append(p)
			end
			return
		end
	end
end

function sgs.ai_skill_pindian.nyarz_yizheng(minusecard, self, requestor)
	local maxcard = self:getMaxCard()
	return self:isFriend(requestor) and self:getMinCard() or ( maxcard:getNumber() < 6 and  minusecard or maxcard )
end

sgs.ai_use_priority.nyarz_yizheng = 6
sgs.ai_use_value.nyarz_yizheng = 2
sgs.ai_card_intention["#nyarz_yizheng"] = 50

--让节

sgs.ai_skill_invoke.nyarz_rangjie = function(self, data)
	if not self.room:canMoveField("ej") and not self:canDraw() then return false end
	if self:canDraw() then return true end
	local from, card, to = self:moveField()
	if from and card and to then return true end
	return false
end

sgs.ai_skill_choice.nyarz_rangjie = function(self, choices)
	choices = choices:split("+")
	if table.contains(choices, "move") then
		local from, card, to = self:moveField()
		if from and card and to then return "move" end
		return "draw"
	else
		return "hand"
	end
end

sgs.ai_skill_use["@@nyarz_rangjie"] = function(self, prompt)
	local card_ids = self.player:getTag("nyarz_rangjiecards"):toIntList()
	local cards = {}
	for _,id in sgs.qlist(card_ids) do
		table.insert(cards,sgs.Sanguosha:getCard(id))
	end
	--self:sortByCardNeed(cards)
	self:sortByKeepValue(cards)
	local card_str = "#nyarz_rangjie:"..cards[#cards]:getEffectiveId()..":"
	return card_str
end

sgs.ai_skill_playerchosen.nyarz_rangjie = function(self, targets)
	self:sort(self.friends, "defense")
	return self.friends[1]
end

sgs.ai_playerchosen_intention.nyarz_rangjie = function(self, from, to)
	if from:hasFlag("nyarz_rangjiejud") then
		sgs.updateIntention(from, to, 60)
	else
		sgs.updateIntention(from, to, -60)
	end
end

--奸雄

sgs.ai_skill_choice["nyarz_jianxiong"] = function(self, choices, data)
	choices = choices:split("+")
	if self.player:getLostHp() <= 2 and self.player:getHandcardNum() <= 2 then
		return "draw"
	end
	if table.contains(choices, "recover") then
		return "recover"
	end
	return choices[1]
end

--寤寐

sgs.ai_skill_playerchosen.nyarz_wumei = function(self,players)
	local destlist = players
    destlist = sgs.QList2Table(destlist) -- 将列表转换为表
	self:sort(destlist,"handcard",true)
	for _,target in sgs.list(destlist)do
		if self:isFriend(target) and target:getHandcardNum() > self.player:getHandcardNum() + 2
		then return target end
	end
	return self.player
end

sgs.ai_playerchosen_intention.nyarz_wumei = function(self, from, to)
	sgs.updateIntention(from, to, -100)
end

--占梦

sgs.ai_skill_invoke.nyarz_zhanmeng = function(self,data)
	local allchoices = {"recover", "draw", "discard"}
    local choices = {}
    for _,cc in ipairs(allchoices) do
        if self.player:getMark("nyarz_zhanmeng"..cc.."-Clear") == 0 then
            table.insert(choices, cc)
        end
    end
	if table.contains(choices, "recover") then
		local wumeiextra = false
		local wounded = false
		local danger = false
		local nofaceup = false
		local chained = false
		for _,p in sgs.qlist(self.room:getAlivePlayers()) do
			if p:getMark("&nyarz_wumei-SelfClear") > 0 then wumeiextra = true end
			if self:isFriend(p) then
				if p:isWounded() then
					wounded = true
					if p:getHp() == 1 then danger = true end
				end
				if p:isChained() then chained = true end
				if not p:faceUp() then nofaceup = true end
			end
		end
		if nofaceup or ((not wumeiextra) and wounded) or chained or (wumeiextra and danger) then return true end
	end
	if table.contains(choices, "draw") then return true end
	if table.contains(choices, "discard") then
		for _,p in sgs.qlist(self.room:getOtherPlayers(self.player)) do
			if self:isEnemy(p) and p:canDiscard(p, "he") then return true end
		end
	end
	return false
end

sgs.ai_skill_choice.nyarz_zhanmeng = function(self,choices,data)
	local items = choices:split("+")

	local wumeiextra = false
	local wounded = false
	local danger = false
	local nofaceup = false
	local chained = false
	for _,p in sgs.qlist(self.room:getAlivePlayers()) do
		if p:getMark("&nyarz_wumei-SelfClear") > 0 then wumeiextra = true end
		if self:isFriend(p) then
			if p:isWounded() then
				wounded = true
				if p:getHp() == 1 then danger = true end
			end
			if p:isChained() then chained = true end
			if not p:faceUp() then nofaceup = true end
		end
	end
		
	if table.contains(items, "recover") then
		if nofaceup or danger then return "recover" end
	end

	if table.contains(items, "draw") and wumeiextra then return "draw" end

	if table.contains(items, "discard") then
		for _,p in ipairs(self.enemies) do
			if p:canDiscard(p, "he") then return "discard" end
		end
	end

	if table.contains(items, "recover") then
		if wounded and (not wumeiextra) then return "recover" end
	end

	if table.contains(items, "draw") then return "draw" end

	if table.contains(items, "recover") then
		if chained then return "recover" end
	end

	return items[math.random(1, #items)]
end

sgs.ai_playerchosen_intention.nyarz_zhanmeng = function(self, from, to)
	if from:hasFlag("nyarz_zhanmenggood") then
		sgs.updateIntention(from, to, -80)
	else
		sgs.updateIntention(from, to, 100)
	end
end

sgs.ai_skill_playerchosen.nyarz_zhanmeng = function(self, targets)
	if self.player:hasFlag("nyarz_zhanmenggood") then
		for _,p in sgs.qlist(targets) do
			if self:isFriend(p) and (not p:faceUp()) then return p end
		end
		local min = -1
		local target = nil
		for _,p in sgs.qlist(targets) do
			if self:isFriend(p) and ((min == - 1) or p:getHp() < min) and p:isWounded() then 
				target = p
				min = p:getHp()
			end
		end
		if target then return target end
		for _,p in sgs.qlist(targets) do
			if self:isFriend(p) and p:isChained() then return p end
		end
	else
		self:sort(self.enemies, "defense")
		for _,p in ipairs(self.enemies) do
			if p:canDiscard(p, "he") then return p end
		end
		for _,p in sgs.qlist(targets) do
			if not self:isFriend(p) then return p end
		end
	end
end

--龙怒

local nyarz_longnu_skill={}
nyarz_longnu_skill.name="nyarz_longnu"
table.insert(sgs.ai_skills, nyarz_longnu_skill)
nyarz_longnu_skill.getTurnUseCard = function(self)
	local cards = sgs.QList2Table(self.player:getCards("h"))
	self:sortByUseValue(cards,true)
	for _, card in ipairs(cards) do

		local slash = nil

		if card:isRed() and ((self.player:getMark("&nyarz_longnu+:+fire_slash-PlayClear") > 0) or (self.player:getMark("&nyarz_longnuall-PlayClear") > 0) ) then
			slash = sgs.Sanguosha:cloneCard("fire_slash", sgs.Card_SuitToBeDecided, -1)
			slash:addSubcard(card)
			slash:setSkillName("nyarz_longnu")
			if not slash:isAvailable(self.player) then slash = nil end
		end

		if card:isBlack() and ((self.player:getMark("&nyarz_longnu+:+thunder_slash-PlayClear") > 0) or (self.player:getMark("&nyarz_longnuall-PlayClear") > 0) ) then
			slash = sgs.Sanguosha:cloneCard("thunder_slash", sgs.Card_SuitToBeDecided, -1)
			slash:addSubcard(card)
			slash:setSkillName("nyarz_longnu")
			if not slash:isAvailable(self.player) then slash = nil end
		end

		if slash and card:isRed() then
			return sgs.Card_Parse(("fire_slash:nyarz_longnu[%s:%s]=%d"):format(card:getSuitString(), card:getNumberString(), card:getId()))
		elseif slash and card:isBlack() then
			return sgs.Card_Parse(("thunder_slash:nyarz_longnu[%s:%s]=%d"):format(card:getSuitString(), card:getNumberString(), card:getId()))
		end
	end
end

sgs.ai_skill_choice["nyarz_longnu"] = function(self, choices, data)
	local n = self.player:getHp() + self:getCardsNum("Peach") + self:getCardsNum("Analeptic")
	if #self.enemies > 0 and n > 1 and self.player:getMaxHp() > 2 then
		self:sort(self.enemies, "defense")
		for _,p in ipairs(self.enemies) do
			if p:getHp() <= 2 then
				return "all"
			elseif p:getHandcardNum() < 2 and p:getHp() <= 3 then
				return "all"
			end
		end
		for _,cc in sgs.qlist(self.player:getHandcards()) do
			if cc:objectName() == "crossbow" then return "all" end
		end
		for _,cc in sgs.qlist(self.player:getEquips()) do
			if cc:objectName() == "crossbow" then return "all" end
		end
	end
	if self.player:getLostHp() < 3 and self.player:getHp() > 1 then return "red" end
	if self.player:getLostHp() >= 3 then return "black" end
	if self.player:getHp() == 1 and (self:getCardsNum("Peach") + self:getCardsNum("Analeptic") > 0) then return "red" end
	if self.player:getHp() == 1 and self.player:isWounded() then return "black" end
	if self.player:getMaxHp() == 1 then return "red" end
	choices = choices:split("+")
	table.removeOne(choices, "all")
	return  choices[math.random(1, #choices)]
end

--结营

sgs.ai_skill_playerchosen.nyarz_jieyingY = function(self, targets)
	for _,p in sgs.qlist(targets) do
		if self:isEnemy(p) then return p end
	end
	for _,p in sgs.qlist(targets) do
		if not self:isFriend(p) then return p end
	end
	for _,p in sgs.qlist(targets) do
		return p
	end
end

sgs.ai_playerchosen_intention.nyarz_jieyingY = function(self, from, to)
	sgs.updateIntention(from, to, 30)
end

--认父

sgs.ai_skill_playerchosen.nyarz_renfu = function(self, targets)
	if self.player:hasFlag("xiaoyifu") then
		for _,p in sgs.qlist(targets) do
			if self:isEnemy(p) then return p end
		end
		return nil
	end
	local max = -1
	local yifu = nil
	for _,p in sgs.qlist(targets) do
		if self:isEnemy(p) and (max == -1 or (p:getHandcardNum() + p:getEquips():length() > max)) then
			yifu = p
			max = p:getHandcardNum() + p:getEquips():length()
		end
	end
	if yifu then return yifu end
	for _,p in sgs.qlist(targets) do
		return p
	end
end

sgs.ai_playerchosen_intention.nyarz_renfu = function(self, from, to)
	sgs.updateIntention(from, to, 80)
end

sgs.ai_skill_invoke.nyarz_renfu = function(self, data)
	local target = nil
	for _,p in sgs.qlist(self.room:getOtherPlayers(player)) do
		if p:hasFlag("old_yifuta") then
			target = p
			break
		end
	end
	if target and (not self:isFriend(target)) then return true end
	return false
end

--射戟

sgs.ai_skill_invoke.nyarz_sheji = function(self, data)
	local from = nil
	local to = nil
	for _,p in sgs.qlist(self.room:getOtherPlayers(player)) do
		if p:hasFlag("nyarz_shejifrom") then
			from = p
		elseif p:hasFlag("nyarz_shejito") then
			to = p
		end
	end
	if (not self:isFriend(from)) and (not self:isEnemy(to)) then return true end
	return false
end

--内伐

sgs.ai_skill_playerchosen.nyarz_neifa = function(self, targets)
	if self.player:hasSkill("nyarz_neifa") then
		for _,p in sgs.qlist(targets) do
			if self:isFriend(p) and p:getJudgingArea():length() > 0 then return p end
		end
		for _,p in sgs.qlist(targets) do
			if self:isEnemy(p) and p:getEquips():length() > 0 then return p end
		end
		for _,p in sgs.qlist(targets) do
			if self:isEnemy(p) and p:getMark("&nyarz_neifa") > 0 then return p end
		end
		for _,p in sgs.qlist(targets) do
			if not self:isFriend(p) then return p end
		end
		for _,p in sgs.qlist(targets) do
			return p
		end
	else
		for _,p in sgs.qlist(targets) do
			if self:isFriend(p) and p:getJudgingArea():length() > 0 then return p end
		end
		for _,p in sgs.qlist(targets) do
			if not self:isFriend(p) then return p end
		end
		if self.player:getHandcardNum() > 1 then return self.player end
		return nil
	end
end

sgs.ai_playerchosen_intention.nyarz_neifa = function(self, from, to)
	if to:getJudgingArea():length() > 0 then
		sgs.updateIntention(from, to, -40)
	else
		sgs.updateIntention(from, to, 40)
	end
end

--归心

sgs.ai_skill_askforag["nyarz_guixin"] = function(self, card_ids)
	local cards = {}
	for _,id in ipairs(card_ids) do
		local card = sgs.Sanguosha:getCard(id)
		table.insert(cards, card)
	end
	--self:sortByCardNeed(cards)
	self:sortByKeepValue(cards)
    return cards[1]:getEffectiveId()
end


--骁锐

sgs.ai_skill_invoke.nyarz_xiaorui = function(self, data)
	local target = nil
	for _,p in sgs.qlist(self.room:getAlivePlayers()) do
		if p:hasFlag("nyarz_xiaoruitarget") then
			target = p
			break
		end
	end
	if self:isEnemy(target) then return true end
	return false
end

sgs.ai_skill_use["@@nyarz_xiaorui"] = function(self, prompt)
	local target = nil
	for _,p in sgs.qlist(self.room:getAlivePlayers()) do
		if p:hasFlag("nyarz_xiaoruitarget") then
			target = p
			break
		end
	end
	if not target then return "." end
	local cards = sgs.QList2Table(target:getCards("h"))
	self:sortByKeepValue(cards, inverse)
	if #cards > 0 then
		return "#nyarz_xiaorui:"..cards[#cards]:getEffectiveId()..":"
	end
	return "."
end

--缮甲

sgs.ai_skill_invoke.nyarz_shanjia = true

sgs.ai_skill_use["@@nyarz_shanjia"] = function(self, prompt)
	local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
    slash:setSkillName("nyarz_shanjia")

	--local use = self:aiUseCard(slash)
	local use = {isDummy=true,to=sgs.SPlayerList()}
    self:useCardByClassName(slash, use)
	local targets = {}
	if use.to then
		for _,p in sgs.qlist(use.to) do
			table.insert(targets, p:objectName())
		end
	end
    slash:deleteLater()

	if #targets > 0 then
		local card_str = string.format("#nyarz_shanjia:.:->%s",  table.concat(targets, "+"))
		return card_str
	end
	return "."
end

--迂志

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

sgs.ai_skill_discard.nyarz_yuzhi = function(self,max,min)
	local cards = self.player:getHandcards()
	cards = sgs.QList2Table(cards)
	local n = self.player:getHp()
	self:sortByUseValue(cards)
	local max = -1
	local show = {}
	local special = nil
	for _,card in ipairs(cards) do
		local name_number = utf8len(sgs.Sanguosha:translate(card:objectName()))
		if card:isKindOf("Slash") then name_number = 1 end
		if name_number > max and name_number <= self.player:getHp() then 
			max = name_number
			special = card
		end
	end
	if special then
		table.insert(show, special:getEffectiveId())
		return show
	end
	for _,card in ipairs(cards) do
		table.insert(show, card:getEffectiveId())
		return show
	end
end

--挟术

sgs.ai_skill_use["@@nyarz_xieshu"] = function(self, prompt)
	local cards = self.player:getCards("he")
	cards = sgs.QList2Table(cards)
	self:sortByKeepValue(cards)

	local n = self.player:getMark("nyarz_xieshu")
	if #cards < n then return "."end
	if (n > self.player:getLostHp() + 1) and self.player:getHp() ~= 1 and self.player:getHandcardNum() < 8 then return "." end
	
	local target = nil
	if self.player:getHp() == 1 and (self:getCardsNum("Analeptic") + self:getCardsNum("Peach") < 1) then
		target = self.player
	end

	if not target then
		if #self.enemies == 0 then return "." end
		self:sort(self.enemies, "hp")
		target = self.enemies[1]
	end

	local usecards = {}
	for _,card in ipairs(cards) do
		if #usecards < n then
			table.insert(usecards, card:getEffectiveId())
		else
			break
		end
	end

	if target then
		local card_str = string.format("#nyarz_xieshu:%s:->%s", table.concat(usecards, "+"), target:objectName())
		return card_str
	else
		return "."
	end
end

sgs.ai_card_intention.nyarz_xieshu = 50

--谋烈弓

sgs.ai_skill_invoke.lgliegong = function(self, data)
	local target = data:toPlayer()
	return self:isEnemy(target)
end

sgs.ai_skill_discard.lgliegong = function(self,max,min)
	local cards = sgs.QList2Table(self.player:getCards("he"))
	self:sortByKeepValue(cards)
	local dis = {}
	if #cards == 0 then return dis end
	if self.player:containsTrick("indulgence") and (self.player:getHandcardNum() > (self.player:getMaxCards() - 2)) then
		local n = self.player:getHandcardNum() - self.player:getMaxCards() + 3
		local handcards = sgs.QList2Table(self.player:getCards("h"))
		self:sortByKeepValue(handcards)
		for _,card in ipairs(handcards) do
			table.insert(dis, card:getEffectiveId())
			n = n - 1
			if n <= 0 then break end
		end
	elseif self:getCardsNum("Slash") == 0 then
		table.insert(dis, cards[1]:getEffectiveId())
	end
	return dis
end
