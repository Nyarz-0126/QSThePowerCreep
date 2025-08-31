-- 刘辩
nyarz_liubian = sgs.General(extension, "nyarz_liubian", "qun", 3, true, false, false)

nyarz_xuzun = sgs.CreateTriggerSkill{
    name = "nyarz_xuzun",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        room:broadcastSkillInvoke("nyarz_xuzun")
        room:setPlayerMark(player, "&nyarz_xuzun-PlayClear", 1)
        if player:getHandcardNum() > 2*player:getMaxHp() then
            local log = sgs.LogMessage()
            log.type = "$nyarz_xuzunend"
            log.arg = player:getGeneralName()
            log.arg2 = "nyarz_xuzun"
            room:sendLog(log)
            room:setPlayerMark(player, "&nyarz_xuzun-PlayClear", 0)
            room:setPlayerFlag(player,"Global_PlayPhaseTerminated") 
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:getPhase() == sgs.Player_Play
    end,
}

nyarz_xuzunbuff = sgs.CreateTriggerSkill{
    name = "#nyarz_xuzunbuff",
    events = {sgs.CardFinished,sgs.CardsMoveOneTime,sgs.MaxHpChanged},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.CardFinished then
            local use = data:toCardUse()
            if use.from:objectName() == player:objectName() then
                room:sendCompulsoryTriggerLog(player, "nyarz_xuzun")
                room:broadcastSkillInvoke("nyarz_xuzun")
                player:drawCards(2)
            end
        end
        if event == sgs.CardsMoveOneTime or event == sgs.MaxHpChanged then
            if player:getHandcardNum() > 2*player:getMaxHp() then
                room:broadcastSkillInvoke("nyarz_xuzun")
                local log = sgs.LogMessage()
                log.type = "$nyarz_xuzunend"
                log.arg = player:getGeneralName()
                log.arg2 = "nyarz_xuzun"
                room:sendLog(log)
                room:setPlayerMark(player, "&nyarz_xuzun-PlayClear", 0)
                room:setPlayerFlag(player,"Global_PlayPhaseTerminated") 
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:getMark("&nyarz_xuzun-PlayClear") > 0
    end,
}

nyarz_yuyuanVS = sgs.CreateViewAsSkill
{
    name = "nyarz_yuyuan",
    n = 2,
    response_pattern = "@@nyarz_yuyuan",
    view_filter = function(self, selected, to_select)
        return #selected < 2 and sgs.Self:getHandcards():contains(to_select)
    end,
    view_as = function(self, cards)
        if #cards == 0 then return nil end
        local c = nyarz_yuyuanCard:clone()
        for _,id in pairs(cards) do
            c:addSubcard(id)
        end
        return c
    end,
    enabled_at_play = function()
        return false
    end
}

nyarz_yuyuanCard = sgs.CreateSkillCard
{
    name = "nyarz_yuyuan",
    will_throw = false,
    filter = function(self, targets, to_select)
        if  (#targets >= 1) or (to_select:objectName() == sgs.Self:objectName()) then return false end
        if to_select:getMark("nyarz_yuyuan") > 0 then return false end
        return true
    end,
    on_effect = function(self,effect)
        local room = effect.from:getRoom()
        room:obtainCard(effect.to, self, false)
        room:setPlayerMark(effect.to, "nyarz_yuyuan", 1)
        room:setPlayerMark(effect.to, "nyarz_yuyuan"..effect.from:objectName(), effect.to:getMark("nyarz_yuyuan"..effect.from:objectName())+1)
    end
}

nyarz_yuyuan = sgs.CreateTriggerSkill{
    name = "nyarz_yuyuan",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_Frequent,
    priority = 4,
    view_as_skill = nyarz_yuyuanVS,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        while(true) do
            if player:getHandcardNum() == 0 then break end
            if not room:askForUseCard(player, "@@nyarz_yuyuan", "@nyarz_yuyuan", -1) then break end
        end
        for _,p in sgs.qlist(room:getAlivePlayers()) do
            room:setPlayerMark(p, "nyarz_yuyuan", 0)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and ((target:getPhase() == sgs.Player_Play) or (target:getPhase() == sgs.Player_Discard))
    end,
}

nyarz_yuyuandeath = sgs.CreateTriggerSkill{
    name = "#nyarz_yuyuandeath",
    events = {sgs.Death},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local death = data:toDeath()
        if death.who:objectName() ~= player:objectName() then return false end
        local tas = sgs.SPlayerList()
        for _,p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:getMark("nyarz_yuyuan"..player:objectName()) > 0 then
                tas:append(p)
            end
        end
        local ta = room:askForPlayerChosen(player, tas, "nyarz_yuyuan", "nyarz_yuyuandeath", true, true)
        if ta then
            room:broadcastSkillInvoke("nyarz_yuyuan",1)
            local num = math.min(ta:getMark("nyarz_yuyuan"..player:objectName()),ta:getHp())
            local damage = sgs.DamageStruct(nil, player, ta, num, sgs.DamageStruct_Normal)
            room:damage(damage)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_yuyuan")
    end,
}

nyarz_liubian:addSkill(nyarz_xuzun)
nyarz_liubian:addSkill(nyarz_xuzunbuff)
nyarz_liubian:addSkill(nyarz_yuyuan)
nyarz_liubian:addSkill(nyarz_yuyuanVS)
nyarz_liubian:addSkill(nyarz_yuyuandeath)
extension:insertRelatedSkills("nyarz_xuzun","#nyarz_xuzunbuff")
extension:insertRelatedSkills("nyarz_yuyuan","#nyarz_yuyuandeath")

sgs.LoadTranslationTable{
    ["nyarz_liubian"] = "群阴·刘辩",
    ["&nyarz_liubian"] = "刘辩",
    ["#nyarz_liubian"] = "从龙之仪",
    ["designer:nyarz_liubian"] = "Nyarz",

    ["nyarz_xuzun"] = "虚尊",
    [":nyarz_xuzun"] = "出牌阶段开始时，你可以于本阶段中获得以下效果：\
    ①在你使用的牌结算后，摸两张牌。\
    ②若你的手牌数大于体力值上限的两倍，结束出牌阶段。",
    ["$nyarz_xuzunend"] = "%arg 因 %arg2 的效果结束了出牌阶段。",
    ["nyarz_yuyuan"] = "余怨",
    [":nyarz_yuyuan"] = "出牌阶段和弃牌阶段开始时，你可以交给任意名其他角色各最多2张手牌。\
    你死亡时，你可以对一名以此法获得过牌的角色造成X点伤害（X为其以此法获得牌的次数且至多为其体力值）",
    ["@nyarz_yuyuan"] = "你可以发动“余怨”交给1名其他角色最多2张手牌",
    ["nyarz_yuyuandeath"] = "你可以对一名因“余怨”获得过牌的角色造成X点伤害（X为其以此法获得牌的次数且至多为其体力值）",

    ["$nyarz_xuzun1"] = "虚尊",
    ["$nyarz_xuzun2"] = "虚尊",
    ["$nyarz_yuyuan1"] = "余怨",
    ["$nyarz_yuyuan2"] = "余怨",
    ["~nyarz_liubian"] = "群阴·刘辩",
}