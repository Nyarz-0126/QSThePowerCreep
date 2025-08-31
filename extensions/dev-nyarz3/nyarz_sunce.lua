-- 孙策
nyarz_sunce = sgs.General(extension, "nyarz_sunce", "wu", 4, true, false, false,3)

nyarz_jiangdraw = sgs.CreateTriggerSkill{
    name = "#nyarz_jiangdraw",
    events = {sgs.TargetConfirmed,sgs.Damage,sgs.DamageForseen},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.TargetConfirmed then
            local use = data:toCardUse()
            local card = data:toCardUse().card
            if not use.from then
                return false
            end
            if (use.from:objectName() ~= player:objectName()) and (not use.to:contains(player)) then return false end
            if (not card:isKindOf("Slash")) and (card:objectName() ~= "duel") then return false end
            if not room:askForSkillInvoke(player, "nyarz_jiang", sgs.QVariant("draw")) then return false end
            room:broadcastSkillInvoke("nyarz_jiang")
            player:drawCards(1)
        end
        if event == sgs.Damage then
            local card = data:toDamage().card
            if card:hasFlag(player:objectName()) then
                room:sendCompulsoryTriggerLog(player, "nyarz_jiang")
                room:broadcastSkillInvoke("nyarz_jiang")
                player:drawCards(card:subcardsLength())
                if player:getMark("nyarz_hunzi") > 0 and player:isWounded() then
                    local rec = sgs.RecoverStruct(player, nil, 1)
                    room:recover(player, rec)
                end
            end
        end 
        if event == sgs.DamageForseen then
            local card = data:toDamage().card
            if not card then return false end
            if card:hasFlag(player:objectName()) and player:getMark("nyarz_hunzi") > 0 then
                room:sendCompulsoryTriggerLog(player, "nyarz_jiang")
                room:broadcastSkillInvoke("nyarz_jiang")
                local log = sgs.LogMessage()
                log.type = "$nyarz_jiangfor"
                log.arg = player:getGeneralName()
                room:sendLog(log)
                return true
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_jiang")
    end,
}

nyarz_jiang = sgs.CreateViewAsSkill
{
    name = "nyarz_jiang",
    n = 999,
    view_filter = function(self, selected, to_select)
        return sgs.Self:getHandcards():contains(to_select)
    end,
    view_as = function(self, cards)
        if #cards == 0 then return nil end
        local cc = nyarz_jiangCard:clone()
        for _,card in ipairs(cards) do
            cc:addSubcard(card)
        end
        return cc
    end,
    enabled_at_play = function(self, player)
        return not player:hasUsed("#nyarz_jiang")
    end
}

nyarz_jiangCard = sgs.CreateSkillCard
{
    name = "nyarz_jiang",
    filter = function(self, targets, to_select, player)
        local qtargets = sgs.PlayerList()
        for _,p in ipairs(targets) do
            qtargets:append(p)
        end
    
        local duel = sgs.Sanguosha:cloneCard("duel", sgs.Card_SuitToBeDecided, -1)
        duel:setSkillName("nyarz_jiang")
        
        for _,id in sgs.qlist(self:getSubcards()) do
            duel:addSubcard(sgs.Sanguosha:getCard(id))
        end

        duel:deleteLater()
        return duel and duel:targetFilter(qtargets, to_select, player) and not player:isProhibited(to_select, duel, qtargets)
    end,
    feasible = function(self, targets, player)
        local duel = sgs.Sanguosha:cloneCard("duel", sgs.Card_SuitToBeDecided, -1)
        duel:setSkillName("nyarz_jiang")
        for _,id in sgs.qlist(self:getSubcards()) do
            duel:addSubcard(sgs.Sanguosha:getCard(id))
        end
        duel:deleteLater()
        local qtargets = sgs.PlayerList()
        for _,p in ipairs(targets) do
            qtargets:append(p)
        end
        return duel and duel:targetsFeasible(qtargets, player)
    end,
    on_validate = function(self, cardUse)
        local source = cardUse.from
        local room = source:getRoom()

        local duel = sgs.Sanguosha:cloneCard("duel", sgs.Card_SuitToBeDecided, -1)
        duel:setSkillName("nyarz_jiang")
        for _,id in sgs.qlist(self:getSubcards()) do
            duel:addSubcard(sgs.Sanguosha:getCard(id))
        end
        room:loseHp(source, 1)
        room:setCardFlag(duel, source:objectName())
        return duel
    end,
}

nyarz_hunzi = sgs.CreateTriggerSkill{
    name = "nyarz_hunzi",
    events = {sgs.EnterDying},
    frequency = sgs.Skill_Wake,
    waked_skills = "nyarz_jiang2,nyarz_yinghun,nyarz_yingzi",
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        room:sendCompulsoryTriggerLog(player, self:objectName())
        room:setPlayerMark(player, "nyarz_hunzi", 1)
        room:broadcastSkillInvoke(self:objectName())
        local n = 2 - player:getHp()
        if n > 0 then
            local rec = sgs.RecoverStruct(player, nil, n)
            room:recover(player, rec)
        end
        room:loseMaxHp(player, 1)
        room:changeTranslation(player,"nyarz_jiang",2)
        room:acquireSkill(player, "nyarz_yinghun", true)
        room:acquireSkill(player, "nyarz_yingzi", true)
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:getMark("nyarz_hunzi") == 0
    end,
}

