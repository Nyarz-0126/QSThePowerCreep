-- 刘焉
nyarz_liuyan = sgs.General(extension, "nyarz_liuyan", "qun", 3, true, false, false)

nyarz_tushe = sgs.CreateTriggerSkill{
    name = "nyarz_tushe",
    events = {sgs.TargetConfirmed},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local use = data:toCardUse()
        if use.from:objectName() ~= player:objectName() then return false end
        local n = use.to:length()
        local prompt = string.format("draw:%s:",n)
        room:setPlayerMark(player, "dnyarz_tushe", n)
        if not room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then return false end
        room:broadcastSkillInvoke(self:objectName())
        if player:getHandcardNum() > 0 then
            for _,p in sgs.qlist(player:getHandcards()) do
                if p:isKindOf("BasicCard") then
                    room:setPlayerMark(player, "nyarz_tushe-Clear", 1)
                    break
                end
            end
        end
        player:drawCards(n)
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and (target:getMark("nyarz_tushe-Clear") == 0)
    end,
}

nyarz_limu = sgs.CreateViewAsSkill
{
    name = "nyarz_limu",
    n = 1,
    view_filter = function(self, selected, to_select)
        local player = sgs.Self
        if player:containsTrick("indulgence") and to_select:isRed() then return false end
        if player:containsTrick("supply_shortage") and to_select:isBlack() then return false end
        return #selected < 1
    end,
    view_as = function(self, cards)
        if #cards ~= 1 then return nil end
        local cc = dnyarz_limuCard:clone()
        for _,card in ipairs(cards) do
            cc:addSubcard(card)
        end
        return cc
    end,
    enabled_at_play = function(self, player)
        return (not player:containsTrick("indulgence")) or (not player:containsTrick("supply_shortage"))
    end ,
}

dnyarz_limuCard = sgs.CreateSkillCard
{
    name = "nyarz_limu",
    will_throw = false,
    filter = function(self, targets, to_select)
        return to_select:objectName() == sgs.Self:objectName()
    end,
    on_validate = function(self, cardUse)
        local source = cardUse.from
        local room = source:getRoom()

        local pattern = nil
        local card_ids = self:getSubcards()
        for _,id in sgs.qlist(card_ids) do
            local cc = sgs.Sanguosha:getCard(id)
            if cc:isRed() then 
                pattern = "indulgence"
                break
            elseif cc:isBlack() then
                pattern = "supply_shortage"
                break
            end
        end

        local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
        for _,id in sgs.qlist(card_ids) do
            local cc = sgs.Sanguosha:getCard(id)
            card:addSubcard(cc)
        end
        card:setSkillName(self:objectName())
        return card
    end,
}

nyarz_limubuff = sgs.CreateTargetModSkill{
    name = "#nyarz_limubuff",
    pattern = "BasicCard,TrickCard",
    residue_func = function(self, from, card)
        if from:hasSkill("nyarz_limu") then
            if from:getJudgingArea():length() > 0 then
                return 1000
            end
        end
    end,
    distance_limit_func = function(self, from, card)
        if from:hasSkill("nyarz_limu") then
            if from:getJudgingArea():length() > 0 then
                return 1000
            end
        end
    end,
    extra_target_func = function(self, from, card)
        return 0
    end,
}

nyarz_limuelse = sgs.CreateTriggerSkill{
    name = "#nyarz_limuelse",
    events = {sgs.TargetConfirmed},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local use = data:toCardUse()
        if not use.to:contains(player) then return false end
        if use.card:objectName() == "indulgence" and player:isWounded() then
            if not room:askForSkillInvoke(player, "nyarz_limu", sgs.QVariant("rec")) then return false end
            room:broadcastSkillInvoke("nyarz_limu")
            local rec = sgs.RecoverStruct(player, nil, 1)
            room:recover(player, rec)
        elseif use.card:objectName() == "supply_shortage" then 
            if not room:askForSkillInvoke(player, "nyarz_limu", sgs.QVariant("draw")) then return false end
            room:broadcastSkillInvoke("nyarz_limu")
            player:drawCards(2)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_limu")
    end,
}

nyarz_liuyan:addSkill(nyarz_tushe)
nyarz_liuyan:addSkill(nyarz_limu)
nyarz_liuyan:addSkill(nyarz_limubuff)
nyarz_liuyan:addSkill(nyarz_limuelse)
extension:insertRelatedSkills("nyarz_limu","#nyarz_limubuff")
extension:insertRelatedSkills("nyarz_limu","#nyarz_limuelse")

sgs.LoadTranslationTable{
    ["nyarz_liuyan"] = "群阴·刘焉",
    ["&nyarz_liuyan"] = "刘焉",
    ["#nyarz_liuyan"] = "雄踞一方",
    ["designer:nyarz_liuyan"] = "Nyarz",

    ["nyarz_tushe"] = "图射",
    [":nyarz_tushe"] = "每回合限一次，当你使用牌指定目标后，你可以摸X张牌。若你的手牌中没有基本牌，此技能无次数限制。（X为你指定的目标数）",
    ["nyarz_tushe:draw"] = "你可以发动“图射”摸%src张牌",
    ["nyarz_limu"] = "立牧",
    [":nyarz_limu"] = "你可以将红色牌/黑色牌当作【乐不思蜀】/【兵粮寸断】对自己使用，然后回复一点体力/摸两张牌。若你的判定区有牌，你使用牌无次数和距离限制。",
    ["nyarz_limu:rec"] = "你可以发动“立牧”回复1点体力",
    ["nyarz_limu:draw"] = "你可以发动“立牧”摸2张牌",

    ["$nyarz_tushe1"] = "图射",
    ["$nyarz_tushe2"] = "图射",
    ["$nyarz_limu1"] = "立牧",
    ["$nyarz_limu2"] = "立牧",
    ["~nyarz_liuyan"] = "群阴·刘焉",
}