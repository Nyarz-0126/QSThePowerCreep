-- 黄忠
nyarz_huangzhong = sgs.General(extension, "nyarz_huangzhong", "shu", 4, true, true, false)

lgliegong = sgs.CreateTriggerSkill{
    name = "lgliegong",
    events = {sgs.TargetConfirmed, sgs.DamageCaused, sgs.CardFinished, sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()

        if event == sgs.TargetConfirmed then
            local use = data:toCardUse()
            if use.card:isKindOf("Slash") and use.from:objectName() == player:objectName() then
                local jink_table = sgs.QList2Table(player:getTag("Jink_" .. use.card:toString()):toIntList())
                local index = 1
                for _, p in sgs.qlist(use.to) do
                    local _data = sgs.QVariant()
                    _data:setValue(p)
                    if player:askForSkillInvoke(self:objectName(), _data) then
                        room:broadcastSkillInvoke(self:objectName())
                        jink_table[index] = 0
                        if player:inMyAttackRange(p) and (not p:inMyAttackRange(player)) then
                            room:setPlayerMark(p, "&lgliegong-Clear", 1)
                            local log = sgs.LogMessage()
                            log.type = "$lgliegonglimit"
                            log.from = p
                            log.arg = self:objectName()
                            room:sendLog(log)
                        end
                        local tag = use.card:getTag("lgliegongtargets"):toString():split("+")
                        if tag then
                            table.insert(tag, p:objectName())
                            use.card:setTag("lgliegongtargets", sgs.QVariant(table.concat(tag, "+")))
                        else
                            tag = {}
                            table.insert(tag, p:objectName())
                            use.card:setTag("lgliegongtargets", sgs.QVariant(table.concat(tag, "+")))
                        end
                    end
                    index = index + 1
                end
                local jink_data = sgs.QVariant()
                jink_data:setValue(Table2IntList(jink_table))
                player:setTag("Jink_" .. use.card:toString(), jink_data)
            end
        end

        if event == sgs.DamageCaused then
            local damage = data:toDamage()
            if damage.chain then return false end
            if damage.card and damage.card:isKindOf("Slash") then else return false end
            local tag = damage.card:getTag("lgliegongtargets"):toString():split("+")
            if not tag then return false end
            if table.contains(tag, damage.to:objectName()) then
                local n = 0
                if damage.from:getHp() <= damage.to:getHp() then n = n + 1 end
                if damage.from:getHandcardNum() <= damage.to:getHandcardNum() then n = n + 1 end
                if damage.from:getEquips():length() <= damage.to:getEquips():length() then n = n + 1 end
                if n <= 0 then return false end
                local log = sgs.LogMessage()
                log.type = "$lgliegongdamage"
                log.from = player
                log.arg = damage.to:getGeneralName()
                log.arg2 = self:objectName()
                log.arg3 = damage.damage
                log.arg4 = damage.damage + n
                room:sendLog(log)
                damage.damage = damage.damage + n
                data:setValue(damage)
            end
        end

        if event == sgs.CardFinished then
            local use = data:toCardUse()
            local tag = use.card:getTag("lgliegongtargets"):toString():split("+")
            if tag then use.card:removeTag("lgliegongtargets") end
        end

        if event == sgs.EventPhaseStart then 
            if player:getPhase() == sgs.Player_Start then
                local dis = room:askForExchange(player, self:objectName(), 999, 0, true, "@lgliegong", true)
                if dis then
                    room:broadcastSkillInvoke(self:objectName())
                    room:addPlayerMark(player, "lgliegongdis-Clear", dis:getSubcards():length())
                    local log = sgs.LogMessage()
                    log.type = "#InvokeSkill"
                    log.from = player
                    log.arg = self:objectName()
                    room:sendLog(log)
                    room:throwCard(dis, player, player)
                    for _,id in sgs.qlist(room:getDrawPile()) do
                        local card = sgs.Sanguosha:getCard(id)
                        if card:isKindOf("Slash") then
                            player:obtainCard(card, true)
                            break
                        end
                    end
                end
            end
            if player:getPhase() == sgs.Player_Finish then
                if player:getMark("lgliegongdis-Clear") > 0 then
                    room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
                    player:drawCards(player:getMark("lgliegongdis-Clear"))
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

lgliegongbuff = sgs.CreateTargetModSkill{
    name = "#lgliegongbuff",
    distance_limit_func = function(self, from, card)
        if from:hasSkill("lgliegong") then return 1000 end
        return 0
    end,
}

lgliegonglimit = sgs.CreateCardLimitSkill
{
    name = "#lgliegonglimit",
    limit_list = function(self, player)
        if player:getMark("&lgliegong-Clear") > 0 then 
            return "use"
        else
            return ""
        end
    end,
    limit_pattern = function(self, player)
        if player:getMark("&lgliegong-Clear") > 0 then 
            return "BasicCard|.|.|."
        else
            return ""
        end
    end,
}

nyarz_huangzhong:addSkill(lgliegong)
nyarz_huangzhong:addSkill(lgliegongbuff)
nyarz_huangzhong:addSkill(lgliegonglimit)
extension:insertRelatedSkills("lgliegong", "#lgliegongbuff")
extension:insertRelatedSkills("lgliegong", "#lgliegonglimit")

sgs.LoadTranslationTable{
    ["nyarz_huangzhong"] = "群阴·黄忠",
    ["&nyarz_huangzhong"] = "黄忠",
    ["#nyarz_huangzhong"] = "没金饮羽",
    ["designer:nyarz_huangzhong"] = "Nyarz",

    ["lgliegong"] = "烈弓",
    [":lgliegong"] = "当你使用【杀】指定目标后，你可以令其不能使用【闪】响应此【杀】。此【杀】对其造成伤害时，你与其依次比较手牌数、体力值和装备区牌数，每有一项不大于该角色，此【杀】伤害便+1。\
    游击：令其本回合不能使用基本牌。\
    准备阶段，你可以弃置任意张牌并从牌堆中获得一张【杀】。结束阶段，你摸等量的牌。\
    你使用【杀】无距离限制。",
    ["$lgliegonglimit"] = "%from 因 %arg 的效果本回合不能再使用基本牌。",
    ["$lgliegongdamage"] = "%from 对 %arg 造成的伤害因 %arg2 的效果由 %arg3 点增加到 %arg4 点。",
    ["@lgliegong"] = "你可以弃置任意张牌并从牌堆中获得一张【杀】,然后于当前回合的结束阶段摸等量的牌。",

    ["$lgliegong1"] = "烈弓",
    ["$lgliegong2"] = "烈弓",
    ["~nyarz_huangzhong"] = "群阴·黄忠",
}