-- 大梦仙尊
nyarz_zhouxuan = sgs.General(extension, "nyarz_zhouxuan", "wei", 3, true, false, false)

nyarz_wumei = sgs.CreateTriggerSkill{
    name = "nyarz_wumei",
    events = {sgs.TurnStart},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if player:getMark("nyarz_wumeiused_lun") > 0 then return false end
        local prompt = "nyarz_wumeiextraturn"
        local target = room:askForPlayerChosen(player, room:getAlivePlayers(), self:objectName(), prompt, true, true)
        if not target then return false end
        room:broadcastSkillInvoke(self:objectName())
        room:setPlayerMark(player, "nyarz_wumeiused_lun", 1)
        room:setPlayerMark(target, "&nyarz_wumei-SelfClear",1)

        local log = sgs.LogMessage()
        log.type = "$nyarz_wumeigainturn"
        log.arg = target:getGeneralName()
        log.arg2 = self:objectName()
        room:sendLog(log)

        target:gainAnExtraTurn()
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_wumeibuff = sgs.CreateTriggerSkill{
    name = "#nyarz_wumeibuff",
    events = {sgs.TurnStart,sgs.EventPhaseChanging},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.TurnStart then
            for _,p in sgs.qlist(room:getAlivePlayers()) do
                local hp = p:getHp()
                room:setPlayerMark(p, "nyarz_wumeihp-Clear", hp)
            end
        end
        if event == sgs.EventPhaseChanging then
            local change = data:toPhaseChange()
            if change.to == sgs.Player_NotActive then
                for _,p in sgs.qlist(room:getAlivePlayers()) do
                    local maxhp = p:getMaxHp()
                    local hp = math.min(p:getMark("nyarz_wumeihp-Clear"), maxhp)

                    if p:getHp() ~= hp then
                        local log = sgs.LogMessage()
                        log.type = "$nyarz_wumeichangehp"
                        log.arg = p:getGeneralName()
                        log.arg2 = "nyarz_wumei"
                        log.arg3 = hp
                        room:sendLog(log)

                        room:setPlayerProperty(p, "hp", sgs.QVariant(hp))
                    end
                end
            end
            if change.to == sgs.Player_Discard then
                local log = sgs.LogMessage()
                log.type = "$nyarz_wumeiskip"
                log.from = player
                log.arg = "nyarz_wumei"
                log.arg2 = "discard"
                room:sendLog(log)

                room:broadcastSkillInvoke("nyarz_wumei")
                player:skip(sgs.Player_Discard)
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:getMark("&nyarz_wumei-SelfClear") > 0
    end,
}

local function JudgeDamageCard(card)
    if card:isKindOf("BasicCard") then
        if card:isKindOf("Slash") then 
            return true
        else
            return false
        end
    elseif card:isKindOf("TrickCard") then
        local damagecards = {"duel", "fire_attack", "savage_assault", "archery_attack"}
        for _,p in ipairs(damagecards) do
            if card:objectName() == p then
                return true
            end
        end
        return false
    elseif card:isKindOf("EquipCard") then
        return false
    end
    return false
end

nyarz_zhanmeng = sgs.CreateTriggerSkill{
    name = "nyarz_zhanmeng",
    events = {sgs.CardUsed,sgs.CardResponded},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local card = nil
        if event == sgs.CardUsed then
            card = data:toCardUse().card
        elseif event == sgs.CardResponded then
            card = data:toCardResponse().m_card
        end
        if card:isKindOf("SkillCard") then return false end

        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        local allchoices = {"recover", "draw", "discard"}
        local choices = {}
        for _,cc in ipairs(allchoices) do
            if player:getMark("nyarz_zhanmeng"..cc.."-Clear") == 0 then
                table.insert(choices, cc)
            end
        end
        table.insert(choices, "cancel")

        local choice = room:askForChoice(player, self:objectName(), table.concat(choices,"+"))
        if choice == "cancel" then return false end
        room:broadcastSkillInvoke(self:objectName())
        room:setPlayerMark(player, "nyarz_zhanmeng"..choice.."-Clear", 1)
        room:setPlayerMark(player, "nyarz_zhanmeng-Clear", player:getMark("nyarz_zhanmeng-Clear")+1)

        local choicelog = sgs.LogMessage()
        choicelog.type = "$nyarz_zhanmengchoice"
        choicelog.from = player
        choicelog.arg = choice.."nyarz_zhanmeng"
        room:sendLog(choicelog)

        if choice == "recover" then
            room:setPlayerFlag(player, "nyarz_zhanmenggood")
            local target = room:askForPlayerChosen(player, room:getAlivePlayers(), self:objectName(), "@nyarz_zhanmeng:"..choice.."nyarz_zhanmeng", false, true)
            room:setPlayerFlag(player, "-nyarz_zhanmenggood")
            if target:isWounded() then
                local recover = sgs.RecoverStruct(player, nil, 1)
                room:recover(target, recover)
            end
            if target:isChained() then
                local log = sgs.LogMessage()
                log.type = "$nyarz_zhanmengrenew"
                log.from = target
                room:sendLog(log)

                room:setPlayerProperty(target, "chained", sgs.QVariant(false))
            end
            if not target:faceUp() then
                target:turnOver()
            end
        end

        if choice == "draw" then
            local yes = true
            local no = true
            local get = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
            for _,id in sgs.qlist(room:getDrawPile()) do
                local cc = sgs.Sanguosha:getCard(id)
                if (JudgeDamageCard(cc) and yes)then
                    get:addSubcard(cc)
                    yes = false
                elseif (not JudgeDamageCard(cc)) and no then
                    get:addSubcard(cc)
                    no = false
                end
                if yes and no then break end
            end
            player:obtainCard(get, false)
            get:deleteLater()
        end

        if choice == "discard" then
            local targets = sgs.SPlayerList()
            for _,p in sgs.qlist(room:getOtherPlayers(player)) do
                if p:canDiscard(p, "he") then
                    targets:append(p)
                end
            end
            if targets:length() == 0 then 
                room:setPlayerMark(player, "nyarz_zhanmeng"..choice.."-Clear", 0)
                room:setPlayerMark(player, "nyarz_zhanmeng-Clear", player:getMark("nyarz_zhanmeng-Clear")-1)
                local log = sgs.LogMessage()
                log.type = "$nyarz_zhanmengnocard"
                room:sendLog(log)
                return false 
            end

            local target = room:askForPlayerChosen(player, room:getAlivePlayers(), self:objectName(), "@nyarz_zhanmeng:"..choice.."nyarz_zhanmeng", false, true)
            local dis = room:askForDiscard(target, self:objectName(), 2, 2, false, true)
            local can = false
            if dis:subcardsLength() == 1 then can = true end
            if dis:subcardsLength() == 2 then
                local first = 100
                for _,id in sgs.qlist(dis:getSubcards()) do
                    local cc = sgs.Sanguosha:getCard(id)
                    local num = cc:getNumber()
                    if first == 100 then first = num
                    elseif first ~= num then can = true end
                end
            end
            if can then
                local damage = sgs.DamageStruct(nil, player, target, 1, sgs.DamageStruct_Fire)
                room:damage(damage)
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:getMark("nyarz_zhanmeng-Clear") < 3
    end,
}

nyarz_shenyou = sgs.CreateTriggerSkill{
    name = "nyarz_shenyou",
    events = {sgs.AskForPeachesDone, sgs.PreHpLost, sgs.PreHpRecover, sgs.DamageForseen, sgs.HpChanged},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.AskForPeachesDone then
            if player:getHp() > 0 then return false end
            room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
            local log1 = sgs.LogMessage()
            log1.type = "$nyarz_shenyouhp"
            log1.from = player
            room:sendLog(log1)

            room:setPlayerProperty(player, "hp", sgs.QVariant(1))
            room:setPlayerMark(player, "&nyarz_shenyou", 1)
            room:setPlayerMark(player, "nyarz_shenyoucount", 1)

            local log2 = sgs.LogMessage()
            log2.type = "$nyarz_shenyoustart"
            log2.from = player
            room:sendLog(log2)
        end

        if event == sgs.PreHpLost or event == sgs.PreHpRecover or sgs.DamageForseen then
            if player:getMark("&nyarz_shenyou") == 0 then return false end
            local can = false
            local log = sgs.LogMessage()
            log.type = "$nyarz_shenyoucompulosry"
            log.from = player
            if event == sgs.PreHpLost then
                log.arg = "nyarz_shenyouhplost"
                can = true
            elseif event == sgs.PreHpRecover then
                log.arg = "nyarz_shenyouhprecover"
                can = true
            elseif event == sgs.DamageForseen then
                log.arg = "nyarz_shenyoudamage"
                can = true
            end
            log.arg2 = "nyarz_shenyou"
            if can then
                room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
                room:sendLog(log)
                return true
            end
        end
        if event == sgs.HpChanged then
            if player:getMark("&nyarz_shenyou") == 0 then return false end
            if player:getHp() == 1 then return false end
            room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)

            local log1 = sgs.LogMessage()
            log1.type = "$nyarz_shenyouhp"
            log1.from = player
            room:sendLog(log1)

            room:setPlayerProperty(player, "hp", sgs.QVariant(1))
        end

    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_shenyouother = sgs.CreateTriggerSkill{
    name = "#nyarz_shenyouother",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        for _,p in sgs.qlist(room:getAlivePlayers()) do
            if p:getMark("nyarz_shenyoucount") == 1 then
                room:sendCompulsoryTriggerLog(p, "nyarz_shenyou", true, true)
                room:setPlayerMark(p, "nyarz_shenyoucount", 2)
                local log = sgs.LogMessage()
                log.type = "$nyarz_shenyougainturn"
                log.arg = p:getGeneralName()
                log.arg2 = "nyarz_shenyou"
                room:sendLog(log)

                p:gainAnExtraTurn()
            elseif p:getMark("nyarz_shenyoucount") == 2 then
                room:sendCompulsoryTriggerLog(p, "nyarz_shenyou", true, true)
                local log = sgs.LogMessage()
                log.type = "$nyarz_shenyoudie"
                log.from = p
                room:sendLog(log)
                room:killPlayer(p)
            end
        end

    end,
    can_trigger = function(self, target)
        return target and target:getPhase() == sgs.Player_NotActive
    end,
}

nyarz_zhouxuan:addSkill(nyarz_wumei)
nyarz_zhouxuan:addSkill(nyarz_wumeibuff)
nyarz_zhouxuan:addSkill(nyarz_zhanmeng)
nyarz_zhouxuan:addSkill(nyarz_shenyou)
nyarz_zhouxuan:addSkill(nyarz_shenyouother)
extension:insertRelatedSkills("nyarz_wumei","#nyarz_wumeibuff")
extension:insertRelatedSkills("nyarz_shenyou","#nyarz_shenyouother")

sgs.LoadTranslationTable{
    ["nyarz_zhouxuan"] = "群阴·大梦仙尊",
    ["#nyarz_zhouxuan"] = "大梦仙尊",
    ["&nyarz_zhouxuan"] = "周宣",
    ["designer:nyarz_zhouxuan"] = "Nyarz",

    ["nyarz_wumei"] = "寤寐",
    [":nyarz_wumei"] = "每轮限一次，你的回合开始前，你可以令一名角色执行一个额外的回合，同时令其跳过此回合内的弃牌阶段。\
    此额外回合结束时，所有存活角色将体力值调整至与回合开始时相同。",
    ["nyarz_wumeiextraturn"] = "你可以发动“寤寐”令一名角色执行一个额外的回合",
    ["$nyarz_wumeigainturn"] = "%arg 因 %arg2 的效果将执行一个额外的回合。",
    ["$nyarz_wumeichangehp"] = "%arg 因 %arg2 的效果将体力值调整至了 %arg3 点。",
    ["$nyarz_wumeiskip"] = "%from 因 %arg 的效果将跳过 %arg2 阶段。",
    ["nyarz_zhanmeng"] = "占梦",
    [":nyarz_zhanmeng"] = "占梦：当你使用或打出牌时，你可以执行一项（每回合每项限一次）：\
    ①获得一张伤害牌和一张非伤害牌。\
    ②令一名其他角色弃置两张牌，若这两张牌点数不同，对其造成一点火焰伤害。\
    ③令一名角色回复一点体力并复原武将牌。",
    ["nyarz_zhanmeng:recover"] = "令一名角色回复一点体力并复原武将牌",
    ["nyarz_zhanmeng:draw"] = "获得一张伤害牌和一张非伤害牌",
    ["nyarz_zhanmeng:discard"] = "令一名其他角色弃置两张牌，若这两张牌点数不同，对其造成一点火焰伤害",
    ["@nyarz_zhanmeng"] = "你可以 %src",
    ["$nyarz_zhanmengchoice"] = "%from 选择了 %arg。",
    ["$nyarz_zhanmengnocard"] = "<font color=\"red\"><b>没有其他角色可以弃置牌！！!</b></font>",
    ["recovernyarz_zhanmeng"] = "令一名角色回复一点体力并复原武将牌",
    ["drawnyarz_zhanmeng"] = "获得一张伤害牌和一张非伤害牌",
    ["discardnyarz_zhanmeng"] = "令一名其他角色弃置两张牌，若这两张牌点数不同，对其造成一点火焰伤害",
    ["$nyarz_zhanmengrenew"] = "%from 重置了武将牌。",
    ["nyarz_shenyou"] = "神游",
    [":nyarz_shenyou"] = "锁定技，当你进入濒死状态后，若你未被救回，则将你的体力值调整为1，防止此后你的体力值变化效果。当前回合结束时，你执行一个额外回合，此额外回合结束时，你死亡。",
    ["$nyarz_shenyouhp"] = "%from 将体力值调整为了 1 点。",
    ["$nyarz_shenyoustart"] = "%from 的体力值现在起被锁定为 1 点。",
    ["$nyarz_shenyoucompulosry"] = "%from 因 %arg2 的效果防止了 %arg 。",
    ["nyarz_shenyouhplost"] = "体力流失",
    ["nyarz_shenyouhprecover"] = "体力回复",
    ["nyarz_shenyoudamage"] = "受到伤害",
    ["$nyarz_shenyougainturn"] = "%arg 因 %arg2 的效果将执行一个额外的回合。",
    ["$nyarz_shenyoudie"] = "%from 魂归九天。",

    ["$nyarz_wumei1"] = "大梦三千如幻，所思方寸之间。",
    ["$nyarz_wumei2"] = "身居南山之隅，梦拥九天星辰。",
    ["$nyarz_zhanmeng1"] = "此为国梦，非君家之事也。",
    ["$nyarz_zhanmeng2"] = "梦刍狗吠，君欲得美食耳。",
    ["$nyarz_shenyou1"] = "夜梦玉京，今可去兮。",
    ["$nyarz_shenyou2"] = "人生如梦，假时亦真。",
    ["~nyarz_zhouxuan"] = "夜梦玉京，今可去兮。",
}