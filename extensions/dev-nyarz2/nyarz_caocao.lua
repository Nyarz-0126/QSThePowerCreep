-- 曹操
nyarz_caocao = sgs.General(extension, "nyarz_caocao", "wei", 4, true, false, false)

nyarz_jianxiong = sgs.CreateTriggerSkill{
    name = "nyarz_jianxiong",
    events = {sgs.Damaged, sgs.DamageInflicted},
    frequency = sgs.Skill_Compulsory,
    priority = 0,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.Damaged then
            local damage = data:toDamage()
            local card = damage.card
            if (not card) or card:isKindOf("SkillCard") then return false end
            room:sendCompulsoryTriggerLog(player, self:objectName())
            room:broadcastSkillInvoke(self:objectName())
            local names, name = player:property("SkillDescriptionRecord_nyarz_jianxiong"):toString():split("+"), card:objectName()
            if card:isKindOf("Slash") then name = "nyarz_jianxiongSlash" end
            if not table.contains(names, name) then 
                table.insert(names, name)
            
                local log = sgs.LogMessage()
                log.type = "$Arecord"
                log.arg2 = damage.card:objectName()
                log.arg = player:getGeneralName()
                room:sendLog(log)


                room:changeTranslation(player, "nyarz_jianxiong", 2)
                room:setPlayerProperty(player, "SkillDescriptionRecord_nyarz_jianxiong", sgs.QVariant(table.concat(names, "+")))
                player:setSkillDescriptionSwap("nyarz_jianxiong", "%arg1", table.concat(names, "+,+"))
            else
                local choices = {"draw"}
                if player:isWounded() then
                    table.insert(choices, "recover")
                end
                local choice = room:askForChoice(player, self:objectName(), table.concat(choices, "+"))
                if choice == "draw" then
                    player:drawCards(2)
                elseif choice == "recover" then
                    local recover = sgs.RecoverStruct(player, nil, 1)
                    room:recover(player, recover)
                end
            end    
        end

        if event == sgs.DamageInflicted then
            local damage = data:toDamage()
            if damage.damage == 1 then return false end
            local card = damage.card
            if (not card) or card:isKindOf("SkillCard") then return false end
            local names, name = player:property("SkillDescriptionRecord_nyarz_jianxiong"):toString():split("+"), card:objectName()
            if card:isKindOf("Slash") then name = "nyarz_jianxiongSlash" end
            if table.contains(names, name) then
                room:sendCompulsoryTriggerLog(player, self:objectName())
                room:broadcastSkillInvoke(self:objectName())
                local log = sgs.LogMessage()
                log.type = "$dnyarz_jianxiongchangedamage"
                log.from = player
                log.arg = self:objectName()
                log.arg2 = 1
                log.card_str = card:toString()
                room:sendLog(log)

                damage.damage = 1
                data:setValue(damage)
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_zhishi = sgs.CreateTriggerSkill{
    name = "nyarz_zhishi",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if player:getPhase() == sgs.Player_Play  or player:getPhase() == sgs.Player_Finish then
            local names = player:property("SkillDescriptionRecord_nyarz_jianxiong"):toString():split("+")
            local num = #names
            if num == 0 and player:isWounded() then
                room:sendCompulsoryTriggerLog(player, self:objectName())
                room:broadcastSkillInvoke(self:objectName())
                local recover = sgs.RecoverStruct()
                recover.who = player
                room:recover(player, recover)
            elseif num > 0 then
                room:sendCompulsoryTriggerLog(player, self:objectName())
                room:broadcastSkillInvoke(self:objectName())
                local choice = room:askForChoice(player, self:objectName(), table.concat(names, "+"))
                table.removeOne(names, choice)
                local log = sgs.LogMessage()
                log.type = "$Aremove"
                log.arg2 = choice
                log.arg = player:getGeneralName()
                room:sendLog(log)

                player:drawCards(2)
                room:setPlayerProperty(player, "SkillDescriptionRecord_nyarz_jianxiong", sgs.QVariant(table.concat(names, "+")))
                if num == 1 then
                    room:changeTranslation(player, "nyarz_jianxiong", 1)
                else 
                    room:changeTranslation(player, "nyarz_jianxiong", 2)
                    player:setSkillDescriptionSwap("nyarz_jianxiong", "%arg1", table.concat(names, "+,+"))
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_caocao:addSkill(nyarz_jianxiong)
nyarz_caocao:addSkill(nyarz_zhishi)

sgs.LoadTranslationTable{
    ["nyarz_caocao"] = "群阴·曹操",
    ["&nyarz_caocao"] = "曹操",
    ["#nyarz_caocao"] = "雄吞天下",
    ["designer:nyarz_caocao"] = "Nyarz",

    ["nyarz_jianxiong"] = "奸雄",
    [":nyarz_jianxiong"] = "锁定技，在你受到游戏牌造成的伤害后，若未记录此牌名，你记录之，否则你回复1点体力或摸2张牌。当你即将受到游戏牌造成的伤害时，若你已记录此牌名，此伤害改为1。",
    [":nyarz_jianxiong1"] = "锁定技，在你受到游戏牌造成的伤害后，若未记录此牌名，你记录之，否则你回复1点体力或摸2张牌。当你即将受到游戏牌造成的伤害时，若你已记录此牌名，此伤害改为1。",
    [":nyarz_jianxiong2"] = "锁定技，在你受到游戏牌造成的伤害后，若未记录此牌名，你记录之，否则你回复1点体力或摸2张牌。当你即将受到游戏牌造成的伤害时，若你已记录此牌名，此伤害改为1。\
				<font color=\"red\"><b>已记录：%arg1</b></font>",
    ["nyarz_zhishi"] = "治世",
    [":nyarz_zhishi"] = "锁定技，出牌阶段开始时和结束阶段，你移除一个“奸雄”记录的牌名并摸两张牌。若没有记录的牌名，你回复一点体力。",
    ["$Arecord"] = "%arg 记录了 %arg2",
    ["$Aremove"] = "%arg 移去了 %arg2",
    ["nyarz_jianxiongSlash"] = "杀",
    ["$dnyarz_jianxiongchangedamage"] = "%card 对 %from 造成的伤害因 %arg 的效果减少至 %arg2 点。",
    ["nyarz_jianxiong:draw"] = "摸两张牌",
    ["nyarz_jianxiong:recover"] = "回复一点体力",

    ["$nyarz_jianxiong1"] = "奸雄",
    ["$nyarz_jianxiong2"] = "奸雄",
    ["$nyarz_zhishi1"] = "治世",
    ["$nyarz_zhishi2"] = "治世",
    ["~nyarz_caocao"] = "群阴·曹操",
}