nyarz_yinghun = sgs.CreateTriggerSkill{
    name = "nyarz_yinghun",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local lost = player:getLostHp()
        lost = math.max(1, lost)
        local ta = room:askForPlayerChosen(player, room:getAlivePlayers(), self:objectName(), "@nyarz_yinghun:"..lost, true, true)
        if not ta then return false end
        room:broadcastSkillInvoke(self:objectName())
        local choices = {"draw="..lost,"dis="..lost}

        local tag = sgs.QVariant()
        tag:setValue(ta)
        player:setTag("nyarz_yinghun", tag)--ai

        local choice = room:askForChoice(player, self:objectName(), table.concat(choices,"+"))
        if string.find(choice, "draw") then
            ta:drawCards(lost)
            room:askForDiscard(ta, self:objectName(), 1, 1, false, true)
        elseif string.find(choice, "dis") then
            ta:drawCards(1)
            room:askForDiscard(ta, self:objectName(), lost, lost, false, true)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:getPhase() == sgs.Player_Start
    end,
}

nyarz_yingzi = sgs.CreateTriggerSkill{
    name = "nyarz_yingzi",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_Frequent,
    priority = 4,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local n = 0
        for _,p in sgs.qlist(room:getAlivePlayers()) do
            if p:getHandcardNum() <= player:getHandcardNum() then
                n = n + 1
            end
        end
        local prompt = string.format("draw:%s:",n)
        if not room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then return false end
        room:broadcastSkillInvoke(self:objectName())
        room:setPlayerMark(player, "&nyarz_yingzi-Clear", n)
        player:drawCards(n)
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:getPhase() == sgs.Player_Start
    end,
}

nyarz_yingzimax = sgs.CreateMaxCardsSkill{
    name = "#nyarz_yingzimax",
    extra_func = function(self, target)
        return target:getMark("&nyarz_yingzi-Clear")
    end,
}

nyarz_sunce:addSkill(nyarz_jiangdraw)
nyarz_sunce:addSkill(nyarz_jiang)
nyarz_sunce:addSkill(nyarz_hunzi)
extension:insertRelatedSkills("nyarz_jiang","#nyarz_jiangdraw")
extension:insertRelatedSkills("nyarz_yingzi","#nyarz_yingzimax")
if not sgs.Sanguosha:getSkill("nyarz_yinghun") then skills:append(nyarz_yinghun) end
if not sgs.Sanguosha:getSkill("nyarz_yingzi") then skills:append(nyarz_yingzi) end
if not sgs.Sanguosha:getSkill("#nyarz_yingzimax") then skills:append(nyarz_yingzimax) end

sgs.LoadTranslationTable{
    ["nyarz_sunce"] = "群阴·孙策",
    ["&nyarz_sunce"] = "孙策",
    ["#nyarz_sunce"] = "江东小霸王",
    ["designer:nyarz_sunce"] = "Nyarz",

    ["nyarz_jiang"] = "激昂",
    [":nyarz_jiang"] = "出牌阶段限一次，你可以失去一点体力并将任意张手牌当作【决斗】使用，此牌造成伤害后，你摸X张牌。（X为转化此【决斗】的手牌数）\
    当你使用【杀】或【决斗】指定目标或成为【杀】或【决斗】的目标后，你可以摸一张牌。",
    ["nyarz_jiang:draw"] = "你可以发动“激昂”摸一张牌",
    ["nyarz_jiang2"] = "激昂",
    [":nyarz_jiang2"] = "出牌阶段限一次，你可以失去一点体力并将任意张手牌当作【决斗】使用，此牌造成伤害后，你摸X张牌。（X为转化此【决斗】的手牌数）若你处于受伤状态，你再回复1点体力。防止此【决斗】对你造成的伤害。\
    当你使用【杀】或【决斗】指定目标或成为【杀】或【决斗】的目标后，你可以摸一张牌。",
    ["$nyarz_jiangfor"] = "防止了【决斗】对 %arg 造成的伤害。",
    ["nyarz_hunzi"] = "魂姿",
    [":nyarz_hunzi"] = "觉醒技，当你进入濒死状态时，你将体力值回复至2点，然后你减1点体力上限，修改“激昂”，获得“英姿”和“英魂”。",
    ["nyarz_yinghun"] = "英魂",
    [":nyarz_yinghun"] = "准备阶段，你可以选择一名角色，令其摸X张牌，然后弃1张牌；或令其摸1张牌，然后弃置X张牌。（X为你的已损体力值且至少为1）",
    ["nyarz_yinghun:draw"] = "令其摸%src张牌，然后弃1张牌",
    ["nyarz_yinghun:dis"] = "令其摸1张牌，然后弃%src张牌",
    ["@nyarz_yinghun"] = "你可以选择一名角色，令其摸%src张牌，然后弃1张牌；或令其摸1张牌，然后弃置%src张牌",
    ["nyarz_yingzi"] = "英姿",
    [":nyarz_yingzi"] = "准备阶段，你可以摸X张牌并令你本回合手牌上限+X。（X为手牌数不大于你的角色数）",
    ["nyarz_yingzi:draw"] = "你可以摸%src张牌并令你本回合手牌上限+%src",

    ["$nyarz_jiang1"] = "激昂",
    ["$nyarz_jiang2"] = "激昂",
    ["$nyarz_hunzi1"] = "魂姿",
    ["$nyarz_hunzi2"] = "魂姿",
    ["$nyarz_yinghun1"] = "英魂",
    ["$nyarz_yinghun2"] = "英魂",
    ["$nyarz_yingzi1"] = "英姿",
    ["$nyarz_yingzi2"] = "英姿",
    ["~nyarz_sunce"] = "群阴·孙策",
}