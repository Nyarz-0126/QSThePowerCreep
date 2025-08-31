-- 留赞
nyarz_liuzan = sgs.General(extension, "nyarz_liuzan", "wu", 4, true, true, false)

Diyfenyin = sgs.CreateTriggerSkill{
    name = "Diyfenyin",
    events = {sgs.CardsMoveOneTime,sgs.EventPhaseStart},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.CardsMoveOneTime then
            local move = data:toMoveOneTime()
            if move.to_place ~= sgs.Player_DiscardPile then return false end
            local names = player:getMarkNames()
            local mark = nil
            for _,p in ipairs(names) do
                if (string.find(p,"&Diyfenyin")) and (player:getMark(p) > 0) then
                    mark = p
                    break
                end
            end
            for _,id in sgs.qlist(move.card_ids) do
                local card = sgs.Sanguosha:getCard(id)
                local suit = card:getSuitString()
                if ((mark ~= nil) and (not string.find(mark,suit))) or (mark == nil) then
                    room:sendCompulsoryTriggerLog(player, self:objectName())
                    local n = math.random(1,2)
                    room:broadcastSkillInvoke("tenyearfenyin",n)
                    player:drawCards(1)
                    if mark == nil then
                    mark = "&Diyfenyin".."+"..suit.."_char"
                    else
                        room:setPlayerMark(player, mark, 0)
                        mark = mark.."+"..suit.."_char"
                    end
                    room:setPlayerMark(player, mark, 1)
                end
            end
        end

        if event == sgs.EventPhaseStart then
            if not ((player:getPhase() == sgs.Player_Start) or (player:getPhase() == sgs.Player_Finish)) then return false end
            local names = player:getMarkNames()
            local mark = nil
            for _,p in ipairs(names) do
                if (string.find(p,"&Diyfenyin")) and (player:getMark(p) > 0) then
                    mark = p
                    break
                end
            end
            if mark then room:setPlayerMark(player, mark, 0) end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

Diylijisum = sgs.CreateTriggerSkill{
    name = "#Diylijisum",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.CardsMoveOneTime},
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if player:getPhase() == sgs.Player_NotActive then return false end
        if event == sgs.CardsMoveOneTime then
            local move = data:toMoveOneTime()
            if move.to_place == sgs.Player_DiscardPile then
                local n = player:getMark("&Diylijineed-Clear")
                for _, id in sgs.qlist(move.card_ids) do
                    local card = sgs.Sanguosha:getCard(id)
                    n = n + 1
                end
                room:setPlayerMark(player, "&Diylijineed-Clear", n)
                while (player:getMark("&Diylijineed-Clear") >= 4) do
                    room:setPlayerMark(player, "&Diylijineed-Clear", player:getMark("&Diylijineed-Clear")-4)
                    room:setPlayerMark(player, "&Diyliji-Clear", player:getMark("&Diyliji-Clear")+1)     
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

DiylijiCard = sgs.CreateSkillCard
{   
    name = "DiylijiCard",
    filter = function(self, targets, to_select)
        if (#targets >= 1) or (to_select:objectName() == sgs.Self:objectName()) then return false end
        return true
    end,
    on_effect = function(self, effect)
        local room = effect.from:getRoom()
        if effect.from:isAlive() and effect.to:isAlive() then
            room:broadcastSkillInvoke("liji")
            local da = sgs.DamageStruct("Diyliji", effect.from, effect.to, 1, sgs.DamageStruct_Normal)
            room:damage(da)
            room:setPlayerMark(effect.from, "&Diyliji-Clear", effect.from:getMark("&Diyliji-Clear")-1)
        end
    end
}

Diyliji = sgs.CreateOneCardViewAsSkill
{
    name = "Diyliji",
    view_filter = function(self, card)
        return true
    end,
    view_as = function(self, card)
        local c = DiylijiCard:clone()
        c:addSubcard(card)
        c:setSkillName(self:objectName())
        return c
    end,
    enabled_at_play = function(self, player)
        return player:getMark("&Diyliji-Clear") > 0
    end,
}

nyarz_liuzan:addSkill(Diyfenyin)
nyarz_liuzan:addSkill(Diylijisum)
nyarz_liuzan:addSkill(Diyliji)

sgs.LoadTranslationTable{
    ["nyarz_liuzan"] = "群阴·留赞",
    ["&nyarz_liuzan"] = "留赞",
    ["#nyarz_liuzan"] = "亢天之音",
    ["designer:nyarz_liuzan"] = "Nyarz",

    ["Diyfenyin"] = "奋音",
    [":Diyfenyin"] = "锁定技，每种花色限一次，一张牌进入弃牌堆后，你摸一张牌。准备阶段和结束阶段，重置花色记录。",
    ["Diyliji"] = "力激",
    ["diyliji"] = "力激",
    [":Diyliji"] = "出牌阶段限0次，你可以弃置一张牌，然后对一名其他角色造成1点伤害。（本回合中每有4张牌进入弃牌堆，此技能可用次数便+1）",
    ["Diylijineed"] = "已进入弃牌堆",

    ["$Diyfenyin1"] = "奋音",
    ["$Diyfenyin2"] = "奋音",
    ["$Diyliji1"] = "力激",
    ["$Diyliji2"] = "力激",
    ["~nyarz_liuzan"] = "群阴·留赞",
}