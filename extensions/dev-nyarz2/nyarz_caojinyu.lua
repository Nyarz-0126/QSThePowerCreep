-- 曹金玉
nyarz_caojinyu = sgs.General(extension, "nyarz_caojinyu", "wei", 3, false, false, false)

nyarz_yuqi = sgs.CreateViewAsSkill{
    name = "nyarz_yuqi",
    n = 1,
    expand_pile = "#nyarz_yuqi",
    response_pattern = "@@nyarz_yuqi",
    view_filter = function(self, selected, to_select)
        if sgs.Self:hasFlag("nyarz_yuqiview") then
            if not to_select:isAvailable(sgs.Self) then return false end
            return #selected < 1 and sgs.Self:getPile("#nyarz_yuqi"):contains(to_select:getId())
        end
        return false
    end,
    view_as = function(self, cards)
        if sgs.Self:hasFlag("nyarz_yuqiview") then
            if #cards == 0 then return nil end
            return sgs.Sanguosha:getCard(cards[1]:getId())
        end
        return nyarz_yuqiCard:clone()
    end,
    enabled_at_play = function(self, player)
        if player:getMark("nyarz_yuqicant-PlayClear") > 0 then return false end
        return player:getMark("nyarz_yuqi-PlayClear") < player:getMaxHp()
    end,
}

nyarz_yuqiCard = sgs.CreateSkillCard{
    name = "nyarz_yuqi",
    target_fixed = true,
    on_use = function(self, room, source, targets)
        local room = source:getRoom()
        local n = source:getMaxHp() - source:getMark("nyarz_yuqi-PlayClear")
        local view_cards = room:getNCards(n)
        room:returnToTopDrawPile(view_cards)

        local log = sgs.LogMessage()
        log.type = "$nyarz_yuqiview"
        log.from = source
        log.arg = n
        log.arg2 = self:objectName()
        room:sendLog(log)

        local se = sgs.LogMessage()
        local names = {}
        for _,id in sgs.qlist(view_cards) do
            table.insert(names,id)
        end
        se.type = "$nyarz_yuqiselfview"
        se.arg = n
        se.card_str = table.concat(names, "+")
        room:sendLog(se, source)

        local tag = sgs.QVariant()
        tag:setValue(view_cards)
        source:setTag("nyarz_yuqiuse", tag)

        room:setPlayerFlag(source, "nyarz_yuqiview")
        room:notifyMoveToPile(source, view_cards, "nyarz_yuqi", sgs.Player_DrawPile, true)
        local card = room:askForUseCard(source, "@@nyarz_yuqi", "@nyarz_yuqi")
        room:setPlayerFlag(source, "-nyarz_yuqiview")
        room:notifyMoveToPile(source, view_cards, "nyarz_yuqi", sgs.Player_DrawPile, false)

        if not card then
            room:setPlayerMark(source, "nyarz_yuqicant-PlayClear", 1)
        end

    end,
}

nyarz_yuqi_damage = sgs.CreateTriggerSkill{
    name = "#nyarz_yuqi_damage",
    events = {sgs.CardFinished, sgs.Damage, sgs.PreCardUsed},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.Damage then
            local damage = data:toDamage()
            if damage.card then
                local card_ids = player:getTag("nyarz_yuqiuse"):toIntList()
                if card_ids:contains(damage.card:getId()) then
                    room:setCardFlag(damage.card, "nyarz_yuqi_damage")
                end
            end
        elseif event == sgs.CardFinished then
            local card = data:toCardUse().card
            local card_ids = player:getTag("nyarz_yuqiuse"):toIntList()
            if card_ids:contains(card:getId()) and card:hasFlag("nyarz_yuqi_damage") then
                room:addPlayerMark(player, "nyarz_yuqi-PlayClear")
            end
        elseif event == sgs.PreCardUsed then
            local card = data:toCardUse().card
            local card_ids = player:getTag("nyarz_yuqiuse"):toIntList()
            if room:getCardPlace(card:getId()) == sgs.Player_PlaceHand and card_ids:length() > 0 then
                player:removeTag("nyarz_yuqiuse")
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_yuqi")
    end,
}

nyarz_shanshen = sgs.CreateProhibitSkill{
    name = "nyarz_shanshen",
    is_prohibited = function(self, from, to, card)
        if to:hasSkill("nyarz_shanshen") and to:getMark("&nyarz_shanshen-Clear") > 0 then
            return card:isKindOf("Slash") or card:isKindOf("TrickCard")
        end
        return false
    end,
}

nyarz_shanshenbuff = sgs.CreateTriggerSkill{
    name = "#nyarz_shanshenbuff",
    events = {sgs.Dying},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local dying = data:toDying()
        room:setPlayerFlag(dying.who, "nyarz_shanshentarget")
        local prompt = string.format("dying:%s:",dying.who:getGeneralName())
        if room:askForSkillInvoke(player, "nyarz_shanshen", sgs.QVariant(prompt)) then
            room:broadcastSkillInvoke("nyarz_shanshen")
            room:setPlayerMark(player, "nyarz_shanshenused_lun", 1)
            local recover = sgs.RecoverStruct(player, nil, 1)
            room:recover(dying.who, recover)
            if dying.who:objectName() == player:objectName() then
                room:setPlayerMark(player, "&nyarz_shanshen-Clear", 1)
            end
        end
        room:setPlayerFlag(dying.who, "-nyarz_shanshentarget")
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_shanshen") and target:getMark("nyarz_shanshenused_lun") == 0
    end,
}

