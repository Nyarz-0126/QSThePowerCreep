-- 曹纯
nyarz_caochun = sgs.General(extension, "nyarz_caochun", "wei", 4, true, false, false)

nyarz_xiaoruiVS = sgs.CreateViewAsSkill
{
    name = "nyarz_xiaorui",
    n = 1,
    expand_pile = "#nyarz_xiaorui",
    response_pattern = "@@nyarz_xiaorui",
    view_filter = function(self, selected, to_select)
        local target = nil
        for _,p in sgs.qlist(sgs.Self:getAliveSiblings()) do
            if p:hasFlag("nyarz_xiaoruitarget") then
                target = p
                break
            end
        end

        local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
        slash:setSkillName("nyarz_xiaorui")

        if sgs.Self:isProhibited(target, slash) then
            slash:deleteLater()
            return false
        end
        slash:deleteLater()

        return sgs.Self:getPile("#nyarz_xiaorui"):contains(to_select:getId()) and #selected < 1
    end,
    view_as = function(self, cards)
        if #cards == 0 then return nil end
        local card = nyarz_xiaoruiCard:clone()
        card:addSubcard(cards[1])
        return card
    end,
    enabled_at_play = function(self, player)
        return false
    end,
}

nyarz_xiaoruiCard = sgs.CreateSkillCard
{
    name = "nyarz_xiaorui",
    target_fixed = true,
    will_throw = false,
    on_use = function(self, room, source, targets)
        local room = source:getRoom()
        return false
    end
}

nyarz_xiaorui = sgs.CreateTriggerSkill{
    name = "nyarz_xiaorui",
    events = {sgs.Damage, sgs.Damaged},
    frequency = sgs.Skill_NotFrequent,
    view_as_skill = nyarz_xiaoruiVS,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if not player:isAlive() then return false end
        local damage = data:toDamage()
        local target = nil
        if event == sgs.Damage then
            if damage.to and damage.to:objectName() ~= player:objectName() then
                target = damage.to
            end
        end
        if event == sgs.Damaged then
            if damage.from and damage.from:objectName() ~= player:objectName() then
                target = damage.from
            end
        end
        if not target then return false end

        if target:getHandcardNum() == 0 then return false end
        room:setPlayerFlag(target, "nyarz_xiaoruitarget")
        local prompt = string.format("view:%s:",target:getGeneralName())
        if not room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then 
            room:setPlayerFlag(target, "-nyarz_xiaoruitarget")
            return false 
        end
        room:broadcastSkillInvoke(self:objectName())
        room:setPlayerMark(player, "nyarz_xiaorui-Clear", 1)

        local view_cards = sgs.IntList()
        local ids = {}
        for _,card in sgs.qlist(target:getHandcards()) do
            local id = card:getEffectiveId()
            view_cards:append(id)
            table.insert(ids, id)
        end

        local log1 = sgs.LogMessage()
        log1.type = "$Xrnyarz_xiaoruiViewAllCards"
        log1.from = player
        log1.arg = target:getGeneralName()
        room:sendLog(log1)

        local log2 = sgs.LogMessage()
        log2.type = "$Xrnyarz_xiaoruiViewAllCardsself"
        log2.arg = target:getGeneralName()
        log2.card_str = table.concat(ids, "+")
        room:sendLog(log2, player)

        room:notifyMoveToPile(player, view_cards, "nyarz_xiaorui", sgs.Player_PlaceHand, true)
        local card = room:askForUseCard(player, "@@nyarz_xiaorui", "@nyarz_xiaorui:"..target:getGeneralName())
        room:notifyMoveToPile(player, view_cards, "nyarz_xiaorui", sgs.Player_PlaceHand, false)
        room:setPlayerFlag(target, "-nyarz_xiaoruitarget")
        if card then
            local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
            slash:setSkillName("_nyarz_xiaorui")

            local id = card:getSubcards():first()
            for _,card in sgs.qlist(target:getHandcards()) do
                if card:getId() == id then
                    slash:addSubcard(card)
                    break
                end
            end
            room:setCardFlag(slash, "RemoveFromHistory")
            local use = sgs.CardUseStruct(slash, player, target)
            room:useCard(use)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:getMark("nyarz_xiaorui-Clear") == 0
    end,
}

nyarz_shanjiaVS = sgs.CreateZeroCardViewAsSkill
{
    name = "nyarz_shanjia",
    response_pattern = "@@nyarz_shanjia",
    enabled_at_play = function(self, player)
        return false 
    end,
    view_as = function(self)
        return nyarz_shanjiaCard:clone()
    end,
}

nyarz_shanjiaCard = sgs.CreateSkillCard
{
    name = "nyarz_shanjia",
    filter = function(self, targets, to_select, player)
        local qtargets = sgs.PlayerList()
        for _,p in ipairs(targets) do
            qtargets:append(p)
        end
        local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
        slash:setSkillName("nyarz_shanjia")
        slash:deleteLater()
        return slash and slash:targetFilter(qtargets, to_select, player) and not player:isProhibited(to_select, slash, qtargets)
    end,
    feasible = function(self, targets, player)
        local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
        slash:setSkillName("nyarz_shanjia")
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

        local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
        slash:setSkillName("_nyarz_shanjia")
        slash:deleteLater()
        room:setCardFlag(slash, "RemoveFromHistory")
        return slash
    end,
}

