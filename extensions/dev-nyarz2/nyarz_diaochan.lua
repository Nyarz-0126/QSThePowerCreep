-- 貂蝉
nyarz_diaochan = sgs.General(extension, "nyarz_diaochan", "qun", 3, false, false, false)

nyarz_biyue = sgs.CreateTriggerSkill{
    name = "nyarz_biyue",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if player:getPhase() == sgs.Player_Start then
            if player:getMark("&nyarz_biyue") > 0 then
                room:setPlayerMark(player, "&nyarz_biyue", 0)
                if player:getHandcardNum() > player:getMaxHp() then
                    local n = player:getHandcardNum() - player:getMaxHp()
                    room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
                    room:askForDiscard(player, self:objectName(), n, n, false, false)
                end
            end
        end

        if player:getPhase() == sgs.Player_Finish then
            room:setPlayerMark(player, "&nyarz_biyue", 0)
            local n = 1
            if player:isWounded() then n = n*2 end
            if player:getHandcardNum() >= player:getHp() then n = n*2 end
            if player:getMark("damage_point_round") == 0 then n = n*2 end
            room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
            if n == 8 then
                local log = sgs.LogMessage()
                log.type = "$nyarz_biyuediscard"
                log.from = player
                room:sendLog(log)
                room:setPlayerMark(player, "&nyarz_biyue", 1)
            end
            player:drawCards(n)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_lijian = sgs.CreateZeroCardViewAsSkill{
    name = "nyarz_lijian",
    view_as = function(self)
        return nyarz_lijianCard:clone()
    end,
    enabled_at_play = function(self, player)
        return player:usedTimes("#nyarz_lijian") < 2
    end
}

local function nyarz_lijiangetcard(pattern, cards)
    if not pattern then return nil end
    local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
    card:setSkillName("_nyarz_lijian")
    if #cards > 0 then
        local n = #cards
        for i = 1, n, 1 do
            card:addSubcard(cards[i])
        end
    end
    return card
end

local function nyarz_lijiancanuse(from, to, cards)
    local room = sgs.Sanguosha:currentRoom()
    local canuse = {}
    local slash = nyarz_lijiangetcard("slash", cards)
    if not room:isProhibited(from, to, slash) then
        table.insert(canuse, "slash")
        table.insert(canuse, "fire_slash")
        table.insert(canuse, "thunder_slash")
    end
    slash:deleteLater() 
    local duel = nyarz_lijiangetcard("duel", cards)
    if not room:isProhibited(from, to, duel) then
        duel:deleteLater() 
        table.insert(canuse, "duel")
    end
    duel:deleteLater() 
    return canuse
end

nyarz_lijianCard = sgs.CreateSkillCard{
    name = "nyarz_lijian",
    filter = function(self, targets, to_select, player)
        return #targets < 2
    end,
    feasible = function(self, targets, player)
        return #targets == 2
    end,
    on_use = function(self, room, source, targets)
        local room = source:getRoom()
        local cards = {}
        for _,p in ipairs(targets) do
            if not p:isNude() then
                local id = room:askForCardChosen(source, p, "he", "nyarz_lijian")
                table.insert(cards, sgs.Sanguosha:getCard(id))
                room:throwCard(id, p, source)
            end
        end
        local players = sgs.SPlayerList()
        local a = targets[1]
        local b = targets[2]
        local atob = nyarz_lijiancanuse(a, b, cards)
        if #atob > 0 then
            players:append(a)
        end
        local btoa = nyarz_lijiancanuse(b, a, cards)
        if #btoa > 0 then
            players:append(b)
        end
        if players:length() > 0 then
            local n = #cards
            local ta = room:askForPlayerChosen(source, players, self:objectName(), "@nyarz_lijian:"..n, true, true)
            if ta then
                local pattern 
                local from 
                local to
                if ta:objectName() == a:objectName() then
                    from = a
                    to = b
                    room:setPlayerMark(from, "nyarz_lijian", 1)
                    room:setPlayerMark(to, "nyarz_lijian", 2)
                    pattern = room:askForChoice(source, self:objectName(), table.concat(atob, "+"))
                elseif ta:objectName() == b:objectName() then
                    from = b
                    to = a
                    room:setPlayerMark(from, "nyarz_lijian", 1)
                    room:setPlayerMark(to, "nyarz_lijian", 2)
                    pattern = room:askForChoice(source, self:objectName(), table.concat(btoa, "+"))
                end
                room:setPlayerMark(from, "nyarz_lijian", 0)
                room:setPlayerMark(to, "nyarz_lijian", 0)
                
                local card = nyarz_lijiangetcard(pattern, cards)
                room:setCardFlag(card, "nyarz_lijianfrom"..source:objectName())
                local use = sgs.CardUseStruct(card, from, to, false, self, source)
                room:useCard(use)
            end
        end
    end
}

nyarz_lijianbuff = sgs.CreateTriggerSkill{
    name = "#nyarz_lijianbuff",
    events = {sgs.Damage},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local damage = data:toDamage()
        if (not damage.card) or (damage.card:getSkillName() ~= "nyarz_lijian") then return false end
        for _, p in sgs.qlist(room:getAlivePlayers()) do
            if damage.card:hasFlag("nyarz_lijianfrom"..p:objectName()) then
                room:addPlayerHistory(p, "#nyarz_lijian", 1)
            end
        end
    end,
    can_trigger = function(self, target)
        return target 
    end,
}

nyarz_diaochan:addSkill(nyarz_biyue)
nyarz_diaochan:addSkill(nyarz_lijian)
nyarz_diaochan:addSkill(nyarz_lijianbuff)
extension:insertRelatedSkills("nyarz_lijian", "#nyarz_lijianbuff")

sgs.LoadTranslationTable{
    ["nyarz_diaochan"] = "群阴·貂蝉",
    ["&nyarz_diaochan"] = "貂蝉",
    ["#nyarz_diaochan"] = "舞惑群心",
    ["designer:nyarz_diaochan"] = "Nyarz",

    ["nyarz_biyue"] = "闭月",
    [":nyarz_biyue"] = "锁定技，结束阶段，你摸1张牌。\
    以下条件每满足一项，摸牌数便增加一倍。\
    ①你已受伤。\
    ②本回合内未造成过伤害。\
    ③手牌数不小于体力值。\
    若全部满足，你的下个准备阶段须将手牌弃至体力上限。",
    ["$nyarz_biyuediscard"] = "%from 于其下个准备阶段需将手牌弃至体力上限。",
    ["nyarz_lijian"] = "离间",
    [":nyarz_lijian"] = "出牌阶段限一次，你可以选择两名角色，你弃置这些角色各一张牌，然后你可以令其中一名角色将这两张牌当作【杀】或【决斗】对另一名角色使用。若没有角色因此受到伤害，此技能于本阶段内改为出牌阶段限两次。",
    ["@nyarz_lijian"] = "你可以令其中一名角色将这%src张牌当作【杀】或【决斗】对另一名角色使用",

    ["$nyarz_biyue1"] = "薄酒醉红颜，广袂羞掩面。",
    ["$nyarz_biyue2"] = "芳草更芊芊，荷池映玉颜。",
    ["$nyarz_lijian1"] = "太师若献妾于吕布，妾宁死不受此辱。",
    ["$nyarz_lijian2"] = "贱妾污浊之身，岂可复侍将军。",
    ["~nyarz_diaochan"] = "终不负阿父之托……",
}
-- AI
--离间

local nyarz_lijian_skill = {}
nyarz_lijian_skill.name = "nyarz_lijian"
table.insert(sgs.ai_skills, nyarz_lijian_skill)
nyarz_lijian_skill.getTurnUseCard = function(self, inclusive)
    if self.player:usedTimes("#nyarz_lijian") >= 2 then return end
    return sgs.Card_Parse("#nyarz_lijian:.:")
end

sgs.ai_skill_use_func["#nyarz_lijian"] = function(card, use, self)
    local targets = {}
    local to = sgs.SPlayerList()
    self:sort(self.enemies, "defense")
    for _, p in ipairs(self.enemies) do
        if #targets < 2 then
            table.insert(targets, p:objectName())
            to:append(p)
        end
    end
    if #targets < 2 then
        local others = {}
        for _,p in sgs.qlist(self.room:getOtherPlayers(self.player)) do
            if (not table.contains(targets, p:objectName())) and (not self:isFriend(p)) then
                table.insert(others, p)
            end
        end
        self:sort(others, "defense")
        for _, p in ipairs(others) do
            if #targets < 2 then
                table.insert(targets, p:objectName())
                to:append(p)
            end
        end
    end
    if #targets < 2 and #targets == 1 then
        self:sort(self.friends, "handcard",true)
        for _, p in ipairs(self.friends) do
            if #targets < 2 and (not table.contains(targets, p:objectName())) then
                table.insert(targets, p:objectName())
                to:append(p)
            end
        end
    end
    if #targets < 2 then
        return "."
    else
        local card_str = string.format("#nyarz_lijian:.:->%s", table.concat(targets, "+"))
        local acard = sgs.Card_Parse(card_str)
        assert(acard)
        use.card = acard
        if use.to then
            use.to = to
        end
    end
end

sgs.ai_skill_playerchosen.nyarz_lijian = function(self, targets)
    for _,target in sgs.qlist(targets) do
        if self:isFriend(target) or target:objectName() == self.player:objectName() then
            return target
        end
    end
    local can = {}
    for _,target in sgs.qlist(targets) do
        table.insert(can, target)
    end
    self:sort(can, "defense")
    return can[#can]
end

sgs.ai_skill_choice["nyarz_lijian"] = function(self, choices, data)
    choices = choices:split("+")
    local from
    local to
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:getMark("nyarz_lijian") == 1 then
            from = p
        elseif p:getMark("nyarz_lijian") == 2 then
            to = p
        end
    end
    if self:isFriend(from) then
        if to:hasArmorEffect("vine") then
            for _,choice in ipairs(choices) do
                if string.find(choice, "fire_slash") then
                    return choice
                end
            end
        end
        for _,choice in ipairs(choices) do
            if string.find(choice, "slash") then
                return choice
            end
        end
    end
    if (not self:isFriend(from)) and (self.player:usedTimes("#nyarz_lijian") >= 2) then
        if table.contains(choices, "duel") then
            return "duel"
        end
    end
    if to:hasArmorEffect("vine") then
        for _,choice in ipairs(choices) do
            if string.find(choice, "fire_slash") then
                return choice
            end
        end
    end
    if to:isChained() or (self.player:usedTimes("#nyarz_lijian") < 2) then
        if table.contains(choices, "slash") then
            return "slash"
        end
    end
    return choices[math.random(1, #choices)]
end

sgs.ai_card_intention.nyarz_lijian = function(self, card, from, tos)
    for _,to in ipairs(tos) do
        sgs.updateIntention(from, to, 60)
    end
end

sgs.ai_playerchosen_intention.nyarz_lijian = function(self, from, to)
    sgs.updateIntention(from, to, -30)
end

sgs.ai_use_priority.nyarz_lijian = sgs.ai_use_priority.Slash + 0.1