nyarz_xianjing = sgs.CreateTriggerSkill{
    name = "nyarz_xianjing",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local n = 3
        if not player:isWounded() then n = 5 end
        local prompt = string.format("view:%s:",n)
        if not room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then return false end
        room:broadcastSkillInvoke(self:objectName())
        local view_cards = room:getNCards(n)
        room:askForGuanxing(player, view_cards)
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:getPhase() == sgs.Player_Play
    end,
}

nyarz_caojinyu:addSkill(nyarz_yuqi)
nyarz_caojinyu:addSkill(nyarz_yuqi_damage)
nyarz_caojinyu:addSkill(nyarz_shanshen)
nyarz_caojinyu:addSkill(nyarz_shanshenbuff)
nyarz_caojinyu:addSkill(nyarz_xianjing)
extension:insertRelatedSkills("nyarz_yuqi", "#nyarz_yuqi_damage")
extension:insertRelatedSkills("nyarz_shanshen", "#nyarz_shanshenbuff")

sgs.LoadTranslationTable{
    ["nyarz_caojinyu"] = "群阴·曹金玉",
    ["&nyarz_caojinyu"] = "曹金玉",
    ["#nyarz_caojinyu"] = "惊鸿倩影",
    ["designer:nyarz_caojinyu"] = "Nyarz",

    ["nyarz_yuqi"] = "隅泣",
    [":nyarz_yuqi"] = "出牌阶段，你可以观看牌堆顶的X张牌（X为你的体力上限），然后你可以使用其中一张牌。\
    ①若你未使用牌，此技能于本阶段内失效。\
    ②若你使用了牌且造成了伤害，本阶段内此技能观看数量-1。",
    ["@nyarz_yuqi"] = "你可以使用其中一张牌",
    ["#nyarz_yuqi"] = "隅泣",
    ["$nyarz_yuqiview"] = "%from 发动 %arg2 观看了牌堆顶的 %arg 张牌。",
    ["$nyarz_yuqiselfview"] = "牌堆顶的 %arg 张牌为 %card。",
    ["nyarz_shanshen"] = "善身",
    [":nyarz_shanshen"] = "持恒技，每轮限一次，一名角色处于濒死状态时，你可以令其回复一点体力。若该角色为你，你本回合不能成为【杀】或锦囊牌的目标。",
    ["nyarz_shanshen:dying"] = "你可以发动“善身”令 %src 回复一点体力",
    ["nyarz_xianjing"] = "娴静",
    [":nyarz_xianjing"] = "出牌阶段开始时，你可以观看牌堆顶的3张牌并以任意顺序放回牌堆顶或牌堆底。若你未受伤，改为观看5张。",
    ["nyarz_xianjing:view"] = "你可以发动“娴静”观看牌堆顶的%src张牌并以任意顺序放回牌堆顶或牌堆底",

    ["$nyarz_yuqi1"] = "泪眼婆娑泣，伊人憔悴消。",
    ["$nyarz_yuqi2"] = "柔情愁肠断，寂寞梧桐落。",
    ["$nyarz_shanshen1"] = "天子之家，需守心静身。",
    ["$nyarz_shanshen2"] = "心清则明，积善则安。",
    ["$nyarz_xianjing1"] = "娴雅淑静，冰清玉洁。",
    ["$nyarz_xianjing2"] = "媖娴美好，典雅温蕴。",
    ["~nyarz_caojinyu"] = "余香空留此，玉指轻揉散。",
}
-- AI
--隅泣

local nyarz_yuqi_skill = {}
nyarz_yuqi_skill.name = "nyarz_yuqi"
table.insert(sgs.ai_skills, nyarz_yuqi_skill)
nyarz_yuqi_skill.getTurnUseCard = function(self, inclusive)
    if self.player:getMark("nyarz_yuqicant-PlayClear") > 0 then return end
    if self.player:getMark("nyarz_yuqi-PlayClear") >= self.player:getMaxHp() then return end
    return sgs.Card_Parse("#nyarz_yuqi:.:")
end

sgs.ai_skill_use_func["#nyarz_yuqi"] = function(card, use, self)
    use.card = card
end

sgs.ai_skill_use["@@nyarz_yuqi"] = function(self, prompt)
    local card_ids = self.player:getTag("nyarz_yuqiuse"):toIntList()
    local canuse = {}
    for _,id in sgs.qlist(card_ids) do
        local card = sgs.Sanguosha:getCard(id)
        if card:isAvailable(self.player) then
            table.insert(canuse, card)
        end
    end
    if #canuse == 0 then return "." end
    self:sortByCardNeed(canuse, true, true)
    for _,card in ipairs(canuse) do
        local use = self:aiUseCard(card)
        if use.card then
            if use.to and use.to:length() > 0 then
                local tos = {}
                for _,p in sgs.qlist(use.to) do
                    table.insert(tos, p:objectName())
                end
                return card:toString().."->"..table.concat(tos,"+")
            end
        end
    end
    return "."
end

--善身

sgs.ai_skill_invoke.nyarz_shanshen = function(self, data)
    local target = nil
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:hasFlag("nyarz_shanshentarget") then
            target = p
            break
        end
    end
    if self:isFriend(target) then return true end
    return false
end

--娴静

sgs.ai_skill_invoke.nyarz_xianjing = true
