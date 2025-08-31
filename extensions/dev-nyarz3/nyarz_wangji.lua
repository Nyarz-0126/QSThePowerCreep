-- 王基
nyarz_wangji = sgs.General(extension, "nyarz_wangji", "wei", 3, true, false, false)

nyarz_qizhi = sgs.CreateTriggerSkill{
    name = "nyarz_qizhi",
    events = {sgs.CardUsed,sgs.CardResponded},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        
        local card = nil
        if event == sgs.CardUsed then
            card = data:toCardUse().card
        else
            card = data:toCardResponse().m_card
        end
        if (not card) or (card:isKindOf("SkillCard")) then return false end

        if (player:getMark("&nyarz_qizhi-Clear") > 0 ) and (player:getPhase() == sgs.Player_NotActive) then return false end
        local targets = sgs.SPlayerList()
        local cant = true
        for _,p in sgs.qlist(room:getAlivePlayers()) do
            if (not p:isAllNude()) then
                targets:append(p)
                cant = false
            end
        end
        if cant then return false end
        --if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local target = room:askForPlayerChosen(player, targets, self:objectName(), "nyarz_qizhiask", true, true)
        if not target then return false end
        room:broadcastSkillInvoke("nyarz_qizhi")
        room:setPlayerMark(player, "&nyarz_qizhi-Clear", player:getMark("&nyarz_qizhi-Clear")+1)
        local card = room:askForCardChosen(player, target, "hej", self:objectName(), false, sgs.Card_MethodDiscard)
        room:throwCard(card, target, player)
        target:drawCards(1)
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_jinqu = sgs.CreateTriggerSkill{
    name = "nyarz_jinqu",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if player:getPhase() ~= sgs.Player_Finish then return false end
        if player:getMark("&nyarz_qizhi-Clear") == 0 then return false end
        local marks = math.min(player:getMark("&nyarz_qizhi-Clear"),5)
        local prompt = string.format("draw:%s:",marks)
        if not room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then return false end
        room:broadcastSkillInvoke("nyarz_jinqu")
        player:drawCards(marks)
        local num = player:getHandcardNum() - marks
        if num == 0 then return false end
        room:askForDiscard(player, self:objectName(), num, num, false, false)
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_wangji:addSkill(nyarz_qizhi)
nyarz_wangji:addSkill(nyarz_jinqu)

sgs.LoadTranslationTable{
    ["nyarz_wangji"] = "群阴·王基",
    ["&nyarz_wangji"] = "王基",
    ["#nyarz_wangji"] = "踏雪寻梅",
    ["designer:nyarz_wangji"] = "Nyarz",

    ["nyarz_qizhi"] = "奇制",
    [":nyarz_qizhi"] = "在你使用或打出一张牌时，你可以弃置一名角色区域内的一张牌，然后该角色摸一张牌。若此时不在你的回合内，此技能失效直到回合结束。",
    ["nyarz_qizhiask"] = "你可以弃置一名角色区域内的一张牌",
    ["nyarz_jinqu"] = "进趋",
    [":nyarz_jinqu"] = "结束阶段，你可以摸X张牌，然后将手牌弃至X张。(X为你本回合发动“奇制”的次数且至多为5)",
    ["nyarz_jinqu:draw"] = "你可以发动“进趋”摸%src张牌，然后将手牌弃至%src张",

    ["$nyarz_qizhi1"] = "奇制",
    ["$nyarz_qizhi2"] = "奇制",
    ["$nyarz_jinqu1"] = "进趋",
    ["$nyarz_jinqu2"] = "进趋",
    ["~nyarz_wangji"] = "群阴·王基",
}