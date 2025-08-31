-- 杨彪
nyarz_yangbiao = sgs.General(extension, "nyarz_yangbiao", "qun", 4, true, false, false, 3)

nyarz_zhaohan = sgs.CreateTriggerSkill{
    name = "nyarz_zhaohan",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if player:isWounded() and room:getTag("SwapPile"):toInt() == 0 then
            room:sendCompulsoryTriggerLog(player, self:objectName(), true, true, 1)
            local recover = sgs.RecoverStruct(player, nil, 1)
            room:recover(player, recover)
        elseif room:getTag("SwapPile"):toInt() ~= 0 then
            room:sendCompulsoryTriggerLog(player, self:objectName(), true, true, 2)
            local damage = sgs.DamageStruct(nil, nil, player, 1, sgs.DamageStruct_Normal)
            room:damage(damage)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:getPhase() == sgs.Player_Start
    end,
}

nyarz_yizheng = sgs.CreateZeroCardViewAsSkill
{
    name = "nyarz_yizheng",
    view_as = function(self, cards)
        return nyarz_yizhengCard:clone()
    end,
    enabled_at_play = function(self, player)
        return (not player:hasUsed("#nyarz_yizheng")) and player:getHandcardNum() > 0
    end,
}

nyarz_yizhengCard = sgs.CreateSkillCard
{
    name = "nyarz_yizheng",
    filter = function(self, targets, to_select)
        return #targets == 0 and (not to_select:isKongcheng()) and to_select:objectName() ~= sgs.Self:objectName()
    end,
    on_effect = function(self, effect)
        local room = effect.from:getRoom()
        local success = effect.from:pindian(effect.to, "nyarz_yizheng", nil)
        if success then
            room:setPlayerMark(effect.to, "&nyarz_yizheng", effect.to:getMark("&nyarz_yizheng")+1)
        else
            local damage = sgs.DamageStruct(nil, effect.to, effect.from, 1, sgs.DamageStruct_Normal)
            room:damage(damage)
        end
    end,
}

nyarz_yizhengskip = sgs.CreateTriggerSkill{
    name = "#nyarz_yizhengskip",
    events = {sgs.EventPhaseChanging},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local room = player:getRoom()
        local change = data:toPhaseChange()
        if change.to == sgs.Player_Draw and not player:isSkipped(sgs.Player_Draw) then
            room:broadcastSkillInvoke("nyarz_yizheng")
            local log = sgs.LogMessage()
            log.type = "$nyarz_yizhengskip"
            log.arg = player:getGeneralName()
            log.arg2 = "nyarz_yizheng"
            log.arg3 = "draw"
            room:sendLog(log)
            room:setPlayerMark(player, "&nyarz_yizheng", player:getMark("&nyarz_yizheng")-1)
            player:skip(sgs.Player_Draw)
        end
    end,
    can_trigger = function(self, target)
        return target and target:getMark("&nyarz_yizheng") > 0
    end,
}

nyarz_rangjieVS = sgs.CreateViewAsSkill
{
    name = "nyarz_rangjie",
    expand_pile = "#nyarz_rangjie",
    response_pattern = "@@nyarz_rangjie",
    n = 99,
    view_filter = function(self, selected, to_select)
        return sgs.Self:getPile("#nyarz_rangjie"):contains(to_select:getId()) and #selected < 1
    end,
    view_as = function(self, cards)
        if #cards == 0 then return nil end
        local cc = nyarz_rangjieCard:clone()
        for _,card in ipairs(cards) do
            cc:addSubcard(card)
        end
        return cc
    end,
    enabled_at_play = function(self, player)
        return false 
    end
}

nyarz_rangjieCard = sgs.CreateSkillCard
{
    name = "nyarz_rangjie",
    will_throw = false,
    target_fixed = true,
    on_use = function(self, room, source, targets)
        return false
    end
}

