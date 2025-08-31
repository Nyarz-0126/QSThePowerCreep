-- 神张辽
nyarz_zhangliao_god = sgs.General(extension, "nyarz_zhangliao_god", "god", 4, true, false, false)

nyarz_duorui = sgs.CreateTriggerSkill{
    name = "nyarz_duorui",
    events = {sgs.Damage},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local ta = data:toDamage().to
        if not ta:isAlive() then return false end
        if ta:objectName() == player:objectName() then return false end
        if ta:getMark("nyarz_duoruifrom"..player:objectName().."_lun") > 0 then return false end
        local _data = sgs.QVariant()
        _data:setValue(ta)
        player:setTag("nyarz_duoruito", _data)--ai
        if not room:askForSkillInvoke(player, self:objectName(), _data) then return false end
        room:broadcastSkillInvoke(self:objectName())
        room:setPlayerMark(ta, "nyarz_duoruifrom"..player:objectName().."_lun", 1)
        local choices = {}
        local drskills = ta:getVisibleSkillList()
        for _,skill in sgs.qlist(drskills) do
            table.insert(choices,skill:objectName())
        end
        local lose = room:askForChoice(player, self:objectName(), table.concat(choices,"+"))
        room:detachSkillFromPlayer(ta, lose)
        room:setPlayerMark(ta, "&nyarz_duorui+:+"..lose.."_lun", 1)
        room:setPlayerMark(ta, "nyarz_duorui_lun", 1)
        player:drawCards(1)
        
        ta:setTag("nyarz_duoruifrom"..player:objectName(),sgs.QVariant(lose))
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_duoruireturn = sgs.CreateTriggerSkill{
    name = "#nyarz_duoruireturn",
    events = {sgs.RoundEnd},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        for _,p in sgs.qlist(room:getAlivePlayers()) do
            if p:getMark("nyarz_duorui_lun") > 0 then
                for _,ot in sgs.qlist(room:getAllPlayers(true)) do
                    if p:getMark("nyarz_duoruifrom"..ot:objectName().."_lun") > 0 then
                        room:setPlayerMark(p, "nyarz_duoruifrom"..ot:objectName().."_lun", 0)
                        local skill = p:getTag("nyarz_duoruifrom"..ot:objectName()):toString()
                        local log = sgs.LogMessage()
                        log.type = "$nyarz_duoruireturn"
                        log.arg = p:getGeneralName()
                        log.arg2 = "nyarz_duorui"
                        log.arg3 = skill
                        room:sendLog(log)
                        room:acquireSkill(p, skill, true)
                    end
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target ~= nil
    end,
}

nyarz_fengyingVS = sgs.CreateViewAsSkill{
    name = "nyarz_fengying",
    n = 1,
    response_pattern = "@@nyarz_fengying",
    view_filter = function(self, selected, to_select)
        return #selected < 1
    end,
    view_as = function(self, cards)
        if #cards == 0 then return nil end
        local c = nyarz_fengyingCard:clone()
        for _,card in ipairs(cards) do
            c:addSubcard(card)
        end
        return c
    end,
    enabled_at_play = function(self, player)
        return false
    end,
}

nyarz_fengyingCard = sgs.CreateSkillCard{
    name = "nyarz_fengying",
    filter = function(self, targets, to_select, player)
        local qtargets = sgs.PlayerList()
        for _,p in ipairs(targets) do
            qtargets:append(p)
        end
    
        local slash = sgs.Sanguosha:cloneCard("thunder_slash", sgs.Card_SuitToBeDecided, -1)
        slash:setSkillName(self:objectName())
        
        for _,id in sgs.qlist(self:getSubcards()) do
            slash:addSubcard(sgs.Sanguosha:getCard(id))
        end

        slash:deleteLater()
        return slash and slash:targetFilter(qtargets, to_select, player) and not player:isProhibited(to_select, slash, qtargets)
    end,
    feasible = function(self, targets, player)
        local slash = sgs.Sanguosha:cloneCard("thunder_slash", sgs.Card_SuitToBeDecided, -1)
        slash:setSkillName(self:objectName())
        for _,id in sgs.qlist(self:getSubcards()) do
            slash:addSubcard(sgs.Sanguosha:getCard(id))
        end
        slash:deleteLater()
        local qtargets = sgs.PlayerList()
        for _,p in ipairs(targets) do
            qtargets:append(p)
        end
        return slash and slash:targetsFeasible(qtargets, player)
    end,
    on_validate = function(self, cardUse)
        local source = cardUse.from
        local room = source:getRoom()

        room:setPlayerMark(source, "nyarz_fengying-Clear", source:getMark("nyarz_fengying-Clear")+1)
        local slash = sgs.Sanguosha:cloneCard("thunder_slash", sgs.Card_SuitToBeDecided, -1)
        slash:setSkillName(self:objectName())
        for _,id in sgs.qlist(self:getSubcards()) do
            slash:addSubcard(sgs.Sanguosha:getCard(id))
        end
        return slash
    end,
}

nyarz_fengyingtarget = sgs.CreateTargetModSkill{
    name = "#nyarz_fengyingtarget",
    residue_func = function(self, from, card)
        if card:getSkillName() == "nyarz_fengying" then return 1000 end
        return 0
    end,
    distance_limit_func = function(self, from, card)
        if card:getSkillName() == "nyarz_fengying" then return 1000 end
        return 0
    end,
}

nyarz_fengying = sgs.CreateTriggerSkill{
    name = "nyarz_fengying",
    events = {sgs.CardsMoveOneTime},
    frequency = sgs.Skill_NotFrequent,
    view_as_skill = nyarz_fengyingVS,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local move = data:toMoveOneTime()
        if move.to_place ~= sgs.Player_PlaceHand then return false end
        if (not move.to) or (move.to:objectName() ~= player:objectName()) then return false end
        room:askForUseCard(player, "@@nyarz_fengying", "@nyarz_fengying")
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:getMark("nyarz_fengying-Clear") < 4 
        and target:getMark("gamestart") > 0
    end,
}

nyarz_fengyingstart = sgs.CreateTriggerSkill{
    name = "#nyarz_fengyingstart",
    events = {sgs.GameStart},
    global = true,
    frequency = sgs.Skill_NotFrequent,
    priority = 10,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        for _,p in sgs.qlist(room:getAlivePlayers()) do
            room:setPlayerMark(p, "gamestart", 1)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_zhangliao_god:addSkill(nyarz_duorui)
nyarz_zhangliao_god:addSkill(nyarz_duoruireturn)
nyarz_zhangliao_god:addSkill(nyarz_fengying)
nyarz_zhangliao_god:addSkill(nyarz_fengyingVS)
nyarz_zhangliao_god:addSkill(nyarz_fengyingtarget)
nyarz_zhangliao_god:addSkill(nyarz_fengyingstart)
extension:insertRelatedSkills("nyarz_duorui","#nyarz_duoruireturn")
extension:insertRelatedSkills("nyarz_fengying","#nyarz_fengyingtarget")
extension:insertRelatedSkills("nyarz_fengying","#nyarz_fengyingstart")

sgs.LoadTranslationTable{
    ["nyarz_zhangliao_god"] = "群阴·神张辽",
    ["#nyarz_zhangliao_god"] = "破虏荡寇",
    ["&nyarz_zhangliao_god"] = "张辽",
    ["designer:nyarz_zhangliao_god"] = "Nyarz",

    ["nyarz_duorui"] = "夺锐",
    [":nyarz_duorui"] = "每轮每名其他角色限一次，在你对一名其他角色造成伤害后，你可以令其失去其武将牌上的一个技能直到本轮结束，然后你摸一张牌。",
    ["$nyarz_duoruireturn"] = "%arg 将获得因 %arg2 失去的 %arg3 。",
    ["nyarz_fengying"] = "锋影",
    [":nyarz_fengying"] = "每回合限四次，当你获得牌时，你可以将一张牌当作无距离和次数限制的【雷杀】使用。",
    ["@nyarz_fengying"] = "你可以将一张牌当作无距离和次数限制的【雷杀】使用",

    ["$nyarz_duorui1"] = "东吴虽锐挡三军，吾亦不惧！",
    ["$nyarz_duorui2"] = "尔比之东吴十万大军如何！",
    ["$nyarz_fengying1"] = "吴人惧我，如稚童之惧梦魇！",
    ["$nyarz_fengying2"] = "张辽来也，还不速速逃命！",
    ["~nyarz_zhangliao_god"] = "丞相知遇之恩，来世再报……",
}