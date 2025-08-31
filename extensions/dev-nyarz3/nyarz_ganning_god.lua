-- 神甘宁
nyarz_ganning_god = sgs.General(extension, "nyarz_ganning_god", "god", 6, false, false, false, 3)

nyarz_jieyingX = sgs.CreateTriggerSkill{
    name = "nyarz_jieyingX",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if player:getPhase() == sgs.Player_Start then
            if player:getMark("&Godying") < 3 then 
                player:gainMark("&Godying",  1) 
                room:broadcastSkillInvoke("nyarz_jieyingX")
            end
            
        end
        
        if player:getPhase() ~= sgs.Player_Finish then return false end
        if player:getMark("&Godying") == 0 then return false end
        local cant = true
        local targets = sgs.SPlayerList()
        for _,p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:getMark("&Godying") == 0 then
                cant = false
                targets:append(p)
            end
        end
        if cant then return false end

        local target = room:askForPlayerChosen(player, targets, self:objectName(), "@nyarz_jieyingX1", true, true)
        if not target then return false end
        room:broadcastSkillInvoke("nyarz_jieyingX")
        player:loseMark("&Godying", 1)
        target:gainMark("&Godying", 1)
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_jieyingXget = sgs.CreateTriggerSkill{
    name = "#nyarz_jieyingXget",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if player:getMark("&Godying") == 0 then return false end
        if player:getPhase() ~= sgs.Player_Finish then return false end
        local master = room:findPlayerBySkillName(self:objectName())
        if master:objectName() == player:objectName() then return false end
        local _data = sgs.QVariant()
        _data:setValue(player)
        master:setTag("nyarz_jieyingXtarget",_data) -- ai
        if not room:askForSkillInvoke(master, "nyarz_jieyingX", _data) then
            master:removeTag("nyarz_jieyingXtarget")
            return false 
        end
        master:removeTag("nyarz_jieyingXtarget")
        player:loseMark("&Godying", 1)
        room:broadcastSkillInvoke("nyarz_jieyingX")

        local all = sgs.Sanguosha:cloneCard("jink")
        for _,p in sgs.qlist(player:getHandcards()) do
            all:addSubcard(p)
        end
        for _,p in sgs.qlist(player:getEquips()) do
            all:addSubcard(p)
        end

        room:obtainCard(master, all, false)
        all:deleteLater()
    end,
    can_trigger = function(self, target)
        return target ~= nil
    end,
}

nyarz_jieyingXslash = sgs.CreateTargetModSkill{
    name = "#nyarz_jieyingXslash",
    global = true,
    residue_func = function(self, from, card)
        if from:getMark("&Godying") > 0 then
            return from:getMark("&Godying") 
        end
        return 0
    end,
}

nyarz_jieyingXdraw = sgs.CreateTriggerSkill{
    name = "#nyarz_jieyingXdraw",
    frequency = sgs.Skill_Compulsory,
    events = {sgs.DrawNCards},
    global = true,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        --[[local count = data:toInt() + player:getMark("&Godying")
        local master = room:findPlayerBySkillName(self:objectName())
        room:sendCompulsoryTriggerLog(master, "nyarz_jieyingX", true)
        room:broadcastSkillInvoke("nyarz_jieyingX")
        data:setValue(count)]]
        local draw = data:toDraw()
        if draw.reason ~= "draw_phase" then return false end
        draw.num = draw.num + player:getMark("&Godying")
        local master = room:findPlayerBySkillName(self:objectName())
        room:sendCompulsoryTriggerLog(master, "nyarz_jieyingX", true)
        room:broadcastSkillInvoke("nyarz_jieyingX")
        data:setValue(draw)
    end,
    can_trigger = function(self, target)
        return (target ~= nil) and target:getMark("&Godying") > 0
    end,
}

nyarz_jieyingXmax = sgs.CreateMaxCardsSkill{
    name = "#nyarz_jieyingXmax",
    global = true,
    extra_func = function(self, target)
        if target:getMark("&Godying") > 0 then return target:getMark("&Godying")*2 end
        return 0
    end,
}

nyarz_poxi = sgs.CreateViewAsSkill
{
    name = "nyarz_poxi",
    n = 99,
    response_pattern = "@@nyarz_poxi",
    expand_pile = "#nyarz_poxi",
    view_filter = function(self, selected, to_select)
        if not sgs.Self:hasFlag("godnyarz_poxi") then
            return false
        else
            if #selected > 0 then
                for _,card in ipairs(selected) do
                    if card:getSuit() == to_select:getSuit() then return false end
                end
            end
            if (not sgs.Self:getHandcards():contains(to_select)) and (not sgs.Self:getPile("#nyarz_poxi"):contains(to_select:getId())) then return false end
        end
        return true
    end,
    view_as = function(self, cards)
        local card = nyarz_poxiCard:clone()
        if not sgs.Self:hasFlag("godnyarz_poxi") then
            return card
        else
            card = nyarz_poxidisCard:clone()
            if #cards ~= 4 then return nil end
            for _,p in ipairs(cards) do
                card:addSubcard(p)
            end
            return card
        end
    end,
    enabled_at_play = function(self, player)
        return not player:hasUsed("#nyarz_poxi") 
    end,
}

nyarz_poxiCard = sgs.CreateSkillCard
{
    name = "nyarz_poxi",
    filter = function(self, targets, to_select)
        if not sgs.Self:hasFlag("godnyarz_poxi") then
            return #targets < 1 and to_select:objectName() ~= sgs.Self:objectName() and (not to_select:isKongcheng())
        else 
            return to_select:objectName() == sgs.Self:objectName()
        end
    end,
    on_effect = function(self, effect)
        local room = effect.from:getRoom()
        local thands = sgs.IntList()
        if not effect.to:isKongcheng() then
            for _,card in sgs.qlist(effect.to:getHandcards()) do
                thands:append(card:getId())
            end
        end

        room:notifyMoveToPile(effect.from, thands, "nyarz_poxi", sgs.Player_PlaceHand, true)
        room:setPlayerFlag(effect.from, "godnyarz_poxi")

        local _data = sgs.QVariant()
        _data:setValue(effect.to)
        effect.from:setTag("godnyarz_poxi", _data)--ai

        local card = room:askForUseCard(effect.from, "@@nyarz_poxi", "@nyarz_poxi:"..effect.to:objectName())
        room:setPlayerFlag(effect.from, "-godnyarz_poxi")
        if not thands:isEmpty() then
            room:notifyMoveToPile(effect.from, thands, "nyarz_poxi", sgs.Player_PlaceHand, false)
        end

        if not card then return false end
        
        local throwcard = card:getSubcards()
        local from_ids, to_ids = sgs.IntList(), sgs.IntList()
        
        for _,id in sgs.qlist(throwcard) do
            if thands:contains(id) then
                from_ids:append(id)
            else
                to_ids:append(id)
            end
        end
        
        local moves = sgs.CardsMoveList()
        if (not from_ids:isEmpty()) then 
            local move1 = sgs.CardsMoveStruct(from_ids, effect.to, nil, sgs.Player_PlaceHand, sgs.Player_DiscardPile,
                            sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_THROW, effect.to:objectName(), nil, "godnyarz_poxi"))
            moves:append(move1)
            
        end
        
        if (not to_ids:isEmpty()) then
            local move2 = sgs.CardsMoveStruct(to_ids, effect.from, nil, sgs.Player_PlaceHand, sgs.Player_DiscardPile,
                            sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_THROW, effect.from:objectName(), nil, "godnyarz_poxi"))
            moves:append(move2)
        end
        
        if (not moves:isEmpty()) then
            room:moveCardsAtomic(moves, true)
        end
        
        local n = to_ids:length()

        if n == 0 then room:setPlayerFlag(effect.from,"Global_PlayPhaseTerminated") end

        if n >= 2 and effect.from:isWounded() then
            local re = sgs.RecoverStruct(effect.from, nil, 1)
            room:recover(effect.from, re)
        end

        if n >= 3 then
            local da = sgs.DamageStruct(self:objectName(), effect.from, effect.to, 1, sgs.DamageStruct_Normal)
            room:damage(da)
        end

        if n >= 4 then
            effect.from:drawCards(4)
        end
    end
}