nyarz_shanjia = sgs.CreateTriggerSkill{
    name = "nyarz_shanjia",
    events = {sgs.EventPhaseStart, sgs.CardFinished},
    frequency = sgs.Skill_NotFrequent,
    view_as_skill = nyarz_shanjiaVS,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()

        if event == sgs.EventPhaseStart then
            if player:getPhase() ~= sgs.Player_Play then return false end
            if not room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("use")) then return false end
            room:broadcastSkillInvoke(self:objectName())
            player:drawCards(1)

            local can = true
            local m = -1
            for _,id in sgs.qlist(room:getDrawPile()) do
                local card = sgs.Sanguosha:getCard(id)
                if card:isKindOf("EquipCard") then
                    local n = -1
                    if card:isKindOf("Weapon") then
                        n = 0
                    elseif card:isKindOf("Armor") then
                        n = 1
                    elseif card:isKindOf("DefensiveHorse") then
                        n = 2
                    elseif card:isKindOf("OffensiveHorse") then
                        n = 3
                    elseif card:isKindOf("Treasure") then
                        n = 4
                    end
                    if player:canUse(card, player, true) and (not player:getEquip(n)) then
                        can = false
                        local use = sgs.CardUseStruct(card, player, player)
                        room:useCard(use)
                        break
                    end
                end
            end
            if not can then return false end
            local log = sgs.LogMessage()
            log.type = "$nyarz_shanjianot"
            log.from = player
            room:sendLog(log)
            
        end

        if event == sgs.CardFinished then
            local use = data:toCardUse()
            if use.from:objectName() ~= player:objectName() then return false end
            if not use.card:isKindOf("EquipCard") then return false end
            local n = math.max(0,2-player:getEquips():length())
            local prompt = string.format("draw:%s:", n)
            if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
                room:broadcastSkillInvoke(self:objectName())
                player:drawCards(2)
                local can = true
                if n > 0 then
                    local dis = room:askForDiscard(player, self:objectName(), n, n, false, true)
                    for _,id in sgs.qlist(dis:getSubcards()) do
                        local card = sgs.Sanguosha:getCard(id)
                        if card:isKindOf("BasicCard") then
                            can = false
                        end
                    end
                end
                if can then
                    room:askForUseCard(player, "@@nyarz_shanjia", "@nyarz_shanjia")
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_shanjiabuff = sgs.CreateTargetModSkill{
    name = "#nyarz_shanjiabuff",
    residue_func = function(self, from, card)
        if card:getSkillName() == "nyarz_shanjia" then return 1000 end
        return 0
    end,
    distance_limit_func = function(self, from, card)
        if card:getSkillName() == "nyarz_shanjia" then return 1000 end
        return 0
    end,
}

nyarz_caochun:addSkill(nyarz_xiaorui)
nyarz_caochun:addSkill(nyarz_xiaoruiVS)
nyarz_caochun:addSkill(nyarz_shanjia)
nyarz_caochun:addSkill(nyarz_shanjiaVS)
nyarz_caochun:addSkill(nyarz_shanjiabuff)
extension:insertRelatedSkills("nyarz_shanjia", "#nyarz_shanjiabuff")

sgs.LoadTranslationTable{
    ["nyarz_caochun"] = "群阴·曹纯",
    ["&nyarz_caochun"] = "曹纯",
    ["#nyarz_caochun"] = "虎啸龙渊",
    ["designer:nyarz_caochun"] = "Nyarz",

    ["nyarz_xiaorui"] = "骁锐",
    [":nyarz_xiaorui"] = "每回合限一次，当你对一名其他角色造成伤害时，或当你受到其他角色造成的伤害时，你可以观看其手牌，然后可以将其中一张牌当作【杀】对其使用。",
    ["nyarz_xiaorui:view"] = "你可以发动“骁锐”观看%src的手牌",
    ["#nyarz_xiaorui"] = "骁锐",
    ["@nyarz_xiaorui"] = "你可以将%src的一张手牌当作【杀】对其使用",
    ["$Xrnyarz_xiaoruiViewAllCards"] = "%from 观看了 %arg 的手牌。",
    ["$Xrnyarz_xiaoruiViewAllCardsself"] = "%arg 的手牌为 %card 。",
    ["nyarz_shanjia"] = "缮甲",
    [":nyarz_shanjia"] = "出牌阶段开始时，你可以摸一张牌并从牌堆中使用一张你未拥有类别的装备牌。\
    当你使用一张装备牌结算后，你可以摸2张牌，然后弃置2-X张牌。若你没有弃置基本牌，你可以视为使用了一张无距离限制的【杀】。（X为你装备区的牌数）",
    ["nyarz_shanjia:use"] = "你可以发动“缮甲”从牌堆中使用一张你装备区内空置处对应类别的装备牌",
    ["nyarz_shanjia:draw"] = "你可以发动“缮甲”摸2张牌并弃%src张牌",
    ["@nyarz_shanjia"] = "你可以视为使用了一张无距离限制的【杀】",
    ["$nyarz_shanjianot"] = "牌堆中没有 %from 可以使用的装备。",

    ["$nyarz_xiaorui1"] = "兵皆精锐，选八尺之躯，砺数九之寒，成万胜之军！",
    ["$nyarz_xiaorui2"] = "士皆骁勇，衣三属之甲，操五石之弓，破百倍之敌！",
    ["$nyarz_shanjia1"] = "百锤锻甲，披之可陷靡阵，断神兵，破坚城！",
    ["$nyarz_shanjia2"] = "千炼成兵，邀天下群雄引颈，且试我剑利否！",
    ["~nyarz_caochun"] = "将军死马背，罹魂犹战野！",
}