-- AI
local function findPlayerByFlag(room, flag)
    for _,player in sgs.qlist(room:getAlivePlayers()) do
        if player:hasFlag(flag) then return player end
    end
    return nil
end

--厚禄

sgs.ai_skill_invoke.nyarz_houlu = function(self, data)
    local target = data:toPlayer()
    if not self:isFriend(target) then return false end
    if target:getHp() == 1 then return false end
    if target:containsTrick("indulgence") then return false end
    if target:objectName() == self.player:objectName() then 
        return self.player:getHp() > 1 or self:getCardsNum("Peach") > 1 or self:getCardsNum("Analeptic") > 1
    end
    return target:getHp() >= 3 and target:getHandcardNum() <= 8
end

--拒降

sgs.ai_skill_invoke.nyarz_juxiang = function(self, data)
    local target = nil
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:hasFlag("nyarz_juxiangtarget") then
            target = p
            break
        end
    end
    if not target then return false end
    return self:isEnemy(target)
end

--佯解

sgs.ai_skill_use["@@nyarz_yangjie"] = function(self, prompt)
    local targets = {}
    local qtargets = sgs.PlayerList()
    local all = sgs.QList2Table(self.room:getOtherPlayers(self.player))
    self:sort(all, "defense")
    local slash = sgs.Sanguosha:cloneCard("fire_slash", sgs.Card_SuitToBeDecided, -1)
    slash:setSkillName("nyarz_yangjie")

    for _,p in ipairs(all) do
        if self:isFriend(p) and p:getHp() == 1 then
            if slash:targetFilter(qtargets, p, self.player) and (not self.player:isProhibited(p, slash, qtargets)) then
                table.insert(targets, p:objectName())
                qtargets:append(p)      
            end
        end
    end

    if #targets == 0 then
        --local use = self:aiUseCard(slash)
        local use = {isDummy=true,to=sgs.SPlayerList()}
        self:useCardByClassName(slash, use)
        if use.to then
            for _,p in sgs.qlist(use.to) do
                table.insert(targets, p:objectName())
            end
        end
    end

    if #targets > 0 then
        local card_str = string.format("#nyarz_yangjie:.:->%s", table.concat(targets, "+"))
        return card_str
    end
    return "."
end

