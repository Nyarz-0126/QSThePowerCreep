-- 神刘备
nyarz_liubei_god = sgs.General(extension, "nyarz_liubei_god", "god", 6, true, false, false)

nyarz_longnu = sgs.CreateViewAsSkill
{
    name = "nyarz_longnu",
    n = 1,
    frequency = sgs.Skill_Compulsory,
    view_filter = function(self, selected, to_select)
        if #selected >= 1 then return false end
        if not sgs.Self:getHandcards():contains(to_select) then return false end

        local slash = nil
        if to_select:isRed() then 
            slash = sgs.Sanguosha:cloneCard("fire_slash", sgs.Card_SuitToBeDecided, -1)
        elseif to_select:isBlack() then
            slash = sgs.Sanguosha:cloneCard("thunder_slash", sgs.Card_SuitToBeDecided, -1)
        end
        slash:addSubcard(to_select)
        slash:setSkillName(self:objectName())
        if not slash:isAvailable(sgs.Self) then slash:deleteLater() return false end
        slash:deleteLater()

        if sgs.Self:getMark("&nyarz_longnuall-PlayClear") > 0 then return to_select:isRed() or to_select:isBlack() end
        if sgs.Self:getMark("&nyarz_longnu+:+fire_slash-PlayClear") > 0 then return to_select:isRed() end
        if sgs.Self:getMark("&nyarz_longnu+:+thunder_slash-PlayClear") > 0 then return to_select:isBlack() end
        return false 
    end,
    view_as = function(self, cards)
        if #cards == 0 then return nil end
        local card = nil
        if cards[1]:isRed() then 
            card = sgs.Sanguosha:cloneCard("fire_slash", sgs.Card_SuitToBeDecided, -1)
        elseif cards[1]:isBlack() then
            card = sgs.Sanguosha:cloneCard("thunder_slash", sgs.Card_SuitToBeDecided, -1)
        end
        card:addSubcard(cards[1])
        card:setSkillName(self:objectName())
        return card
    end,
    enabled_at_play = function(self, player)
        return true
    end,
    enabled_at_response = function(self, player, pattern)
        if player:getPhase() ~= sgs.Player_Play then return false end
        if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE then return false end
        return pattern == "slash"
    end
}

nyarz_longnustart = sgs.CreateTriggerSkill{
    name = "#nyarz_longnustart",
    events = {sgs.EventPhaseStart, sgs.Death},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.EventPhaseStart then
            room:sendCompulsoryTriggerLog(player, "nyarz_longnu")
            room:broadcastSkillInvoke("nyarz_longnu")
            local choices = {"red", "black", "all"}
            local choice = room:askForChoice(player, "nyarz_longnu", table.concat(choices, "+"))
            
            if choice == "red" or choice == "all" then
                room:loseHp(player, 1)
                player:drawCards(2)
                if choice ~= "all" then
                    room:setPlayerMark(player, "&nyarz_longnu+:+fire_slash-PlayClear", 1)
                end
            end

            if choice == "black" or choice == "all" then
                room:loseMaxHp(player, 1)
                player:drawCards(2)
                if choice ~= "all" then
                    room:setPlayerMark(player, "&nyarz_longnu+:+thunder_slash-PlayClear", 1)
                end
            end

            if choice == "all" then
                room:setPlayerMark(player, "&nyarz_longnuall-PlayClear", 1)
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_longnu") and target:getPhase() == sgs.Player_Play
    end,
}

nyarz_longnubuff = sgs.CreateTargetModSkill{
    name = "#nyarz_longnubuff",
    residue_func = function(self, from, card)
        if card:objectName() ~= "slash" and from:hasSkill("nyarz_longnu") then
            if not from:hasUsed(card:getClassName()) then return 1000 end
        end
        return 0
    end,
    distance_limit_func = function(self, from, card)
        if card:objectName() ~= "slash" and from:hasSkill("nyarz_longnu") then
            return 1000 
        end
        return 0
    end,
}

nyarz_longnukill = sgs.CreateTriggerSkill{
    name = "#nyarz_longnukill",
    events = {sgs.Death},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.Death then
            local death = data:toDeath()
            if death.who:getMark("nyarz_longnutrigger") > 0 then return false end
            if death.damage and death.damage.from and death.damage.from:getMark("&nyarz_longnuall-PlayClear") > 0 then
                room:sendCompulsoryTriggerLog(death.damage.from, "nyarz_longnu")
                room:broadcastSkillInvoke("nyarz_longnu")
                room:gainMaxHp(death.damage.from, 2)
                room:recover(death.damage.from, sgs.RecoverStruct(death.damage.from, nil, 1))
            end
            room:setPlayerMark(death.who, "nyarz_longnutrigger", 1)
        end
    end,
    can_trigger = function(self, target)
        return target 
    end,
}