nyarz_rangjie = sgs.CreateTriggerSkill{
    name = "nyarz_rangjie",
    events = {sgs.Damaged},
    frequency = sgs.Skill_NotFrequent,
    view_as_skill = nyarz_rangjieVS,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local n = data:toDamage().damage
        for i = 1, n, 1 do
            if room:askForSkillInvoke(player, self:objectName(), data) then
                room:broadcastSkillInvoke(self:objectName())
                player:drawCards(1)
                local choices = {}
                if room:canMoveField("ej") then
                    table.insert(choices,"move")
                end
                table.insert(choices, "draw")
                local choice = room:askForChoice(player, self:objectName(), table.concat(choices,"+"))
                if choice == "move" then
                    room:moveField(player, self:objectName(), true, "ej")
                elseif choice == "draw" then
                    local card_ids = sgs.IntList()
                    local n = 9
                    for _,id in sgs.qlist(room:getDiscardPile()) do
                        card_ids:append(id)
                        n = n - 1
                        if n <= 0 then break end
                    end
                    if card_ids:length() == 0 then
                        local log = sgs.LogMessage()
                        log.type = "$nyarz_rangjienotcard"
                        room:sendLog(log)
                    else
                        local tag = sgs.QVariant()
                        tag:setValue(card_ids)
                        player:setTag("nyarz_rangjiecards", tag)
                        room:notifyMoveToPile(player, card_ids, "nyarz_rangjie", sgs.Player_DiscardPile, true)
                        local card = room:askForUseCard(player, "@@nyarz_rangjie", "@nyarz_rangjie")
                        room:notifyMoveToPile(player, card_ids, "nyarz_rangjie", sgs.Player_DiscardPile, false)
                        if card then
                            local movecard = nil
                            for _,id in sgs.qlist(card:getSubcards()) do
                                movecard = sgs.Sanguosha:getCard(id)
                            end
                            local movetops = {"hand"}
                            if movecard:isKindOf("DelayedTrick") then
                                local name = movecard:objectName()
                                for _,p in sgs.qlist(room:getAlivePlayers()) do
                                    if p:hasJudgeArea() and (not p:containsTrick(name)) then
                                        table.insert(movetops,"judge")
                                        break
                                    end
                                end
                            elseif movecard:isKindOf("EquipCard") then
                                local n = -1
                                if movecard:isKindOf("Weapon") then
                                    n = 0
                                elseif movecard:isKindOf("Armor") then
                                    n = 1
                                elseif movecard:isKindOf("DefensiveHorse") then
                                    n = 2
                                elseif movecard:isKindOf("OffensiveHorse") then
                                    n = 3
                                elseif movecard:isKindOf("Treasure") then
                                    n = 4
                                end

                                if n ~= -1 then
                                    for _,p in sgs.qlist(room:getAlivePlayers()) do
                                        if p:hasEquipArea(n) and (not p:getEquip(n)) then
                                            table.insert(movetops,"equip")
                                            break
                                        end
                                    end
                                end
                            end
                            local moveto = room:askForChoice(player, self:objectName(), table.concat(movetops,"+"))
                            if moveto == "hand" then
                                local target = room:askForPlayerChosen(player, room:getAlivePlayers(), self:objectName(), "nyarz_rangjiemth:"..movecard:objectName(), false, true)
                                room:obtainCard(target, movecard, true)
                            elseif moveto == "equip" then
                                local targets = sgs.SPlayerList()
                                local n = -1
                                if movecard:isKindOf("Weapon") then
                                    n = 0
                                elseif movecard:isKindOf("Armor") then
                                    n = 1
                                elseif movecard:isKindOf("DefensiveHorse") then
                                    n = 2
                                elseif movecard:isKindOf("OffensiveHorse") then
                                    n = 3
                                elseif movecard:isKindOf("Treasure") then
                                    n = 4
                                end
                                if n ~= -1 then
                                    for _,p in sgs.qlist(room:getAlivePlayers()) do
                                        if p:hasEquipArea(n) and (not p:getEquip(n)) then
                                            targets:append(p)
                                        end
                                    end
                                end

                                local target = room:askForPlayerChosen(player, targets, self:objectName(), "nyarz_rangjiemte:"..movecard:objectName(), false, true)
                                local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_TRANSFER, player:objectName(), self:objectName(), "")
                                room:moveCardTo(movecard, nil, target, sgs.Player_PlaceEquip, reason)

                                local log = sgs.LogMessage()
                                log.type = "$nyarz_rangjiemovecard"
                                log.arg = player:getGeneralName()
                                log.arg2 = self:objectName()
                                log.arg3 = target:getGeneralName()
                                log.arg4 = "nyarz_rangjieequiparea"
                                log.card_str = movecard:toString()
                                room:sendLog(log)

                            elseif moveto == "judge" then
                                local targets = sgs.SPlayerList()
                                local name = movecard:objectName()
                                for _,p in sgs.qlist(room:getAlivePlayers()) do
                                    if p:hasJudgeArea() and (not p:containsTrick(name)) then
                                        targets:append(p)
                                    end
                                end

                                room:setPlayerFlag(player,"nyarz_rangjiejud")

                                local target = room:askForPlayerChosen(player, targets, self:objectName(), "nyarz_rangjiemtj:"..movecard:objectName(), false, true)
                                local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_TRANSFER, player:objectName(), self:objectName(), "")
                                room:moveCardTo(movecard, nil, target, sgs.Player_PlaceDelayedTrick, reason)

                                room:setPlayerFlag(player,"-nyarz_rangjiejud")

                                local log = sgs.LogMessage()
                                log.type = "$nyarz_rangjiemovecard"
                                log.arg = player:getGeneralName()
                                log.arg2 = self:objectName()
                                log.arg3 = target:getGeneralName()
                                log.arg4 = "nyarz_rangjiejudgearea"
                                log.card_str = movecard:toString()
                                room:sendLog(log)
                            end
                        end
                    end
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:isAlive()
    end,
}