sgs.ai_skill_choice["nyarz_yangjie"] = function(self, choices, data)
	local target = self.player:getTag("nyarz_yangjieto"):toPlayer()
    choices = choices:split("+")
    if self:isFriend(target) then
        for _,p in ipairs(choices) do
            if string.find(p, "recover") then return p end
        end
    end
    for _,p in ipairs(choices) do
        if string.find(p, "damage") then return p end
    end
    return choices[math.random(1, #choices)]
end

--急进

local nyarz_jijin_skill = {}
nyarz_jijin_skill.name = "nyarz_jijin"
table.insert(sgs.ai_skills, nyarz_jijin_skill)
nyarz_jijin_skill.getTurnUseCard = function(self, inclusive)
    if self.player:getMark("nyarz_jijinused-Clear") > 0 then return end
    local patterns = {"nullification", "snatch", "duel", "dismantlement", "fire_attack", "amazing_grace", "savage_assault", "archery_attack", "ex_nihilo", "god_salvation", "iron_chain"}
    for _,p in ipairs(patterns) do
        if self.player:getMark("nyarz_jijin_juguan_remove_"..p) == 0 then
            local card = sgs.Sanguosha:cloneCard(p, sgs.Card_SuitToBeDecided, -1)
            card:setSkillName("nyarz_jijin")
            card:deleteLater()
            --local d = self:aiUseCard(card)
            local d = {isDummy=true,to=sgs.SPlayerList()}
            self:useCardByClassName(card, d)
            sgs.ai_use_priority.nyarz_jijin = sgs.ai_use_priority[card:getClassName()]
            self.nyarz_jijin_to = d.to
			if d.card and d.to
			and card:isAvailable(self.player) and self:getCardsNum(card:getClassName()) == 0
			then return sgs.Card_Parse("#nyarz_jijin:.:"..p) end
        end
    end
end

sgs.ai_skill_use_func["#nyarz_jijin"] = function(card,use,self)
	if self.nyarz_jijin_to
	then
		use.card = card
		if use.to then use.to = self.nyarz_jijin_to end
	end
end

sgs.ai_use_priority.nyarz_jijin = 3.8

sgs.ai_skill_playerchosen.nyarz_jijin = function(self, targets)
    self:sort(self.friends, "handcard")
    for _,p in ipairs(self.friends) do
        if self.player:objectName() ~= p:objectName() then return p end
    end
    return nil
end

sgs.ai_playerchosen_intention.nyarz_jijin = function(self, from, to)
	sgs.updateIntention(from, to, -80)
end

--肃然

sgs.ai_skill_playerschosen.nyarz_suran = function(self, targets, max, min)
    local selected = sgs.SPlayerList()
    self:sort(self.friends, "handcard")
    selected:append(self.friends[#self.friends])
    self:sort(self.friends, "defense")

    for _,p in ipairs(self.friends) do
        if p:getJudgingArea():length() > 0 and (not selected:contains(p)) then
            selected:append(p)
            break
        end
    end

    if selected:length() < 2 then
        for _,p in ipairs(self.friends) do
            if (not selected:contains(p)) then
                selected:append(p)
                break
            end
        end
    end

    if #self.enemies  == 0 then return selected end

    self:sort(self.enemies, "handcard")
    if not selected:contains(self.enemies[#self.enemies]) then
        selected:append(self.enemies[#self.enemies])
    end
    for _,p in ipairs(self.enemies) do
        if not selected:contains(p) then
            selected:append(p)
            break
        end
    end
    return selected
end

sgs.ai_skill_choice["nyarz_suran"] = function(self, choices, data)
    local target = nil
    choices = choices:split("+")
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:hasFlag("nyarz_suran") then 
            target = p
            break
        end
    end
    if self:isFriend(target) then
        self:sort(self.friends, "handcard")
        if target:objectName() == self.friends[#self.friends]:objectName() then
            for _,p in ipairs(choices) do
                if string.find(p, "discard") then
                    return p
                end
            end
        end
        if target:getJudgingArea():length() > 0 then
            for _,p in ipairs(choices) do
                if string.find(p, "judge") then
                    return p
                end
            end
        end
        for _,p in ipairs(choices) do
            if string.find(p, "judge") or string.find(p, "discard") then
                return p
            end
        end
    end

    if self:isEnemy(target) then
        if #self.enemies ~= 0 then 
            self:sort(self.enemies, "handcard")
            if target:objectName() == self.enemies[#self.enemies]:objectName() then
                for _,p in ipairs(choices) do
                    if string.find(p, "play") then
                        return p
                    end
                end
            end
        end
        for _,p in ipairs(choices) do
            if string.find(p, "draw") or string.find(p, "play") then
                return p
            end
        end
    end
    return choices[math.random(1, #choices)]
end

--举尉

sgs.ai_skill_playerchosen.nyarz_juwei = function(self, targets)
    for _,p in sgs.qlist(targets) do
        if self:isFriend(p) then
            return p
        end
    end
    return nil
end

sgs.ai_playerchosen_intention.nyarz_juwei = function(self, from, to)
	sgs.updateIntention(from, to, -80)
end

--影附

sgs.ai_skill_choice["nyarz_yingfu"] = function(self, choices, data)
    choices = choices:split("+")
    local n = self.player:getMark("nyarz_yingfucards")
    local target = data:toPlayer()
    if not self:isFriend(target) then
        if n <= 1 then
            for _,p in ipairs(choices) do
                if string.find(p, "all") then
                    return p
                end
            end
        else
            for _,p in ipairs(choices) do
                if string.find(p, "give") then
                    return p
                end
            end
        end
    end
    if self:isFriend(target) then
        if math.random(1, 3) == 1 then
            for _,p in ipairs(choices) do
                if string.find(p, "all") then
                    return p
                end
            end
        else
            for _,p in ipairs(choices) do
                if string.find(p, "give") then
                    return p
                end
            end
        end
    end
    return choices[math.random(1, #choices)]
end

--封烧

sgs.ai_skill_playerchosen.nyarz_fengshao = function(self, targets)
    for _,p in sgs.qlist(targets) do
        if self:isFriend(p) and (not p:faceUp()) then
            return p
        end
        if self:isFriend(p) and p:getMark("nyarz_fengshaofrom"..self.player:objectName().."-Clear") > 0 then
            return p
        end
    end
    if not self.player:faceUp() then return self.player end
    local enemies = {}
    local unknown = {}
    for _,p in sgs.qlist(targets) do
        if self:isEnemy(p) then
            table.insert(enemies, p)
        elseif (not self:isFriend(p)) and (not self:isEnemy(p)) then
            table.insert(unknown, p)
        end
    end
    if #enemies > 0 then
        self:sort(enemies, "hp")
        for _,p in ipairs(enemies) do
            if p:getMark("nyarz_fengshaofrom"..self.player:objectName().."-Clear") == 0 then
                return p
            end
        end
        for _,p in ipairs(enemies) do
            if p:getMark("nyarz_fengshaofrom"..self.player:objectName().."-Clear") > 0 and ((not p:isWounded()) or (p:faceUp())) then
                return p
            end
        end
    end
    if #unknown > 0 then
        self:sort(unknown, "defense")
        for _,p in ipairs(enemies) do
            if p:getMark("nyarz_fengshaofrom"..self.player:objectName().."-Clear") == 0 then
                return p
            end
        end
        for _,p in ipairs(enemies) do
            if p:getMark("nyarz_fengshaofrom"..self.player:objectName().."-Clear") > 0 and ((not p:isWounded()) or (p:faceUp())) then
                return p
            end
        end
    end
    if self.player:getMark("nyarz_fengshaofrom"..self.player:objectName().."-Clear") == 0 and (self.player:getHp() > 1) then
        return self.player
    elseif self.player:getMark("nyarz_fengshaofrom"..self.player:objectName().."-Clear") > 0 then
        return self.player
    end
    for _,p in sgs.qlist(targets) do
        if p:getMark("nyarz_fengshaofrom"..self.player:objectName().."-Clear") == 0 and ((not self:isFriend(p)) or (self:isFriend(p) and p:getHp() > 1 and self.player:getHp() == 1)) then
            return p
        end
    end

    return self.player
end

sgs.ai_playerchosen_intention.nyarz_fengshao = function(self, from, to)
    if to:getMark("nyarz_fengshaofrom"..self.player:objectName().."-Clear") > 0 then
	    sgs.updateIntention(from, to, -20)
    else
        sgs.updateIntention(from, to, 80)
    end
end

sgs.ai_skill_choice["nyarz_fengshao"] = function(self, choices, data)
    choices = choices:split("+")
    local target = data:toPlayer()
    if self:isFriend(target) then
        if not target:faceUp() then
            for _,choice in ipairs(choices) do
                if string.find(choice, "renew") or string.find(choice, "turn") then
                    return choice
                end
            end
        end
        if target:getHp() > 1 then
            for _,choice in ipairs(choices) do
                if string.find(choice, "damage")  then
                    return choice
                end
            end
        else 
            for _,choice in ipairs(choices) do
                if string.find(choice, "turn")  then
                    return choice
                end
            end
        end
        if target:isWounded() then
            for _,choice in ipairs(choices) do
                if string.find(choice, "recover")  then
                    return choice
                end
            end
        end
    end
    if not self:isFriend(target) then
        for _,choice in ipairs(choices) do
            if string.find(choice, "damage")  then
                return choice
            end
        end
        if target:faceUp() then
            for _,choice in ipairs(choices) do
                if string.find(choice, "turn") or string.find(choice, "renew") then
                    return choice
                end
            end
        end
        if not target:isWounded() then
            for _,choice in ipairs(choices) do
                if string.find(choice, "recover")  then
                    return choice
                end
            end
        end
    end
    return choices[math.random(1, #choices)]       
end


--鼓舌

sgs.ai_skill_discard.nyarz_gushe = function(self,max,min)
	local cards = sgs.QList2Table(self.player:getCards("h"))
	self:sortByKeepValue(cards)
	local dis = {}
    if #cards == 0 then return dis end
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:hasFlag("nyarz_gushetarget") then
            if self:isFriend(p) then return dis end
            break
        end
    end
	table.insert(dis,cards[1]:getEffectiveId())
	return dis
end

local nyarz_gushe_skill={}
nyarz_gushe_skill.name="nyarz_gushe"
table.insert(sgs.ai_skills,nyarz_gushe_skill)
nyarz_gushe_skill.getTurnUseCard=function(self,inclusive)
	local card = self:getMaxCard()
	if not card then return end
	if card:getNumber() + self.player:getMark("&nyarz_gushe")*2 <= 11  and self.player:getHp() == 1 then return end
	if card:getNumber() + self.player:getMark("&nyarz_gushe")*2 <= 6 then return end
	for _,enemy in ipairs(self.enemies)do
		if self.player:canPindian(enemy) then
			return sgs.Card_Parse("#nyarz_gushe:.:")
		end
	end
end

sgs.ai_skill_use_func["#nyarz_gushe"] = function(card, use, self)
	local max_card = self:getMaxCard()
	if not max_card then return end
	self.nyarz_gushe_card = max_card:getEffectiveId()
	self:sort(self.enemies,"handcard")
	local tos = sgs.SPlayerList()
	for _,enemy in ipairs(self.enemies)do
		if self.player:canPindian(enemy) and tos:length() < 3 and enemy:getMark("nyarz_gushe_disable-Clear") == 0 then
			tos:append(enemy)
		end
	end
	if tos:isEmpty() then return end
	use.card = card
	if use.to then use.to = tos end
end

sgs.ai_card_intention.nyarz_gushe = function(self, card, from, tos)
    for _,to in ipairs(tos) do
		sgs.updateIntention(from, to, 80)
	end
end

sgs.ai_use_priority.nyarz_gushe = 7.8
sgs.ai_use_value.nyarz_gushe = sgs.ai_use_value.ExNihilo-0.1


--激词

local function nyarz_jici_patterns(player)
    local names = player:getTag("nyarz_jici_cards"):toString():split("+")
    if not names or (#names <= 0) then
        names = {}
        for c=0,sgs.Sanguosha:getCardCount()-1 do
            c = sgs.Sanguosha:getEngineCard(c)
            if (c:isNDTrick()) and (not table.contains(names, c:objectName())) then
                table.insert(names, c:objectName())
            end
        end
        player:setTag("nyarz_jici_cards", sgs.QVariant(table.concat(names, "+")))
    end
    return names
end

local function nyarz_jici_sort(self, player)
    local names = nyarz_jici_patterns(player)
    local cards = {}
    for _,name in ipairs(names)do
        local c = sgs.Sanguosha:cloneCard(name)
        local mark = "nyarz_jici_juguan_remove_"..name
        if c:isAvailable(player) and player:getMark(mark) == 0 then
            table.insert(cards, c)
        end
    end
    self:sortByUseValue(cards)
    local patterns = {}
    for _,card in ipairs(cards) do
        table.insert(patterns, card:objectName())
        card:deleteLater()
    end
    return patterns
end

local nyarz_jici_skill={}
nyarz_jici_skill.name="nyarz_jici"
table.insert(sgs.ai_skills,nyarz_jici_skill)
nyarz_jici_skill.getTurnUseCard=function(self,inclusive)
    if self.player:getMark("&countjici_usedtimes-Clear") >= self.player:getMark("&nyarz_jici") then return end
	if self.player:getMark("&countjici_usedtimes-Clear") > 4 then return end
    local names = nyarz_jici_sort(self, self.player)
	for _,name in ipairs(names)do
        local c = sgs.Sanguosha:cloneCard(name)
		if c then
         	--local dummy = self:aiUseCard(c)
            local usefunc = self["useCard"..c:getClassName()]
            if not usefunc then continue end

            local dummy = {isDummy=true,to=sgs.SPlayerList()}
            self:useCardByClassName(c, dummy)
    		if dummy.card
	    	and dummy.to
	     	then
	           	if c:canRecast()
				and dummy.to:length()<1
				then continue end
				self.nyarz_jici_to = dummy.to
				sgs.ai_use_priority["#nyarz_jici"] = sgs.ai_use_priority[c:getClassName()]
                return sgs.Card_Parse("#nyarz_jici:.:"..name)
			end
		end
		if c then c:deleteLater() end
	end
end

sgs.ai_skill_use_func["#nyarz_jici"] = function(card, use, self)
	use.card = card
	if use.to then use.to = self.nyarz_jici_to end
end

sgs.ai_guhuo_card.nyarz_jici = function(self,toname,class_name)
	if self.player:getMark("&countjici_usedtimes-Clear") >= self.player:getMark("&nyarz_jici") then return end
    if self.player:getMark("nyarz_jici_juguan_remove_"..toname) > 0 then return end
	local c = sgs.Sanguosha:cloneCard(toname)
	if c then c:deleteLater() end
	if c and c:isNDTrick()
	then
        return "#nyarz_jici:.:"..toname
	end
end

sgs.ai_use_priority["#nyarz_jici"] = 7.8
sgs.ai_use_value["#nyarz_jici"] = 7.8

--崩坏

sgs.ai_skill_choice["nyarz_benghuai"] = function(self, choices, data)
    if self.player:getHp() >= 6 and self.player:getHandcardNum() <= 3 then return "all" end
    if self.player:getLostHp() >= 3 and self.player:getHp() > 1 then return "max" end
    if self.player:getHp() == 1 then
        if self:getCardsNum("Peach") + self:getCardsNum("Analeptic") > 0 then return "hp" end
        for _,card in sgs.qlist(self.player:getHandcards()) do
            if card:getSuit() == sgs.Card_Spade then return "hp" end
        end
        for _,card in sgs.qlist(self.player:getEquips()) do
            if card:getSuit() == sgs.Card_Spade then return "hp" end
        end
        if self.player:getMaxHp() > 1 then return "max" end
    end
    return "hp"
end

--横征

sgs.ai_skill_invoke.nyarz_hengzheng = function(self, data)
    if self.player:getHp() == 1 then
        if self:getCardsNum("Peach") + self:getCardsNum("Analeptic") <= 0 then return false end
        local ends = true
        for _,card in sgs.qlist(self.player:getHandcards()) do
            if card:getSuit() == sgs.Card_Spade then ends = false break end
        end
        for _,card in sgs.qlist(self.player:getEquips()) do
            if card:getSuit() == sgs.Card_Spade then ends = false break end
        end
        if ends then return false end
    end
    local friend,enemy = 0, 0
    for _,p in sgs.qlist(self.room:getOtherPlayers(self.player)) do
        if not p:isNude() then
            if self:isFriend(p) then 
                friend = friend + 1 
            else
                enemy = enemy + 1
            end
        end
    end
    return ((friend < enemy) or (self.player:getHandcardNum() <=3 and friend <= enemy + 1)) and enemy > 1
end

--酒池

local nyarz_jiuchi_skill={}
nyarz_jiuchi_skill.name = "nyarz_jiuchi"
table.insert(sgs.ai_skills,nyarz_jiuchi_skill)
nyarz_jiuchi_skill.getTurnUseCard=function(self,inclusive)
	local cards = self:addHandPile()
	local card
	self:sortByUseValue(cards,true)
	for _,acard in ipairs(cards)  do
		if acard:getSuit()==sgs.Card_Spade then
			card = acard
			break
		end
	end
	if not card then return nil end
	local number = card:getNumberString()
	local card_id = card:getEffectiveId()
	local analeptic = sgs.Card_Parse(("analeptic:nyarz_jiuchi[spade:%s]=%d"):format(number,card_id))
	assert(analeptic)
	if sgs.Analeptic_IsAvailable(self.player,analeptic) then
		return analeptic
	end
end

sgs.ai_view_as.nyarz_jiuchi = function(card,player,card_place)
	local str = sgs.ai_view_as.jiuchi(card,player,card_place)
	if not str or str=="" or str==nil then return end
	return string.gsub(str,"jiuchi","nyarz_jiuchi")
end

function sgs.ai_cardneed.nyarz_jiuchi(to,card,self)
	return sgs.ai_cardneed.jiuchi(to,card,self)
end

sgs.ai_use_priority.nyarz_jiuchi = sgs.ai_use_priority.Analeptic

--险进

sgs.ai_skill_choice["nyarz_xianjin"] = function(self, choices, data)
    local items = choices:split("+")
    if table.contains(items, "nyarz_tuoyu_fengtian") and self.player:getLostHp() > 2 and self:getCardsNum("Peach") > 1 then return "nyarz_tuoyu_fengtian" end
    if table.contains(items, "nyarz_tuoyu_qingqu") and self:getCardsNum("Slash") >= 3 then return "nyarz_tuoyu_qingqu" end
    if table.contains(items, "nyarz_tuoyu_junshan") then return "nyarz_tuoyu_junshan" end
    if table.contains(items, "nyarz_tuoyu_fengtian") then return "nyarz_tuoyu_fengtian" end
    return items[math.random(1, #choices)]
end

--拓域

sgs.ai_skill_choice["nyarz_tuoyu"] = function(self, choices, data)
    local items = choices:split("+")
    if #items == 1 then return items[1] end
    local card = data:toCard()
    if table.contains(items, "nyarz_tuoyu_fengtian") then 
        if card:isKindOf("Peach") or card:isKindOf("god_salvation") then return "nyarz_tuoyu_fengtian" end
        if card:isKindOf("Analeptic") then
            if self.player:getHp() <= 0 or self:getCardsNum("Analeptic") == 0 then return "nyarz_tuoyu_fengtian" end
        end
        if not card:isDamageCard() then table.removeOne(items, "nyarz_tuoyu_fengtian") end
    end
    if #items == 1 then return items[1] end
    if table.contains(items, "nyarz_tuoyu_qingqu") then
        if card:isKindOf("Slash") and self:getCardsNum("Slash") > 0 then return "nyarz_tuoyu_qingqu" end
        if card:isKindOf("Analeptic") and self:getCardsNum("Analeptic") > 0 then return "nyarz_tuoyu_qingqu" end
        table.removeOne(items, "nyarz_tuoyu_qingqu")
    end
    if #items == 1 then return items[1] end
    return items[math.random(1, #choices)]
end

--奇径

sgs.ai_skill_playerchosen.nyarz_qijin = function(self, targets)
    for _,p in sgs.list(targets)do
		local n = 0
		for i=1,#self.friends_noself do
			i = p:getNextAlive(i)
			if self:isFriend(i)
			and i~=self.player
			then n = n+1
			else break end
		end
		if #self.friends_noself-n<2
		and not self:isFriend(p)
		then
			return p
		end
	end
    return nil
end

--摧心

sgs.ai_skill_invoke.nyarz_cuixin = function(self,data)
    return self:isEnemy(data:toPlayer())
end

--挈挟

sgs.ai_skill_choice["nyarz_qiexie"] = function(self, choices, data)
    local items = choices:split("+")
    table.removeOne(items, "cancel")
    return items[math.random(1,#items)]
end

--摧决

sgs.ai_skill_choice["nyarz_cuijue"] = function(self, choices, data)
    local items = choices:split("+")
    local avoid = {"nyarz_cuijue", "nyarz_qiexie"}
    for _,choice in ipairs(avoid) do
        if table.contains(items, choice) then table.removeOne(items, choice) end
    end
    if #items == 0 then return "nyarz_cuijue" end
    return items[math.random(1,#items)]
end

local nyarz_cuijue_skill = {}
nyarz_cuijue_skill.name = "nyarz_cuijue"
table.insert(sgs.ai_skills, nyarz_cuijue_skill)
nyarz_cuijue_skill.getTurnUseCard = function(self, inclusive)
	local skills = self.player:getVisibleSkillList()
    local choices = {}
    local avoid = {"nyarz_cuijue", "nyarz_qiexie"}
    for _,skill in sgs.qlist(skills) do
        if (not skill:isAttachedLordSkill()) and (not table.contains(avoid, skill:objectName())) then
            table.insert(choices, skill:objectName())
            break
        end
    end
    if #choices == 0 then return end
    if math.random(1,4) == 1 and #choices < 2 then return end
	return sgs.Card_Parse("#nyarz_cuijue:.:")
end

sgs.ai_skill_use_func["#nyarz_cuijue"] = function(card, use, self)
	self:updatePlayers()
	if #self.enemies <= 0 then return end
	local target = nil
	self:sort(self.enemies, "hp")
	for _,p in ipairs(self.enemies) do
        if self.player:inMyAttackRange(p) and p:getMark("nyarz_cuijue_"..self.player:objectName().."-Clear") == 0 then 
            target = p 
            break
        end
    end
	if not target then return end
	if target then
		local card_str = "#nyarz_cuijue:.:->"..target:objectName()
		local acard = sgs.Card_Parse(card_str)
		assert(acard)
		use.card = acard
		if use.to then
			use.to:append(target)
		end
	end
end

--勤王

sgs.ai_skill_playerschosen.nyarz_qingwang = function(self, targets, max, min)
    local selected = sgs.SPlayerList()
    local n = max
    if self.player:getHp() > 1 then
        self:sort(self.enemies, "defense")
        for _,enemy in ipairs(self.enemies) do
            if (not enemy:isNude()) then
                selected:append(enemy)
                n = n - 1
            end
            if n <= 0 then return selected end
        end

        self:sort(self.friends, "defense", true)
        for _,friend in ipairs(self.friends) do
            for _,card in sgs.qlist(friend:getHandcards()) do
                if selected:contains(friend) then break end
                if card:isKindOf("Slash") then
                    selected:append(friend)
                    n = n - 1
                    break
                end
            end
            if n <= 0 then return selected end
        end
    else
        self:sort(self.friends, "defense", true)
        for _,friend in ipairs(self.friends) do
            for _,card in sgs.qlist(friend:getHandcards()) do
                if card:isKindOf("Slash") then
                    selected:append(friend)
                    n = n - 1
                    break
                end
            end
            if n <= 0 then return selected end
        end

        self:sort(self.enemies, "defense")
        for _,enemy in ipairs(self.enemies) do
            if (not enemy:isNude()) and (not selected:contains(enemy)) then
                selected:append(enemy)
                n = n - 1
            end
            if n <= 0 then return selected end
        end
    end
    return selected
end

sgs.ai_skill_discard.nyarz_qingwang = function(self,max,min)
    local target = self.room:getTag("ny_qingwang_target"):toPlayer()
    local discard = {}
    local cards = sgs.QList2Table(self.player:getCards("he"))
    self:sortByKeepValue(cards)
    if self:isFriend(target) then
        for _,card in ipairs(cards) do
            if card:isKindOf("Slash") then
                table.insert(discard, card:getEffectiveId())
                return discard
            end
        end
    end
    if #cards > 0 then
        table.insert(discard, cards[1]:getEffectiveId())
    end
    return discard
end

sgs.ai_skill_invoke.nyarz_qingwang = function(self, data)
    local n = 0
    for _,target in sgs.qlist(self.room:getOtherPlayers(self.player)) do
        if target:getMark("nyarz_qingwang_slashto_"..self.player:objectName().."-Clear") > 0 then
            if self:isEnemy(target) then
                n = n - 1
            else
                n = n + 1.2
            end
        end
    end
    return n > 0
end

--战绝

local nyarz_zhanjue_skill = {}
nyarz_zhanjue_skill.name = "nyarz_zhanjue"
table.insert(sgs.ai_skills, nyarz_zhanjue_skill)
nyarz_zhanjue_skill.getTurnUseCard = function(self, inclusive)
    local value = 1.5
	value = value + math.max(1, self.player:getLostHp())
    if self.player:getHp() == 1 then value = value - 4 end

    if self.player:hasSkill("nyarz_qingwang") and self.player:getMark("nyarz_qingwang-Clear") == 0 then
        local n = self.player:getHandcardNum()
        for _,target in ipairs(self.enemies) do
            if (not target:isNude()) then
                n = n - 1
                value = value + 1.5
            end
            if n <= 0 then break end
        end
    end

    if value < 0 then return end

    local usec = {isDummy=true,to=sgs.SPlayerList()}
    local duel = sgs.Sanguosha:cloneCard("duel", sgs.Card_SuitToBeDecided, -1)
    duel:deleteLater()
    self:useCardByClassName(duel, usec)
    if usec.to and usec.to:length() > 0 then
        return sgs.Card_Parse("#nyarz_zhanjue:.:")
    end
end

sgs.ai_skill_use_func["#nyarz_zhanjue"] = function(card,use,self)
    local usec = {isDummy=true,to=sgs.SPlayerList()}
    local duel = sgs.Sanguosha:cloneCard("duel", sgs.Card_SuitToBeDecided, -1)
    duel:deleteLater()
    self:useCardByClassName(duel, usec)
    if usec.to and usec.to:length() > 0 then
        local tos = {}
        for _,to in sgs.qlist(usec.to) do
            table.insert(tos, to:objectName())
        end
        local card_str = string.format("#nyarz_zhanjue:.:->%s", table.concat(tos, "+"))
        local acard = sgs.Card_Parse(card_str)
        use.card = acard
        if use.to then use.to = usec.to end
    end
end

sgs.ai_skill_use["@@nyarz_zhanjue"] = function(self, prompt)
    local value = 1.5
	value = value + math.max(1, self.player:getLostHp())
    local n = self.player:getHandcardNum()
    if self.player:getHp() == 1 then 
        value = value - 4
        if self:getCardsNum("Peach") + self:getCardsNum("Analeptic") > 0 then return end
    end

    if self.player:hasSkill("nyarz_qingwang") and self.player:getMark("nyarz_qingwang-Clear") == 0 then
        for _,target in ipairs(self.enemies) do
            if (not target:isNude()) then
                n = n - 1
                value = value + 1.5
            end
            if n <= 0 then break end
        end
    end

    if value < 0 then return "." end

    local usec = {isDummy=true,to=sgs.SPlayerList()}
    local duel = sgs.Sanguosha:cloneCard("duel", sgs.Card_SuitToBeDecided, -1)
    duel:deleteLater()
    self:useCardByClassName(duel, usec)
    if usec.to and usec.to:length() > 0 then
        local tos = {}
        for _,to in sgs.qlist(usec.to) do
            table.insert(tos, to:objectName())
        end
        local card_str = string.format("#nyarz_zhanjue:.:->%s", table.concat(tos, "+"))
        return card_str
    end
    return "."
end

sgs.ai_use_priority.nyarz_zhanjue = 2.9

--定措

sgs.ai_skill_invoke.nyarz_dingcuo = function(self, data)
    local n = self.player:getMark("&nyarz_dingcuo-Clear")
    if (n + 1) < self.player:getMaxHp() then return true end
    if self.player:getHandcardNum() <= self.player:getMaxHp() then return true end
    local first
    local second
    local count = 0
    for _,id in sgs.qlist(self.room:getDrawPile()) do
        if count == 0 then
            first = sgs.Sanguosha:getCard(id)
        elseif count == 1 then
            second = sgs.Sanguosha:getCard(id)
        end
        count = count + 1
        if count >= 2 then break end
    end
    if first and second and first:sameColorWith(second) then return true end
    return false 
end

--狷狭

sgs.ai_skill_invoke.nyarz_juanxia = function(self, data)
    local target = nil
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:hasFlag("nyarz_juanxia_target") then
            target = p
            break
        end
    end
    if not target then return true end
    if self:isEnemy(target) then return true end
    return false
end

sgs.ai_skill_choice["nyarz_juanxia"] = function(self, choices, data)
    local n = 0
    for _,p in sgs.qlist(self.room:getOtherPlayers(self.player)) do
        n = n + p:getMark("nyarz_juanxia"..self.player:objectName().."-SelfClear")
    end
    local items = choices:split("+")
    table.removeOne(items, "cancel")
    for _,item in ipairs(items) do
        local card = sgs.Sanguosha:cloneCard(item, sgs.Card_SuitToBeDecided, -1)
        card:deleteLater()
        --local use = self:aiUseCard(card)
        local use = {isDummy=true,to=sgs.SPlayerList()}
        self:useCardByClassName(card, use)
        if use.to and use.card then
            if card:canRecast()
            and use.to:length()<1
            then continue end
            local add = 0
            for _,p in sgs.qlist(use.to) do
                if self:isEnemy(p) then
                    add = add + 1
                end
            end
            if add == 0 then return item end
            if add + n <= self.player:getHp() then return item end
        end
    end
    return "cancel"
end

sgs.ai_skill_use["@@nyarz_juanxia"] = function(self, prompt)
    local pattern = self.player:property("nyarz_juanxia_card"):toString()
    local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
    card:deleteLater()

    --local use = self:aiUseCard(card)
    local use = {isDummy=true,to=sgs.SPlayerList()}
    self:useCardByClassName(card, use)
    if use.to then
        local tos = {}
        for _,to in sgs.qlist(use.to) do
            table.insert(tos, to:objectName())
        end
        return string.format("#nyarz_juanxia:.:->%s", table.concat(tos, "+"))
    end
    return "."
end

--恂恂

sgs.ai_skill_invoke.nyarz_xunxun = true

--忘隙

sgs.ai_skill_invoke.nyarz_wangxi = function(self, data)
    if self.player:getPhase() ~= sgs.Player_NotActive then return true end
    local target
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:hasFlag("nyarz_wangxi_target") then
            target = p
        end
    end
    if not target then return true end
    if target and self:isFriend(target) then return true end
    if self.player:getLostHp() > 1 then return true end
end

--伪诚

sgs.ai_skill_invoke.nyarz_weicheng = true

--盗书

local nyarz_daoshu_skill = {}
nyarz_daoshu_skill.name = "nyarz_daoshu"
table.insert(sgs.ai_skills, nyarz_daoshu_skill)
nyarz_daoshu_skill.getTurnUseCard = function(self, inclusive)
    return sgs.Card_Parse("#nyarz_daoshu:.:")
end

sgs.ai_skill_use_func["#nyarz_daoshu"] = function(card,use,self)
    self:sort(self.enemies, "handcard")

    for _,enemy in ipairs(self.enemies) do
        --if enemy:isNude() then continue end
        -- and self.player:canSeeHandcard(enemy)
        if enemy:getMark("couldnt_nyarz_daoshu_from"..self.player:objectName()) == 0 and (not enemy:isNude()) then
            local names = enemy:getMarkNames()
            local mark = nil
            for _,name in ipairs(names) do
                if enemy:getMark(name) > 0 and name:startsWith("&nyarz_daoshu") then
                    mark = name
                    break
                end
            end

            if not mark then 
                use.card = card
                if use.to then use.to:append(enemy) end
                return
            end
            if mark then
                for _,cc in sgs.qlist(enemy:getCards("he")) do
                    if string.find(mark, cc:getSuitString()) then
                    else
                        if math.random(1,2) == 1 and self.player:getKingdom() ~= enemy:getKingdom() then break end
                        use.card = card
                        if use.to then use.to:append(enemy) end
                        return
                    end
                end
            end
        end
    end
end

sgs.ai_skill_playerchosen.nyarz_daoshu = function(self, targets)
    local all = sgs.QList2Table(targets)
    self:sort(all, "defense")
    for _,a in ipairs(all) do
        if self:isFriend(a) and self.player:objectName() ~= a:objectName() then
            return a
        end
    end
    return self.player
end

sgs.ai_skill_cardchosen.nyarz_daoshu = function(self, who,flags,reason,method)
    local enemy = who
    local names = enemy:getMarkNames()
    local mark = nil
    for _,name in ipairs(names) do
        if enemy:getMark(name) > 0 and name:startsWith("&nyarz_daoshu") then
            mark = name
            break
        end
    end

    local cards = sgs.QList2Table(who:getCards("he"))
    self:sortByKeepValue(cards, true)
    if not mark then return cards[1]:getEffectiveId() end
    for _,card in ipairs(cards) do
        if string.find(mark, card:getSuitString()) then
        else
            return card:getEffectiveId()
        end
    end
    return cards[1]:getEffectiveId()
end
    

sgs.ai_use_priority.nyarz_daoshu = 8.8


--破军

sgs.ai_skill_invoke.nyarz_pojun = function(self, data)
    local target
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:hasFlag("nyarz_pojun_target") then
            target = p
            break
        end
    end
    return target and self:isEnemy(target)
end

--[[sgs.ai_skill_choice["nyarz_pojun"] = function(self, choices, data)
	local items = choices:split("+")
    return items[#items]
end]]

sgs.ai_skill_use["@@nyarz_pojun"] = function(self, prompt)
    local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
    slash:setSkillName("nyarz_pojun")
    slash:deleteLater()

    local usec = {isDummy=true,to=sgs.SPlayerList()}
    self:useCardByClassName(slash, usec)
    if usec.card then
        local tos = {}
        for _,to in sgs.qlist(usec.to) do
            table.insert(tos, to:objectName())
        end
        return slash:toString().."->"..table.concat(tos, "+")
    end
    return "."
end

--绝策

sgs.ai_skill_invoke.nyarz_juece = function(self, data)
    local target = findPlayerByFlag(self.room, "nyarz_juece_target")
    if not target then return false end
    if not self:isEnemy(target) then return false end
    if self.player:getPhase() ~= sgs.Player_NotActive then return true end
    if self.player:isNude() then return true end
    if self.player:getHandcardNum() <= 1 and (not target:isKongcheng()) and target:getHp() > 2 then return false end
    return true
end

sgs.ai_skill_choice["nyarz_juece"] = function(self, choices, data)
    local target = data:toPlayer()
    if not target or self:isFriend(target) then return "draw" end
    if self:isEnemy(target) and target:getHp() == 2 then return "damage" end
    if self:getHandcardNum() <= 2 then return "draw" end
    if self.player:getLostHp() > 1 then return "draw" end
    if target:getHp() == 1 then return "draw" end
    return "damage"
end

--灭计

local nyarz_mieji_skill = {}
nyarz_mieji_skill.name = "nyarz_mieji"
table.insert(sgs.ai_skills, nyarz_mieji_skill)
nyarz_mieji_skill.getTurnUseCard = function(self, inclusive)
    if self.player:hasUsed("#nyarz_mieji") then return end
    return sgs.Card_Parse("#nyarz_mieji:.:")
end

sgs.ai_skill_use_func["#nyarz_mieji"] = function(card,use,self)
    local target = nil
    self:sort(self.enemies, "handcard")
    for _,enemy in ipairs(self.enemies) do
        if not enemy:isKongcheng() then
            target = enemy
            break
        end
    end
    if not target then return "." end
    local max = target:getHandcardNum()
    local cards = self.player:getHandcards()
    local show = {}
    for _,card in sgs.qlist(cards) do
        if card:isNDTrick() and card:objectName() ~= "nullification" then
            table.insert(show, card:getEffectiveId())
            max = max - 1
        end
        if max <= 0 then break end
    end
    if #show == 0 then return end
    local card_str = string.format("#nyarz_mieji:%s:", table.concat(show, "+"))
    use.card = sgs.Card_Parse(card_str)
    if use.to then use.to:append(target) end
end

sgs.ai_use_priority.nyarz_mieji = 8.7

--焚城

local nyarz_fencheng_skill = {}
nyarz_fencheng_skill.name = "nyarz_fencheng"
table.insert(sgs.ai_skills, nyarz_fencheng_skill)
nyarz_fencheng_skill.getTurnUseCard = function(self, inclusive)
    if self.player:getMark("@nyarz_fencheng_mark") == 0 then return end
    local value = 0
    for _,target in sgs.qlist(self.room:getOtherPlayers(self.player)) do
        if self:isFriend(target) then
            value = value - 1.1
            if target:getHp() == 1 then value = value - 1.1 end
            if not target:getEquips():isEmpty() then
                value = value - 0.21*target:getEquips():length()
            end
        else
            value = value +1
            if target:getHp() == 1 then value = value + 1 end
            if not target:getEquips():isEmpty() then
                value = value + 0.2*target:getEquips():length()
            end
        end
    end
    if value < 0 then return end
    return sgs.Card_Parse("#nyarz_fencheng:.:")
end

sgs.ai_skill_use_func["#nyarz_fencheng"] = function(card,use,self)
    use.card = card
end

sgs.ai_use_priority.nyarz_mieji = 7.7

--彰才

sgs.ai_skill_invoke.nyarz_zhangcai_wu = true

--儒贤

local nyarz_ruxian_wu_skill = {}
nyarz_ruxian_wu_skill.name = "nyarz_ruxian_wu"
table.insert(sgs.ai_skills, nyarz_ruxian_wu_skill)
nyarz_ruxian_wu_skill.getTurnUseCard = function(self, inclusive)
	if self.player:getMark("@nyarz_ruxian_wu_mark") > 0 then
		return sgs.Card_Parse("#nyarz_ruxian_wu:.:")
	end
end

sgs.ai_skill_use_func["#nyarz_ruxian_wu"] = function(card, use, self)
    use.card = card
end

sgs.ai_use_priority.nyarz_ruxian_wu = 10

--旋风

sgs.ai_skill_playerchosen.nyarz_xuanfeng = function(self, targets)
    local enemy = {}
    for _,target in sgs.qlist(targets) do
        if self:isEnemy(target) then
            table.insert(enemy, target)
        end
    end
    if #enemy == 0 then return nil end
    self:sort(enemy, "defense")
    return enemy[1]
end

sgs.ai_skill_playerchosen.nyarz_xuanfeng_damageto = function(self, targets)
    local enemy = {}
    for _,target in sgs.qlist(targets) do
        if self:isEnemy(target) then
            table.insert(enemy, target)
        end
    end
    if #enemy == 0 then return nil end
    self:sort(enemy, "hp")
    return enemy[1]
end

--勇进

local nyarz_yongjin_skill = {}
nyarz_yongjin_skill.name = "nyarz_yongjin"
table.insert(sgs.ai_skills, nyarz_yongjin_skill)
nyarz_yongjin_skill.getTurnUseCard = function(self, inclusive)
	if self.player:hasUsed("#nyarz_yongjin") then return end
    local need = {}
    local card = nyarz_yongjinCard:clone()

    local cards = sgs.QList2Table(self.player:getCards("he"))
    if #cards > 1 then table.insert(need, "recast") end

    if self.room:canMoveField("ej") then
        local from, card, to = self:moveField()
        if from and card and to then table.insert(need, "move") end
    end

    if #need == 1 then
        card:setUserString(need[1])
        if need[1] == "recast" then
            --self:sortByCardNeed(cards)
            self:sortByKeepValue(cards)
            card:addSubcard(cards[1])
            card:addSubcard(cards[2])
            return sgs.Card_Parse(card:toString())
        else
            return sgs.Card_Parse(card:toString())
        end
    elseif #need > 1 and (not self:isWeak()) then
        card:setUserString("all")
        --self:sortByCardNeed(cards)
        self:sortByKeepValue(cards)
        card:addSubcard(cards[1])
        card:addSubcard(cards[2])
        return sgs.Card_Parse(card:toString())
    elseif #need > 1 and self:isWeak() then
        table.removeOne(need, need[math.random(1,#need)])
        card:setUserString(need[1])
        if need[1] == "recast" then
            --self:sortByCardNeed(cards)
            self:sortByKeepValue(cards)
            card:addSubcard(cards[1])
            card:addSubcard(cards[2])
            return sgs.Card_Parse(card:toString())
        else
            return sgs.Card_Parse(card:toString())
        end
    end
    return 
end

sgs.ai_skill_use_func["#nyarz_yongjin"] = function(card, use, self)
    use.card = card
end

sgs.ai_use_priority.nyarz_yongjin = 5.5

--sgs.lose_equip_skill = sgs.lose_equip_skill.."|nyarz_xuanfeng"


--仁望

sgs.ai_skill_invoke.nyarz_renwang = function(self, data)
    local damage = self.room:getTag("nyarz_renwang"):toDamage()
    return self:isFriend(damage.to)
end

--仁德

sgs.ai_skill_invoke.nyarz_rende = function(self, data)
    if self.player:getPhase() ~= sgs.Player_Finish then return true end
    if self.player:getMark("nyarz_rende_draw-Clear") >= 3 then return true end
    if self.player:getMark("&nyarz_rende") <= 0 then return false end
    if self.player:getHandcardNum() <= 1 then return true end
    if self.player:getMark("&nyarz_rende") <= 1 then return false end
    return true
end

local nyarz_rende_skill = {}
nyarz_rende_skill.name = "nyarz_rende"
table.insert(sgs.ai_skills, nyarz_rende_skill)
nyarz_rende_skill.getTurnUseCard = function(self, inclusive)
	if #self.friends_noself == 0 then return end
    local min = math.min(3, self.player:getMaxCards())
    if self.player:getHandcardNum() <= min then return end
    return sgs.Card_Parse("#nyarz_rende:.:")
end

sgs.ai_skill_use_func["#nyarz_rende"] = function(card, use, self)
    self:sort(self.friends_noself, "defense")
    local need = {}
    for _,p in ipairs(self.friends_noself) do
        if p:getMark("nyarz_rende_give-PlayClear") == 0 then
            table.insert(need, p)
        end
    end

    local give = 0 
    if #need == 0 then return end
    if #need == 1 then give = math.max(2, self.player:getHandcardNum() - self.player:getMaxCards()) end
    if #need > 1 then give = 2 end

    local cards = sgs.QList2Table(self.player:getCards("h"))
    self:sortByKeepValue(cards)
    local usecards = {}
    for _,cc in ipairs(cards) do
        table.insert(usecards, cc:getEffectiveId())
        give = give - 1
        if give <= 0 then break end
    end
    if give > 0 then return end
    local card_str = string.format("#nyarz_rende:%s:->%s", table.concat(usecards,"+"), need[1]:objectName())
    use.card = sgs.Card_Parse(card_str)
    if use.to then use.to:append(need[1]) end
end

sgs.ai_guhuo_card.nyarz_rendebasic = function(self,toname,class_name)
    if self.player:getMark("&nyarz_rende") <= 0 then return end
    if self.player:getMark("nyarz_rende_used2_lun") >= 4 then return end
    if class_name and self:getCardsNum(class_name) > 0 then return end

	local card = sgs.Sanguosha:cloneCard(toname, sgs.Card_SuitToBeDecided, -1)
    card:deleteLater()
    if (not card) or (not card:isKindOf("BasicCard")) then return end

    return "#nyarz_rendebasic:.:"..toname
end

local nyarz_rendebasic_skill = {}
nyarz_rendebasic_skill.name = "nyarz_rendebasic"
table.insert(sgs.ai_skills, nyarz_rendebasic_skill)
nyarz_rendebasic_skill.getTurnUseCard = function(self, inclusive)
    if self.player:getMark("&nyarz_rende") <= 0 then return end
    if self.player:getMark("nyarz_rende_used2_lun") >= 4 then return end

    local basics = {"peach", "analeptic", "thunder_slash", "slash", "fire_slash"}
    for _,name in ipairs(basics) do
        local card = sgs.Sanguosha:cloneCard(name, sgs.Card_SuitToBeDecided, -1)
        card:deleteLater()
        if card and card:isAvailable(self.player) then
            --local dummy = self:aiUseCard(card)
            local dummy = {isDummy=true,to=sgs.SPlayerList()}
            self:useCardByClassName(card, dummy)
            local num = self:getCardsNum(card:getClassName(),"he")
			if dummy.card and dummy.to and ((num < 1) or (self.player:getMark("&nyarz_rende") >= 3)) then
                self.nyarz_rendebasicto = dummy.to
                return sgs.Card_Parse("#nyarz_rendebasic:.:"..name)
            end
        end
	end
end

sgs.ai_skill_use_func["#nyarz_rendebasic"] = function(card, use, self)
    use.card = card
	if use.to
	then
		use.to = self.nyarz_rendebasicto
	end
end

--章武

sgs.ai_skill_invoke.nyarz_zhangwu = function(self, data)
    if self.player:getMark("&nyarz_rende") >= 2 then return false end
    if #self.friends_noself == 0 then return true end
    if self:isWeak() then return true end
    return false
end

--龙怒

local nyarz_longnu_skill = {}
nyarz_longnu_skill.name = "nyarz_longnu"
table.insert(sgs.ai_skills, nyarz_longnu_skill)
nyarz_longnu_skill.getTurnUseCard = function(self, inclusive)
    local cards = sgs.QList2Table(self.player:getCards("he"))
    local red = {}
    local tricks = {}
    for _,card in ipairs(cards) do
        if card:isRed() then table.insert(red, card) end
        if card:isKindOf("TrickCard") then table.insert(tricks, card) end
    end
    self:sortByKeepValue(red)
    self:sortByKeepValue(tricks)
    if #red > 0 then
        local slashs = {"thunder_slash", "slash", "fire_slash"}
        for _,name in ipairs(slashs) do
            local card = sgs.Sanguosha:cloneCard(name, sgs.Card_SuitToBeDecided, -1)
            card:addSubcard(red[1])
            card:deleteLater()
            if card and card:isAvailable(self.player) then
                --local dummy = self:aiUseCard(card)
                local dummy = {isDummy=true,to=sgs.SPlayerList()}
                self:useCardByClassName(card, dummy)
                local num = self:getCardsNum(card:getClassName(),"he")
			    if dummy.card and dummy.to and num < 1 then
                    self.nyarz_longnuto = dummy.to
                    return sgs.Card_Parse("#nyarz_longnu:"..red[1]:getEffectiveId()..":")
                end
            end
	    end
    end
    if #tricks > 0 then
        self.nyarz_longnuto = sgs.SPlayerList()
        return sgs.Card_Parse("#nyarz_longnu:"..tricks[1]:getEffectiveId()..":")
    end
end

sgs.ai_skill_use_func["#nyarz_longnu"] = function(card, use, self)
    use.card = card
	if use.to
	then
		use.to = self.nyarz_longnuto
	end
end

sgs.ai_skill_choice["nyarz_longnu"] = function(self, choices, data)
    if sgs.Sanguosha:getCurrentCardUseReason() ~= sgs.CardUseStruct_CARD_USE_REASON_PLAY then return "slash" end
    local slashs = {"thunder_slash", "slash", "fire_slash"}
    for _,name in ipairs(slashs) do
        local card = sgs.Sanguosha:cloneCard(name, sgs.Card_SuitToBeDecided, -1)
        card:deleteLater()
        if card and card:isAvailable(self.player) then
            --local dummy = self:aiUseCard(card)
            local dummy = {isDummy=true,to=sgs.SPlayerList()}
            self:useCardByClassName(card, dummy)
			if dummy.card and dummy.to then
                return name
            end
        end
	end
    return "slash"
end

sgs.ai_view_as.nyarz_longnu = function(card, player, card_place)
	local suit = card:getSuitString()
	local number = card:getNumberString()
	local card_id = card:getEffectiveId()
	if card:isRed() then
		return ("slash:nyarz_longnu[%s:%s]=%d"):format(suit, number, card_id)
	end
end

--渐营

sgs.ai_skill_invoke.nyarz_jianying = true

local nyarz_jianying_skill = {}
nyarz_jianying_skill.name = "nyarz_jianying"
table.insert(sgs.ai_skills, nyarz_jianying_skill)
nyarz_jianying_skill.getTurnUseCard = function(self, inclusive)
    if self.player:getHandcardNum() <= self.player:getMaxCards() then return end
    local cards = sgs.QList2Table(self.player:getCards("he"))
    if #cards < 2 then return end
    --self:sortByCardNeed(cards)
    self:sortByKeepValue(cards)

    local card_str = string.format("#nyarz_jianying:%s+%s:",cards[1]:getEffectiveId(),cards[2]:getEffectiveId())
    return sgs.Card_Parse(card_str)
end

sgs.ai_skill_use_func["#nyarz_jianying"] = function(card, use, self)
    use.card = card
end

sgs.ai_card_priority.nyarz_jianying = function(self,card)
    local mark = string.format("&nyarz_jianying+%s_char",card:getSuitString())
	if (self.player:getMark(mark) > 0) or (self.player:getMark("nyarz_jianying_number") == card:getNumber())
	then
		if self.useValue
		then return 1 end
		return 0.08
	end
end

--英谋

sgs.ai_skill_invoke.nyarz_yingmou_mou = true

sgs.ai_skill_choice["nyarz_yingmou_mou"] = function(self, choices, data)
    local items = choices:split("+")
    for _,item in ipairs(items) do
        if item == "draw" then
            local use = data:toCardUse()
            for _,p in sgs.qlist(use.to) do
                if p:getHandcardNum() > self.player:getHandcardNum() then return item end
            end
            local card = sgs.Sanguosha:cloneCard("fire_attack", sgs.Card_SuitToBeDecided, -1)
            --local usec = self:aiUseCard(card)
            local usec = {isDummy=true,to=sgs.SPlayerList()}
            self:useCardByClassName(card, usec)
            if usec.card then return item end
        end
        if item == "show" then
            local use = data:toCardUse()
            local targets = {}
            for _,p in sgs.qlist(self.room:getAlivePlayers()) do
                if p:isAlive() and (not p:isKongcheng()) and (not use.to:contains(p)) 
                and (self:isEnemy(p) or (self.player:objectName() == p:objectName())) then 
                    table.insert(targets, p)
                end
            end
            self:sort(targets, "handcard", true)
            for _,p in ipairs(targets) do
                if p:objectName() ~= self.player:objectName() then
                    if (self.player:getHandcardNum() < p:getHandcardNum()) or (p:getHandcardNum() > 5) then
                        return item
                    end
                else
                    local n = 0
                    for _,card in sgs.qlist(self.player:getHandcards()) do
                        local use = {isDummy=true,to=sgs.SPlayerList()}
                        self:useCardByClassName(card, use)
                        if card:isDamageCard() and (use.card) then
                            n = n + 1
                        end
                        if n >= 2 then return item end
                    end
                end
            end
        end
        if string.find(item,"discard") then
            local target = data:toPlayer()
            if self:isEnemy(target) and self.player:getHandcardNum() < target:getHandcardNum() then
                local n = 0
                for _,card in sgs.qlist(target:getHandcards()) do
                    local use = {isDummy=true,to=sgs.SPlayerList()}
                    self:useCardByClassName(card, use)
                    if card:isDamageCard() and (use.card) then
                        n = n + 1
                    end
                end
                if n == 0 then return item end
                if (n + n) < (target:getHandcardNum() - self.player:getHandcardNum()) then return item end
            end
        end
        if string.find(item, "use") then
            local target = data:toPlayer()
            for _,card in sgs.qlist(target:getHandcards()) do
                local use = {isDummy=true,to=sgs.SPlayerList()}
                self:useCardByClassName(card, use)
                if card:isDamageCard() and (use.card) then
                    return item
                end
            end
        end
    end
    return "cancel"
end

sgs.ai_skill_use["@@nyarz_yingmou_mou"] = function(self, prompt)
    if (not self.player:hasFlag("nyarz_yingmou_mou")) then
        local card = sgs.Sanguosha:cloneCard("fire_attack", sgs.Card_SuitToBeDecided, -1)
        card:setSkillName("_nyarz_yingmou_mou")
        card:deleteLater()

        --local use = self:aiUseCard(card)
        local use = {isDummy=true,to=sgs.SPlayerList()}
        self:useCardByClassName(card, use)
        if use.card then
            if use.to:length() > 0 then
                local tos = {}
                for _,to in sgs.qlist(use.to) do
                    table.insert(tos, to:objectName())
                end
                return card:toString().."->"..table.concat(tos, "+")
            else
                return card:toString()
            end
        end
        return "."
    else
        local card_ids = self.player:getTag("nyarz_yingmou_mou_card_ids"):toIntList()
        if (not card_ids) or (card_ids:isEmpty()) then return "." end

        local cards = {}
        for _,id in sgs.qlist(card_ids) do
            table.insert(cards, sgs.Sanguosha:getCard(id))
        end
        self:sortByUseValue(cards, true)

        for _,card in ipairs(cards) do
            --local use = self:aiUseCard(card)
            local use = {isDummy=true,to=sgs.SPlayerList()}
            self:useCardByClassName(card, use)
            if use.card then
                if (not use.to:isEmpty()) then 
                    local tos = {}
                    for _,to in sgs.qlist(use.to) do
                        table.insert(tos, to:objectName())
                    end
                    return string.format("#nyarz_yingmou_mou:%s:->%s",card:getEffectiveId(),table.concat(tos, "+"))
                else
                    return string.format("#nyarz_yingmou_mou:%s:",card:getEffectiveId())
                end
            end
        end
        return "."
    end
end

sgs.ai_skill_playerchosen.nyarz_yingmou_mou = function(self, targets)
    if self.player:hasFlag("nyarz_yingmou_mou_draw") then
        local max = -1
        local target
        for _,p in sgs.qlist(targets) do
            if p:getHandcardNum() > max then
                max = p:getHandcardNum()
                target = p
            end
        end
        return target
    else
        local newtargets = {}
        for _,p in sgs.qlist(targets) do
            if  (self:isEnemy(p) or (self.player:objectName() == p:objectName())) then 
                table.insert(newtargets, p)
            end
        end
        if #newtargets == 0 then return nil end
        self:sort(newtargets, "handcard", true)
        return newtargets[1]
    end
end


--缓释

sgs.ai_skill_discard.nyarz_huanshi = function(self,max,min)
    local judge = self.room:getTag("nyarz_huanshi"):toJudge()
    if judge:isGood() and self:isFriend(judge.who) then return {} end
    if judge:isBad() and (not self:isFriend(judge.who)) then return {} end
    local cards = sgs.QList2Table(self.player:getCards("he"))
    --self:sortByCardNeed(cards)
    self:sortByKeepValue(cards)
    if self:isFriend(judge.who) then
        local show = {}
        local needmatch 
        if judge.good then needmatch = true
        else needmatch = false end
        local find = false
        for _,card in ipairs(cards) do
            if needmatch and (sgs.Sanguosha:matchExpPattern(judge.pattern, nil, card)) then
                find = true
                table.insert(show, card:getEffectiveId())
                break
            elseif (not needmatch) and (not sgs.Sanguosha:matchExpPattern(judge.pattern, nil, card)) then
                find = true
                table.insert(show, card:getEffectiveId())
                break
            end
        end
        if not find then return {} end
        local other = 2
        if self:isWeak() then other = 1 end
        for _,card in ipairs(cards) do
            if not table.contains(show, card:getEffectiveId()) then
                table.insert(show, card:getEffectiveId())
                other = other - 1
            end
            if other <= 0 then break end
        end
        if #show >= 2 then return show end
    elseif self:isEnemy(judge.who) then
        local show = {}
        local needmatch 
        if judge.good then needmatch = false
        else needmatch = true end
        local find = 2
        for _,card in ipairs(cards) do
            if needmatch and (sgs.Sanguosha:matchExpPattern(judge.pattern, nil, card)) then
                find = find - 1
                table.insert(show, card:getEffectiveId())
            elseif (not needmatch) and (not sgs.Sanguosha:matchExpPattern(judge.pattern, nil, card)) then
                find = find - 1
                table.insert(show, card:getEffectiveId())
            end
            if find <= 0 then break end
        end
        if #show >= 2 then return show end
    end
    return {}
end

sgs.ai_skill_askforag["nyarz_huanshi"] = function(self, card_ids)
    local judge = self.room:getTag("nyarz_huanshi"):toJudge()
    local needmatch 
    if judge.good then needmatch = true
    else needmatch = false end
    for _,id in ipairs(card_ids) do
        local card = sgs.Sanguosha:getCard(id)
        if needmatch and (sgs.Sanguosha:matchExpPattern(judge.pattern, nil, card)) then
            return id
        elseif (not needmatch) and (not sgs.Sanguosha:matchExpPattern(judge.pattern, nil, card)) then
            return id
        end
    end
    return card_ids[math.random(1,#card_ids)]
end

--弘援

sgs.ai_skill_invoke.nyarz_hongyuan = function(self, data)
    return #self.friends_noself > 0
end

sgs.ai_skill_use["@@nyarz_hongyuan"] = function(self, prompt)
    if #self.friends_noself <= 0 then return "." end
    if self.player:isNude() then return "." end
    local cards = sgs.QList2Table(self.player:getCards("he"))
    --self:sortByCardNeed(cards, true)
    self:sortByKeepValue(cards, true)
    local target
    self:sort(self.friends_noself, "defense")
    for _,friend in ipairs(self.friends_noself) do
        if friend:getMark("&nyarz_hongyuan_chosen+#"..self.player:objectName()) == 0 then
            target = friend
            break
        end
    end
    if not target then return "." end
    return string.format("#nyarz_hongyuan:%s:->%s", cards[1]:getEffectiveId(), target:objectName())
end

--化身

sgs.ai_skill_invoke.nyarz_huashen = true

sgs.ai_skill_choice["nyarz_huashen"] = function(self, choices, data)
    local items = choices:split("+")
    if table.contains(items, "giveup") then
        table.removeOne(items, "giveup")
    end
    return items[math.random(1, #items)]
end

--新生

local nyarz_xinsheng_skill = {}
nyarz_xinsheng_skill.name = "nyarz_xinsheng"
table.insert(sgs.ai_skills, nyarz_xinsheng_skill)
nyarz_xinsheng_skill.getTurnUseCard = function(self, inclusive)
    if self.player:hasUsed("#nyarz_xinsheng") then return end
    if self.player:getMark("&nyarz_souls") <= 0 then return end

    return sgs.Card_Parse("#nyarz_xinsheng:.:")
end

sgs.ai_skill_use_func["#nyarz_xinsheng"] = function(card, use, self)
    use.card = card
end

sgs.ai_use_priority.nyarz_xinsheng = 5

sgs.ai_skill_playerchosen.nyarz_xinsheng = function(self, targets)
    local friends = {}
    for _,target in sgs.qlist(targets) do
        if self:isFriend(target) then
            table.insert(friends, target)
        end
    end
    if #friends <= 0 then return nil end
    self:sort(friends, "defense")
    return friends[1]
end

--鸾凤

sgs.ai_skill_invoke.nyarz_luanfeng = function(self, data)
    local target = data:toPlayer()
    return target and self:isFriend(target)
end

local nyarz_luanfeng_skill = {}
nyarz_luanfeng_skill.name = "nyarz_luanfeng"
table.insert(sgs.ai_skills, nyarz_luanfeng_skill)
nyarz_luanfeng_skill.getTurnUseCard = function(self, inclusive)
    if self.player:getMark("nyarz_luanfeng_used_lun") > 0 then return end

    return sgs.Card_Parse("#nyarz_luanfeng:.:")
end

sgs.ai_skill_use_func["#nyarz_luanfeng"] = function(card, use, self)
    local maxvalue = 0
    local target
    self:sort(self.friends, "defense")
    local hp = 3
    if self.player:getMark("&nyarz_luanfeng") > 0 then hp = 1 end
    local hand = 6
    if self.player:getMark("&nyarz_luanfeng") > 0 then hand = 3 end
    for _,friend in ipairs(self.friends) do
        local value = 0
        if friend:isWounded() and friend:getHp() < hp then
            value = value + 2*(hp - friend:getHp())
        end
        if friend:getHandcardNum() < hand then
            value = value + hand - friend:getHandcardNum()
        end
        for i = 0, 4, 1 do
            if not friend:hasEquipArea(i) then
                value = value + 1
            end
        end
        if value > maxvalue then 
            target = friend
            maxvalue = value
        end
    end
    if target and maxvalue >= 5 then
        use.card = card
        if use.to then use.to:append(target) end
    end
end

--游龙

sgs.ai_guhuo_card.nyarz_youlong = function(self,toname,class_name)
	if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE then return end
    if not self.player:hasEquipArea() then return end
    if self.player:getChangeSkillState("nyarz_youlong") <= 1 then
	    local c = sgs.Sanguosha:cloneCard(toname)
        local mark = string.format("nyarz_youlong_%s_lun", toname)
	    if c then c:deleteLater() end
	    if c and c:isKindOf("BasicCard")
	    and self:getCardsNum(class_name) < 1
        and self.player:getMark(mark) <= 0
	    then
            return "#nyarz_youlong:.:"..toname
	    end
    else
        local c = sgs.Sanguosha:cloneCard(toname)
        local mark = string.format("nyarz_youlong_%s_lun", toname)
	    if c then c:deleteLater() end
	    if c and c:isNDTrick()
	    and self:getCardsNum(class_name) < 1
        and self.player:getMark(mark) <= 0
	    then
            return "#nyarz_youlong:.:"..toname
	    end
    end
end

local function nyarz_youlong_patterns(player)
    local names = player:getTag("nyarz_youlong_cards"):toString():split("+")
    if not names or (#names <= 0) then
        names = {}
        for c=0,sgs.Sanguosha:getCardCount()-1 do
            c = sgs.Sanguosha:getEngineCard(c)
            if (c:isKindOf("BasicCard") or c:isNDTrick()) and (not table.contains(names, c:objectName())) then
                table.insert(names, c:objectName())
            end
        end
        player:setTag("nyarz_youlong_cards", sgs.QVariant(table.concat(names, "+")))
    end
    return names
end

local function nayrz_youlong_sort(self, player)
    local names = nyarz_youlong_patterns(player)
    local cards = {}
    for _,name in ipairs(names)do
        local c = sgs.Sanguosha:cloneCard(name)
        local mark = string.format("nyarz_youlong_%s_lun", name)
        if c:isAvailable(player) and player:getMark(mark) == 0 then
            table.insert(cards, c)
        end
    end
    self:sortByUseValue(cards)
    local patterns = {}
    for _,card in ipairs(cards) do
        table.insert(patterns, card:objectName())
        card:deleteLater()
    end
    return patterns
end

local nyarz_youlong_skill={}
nyarz_youlong_skill.name="nyarz_youlong"
table.insert(sgs.ai_skills,nyarz_youlong_skill)
nyarz_youlong_skill.getTurnUseCard=function(self,inclusive)
    if not self.player:hasEquipArea() then return end
    local patterns = nayrz_youlong_sort(self, self.player)
	for _,name in ipairs(patterns)do
        local c = sgs.Sanguosha:cloneCard(name)
        local mark = string.format("nyarz_youlong_%s_lun", name)
		if c and c:isAvailable(self.player)
		and self:getCardsNum(c:getClassName())<1
		and ((c:isNDTrick() and self.player:getChangeSkillState("nyarz_youlong") == 2)
            or (c:isKindOf("BasicCard") and self.player:getChangeSkillState("nyarz_youlong") <= 1))
        and self.player:getMark(mark) == 0
		then
         	--local dummy = self:aiUseCard(c)
            local usefunc = self["useCard"..c:getClassName()]
            if not usefunc then continue end

            local dummy = {isDummy=true,to=sgs.SPlayerList()}
            self:useCardByClassName(c, dummy)
    		if dummy.card
	    	and dummy.to
	     	then
	           	if c:canRecast()
				and dummy.to:length()<1
				then continue end
				self.nyarz_youlong_to = dummy.to
				sgs.ai_use_priority["#nyarz_youlong"] = sgs.ai_use_priority[c:getClassName()]
                return sgs.Card_Parse("#nyarz_youlong:.:"..name)
			end
		end
		if c then c:deleteLater() end
	end
end

sgs.ai_skill_use_func["#nyarz_youlong"] = function(card, use, self)
	use.card = card
	if use.to then use.to = self.nyarz_youlong_to end
end

sgs.ai_use_priority.nyarz_youlong = 6

--神愤

local nyarz_shenfen_god_skill={}
nyarz_shenfen_god_skill.name="nyarz_shenfen_god"
table.insert(sgs.ai_skills,nyarz_shenfen_god_skill)
nyarz_shenfen_god_skill.getTurnUseCard=function(self,inclusive)
    if self.player:getMark("&nyarz_baonu_god") < 6 then return end
    if self.player:hasUsed("#nyarz_shenfen_god") then return end
    if (self.role=="loyalist" or self.role=="renegade") and self.room:getLord() and self:isWeak(self.room:getLord()) and not self.player:isLord() then return end
    local value = 0
    for _,p in sgs.qlist(self.room:getOtherPlayers(self.player)) do
        if self:isFriend(p) then
            value = value - 2
            if p:getHp() == 1 and self:getCardsNum("Peach") <= 0 then
                value = value - 4
            end
            value = value - p:getEquips():length()*1.2
            value = value - math.min(4, p:getHandcardNum())
        else
            value = value + 2
            if p:getHp() == 1  then
                value = value + 3
            end
            value = value + p:getEquips():length()*1.2
            value = value + math.min(4, p:getHandcardNum())
        end
    end
    if value < 0 then return end

    return sgs.Card_Parse("#nyarz_shenfen_god:.:")
end

sgs.ai_skill_use_func["#nyarz_shenfen_god"] = function(card, use, self)
	use.card = card
end

sgs.ai_skill_use["@@nyarz_shenfen_god"] = function(self, prompt)
    return "#nyarz_shenfen_god:.:"
end

sgs.ai_use_value.nyarz_shenfen_god = 8
sgs.ai_use_priority.nyarz_shenfen_god = 5.3

--无前

local nyarz_wuqian_god_skill={}
nyarz_wuqian_god_skill.name="nyarz_wuqian_god"
table.insert(sgs.ai_skills,nyarz_wuqian_god_skill)
nyarz_wuqian_god_skill.getTurnUseCard=function(self,inclusive)
    if self:isWeak() or self.player:getHp() <= 2 then return end
    local patterns = {"fire_slash", "thunder_slash", "duel", "slash"}
	for _,name in sgs.list(patterns)do
        local c = sgs.Sanguosha:cloneCard(name)
		if c and c:isAvailable(self.player)
		then
         	--local dummy = self:aiUseCard(c)
            local dummy = {isDummy=true,to=sgs.SPlayerList()}
            self:useCardByClassName(c, dummy)
    		if dummy.card
	    	and dummy.to
	     	then
				self.nyarz_wuqian_god_to = dummy.to
				sgs.ai_use_priority["#nyarz_wuqian_god"] = sgs.ai_use_priority[c:getClassName()]
                return sgs.Card_Parse("#nyarz_wuqian_god:.:"..name)
			end
		end
		if c then c:deleteLater() end
	end
end

sgs.ai_skill_use_func["#nyarz_wuqian_god"] = function(card, use, self)
	use.card = card
	if use.to then use.to = self.nyarz_wuqian_god_to end
end

sgs.ai_use_priority.nyarz_wuqian_god = sgs.ai_use_priority.Slash + 0.1

--无谋

sgs.ai_skill_choice["nyarz_wumou_god"] = function(self, choices, data)
    if self.player:getMark("&nyarz_baonu_god") > 9 then return "dismark" end
    if self.player:getMark("&nyarz_baonu_god") <= 0 then return "damaged" end
    local use = data:toCardUse()
    local value = 0
    for _,p in sgs.qlist(use.to) do
        if self:isFriend(p) then value = value - 1
        else value = value + 1 end
    end
    if value < 0 then return "dismark" end
    if self.player:getHp()+self:getCardsNum("Peach")>3 then return "damaged" end
    return "dismark"
end

--无双

sgs.ai_skill_choice["nyarz_wushuang_god"] = function(self, choices, data)
    local use = data:toCardUse()
    local items = choices:split("+")
    if use.from:objectName() == self.player:objectName() then
        for _,item in ipairs(items) do
            if string.find(item, "no") then
                return item
            end
        end
    end
    if use.card:isKindOf("Slash") then
        if self:getCardsNum("Jink") > 0 then
            for _,item in ipairs(items) do
                if string.find(item, "up") then
                    return item
                end
            end
        else
            for _,item in ipairs(items) do
                if string.find(item, "no") then
                    return item
                end
            end
        end
    end
    for _,item in ipairs(items) do
        if string.find(item, "no") then
            return item
        end
    end
end

--力激

sgs.ai_skill_use["@@nyarz_liji"] = function(self, prompt)
    if #self.enemies <= 0 then return "." end
    local num = self.player:getMark("nyarz_liji")
    if num > 3 then return "." end
    if self:isWeak() then
        if num >= 3 then return "." end
        if num == 2 then
            self:sort(self.enemies, "hp")
            if self.enemies[1]:getHp() == 1 then
                local cards = sgs.QList2Table(self.player:getCards("he"))
                local need = {}
                self:sortByKeepValue(cards)
                for _,card in ipairs(cards) do
                    table.insert(need, card:getEffectiveId())
                    num = num - 1
                    if num <= 0 then break end
                end
                if num <= 0 then
                    local card_str = string.format("#nyarz_liji:%s:->%s",table.concat(need, "+"), self.enemies[1]:objectName())
                    return card_str
                end
            end
            return "."
        end
        self:sort(self.enemies, "defense")
        local cards = sgs.QList2Table(self.player:getCards("he"))
        local need = {}
        self:sortByKeepValue(cards)
        for _,card in ipairs(cards) do
            table.insert(need, card:getEffectiveId())
            num = num - 1
            if num <= 0 then break end
        end
        if num <= 0 then
            local card_str = string.format("#nyarz_liji:%s:->%s",table.concat(need, "+"), self.enemies[1]:objectName())
            return card_str
        end
        return "."
    else
        if num == 3 then
            self:sort(self.enemies, "defense")
            if self.enemies[1]:getHp() == 1 then
                local cards = sgs.QList2Table(self.player:getCards("he"))
                local need = {}
                self:sortByKeepValue(cards)
                for _,card in ipairs(cards) do
                    table.insert(need, card:getEffectiveId())
                    num = num - 1
                    if num <= 0 then break end
                end
                if num <= 0 then
                    local card_str = string.format("#nyarz_liji:%s:->%s",table.concat(need, "+"), self.enemies[1]:objectName())
                    return card_str
                end
            end
            return "."
        end
        self:sort(self.enemies, "defense")
        local cards = sgs.QList2Table(self.player:getCards("he"))
        local need = {}
        self:sortByKeepValue(cards)
        for _,card in ipairs(cards) do
            table.insert(need, card:getEffectiveId())
            num = num - 1
            if num <= 0 then break end
        end
        if num <= 0 then
            local card_str = string.format("#nyarz_liji:%s:->%s",table.concat(need, "+"), self.enemies[1]:objectName())
            return card_str
        end
        return "."
    end
    return "."
end

--剑合

sgs.ai_skill_discard.nyarz_jianhe = function(self,max,min)
    local ctype = "BasicCard"
    if self.player:getMark("nyarz_jianhe_type") == 2 then
        ctype = "TrickCard"
    elseif self.player:getMark("nyarz_jianhe_type") == 3 then
        ctype = "EquipCard"
    end
    local need = self.player:getMark("nyarz_jianhe")
    local cards = sgs.QList2Table(self.player:getCards("he"))
    if self.player:getPhase() == sgs.Player_Play then
        self:sortByUseValue(cards)
    else
        self:sortByKeepValue(cards)
    end
    local dis = {}
    for _,card in ipairs(cards) do
        if card:isKindOf(ctype) then
            table.insert(dis, card:getEffectiveId())
            need = need - 1
        end
        if need <= 0 then break end
    end
    if need <= 0 then return dis end
    return {}
end

local nyarz_jianhe_skill={}
nyarz_jianhe_skill.name="nyarz_jianhe"
table.insert(sgs.ai_skills,nyarz_jianhe_skill)
nyarz_jianhe_skill.getTurnUseCard=function(self,inclusive)
    return sgs.Card_Parse("#nyarz_jianhe:.:")
end

sgs.ai_skill_use_func["#nyarz_jianhe"] = function(card, use, self)
    local recast = {}
    local need = 2
    local cards = sgs.QList2Table(self.player:getCards("he"))
    self:sortByUseValue(cards)
    for _,card in ipairs(cards) do
        if need >= 2 then
            table.insert(recast, card:getEffectiveId())
            need = need - 1
        else
            if card:getTypeId() == cards[1]:getTypeId() then
                table.insert(recast, card:getEffectiveId())
                need = need - 1
                if self:isWeak() then break end
                if #recast >= math.random(3,5) then break end
            end
        end
    end
    if need > 0 then return end
    local target 

    if #self.enemies > 0 then
        self:sort(self.enemies, "defense")
        for _,enemy in ipairs(self.enemies) do
            local mark = string.format("&nyarz_jianhe_%s+#%s-PlayClear", "skill", self.player:objectName())
            if enemy:getMark(mark) == 0 then 
                target = enemy
                break
            end
        end
    end

    if (not self:isWeak()) and self.player:getHp() > 1 and (not target)
    and self.player:getMark("&nyarz_jianhe_skill+#"..self.player:objectName().."-PlayClear") == 0 
    and ((self.player:getHandcardNum() > 6) or self.player:hasSkill("nyarz_bihun")) then
        target = self.player
    end

    if (not target) then return end

    local card_str = string.format("#nyarz_jianhe:%s:->%s", table.concat(recast, "+"), target:objectName())

	use.card = sgs.Card_Parse(card_str)
	if use.to then use.to:append(target) end
end

sgs.ai_use_priority.nyarz_jianhe = 7

sgs.ai_skill_choice["nyarz_jianhe"] = function(self, choices, data)
    local items = choices:split("+")
    if #items == 1 then return items[1] end
    local target = data:toPlayer()
    if (not target) then
        return items[math.random(1,#items)]
    end
    
    if self:isEnemy(target) and ((not self.player:inMyAttackRange(target)) or (self:getCardsNum("Slash") <= 0)) then
        return "card"
    end

    return "skill"
end

--弼昏

sgs.ai_skill_playerchosen.nyarz_bihun = function(self, targets)
    local players = sgs.QList2Table(targets)
    self:sort(players, "defense")
    for _,player in ipairs(players) do
        if self:isFriend(player) then return player end
    end
    for _,player in ipairs(players) do
        if not self:isEnemy(player) then return player end
    end
    return players[1]
end

--穿屋

sgs.ai_skill_choice["nyarz_chuanwu"] = function(self, choices, data)
    if self.player:getPhase() == sgs.Player_NotActive then
        if string.find(choices, "nyarz_bihun") then return "nyarz_bihun" end
        if string.find(choices, "nyarz_jianhe") then return "nyarz_jianhe" end
        if string.find(choices, "nyarz_chuanwu") then return "nyarz_chuanwu" end
    else
        if string.find(choices, "nyarz_bihun") then return "nyarz_bihun" end
        if string.find(choices, "nyarz_chuanwu") then return "nyarz_chuanwu" end
    end
    local items = choices:split("+")
    return items[math.random(1,#items)]
end

--节应

sgs.ai_skill_invoke.nyarz_jieyingZ = function(self, data)
    local target = self.room:getCurrent()
    if target and self:isEnemy(target) then return true end
end

--危迫

sgs.ai_skill_invoke.nyarz_weipo = true

sgs.ai_skill_discard.nyarz_weipo = function(self, max, min)
    local discards = {}
    if self.player:getHandcardNum() < self.player:getMaxHp() then
        local n = self.player:getMaxHp() - self.player:getHandcardNum()
        local cards
        if self:isWeak() then
            cards = sgs.QList2Table(self.player:getCards("he"))
            self:sortByKeepValue(cards)
            for _,card in ipairs(cards) do
                if card:isKindOf("Peach") or card:isKindOf("Analeptic")
                or card:isKindOf("Jink") or card:isKindOf("Nullification")
                or (((card:isKindOf("Armor")) or (card:isKindOf("DefensiveHorse"))) 
                and self.room:getCardPlace(card:getEffectiveId()) == sgs.Player_PlaceEquip) then
                    table.insert(discards, card:getEffectiveId())
                end
            end
            if #discards <= n then return {} end
            if #discards > n*1.5 or (self.player:getHp() == 1 and #discards > n) then 
                return discards
            else
                return {}
            end
        else
            cards = sgs.QList2Table(self.player:getHandcards())
            self:sortByUseValue(cards, true)
            local need = {["jink"] = 0, ["nullification"] = 0, ["peach"] = 0}
            for _,card in ipairs(cards) do
                if need[card:objectName()] and need[card:objectName()] == 0 then
                    if card:isKindOf("Peach") and (not self.player:isWounded()) then
                        table.insert(discards, card:getEffectiveId())
                    else
                        need[card:objectName()] = 1
                    end
                else
                    if card:isAvailable(self.player) then
                        local usec = {isDummy=true,to=sgs.SPlayerList()}
                        self:useCardByClassName(card, usec)
                        if (not usec.card) then table.insert(discards, card:getEffectiveId()) end
                        if (not slash) and card:isKindOf("Slash") then table.insert(discards, card:getEffectiveId()) end
                        if card:isKindOf("Slash") then slash = true end
                    else
                        table.insert(discards, card:getEffectiveId())
                    end
                end
            end
            if #discards <= n then return {} end
            if #discards > n*1.5 then 
                return discards
            end
            return {}
        end
    end
    local cards = sgs.QList2Table(self.player:getHandcards())
    self:sortByUseValue(cards, true)
    local need = {["jink"] = 0, ["nullification"] = 0, ["peach"] = 0}
    local slash = false
    for _,card in ipairs(cards) do
        if need[card:objectName()] and need[card:objectName()] == 0 then
            if card:isKindOf("Peach") and (not self.player:isWounded()) then
                table.insert(discards, card:getEffectiveId())
            else
                need[card:objectName()] = 1
            end
        else
            if card:isAvailable(self.player) then
                local usec = {isDummy=true,to=sgs.SPlayerList()}
                self:useCardByClassName(card, usec)
                if (not usec.card) then table.insert(discards, card:getEffectiveId()) end
                if (not slash) and card:isKindOf("Slash") 
                and (not table.contains(discards, card:getEffectiveId())) then 
                    table.insert(discards, card:getEffectiveId()) 
                end
                if card:isKindOf("Slash") then slash = true end
            else
                table.insert(discards, card:getEffectiveId())
            end
        end
    end
    return discards
end

--洗墨

local nyarz_ximo_skill={}
nyarz_ximo_skill.name="nyarz_ximo"
table.insert(sgs.ai_skills,nyarz_ximo_skill)
nyarz_ximo_skill.getTurnUseCard=function(self,inclusive)
    if self.player:getMark("nyarz_ximo-PlayClear") > 0 then return end
    if #self.enemies == 0 then return end
    for _,enemy in ipairs(self.enemies) do
        if not enemy:getEquips():isEmpty() then
            return sgs.Card_Parse("#nyarz_ximo:.:")
        end
    end
    for _,enemy in ipairs(self.enemies) do
        if not enemy:isNude() then
            return sgs.Card_Parse("#nyarz_ximo:.:")
        end
    end
    if (not self:isWeak()) and (not self.player:isKongcheng()) then return sgs.Card_Parse("#nyarz_ximo:.:") end
end

sgs.ai_skill_use_func["#nyarz_ximo"] = function(card, use, self)
    self:sort(self.enemies, "defense")
    for _,enemy in ipairs(self.enemies) do
        if not enemy:getEquips():isEmpty() then
            use.card = card
            if use.to then use.to:append(enemy) end
            return 
        end
    end
    for _,enemy in ipairs(self.enemies) do
        if not enemy:isNude() then
            use.card = card
            if use.to then use.to:append(enemy) end
            return 
        end
    end
    if (not self:isWeak()) and self.player:isKongcheng() then
        use.card = card
        if use.to then use.to:append(self.player) end
    end

end

sgs.ai_use_priority.nyarz_ximo = 5
sgs.ai_card_intention.nyarz_ximo = 20

sgs.ai_skill_playerchosen.nyarz_ximo = function(self, targets)
    self:sort(self.friends, "defense")
    return self.friends[1]
end

sgs.ai_playerchosen_intention.nyarz_ximo = -40

--笔心

sgs.ai_cardsview_valuable.nyarz_bixin = function(self, class_name, player)
	if self.player:isKongcheng() then return end
	local classname2objectname = {
		["Slash"] = "slash", ["Jink"] = "jink",
		["Peach"] = "peach", ["Analeptic"] = "analeptic",
		["FireSlash"] = "fire_slash", ["ThunderSlash"] = "thunder_slash",
	}
	local name = classname2objectname[class_name]
	if not name then return end
    for _,card in sgs.qlist(self.player:getHandcards()) do
        if card:isKindOf(class_name) and (self.player:getHandcardNum() > 1) then return end
    end
	return string.format("#nyarz_bixin:.:%s", name)
end

local nyarz_bixin_skill={}
nyarz_bixin_skill.name="nyarz_bixin"
table.insert(sgs.ai_skills,nyarz_bixin_skill)
nyarz_bixin_skill.getTurnUseCard=function(self,inclusive)
    if self.player:isKongcheng() then return end
    local canuse = {"peach", "analeptic", "fire_slash", "thunder_slash", "slash"}
    for _,pattern in ipairs(canuse) do
        local n = 0
        if self.player:getHandcardNum() > 1 then
            for _,card in sgs.qlist(self.player:getHandcards()) do
                if card:objectName() == pattern then
                    n = 1
                    break
                end
            end
            if n > 0 then continue end
        end

        local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
        card:deleteLater()
        sgs.ai_use_priority.nyarz_bixin = sgs.ai_use_priority[card:getClassName()]
        if (not card:isAvailable(self.player)) then continue end

        local use = {isDummy=true,to=sgs.SPlayerList()}
        --self:useCardByClassName(card, use)
        self["useBasicCard"](self,card,use)
        if use.card then
            self.nyarz_bixin_to = use.to
            return sgs.Card_Parse("#nyarz_bixin:.:"..pattern)
        end
    end
end

sgs.ai_skill_use_func["#nyarz_bixin"] = function(card, use, self)
    use.card = card
    if use.to then use.to = self.nyarz_bixin_to end
end

sgs.ai_use_priority.nyarz_bixin = 8

sgs.ai_skill_choice.nyarz_bixin = function(self, choices)
    local items = choices:split("+")
    if #items == 1 then return items[1] end
    local num = {}
    for _,item in ipairs(items) do
        num[item] = 0
    end

    for _,card in sgs.qlist(self.player:getHandcards()) do
        for _,item in ipairs(items) do
            if card:isKindOf(item) then
                num[item] = num[item] + 1
            end
        end
    end

    local types = {"BasicCard","TrickCard","EquipCard"}
    local n = 0
    for _,ctype in ipairs(types) do
        if self.player:getMark("nyarz_bixin_"..ctype.."_lun") == 0 then n = n + 1 end
    end

    if n > 0 then
        for _,id in sgs.qlist(self.room:getDrawPile()) do
            local card = sgs.Sanguosha:getCard(id)
            for _,item in ipairs(items) do
                if card:isKindOf(item) then
                    num[item] = num[item] + 1
                end
            end
        end
    end
    local min = 99999
    for _,n in ipairs(num) do
        if n < min then min = n end
    end
    local maxnum = 0
    local result
    for _,item in ipairs(items) do
        if num[item] == min then
            result = item
            maxnum = maxnum + 1
        end
    end
    if maxnum == 1 then return result end
    for _,item in ipairs(items) do
        if num[item] == min and self.player:getMark("nyarz_bixin_"..item.."_lun") > 0 then
            return item
        end
    end
    for _,item in ipairs(items) do
        if num[item] == min then
            return item
        end
    end
    return items[math.random(1,#items)]
end


--典财

sgs.ai_skill_invoke.nyarz_diancai = true

--调度

sgs.ai_skill_playerchosen.nyarz_diaodu_get = function(self, targets)
    local tos = sgs.QList2Table(targets)
    self:sort(tos, "defense")
    for _,to in ipairs(tos) do
        if self:isFriend(to) and to:getJudgingArea():length() > 0 then return to end
    end
    for _,to in ipairs(tos) do
        if self:isEnemy(to) and (not to:isNude()) then return to end
    end
    return nil
end

sgs.ai_playerchosen_intention.nyarz_diaodu_get = 80

sgs.ai_skill_playerchosen.nyarz_diaodu_give = function(self, targets)
    local tos = sgs.QList2Table(targets)
    self:sort(tos, "defense")
    for _,to in ipairs(tos) do
        if self:isFriend(to)  then return to end
    end
    return tos[math.random(1,#tos)]
end

sgs.ai_playerchosen_intention.nyarz_diaodu_give = -80

sgs.ai_skill_invoke.nyarz_diaodu = function(self, data)
    local target = self.room:getTag("nyarz_diaodu"):toPlayer()
    if target and self:isFriend(target) then return true end
    return false
end

--诏讨

sgs.ai_skill_invoke.nyarz_zhaotao = true

sgs.ai_skill_playerchosen.nyarz_zhaotao = function(self, targets)
    local tos = sgs.QList2Table(targets)
    self:sort(tos, "defense")
    for _,to in ipairs(tos) do
        if (self:isEnemy(to)) then return to end
    end
    return nil
end

sgs.ai_playerchosen_intention.nyarz_zhaotao = 80

--三陈

sgs.ai_skill_invoke.nyarz_sanchen = function(self, data)
    return self.player:getMark("nyarz_sanchen_quip") == 0
end

sgs.ai_skill_playerchosen.nyarz_sanchen = function(self, targets)
    local tos = sgs.QList2Table(targets)
    self:sort(tos, "defense")
    for _,to in ipairs(tos) do
        if self:isFriend(to) then return to end
    end
    return self.player
end

sgs.ai_playerchosen_intention.nyarz_sanchen = -80

--残玺

sgs.ai_cardsview_valuable.nyarz_canxi = function(self, class_name, player)
	for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:getPhase() ~= sgs.Player_NotActive then
            if self.player:getMark("@nyarz_canxi_"..p:getKingdom()) == 0 then return end
        end
    end
	if class_name ~= "Nullification" then return end
    for _,card in sgs.qlist(self.player:getHandcards()) do
        if card:isKindOf(class_name) and (self.player:getHandcardNum() > 1) then return end
    end
    local cards = sgs.QList2Table(self.player:getCards("he"))
    self:sortByKeepValue(cards)
    for _,card in ipairs(cards) do
        if (not card:isKindOf("BasicCard")) then
            return string.format("#nyarz_canxi:%s:", card:getEffectiveId())
        end
    end
	return
end

--统围

local nyarz_tongwei_skill = {}
nyarz_tongwei_skill.name = "nyarz_tongwei"
table.insert(sgs.ai_skills,nyarz_tongwei_skill)
nyarz_tongwei_skill.getTurnUseCard = function(self)
    if self.player:hasUsed("#nyarz_tongwei") then return end
	return sgs.Card_Parse("#nyarz_tongwei:.:")
end

--此处引用luas函数内的制衡，不知有无修改，报错直接删除

sgs.ai_skill_use_func["#nyarz_tongwei"] = function(card,use,self)
	local unpreferedCards = {}
	local cards = sgs.QList2Table(self.player:getHandcards())

	if self.player:getHp()<3 then
		local use_slash,keep_jink,keep_analeptic,keep_weapon = false,false,false,nil
		local keep_slash = self.player:getTag("JilveWansha"):toBool()
		for _,zcard in sgs.list(self.player:getCards("he"))do
			if not isCard("Peach",zcard,self.player)
			then
				local shouldUse = true
				if isCard("Slash",zcard,self.player)
				and not use_slash
				then
					--local dummy_use = self:aiUseCard(zcard)
                    local dummy_use = {isDummy=true,to=sgs.SPlayerList()}
                    self:useCardByClassName(zcard, dummy_use)

					if dummy_use.card then
						if keep_slash then shouldUse = false end
						if dummy_use.to then
							for _,p in sgs.list(dummy_use.to)do
								if p:getHp()<=1 then
									shouldUse = false
									if self.player:distanceTo(p)>1 then keep_weapon = self.player:getWeapon() end
									break
								end
							end
							if dummy_use.to:length()>1 then shouldUse = false end
						end
						if not self:isWeak() then shouldUse = false end
						if not shouldUse then use_slash = true end
					end
				end
				if zcard:getTypeId()==sgs.Card_TypeTrick then
                    local dummy_use = {isDummy=true,to=sgs.SPlayerList()}
                    self:useCardByClassName(zcard, dummy_use)

					if dummy_use.card then shouldUse = false end
				end
				if zcard:getTypeId()==sgs.Card_TypeEquip and not self.player:hasEquip(zcard) then
                    local dummy_use = {isDummy=true,to=sgs.SPlayerList()}
                    self:useCardByClassName(zcard, dummy_use)
					if dummy_use.card then shouldUse = false end
					if keep_weapon and zcard:getEffectiveId()==keep_weapon:getEffectiveId() then shouldUse = false end
				end
				if self.player:hasEquip(zcard) and zcard:isKindOf("Armor") and not self:needToThrowArmor() then shouldUse = false end
				if self.player:hasEquip(zcard) and zcard:isKindOf("DefensiveHorse") and not self:needToThrowArmor() then shouldUse = false end
				if self.player:hasEquip(zcard) and zcard:isKindOf("WoodenOx") and self.player:getPile("wooden_ox"):length()>1 then shouldUse = false end
				if isCard("Jink",zcard,self.player) and not keep_jink then
					keep_jink = true
					shouldUse = false
				end
				if self.player:getHp()<2 and isCard("Analeptic",zcard,self.player) and not keep_analeptic then
					keep_analeptic = true
					shouldUse = false
				end
				if shouldUse then table.insert(unpreferedCards,zcard:getId()) end
			end
		end
	end

	if #unpreferedCards<1 then
		local use_slash_num = 0
		self:sortByKeepValue(cards)
		for _,card in ipairs(cards)do
			if card:isKindOf("Slash") then
				local will_use = false
				if use_slash_num<=sgs.Sanguosha:correctCardTarget(sgs.TargetModSkill_Residue,self.player,card)
				then
                    local dummy_use = {isDummy=true,to=sgs.SPlayerList()}
                    self:useCardByClassName(card, dummy_use)

					if dummy_use.card then
						will_use = true
						use_slash_num = use_slash_num+1
					end
				end
				if not will_use then table.insert(unpreferedCards,card:getId()) end
			end
		end

		local num = self:getCardsNum("Jink")-1
		if self.player:getArmor() then num = num+1 end
		if num>0 then
			for _,card in ipairs(cards)do
				if card:isKindOf("Jink") and num>0 then
					table.insert(unpreferedCards,card:getId())
					num = num-1
				end
			end
		end
		for _,card in ipairs(cards)do
			if card:isKindOf("Weapon") and self.player:getHandcardNum()<3
			or self:getSameEquip(card,self.player)
			or card:isKindOf("OffensiveHorse")
			or card:isKindOf("AmazingGrace")
			then table.insert(unpreferedCards,card:getId())
			elseif card:getTypeId()==sgs.Card_TypeTrick then
                local dummy_use = {isDummy=true,to=sgs.SPlayerList()}
                    self:useCardByClassName(card, dummy_use)
				if not dummy_use.card then table.insert(unpreferedCards,card:getId()) end
			end
		end

		if self.player:getWeapon() and self.player:getHandcardNum()<3 then
			table.insert(unpreferedCards,self.player:getWeapon():getId())
		end

		if self:needToThrowArmor() then
			table.insert(unpreferedCards,self.player:getArmor():getId())
		end

		if self.player:getOffensiveHorse() and self.player:getWeapon() then
			table.insert(unpreferedCards,self.player:getOffensiveHorse():getId())
		end
	end

	for i = #unpreferedCards,1,-1 do
		if sgs.Sanguosha:getCard(unpreferedCards[i]):isKindOf("WoodenOx") and self.player:getPile("wooden_ox"):length()>1 then
			table.removeOne(unpreferedCards,unpreferedCards[i])
		end
	end

	local use_cards = {}
	for i = #unpreferedCards,1,-1 do
		if not self.player:isJilei(sgs.Sanguosha:getCard(unpreferedCards[i])) then table.insert(use_cards,unpreferedCards[i]) end
	end

    local targets = sgs.QList2Table(self.room:getOtherPlayers(self.player))
    self:sort(targets, "defense")
    local target = targets[1]

    if #use_cards>0 then
		local card_str = string.format("#nyarz_tongwei:%s:", table.concat(use_cards,"+"))
		local acard = sgs.Card_Parse(card_str)
        use.card = acard
        if use.to then use.to:append(target) end
	end
end

sgs.ai_use_value.nyarz_tongwei = sgs.ai_use_value.ZhihengCard
sgs.ai_use_priority.nyarz_tongwei = sgs.ai_use_priority.ZhihengCard
sgs.dynamic_value.benefit.nyarz_tongwei = sgs.dynamic_value.benefit.ZhihengCard

sgs.ai_skill_choice.nyarz_tongwei = function(self, choices, data)
    local items = choices:split("+")
    if #items == 1 then return items[1] end
    local use = data:toCardUse()
    if use.from then
        if self:isFriend(use.from) then return "Trick" end
        if use.from:hasArmorEffect("eight_diagram") then return "Trick" end
        local Jink = 0
        for _,card in sgs.qlist(use.from:getHandcards()) do
            if card:isKindOf("Jink") then Jink = Jink + 1 end
        end
        if self.player:hasSkill("nyarz_cuguo") then
            if Jink <= 1 - self.player:getMark("nyarz_cuguo-Clear") then return "Slash" end
        else
            if Jink == 0 then return "Slash" end
        end
        return "Trick"
    end
    return items[math.random(1, #items)]
end

sgs.ai_skill_choice.nyarz_tongwei_slash = function(self, choices, data)
    local items = choices:split("+")
    if #items == 1 then return items[1] end
    local use = data:toCardUse()
    if use.from then
        if self:isFriend(use.from) then return "slash" end
        if use.from:hasArmorEffect("vine") 
        and (not (self.player:isChained() and use.from:isChained() and self.player:getHp() <= use.from:getHp())) then
            return "fire_slash"
        end
        if (not (self.player:isChained() and use.from:isChained())) then return "thunder_slash" end
        return "slash"
    end
    return "slash"
end

sgs.ai_skill_choice.nyarz_tongwei_trick = function(self, choices, data)
    local items = choices:split("+")
    if #items == 1 then return items[1] end
    local use = data:toCardUse()
    if use.from then
        if self:isFriend(use.from) then
            if self:isWeak(use.from) and use.from:isWounded()
            and table.contains(items, "god_salvation") then return "god_salvation" end
            if use.from:getJudgingArea():length() > 0 then
                local patterns = {"snatch", "dismantlement"}
                for _,pattern in ipairs(patterns) do
                    if table.contains(items, pattern) then return pattern end
                end
            end
            if table.contains(items, "ex_nihilo") then return "ex_nihilo" end
            if use.from:isChained() and table.contains(items, "iron_chain") then return "iron_chain" end
            if table.contains(items, "amazing_grace") then return "amazing_grace" end
            return items[math.random(1, #items)]
        end
        if (use.from:hasArmorEffect("vine") or self.player:getHandcardNum() + 2 >= use.from:getHandcardNum())
        and (not (self.player:isChained() and use.from:isChained() and self.player:getHp() <= use.from:getHp())) then
            return "fire_attack"
        end
        local SlashSelf = self:getCardsNum("Slash")
        local SlashTarget = 0
        local Jink = 0
        for _,card in sgs.qlist(use.from:getHandcards()) do
            if card:isKindOf("Jink") then Jink = Jink + 1 end
            if card:isKindOf("Slash") then SlashTarget = SlashTarget + 1 end
        end
        if (not (use.from:hasArmorEffect("vine") and use.from:hasArmorEffect("eight_diagram"))) 
        and Jink == 0 and table.contains(items, "archery_attack") then return "archery_attack" end
        if SlashTarget == 0 and (not use.from:hasArmorEffect("vine")) 
        and table.contains(items, "savage_assault") then return "savage_assault" end
        if SlashSelf >= SlashTarget and table.contains(items, "duel") then return "duel" end
        if (not use.from:isNude()) then
            local patterns = {"snatch", "dismantlement"}
            for _,pattern in ipairs(patterns) do
                if table.contains(items, pattern) then return pattern end
            end
        end
    end
    return items[math.random(1, #items)]
end

--乱政

sgs.ai_cardsview_valuable.nyarz_luanzheng = function(self, class_name, player)
	if self.player:isNude() then return end
    if self.player:getMark("nyarz_luanzheng_failed-Clear") > 0 then return end
	local classname2objectname = {
		["Slash"] = "slash", ["Jink"] = "jink",
		["Peach"] = "peach", ["Analeptic"] = "analeptic",
		["FireSlash"] = "fire_slash", ["ThunderSlash"] = "thunder_slash",
        ["Nullification"] = "nullification"
	}
	local name = classname2objectname[class_name]
	if not name then return end
    local mark = string.format("nyarz_luanzheng_guhuo_remove_%s_lun", name)
    if self.player:getMark(mark) > 0 then return end
    for _,card in sgs.qlist(self.player:getHandcards()) do
        if card:isKindOf(class_name) then return end
    end
    local cards = sgs.QList2Table(self.player:getCards("he"))
    return string.format("#nyarz_luanzheng:.:%s", name)
end
    
sgs.ai_skill_discard.nyarz_luanzheng_put = function(self, max, min)
    if self.player:isNude() then return end
    if self.player:getPhase() == sgs.Player_Play then
        if #self.friends_noself == 0 then
            local cards = sgs.QList2Table(self.player:getCards("he"))
            self:sortByKeepValue(cards)
            return {cards[1]:getEffectiveId()}
        else
            self:sort(self.friends_noself, "defense", true)
            for _,friend in ipairs(self.friends_noself) do
                if friend:getHandcardNum() > (self.player:getHandcardNum() + 1) then return {} end
            end
        end
        local cards = sgs.QList2Table(self.player:getCards("he"))
        self:sortByKeepValue(cards)
        return {cards[1]:getEffectiveId()}
    end
    if (not self:isWeak()) then return {} end
    local cards = sgs.QList2Table(self.player:getCards("he"))
    self:sortByKeepValue(cards)
    return {cards[1]:getEffectiveId()}
end

local nyarz_luanzheng_skill = {}
nyarz_luanzheng_skill.name = "nyarz_luanzheng"
table.insert(sgs.ai_skills, nyarz_luanzheng_skill)
nyarz_luanzheng_skill.getTurnUseCard = function(self, inclusive)
    if self.player:getMark("nyarz_luanzheng_failed-Clear") > 0 then return end
    local huace_patterns = self.room:getTag("nyarz_luanzheng_cards"):toString():split("+")
    --if not huace_patterns then return end
	for _,pattern in ipairs(huace_patterns) do
        local canuse = false
        local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
        card:setSkillName("nyarz_luanzheng")
        card:deleteLater()

        local mark = string.format("nyarz_luanzheng_guhuo_remove_%s_lun", pattern)
        if self.player:getMark(mark) == 0 and card:isAvailable(self.player) then
            canuse = true
        end

        if canuse then
            local usec = {isDummy=true,to=sgs.SPlayerList()}
            self:useCardByClassName(card, usec)
            if usec.card and (not (card:canRecast() and usec.to:length() < 1)) then
                self.nyarz_luanzheng_to = usec.to
                local card_str = string.format("#nyarz_luanzheng:.:%s",  pattern)
                return sgs.Card_Parse(card_str)
            end
        end
    end
end

sgs.ai_skill_use_func["#nyarz_luanzheng"] = function(card, use, self)
	use.card = card
    if use.to then use.to = self.nyarz_luanzheng_to end
end

sgs.ai_use_priority.nyarz_luanzheng = 6.8

sgs.ai_skill_discard.nyarz_luanzheng = function(self, max, min)
    local use = self.room:getTag("nyarz_luanzheng"):toCardUse()
    local target = use.from
    if (not target) or (not self:isFriend(target)) then return {} end
    if self:isWeak() or self.player:isNude() then return {} end
    if target:getPhase() == sgs.Player_NotActive and (not self:isWeak(target)) 
    and self.player:getHandcardNum() <= self.player:getHp() then return {} end
    if target:getPhase() == sgs.Player_Play then
        local cards = sgs.QList2Table(self.player:getCards("he"))
        self:sortByUseValue(cards)
        return {cards[1]:getEffectiveId()}
    end
    local cards = sgs.QList2Table(self.player:getCards("he"))
    self:sortByKeepValue(cards, true)
    return {cards[1]:getEffectiveId()}
end

sgs.ai_skill_playerchosen.nyarz_luanzheng = function(self, targets)
    local tos = sgs.QList2Table(self.room:getOtherPlayers(self.player))
    if #self.friends_noself == 0 then return tos[1] end
    self:sort(self.friends_noself, "handcard")
    for _,friend in ipairs(self.friends_noself) do
        if (not self:isWeak(friend)) then return friend end
    end
    return self.friends_noself[1]
end

--权倾

sgs.ai_skill_playerschosen.nyarz_quanqing = function(self, targets, max, min)
    local player = self.player
    if player:getPhase() ~= sgs.Player_NotActive then
        if player:getPhase() == sgs.Player_Discard 
        or player:getPhase() == sgs.Player_Finish then
            local tos = sgs.SPlayerList()
            for _,other in sgs.qlist(self.room:getOtherPlayers(player)) do
                if self:isFriend(other) then
                    tos:append(other)
                end
            end
            return tos
        end
        local tos = sgs.SPlayerList()
        for _,other in sgs.qlist(self.room:getOtherPlayers(player)) do
            if self:isFriend(other) then
                tos:append(other)
            end
            if self:isEnemy(other) then
                if other:getMark("&nyarz_quanqing_bad+#"..player:objectName().."-Clear") == 0 then
                    tos:append(other)
                end
            end
        end
        return tos
    end
    local tos = sgs.SPlayerList()
    local now = self.room:getCurrent()
    if now and self:isEnemy(now) and now:getPhase() == sgs.Player_Play
    and now:getMark("&nyarz_quanqing_bad+#"..player:objectName().."-Clear") == 0 then
        tos:append(now)
    end
    for _,other in sgs.qlist(self.room:getOtherPlayers(player)) do
        if self:isFriend(other) and other:getPhase() ~= sgs.Player_Play
        and ((not self:isWeak(other)) or (other:getMark("&nyarz_quanqing_bad+#"..player:objectName().."-Clear") > 0)) then
            tos:append(other)
        end
    end
    return tos
end