nyarz_poxidisCard = sgs.CreateSkillCard
{
    name = "nyarz_poxidisCard",
    handling_method = sgs.Card_MethodDiscard,
    will_throw = false,
    target_fixed = true,
    on_use = function(self, room, source, targets)
        return false
    end
}



nyarz_ganning_god:addSkill(nyarz_jieyingX)
nyarz_ganning_god:addSkill(nyarz_jieyingXget)
nyarz_ganning_god:addSkill(nyarz_jieyingXslash)
nyarz_ganning_god:addSkill(nyarz_jieyingXdraw)
nyarz_ganning_god:addSkill(nyarz_jieyingXmax)
nyarz_ganning_god:addSkill(nyarz_poxi)
extension:insertRelatedSkills("nyarz_jieyingX","#nyarz_jieyingXget")
extension:insertRelatedSkills("nyarz_jieyingX","#nyarz_jieyingXslash")
extension:insertRelatedSkills("nyarz_jieyingX","#nyarz_jieyingXdraw")
extension:insertRelatedSkills("nyarz_jieyingX","#nyarz_jieyingXmax")

sgs.LoadTranslationTable{
    ["nyarz_ganning_god"] = "群阴·神甘宁",
    ["&nyarz_ganning_god"] = "甘宁",
    ["#nyarz_ganning_god"] = "锦龙覆江",
    ["designer:nyarz_ganning_god"] = "Nyarz",

    ["nyarz_jieyingX"] = "劫营",
    [":nyarz_jieyingX"] = "锁定技，准备阶段，若你的“营”数量小于三，你获得一个“营”（摸牌阶段多摸一张牌；手牌上限+2；出牌阶段可以多使用一张【杀】）；结束阶段，你可以将一个“营”交给一名没有“营”的其他角色；有“营”的其他角色的结束阶段，你可以弃置其“营”并获得其全部牌。",
    ["Godying"] = "营",
    ["@nyarz_jieyingX1"] = "你可以将一个“营”交给一名没有“营”的其他角色",
    ["nyarz_poxi"] = "魄袭",
    [":nyarz_poxi"] = "出牌阶段限一次，你可以观看一名其他角色的手牌，然后弃置你与该角色共计四张不同花色的手牌。根据你弃置的自己的手牌数，执行以下效果：为0，结束出牌阶段；不小于2，你回复一点体力；不小于3，你对目标造成1点伤害；不小于4，你摸四张牌。",
    ["@nyarz_poxi"] = "你可以弃置你与【%src】共计四张不同花色的手牌",
    ["godnyarz_poxidis"] = "魄袭",
    ["godnyarz_poxi"] = "魄袭",
    ["#nyarz_poxi"] = "魄袭",

    ["$nyarz_jieyingX1"] = "有骁将如斯，劫营当入无人之境。",
    ["$nyarz_jieyingX2"] = "月黑风高夜，劫营放火时。",
    ["$nyarz_poxi1"] = "东吴多俊杰，江声战马奔。",
    ["$nyarz_poxi2"] = "灭魄之箭，夺魂之铃。",
    ["~nyarz_ganning_god"] = "墓木神鸦拱，何地有招魂？",
}