nyarz_yangbiao:addSkill(nyarz_zhaohan)
nyarz_yangbiao:addSkill(nyarz_yizheng)
nyarz_yangbiao:addSkill(nyarz_yizhengskip)
nyarz_yangbiao:addSkill(nyarz_rangjie)
nyarz_yangbiao:addSkill(nyarz_rangjieVS)
extension:insertRelatedSkills("nyarz_yizheng","#nyarz_yizhengskip")

sgs.LoadTranslationTable{
    ["nyarz_yangbiao"] = "群阴·杨彪",
    ["&nyarz_yangbiao"] = "杨彪",
    ["#nyarz_yangbiao"] = "德彰海内",
    ["designer:nyarz_yangbiao"] = "Nyarz",

    ["nyarz_zhaohan"] = "昭汉",
    [":nyarz_zhaohan"] = "锁定技，准备阶段，若牌堆未洗切，你回复1点体力，否则你受到1点无来源的伤害。",
    ["nyarz_yizheng"] = "义争",
    [":nyarz_yizheng"] = "出牌阶段限一次，你可以与一名其他角色拼点，若你赢，该角色跳过下个摸牌阶段，否则其对你造成1点伤害。",
    ["$nyarz_yizhengskip"] = "%arg 因 %arg2 的效果将跳过 %arg3 阶段。",
    ["nyarz_rangjie"] = "让节",
    [":nyarz_rangjie"] = "在你受到1点伤害后，你可以摸1张牌，然后你选择1项：①移动场上1张牌；②从最近进入弃牌堆的9张牌中将1张牌移动到一名角色区域内的合理位置。",
    ["nyarz_rangjie:move"] = "移动场上1张牌",
    ["nyarz_rangjie:draw"] = "从最近进入弃牌堆的9张牌中将1张牌移动到一名角色区域内的合理位置",
    ["$nyarz_rangjienotcard"] = "<font color=\"red\"><b>弃牌堆中没有任何牌！！!</b></font>",
    ["#nyarz_rangjie"] = "让节",
    ["@nyarz_rangjie"] = "请选择你要移动的牌",
    ["nyarz_rangjiemth"] = "请选择要获得此【%src】的角色",
    ["nyarz_rangjiemte"] = "请选择要将此【%src】置入装备区的角色",
    ["nyarz_rangjiemtj"] = "请选择要将此【%src】置入判定区的角色",
    ["nyarz_rangjie:hand"] = "移动到手牌区",
    ["nyarz_rangjie:equip"] = "移动到装备区",
    ["nyarz_rangjie:judge"] = "移动到判定区",
    ["$nyarz_rangjiemovecard"] = "%arg 发动 %arg2 将 %card 移动到了 %arg3 的 %arg4。",
    ["nyarz_rangjieequiparea"] = "装备区",
    ["nyarz_rangjiejudgearea"] = "判定区",

    ["$nyarz_zhaohan1"] = "昭汉",
    ["$nyarz_zhaohan2"] = "昭汉",   
    ["$nyarz_yizheng1"] = "义争",
    ["$nyarz_yizheng2"] = "义争",
    ["$nyarz_rangjie1"] = "让节",
    ["$nyarz_rangjie2"] = "让节",
    ["~nyarz_yangbiao"] = "群阴·杨彪",
}