-- 孝吕布
nyarz_lvbu_xiao = sgs.General(extension, "nyarz_lvbu_xiao", "qun", 5, true, false, false)

nyarz_renfu = sgs.CreateTriggerSkill{
    name = "nyarz_renfu",
    events = {sgs.RoundStart, sgs.DamageCaused, sgs.Damage},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.RoundStart then
            local old_yifu = nil
            for _,p in sgs.qlist(room:getOtherPlayers(player)) do
                if p:getMark("xiaoyifufrom"..player:objectName()) > 0 then
                    old_yifu = p
                    break
                end
            end
            local new_yifu = room:askForPlayerChosen(player, room:getOtherPlayers(player), self:objectName(), "@nyarz_renfu", false, true)
            room:broadcastSkillInvoke(self:objectName(), math.random(1,2))

            if old_yifu and old_yifu:isAlive() then
                room:setPlayerMark(old_yifu, "xiaoyifufrom"..player:objectName(), 0)
                room:setPlayerMark(old_yifu, "&xiaoyifu", old_yifu:getMark("&xiaoyifu")-1)
                if old_yifu:objectName() ~= new_yifu:objectName() then
                    local log = sgs.LogMessage()
                    log.type = "$xiaoyifuchangefrom"
                    log.from = player
                    log.arg = old_yifu:getGeneralName()
                    room:sendLog(log)
                end
            end
            
            room:setPlayerMark(new_yifu, "xiaoyifufrom"..player:objectName(), 1)
            room:setPlayerMark(new_yifu, "&xiaoyifu", new_yifu:getMark("&xiaoyifu")+1)

            if (old_yifu and old_yifu:objectName() ~= new_yifu:objectName()) or (not old_yifu) then
                local log = sgs.LogMessage()
                log.type = "$xiaoyifuchangeto"
                log.from = player
                log.arg = new_yifu:getGeneralName()
                room:sendLog(log)
            end

            if not new_yifu:isNude() then
                local card = room:askForCardChosen(player, new_yifu, "he", self:objectName())
                room:obtainCard(player, card, false)
            end
                
            if old_yifu and old_yifu:isAlive() and old_yifu:objectName() ~= new_yifu:objectName() then
                local prompt = string.format("damage:%s:",old_yifu:getGeneralName())
                room:setPlayerFlag(old_yifu, "old_yifuta")

                if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
                    room:broadcastSkillInvoke(self:objectName(), 3)
                    local damage = sgs.DamageStruct(nil, player, old_yifu, 1, sgs.DamageStruct_Normal)
                    room:damage(damage)
                end

                room:setPlayerFlag(old_yifu, "-old_yifuta")
            end
        end

        if event == sgs.DamageCaused then
            local damage = data:toDamage()
            if damage.card and damage.card:isKindOf("Slash") and damage.to:getMark("xiaoyifufrom"..player:objectName()) > 0 then
                room:sendCompulsoryTriggerLog(player, self:objectName())
                room:broadcastSkillInvoke(self:objectName(), 3)
                local log = sgs.LogMessage()
                log.type = "$nyarz_renfudamageup"
                log.from = player
                log.arg = self:objectName()
                log.arg2 = damage.to:getGeneralName()
                log.arg3 = damage.damage 
                log.arg4 = damage.damage + 1
                room:sendLog(log)
                
                damage.damage = damage.damage + 1
                data:setValue(damage)
            end
        end

        if event == sgs.Damage then
            local damage = data:toDamage()
            local yifu = nil
            for _,p in sgs.qlist(room:getOtherPlayers(player)) do
                if p:getMark("xiaoyifufrom"..player:objectName()) > 0 then
                    yifu = p
                    break
                end
            end
            if (not yifu) or (yifu:isNude()) or (damage.to:objectName() == yifu:objectName()) then return false end
            if damage.to:objectName() == player:objectName() then return false end
            room:sendCompulsoryTriggerLog(player, self:objectName(), true, true, (math.random(1,2)+3))
            local give = room:askForExchange(yifu, self:objectName(), 1, 1, true, "xiaoyifugive:"..player:getGeneralName(), false)
            room:obtainCard(player, give, false)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_renfudistance = sgs.CreateDistanceSkill{
    name = "#nyarz_renfudistance",
    correct_func = function(self, from, to)
        if from:hasSkill("nyarz_renfu") and to:getMark("xiaoyifufrom"..from:objectName()) > 0 then
            return -1000
        end
        return 0
    end,
}

xiaoyifubuff = sgs.CreateTriggerSkill{
    name = "#xiaoyifubuff",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        for _,p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:hasSkill("nyarz_renfu") and player:getMark("xiaoyifufrom"..p:objectName()) > 0 then
                local targets = sgs.SPlayerList()
                local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
                slash:setSkillName("_xiaoyizi")
                --room:setCardFlag(slash, "YUANBEN")
                for _,t in sgs.qlist(room:getOtherPlayers(player)) do
                    if p:canUse(slash, t, true) then
                        targets:append(t)
                    end
                end
                if targets:length() > 0 then

                    room:setPlayerFlag(player, "xiaoyifu")
                    local target = room:askForPlayerChosen(player, targets, "nyarz_renfu", "xiaoyifuslash:"..p:getGeneralName(), true, true)
                    room:setPlayerFlag(player, "-xiaoyifu")

                    if target then
                        room:broadcastSkillInvoke("nyarz_renfu", (math.random(1,2)+5))
                        room:useCard(sgs.CardUseStruct(slash, p, target, false))
                    else
                        slash:deleteLater()
                    end
                else
                    slash:deleteLater()
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:getPhase() == sgs.Player_Play and target:getMark("&xiaoyifu") > 0
    end,
}

xiaoyifuslash = sgs.CreateTargetModSkill{
    name = "#xiaoyifuslash",
    distance_limit_func = function(self, from, card)
        if card:getSkillName() == "xiaoyizi" then return 1000 end
        return 0
    end,
}

nyarz_sheji = sgs.CreateTriggerSkill{
    name = "nyarz_sheji",
    events = {sgs.Damaged},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local damage = data:toDamage()
        if not damage.from then return false end
        if not player:isAlive() then return false end
        for _,p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:hasSkill(self:objectName()) and p:getMark("nyarz_shejiused-Clear") == 0 and p:objectName() ~= damage.from:objectName() then
                local prompt = string.format("slash:%s::%s:",damage.from:getGeneralName(),damage.to:getGeneralName())
                
                room:setPlayerFlag(damage.from, "nyarz_shejifrom")
                room:setPlayerFlag(damage.to, "nyarz_shejito")

                if room:askForSkillInvoke(p, self:objectName(), sgs.QVariant(prompt)) then
                    room:setPlayerMark(p, "nyarz_shejiused-Clear", 1)
                    if not damage.from:isNude() then
                        local dis = room:askForCardChosen(p, damage.from, "he", self:objectName())
                        room:throwCard(dis, damage.from, p)
                    end
                    local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
                    slash:setSkillName(self:objectName())
                    room:useCard(sgs.CardUseStruct(slash, p, damage.from))
                    if damage.from:hasFlag("nyarz_shejisuccess") then
                        room:setPlayerFlag(damage.from, "-nyarz_shejisuccess")
                        room:setPlayerMark(player, "&nyarz_sheji-Clear", 1)
                        room:setPlayerMark(player, "nyarz_shejifrom"..damage.from:objectName().."-Clear", 1)
                    end
                end

                room:setPlayerFlag(damage.from, "-nyarz_shejifrom")
                room:setPlayerFlag(damage.to, "-nyarz_shejito")
            end
        end
        if damage.card and damage.card:getSkillName() == self:objectName() then
            room:setPlayerFlag(player, "nyarz_shejisuccess")
        end
    end,
    can_trigger = function(self, target)
        return target 
    end,
}

nyarz_shejisave = sgs.CreateProhibitSkill{
    name = "#nyarz_shejisave",
    is_prohibited = function(self, from, to, card)
        return to:getMark("nyarz_shejifrom"..from:objectName().."-Clear") > 0
    end,
}

nyarz_lvbu_xiao:addSkill(nyarz_renfu)
nyarz_lvbu_xiao:addSkill(nyarz_renfudistance)
nyarz_lvbu_xiao:addSkill(xiaoyifuslash)
nyarz_lvbu_xiao:addSkill(xiaoyifubuff)
nyarz_lvbu_xiao:addSkill(nyarz_sheji)
nyarz_lvbu_xiao:addSkill(nyarz_shejisave)
extension:insertRelatedSkills("nyarz_renfu", "#nyarz_renfudistance")
extension:insertRelatedSkills("nyarz_renfu", "#xiaoyifuslash")
extension:insertRelatedSkills("nyarz_renfu", "#xiaoyifubuff")
extension:insertRelatedSkills("nyarz_sheji", "#nyarz_shejisave")

sgs.LoadTranslationTable{
    ["nyarz_lvbu_xiao"] = "群阴·孝吕布",
    ["#nyarz_lvbu_xiao"] = "父死子笑",
    ["&nyarz_lvbu_xiao"] = "吕布",
    ["designer:nyarz_lvbu_xiao"] = "Nyarz",

    ["nyarz_renfu"] = "认父",
    [":nyarz_renfu"] = "锁定技，一轮游戏开始时，你须选择一名其他角色，你令其成为“义父”并获得其一张牌。\
    当“义父”角色改变时，你可以对原先的“义父”造成1点伤害。\
    你对“义父”使用【杀】造成的伤害+1,你与“义父”的距离视为1。\
    “义父”的出牌阶段开始时，其可以令你视为对一名角色使用了一张【杀】。\
    当你对“义父”以外的其他角色造成伤害后，“义父”须交给你一张牌。",
    ["@nyarz_renfu"] = "你须选择一名其他角色，令其成为“义父”并获得其一张牌",
    ["xiaoyifu"] = "义父",
    ["nyarz_renfu:damage"] = "你可以对旧“义父” %src 造成1点伤害",
    ["$nyarz_renfudamageup"] = "%from 对 %arg2 的伤害因 %arg 的效果由 %arg3 点增加到 %arg4 点。",
    ["$xiaoyifuchangefrom"] = "%arg 不再是 %from 的“义父”了。",
    ["$xiaoyifuchangeto"] = "%arg 现在是 %from 的新“义父”了。",
    ["xiaoyifugive"] = "请选择一张要赏赐给 %src 的牌",
    ["xiaoyifuslash"] = "你可以令 %src 视为对你选择的一名角色使用了一张【杀】",
    ["xiaoyizi"] = "义子",
    ["nyarz_sheji"] = "射戟",
    [":nyarz_sheji"] = "每回合限一次，一名其他角色受到另一名其他角色的伤害后，你可以弃置伤害来源一张牌并视为对其使用了一张【杀】。若此【杀】造成了伤害，伤害来源于本回合内不能再对该角色使用牌。",
    ["#nyarz_shejisave"] = "射戟",
    ["nyarz_sheji:slash"] = "你可以弃置%src一张牌并视为对其使用了一张【杀】<br/>若此【杀】造成了伤害，%src于本回合内不能再对%arg使用牌",

    ["$nyarz_renfu1"] = "认父",
    ["$nyarz_renfu2"] = "认父",
    ["$nyarz_sheji1"] = "射戟",
    ["$nyarz_sheji2"] = "射戟",
    ["~nyarz_lvbu_xiao"] = "群阴·孝吕布",
}