nyarz_jieyingY = sgs.CreateTriggerSkill{
    name = "nyarz_jieyingY",
    events = {sgs.GameStart,sgs.EventAcquireSkill, sgs.ChainStateChange, sgs.DamageForseen, sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()

        if event == sgs.GameStart or event == sgs.EventAcquireSkill then
            if player:isChained() then return false end
            if event == sgs.EventAcquireSkill then
                if data:toString() ~= self:objectName() then return false end
            end
            room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
            room:setPlayerChained(player)
        end

        if event == sgs.ChainStateChange then
            if not player:isChained() then return false end
            room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
            return true
        end

        if event == sgs.DamageForseen then
            local damage = data:toDamage()
            if not damage.chain then return false end
            room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
            local log = sgs.LogMessage()
            log.type = "$nyarz_jieyingYforseen"
            log.from = player
            log.arg = self:objectName()
            room:sendLog(log)
            return true
        end

        if event == sgs.EventPhaseStart then
            if player:getPhase() ~= sgs.Player_Finish then return false end
            local targets = sgs.SPlayerList()
            for _,p in sgs.qlist(room:getOtherPlayers(player)) do
                if not p:isChained() then
                    targets:append(p)
                end
            end
            if targets:length() == 0 then return false end
            room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
            local target = room:askForPlayerChosen(player, targets, self:objectName(), "@nyarz_jieyingY", false, true)
            room:setPlayerChained(target)
        end

    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_liubei_god:addSkill(nyarz_longnustart)
nyarz_liubei_god:addSkill(nyarz_longnu)
nyarz_liubei_god:addSkill(nyarz_longnubuff)
nyarz_liubei_god:addSkill(nyarz_longnukill)
nyarz_liubei_god:addSkill(nyarz_jieyingY)
extension:insertRelatedSkills("nyarz_longnu", "#nyarz_longnubuff")
extension:insertRelatedSkills("nyarz_longnu", "#nyarz_longnukill")
extension:insertRelatedSkills("nyarz_longnu", "#nyarz_longnustart")

sgs.LoadTranslationTable{
    ["nyarz_liubei_god"] = "群阴·神刘备",
    ["&nyarz_liubei_god"] = "刘备",
    ["#nyarz_liubei_god"] = "至仁至信",
    ["designer:nyarz_liubei_god"] = "Nyarz",

    ["nyarz_longnu"] = "龙怒",
    [":nyarz_longnu"] = "锁定技，出牌阶段开始时，你须选择一项：\
    ①失去1点体力并摸2张牌，本阶段内你可以将红色手牌当作【火杀】使用。\
    ②失去1点体力上限并摸2张牌，本阶段内你可以将黑色手牌当作【雷杀】使用。\
    背水：当你于此阶段内杀死一名角色后，你加2点体力上限并回复1点体力。\
    你于出牌阶段内可以额外使用每种属性的【杀】各一张，且你使用属性【杀】无距离限制。\
    ps:尽管技能按钮是黑色的，但是你可以直接点。",
    ["nyarz_longnuall"] = "龙怒：背水",
    ["nyarz_longnu:red"] = "失去1点体力并摸2张牌，本阶段内你可以将红色手牌当作【火杀】使用",
    ["nyarz_longnu:black"] = "失去1点体力上限并摸2张牌，本阶段内你可以将黑色手牌当作【雷杀】使用",
    ["nyarz_longnu:all"] = "背水：当你于此阶段内杀死一名角色后，你加2点体力上限并回复1点体力。",
    ["nyarz_jieyingY"] = "结营",
    [":nyarz_jieyingY"] = "锁定技，你始终处于连环状态。结束阶段，你须横置一名其他角色。防止你受到的铁索连环传导的属性伤害。",
    ["$nyarz_jieyingYforseen"] = "%from 因 %arg 的效果防止了受到传导伤害。",
    ["@nyarz_jieyingY"] = "你须横置一名其他角色",

    ["$nyarz_longnu1"] = "龙怒",
    ["$nyarz_longnu2"] = "龙怒",
    ["$nyarz_jieyingY1"] = "结营",
    ["$nyarz_jieyingY2"] = "结营",
    ["~nyarz_liubei_god"] = "群阴·神刘备",
}