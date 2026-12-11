Ext.Events.ResetCompleted:Subscribe(function()
    -- getLevelAvailableLTNTriggers()
    -- getLevelAvailableATMTriggers()
end)



Ext.Entity.OnDestroyDeferred('JumpFollow', function()
    Ch.JumpFollow:Broadcast({})
end)



Ch.PlayAnimation:SetHandler(function(Data)
    Osi.PlayLoopingAnimation(Data, '', '555f55c9-860d-4e5d-85ac-ceae8b1dde6e', '', '','','', '')
end)



Ch.GetDaggers:SetHandler(function(Data)
    local character = _C().Uuid.EntityUuid
    Osi.TemplateAddTo('bfadc906-02cd-442f-beff-04d5a40543fe', character, 1)
    Osi.TemplateAddTo('bfadc906-02cd-442f-beff-04d5a40543fe', character, 1)
end)



Ch.RemoveSurface:SetHandler(function()
    for k, v in pairs(Ext.Entity.GetAllEntitiesWithComponent('ServerSurface')) do
        if v.ServerSurface.Surface.Type == 'Blood' then
            v.ServerSurface.Surface.Meta.LifeTime = 0
        end
    end
end)



Ch.DisableCrowd:SetHandler(function(data)
    Settings.disableCrowd = data
end)



Ext.Events.GameStateChanged:Subscribe(function(e)
    if Settings.disableCrowd then
        if e.FromState == 'LoadLevel' then
        -- if e.ToState == 'Sync' then
            local Entities = Ext.Entity.GetAllEntitiesWithComponent('ServerCrowdCharacterTrigger')
            for k, v in pairs(Entities) do
                v.ServerCrowdCharacterTrigger.MaxCharacters = 0
                v.ServerCrowdCharacterTrigger.GroupSizeMax = 0
                v.ServerCrowdCharacterTrigger.GroupSizeMin = 0

                v.ServerCrowdCharacterTrigger.GroupSpawnTimeMax = 0
                v.ServerCrowdCharacterTrigger.GroupSpawnTimeMin = 0

                v.ServerCrowdCharacterTrigger.DetourChance = 0

                v.ServerCrowdCharacterTrigger.ProxiesOnly = true

                v.ServerCrowdCharacterTrigger.PatrolSplines = {}

                for _, xd in pairs(v.ServerCrowdCharacterTrigger.SpawnTemplates) do
                    xd.SpawnWeight = 0
                    xd.CharacterTemplateId = ''
                end
            end
        end
    end
end)




Ch.RemoveAllCombat:SetHandler(function()
    local Entities = Ext.Entity.GetAllEntities()
    for _, v in pairs(Entities) do
        if v.CombatParticipant and v.Uuid then
            --- idk how to remove flags with SE :PepeLaugh:
            Osi.SetCanJoinCombat(v.Uuid.EntityUuid, 0)
        end
    end
end)



Ch.ManageStatus:SetHandler(function(status)
    local uuid = _C().Uuid.EntityUuid
    if Osi.HasAppliedStatus(uuid, status) == 1 then
        Osi.RemoveStatus(uuid, status)
    else
        Osi.ApplyStatus(uuid, status, -1)
    end
end)



Ch.UpdateBs:SetHandler(function(uuid)
    local entity = Ext.Entity.Get(uuid)

    local transform = entity.Transform.Transform
    local rotationQuat = transform.RotationQuat
    local translate = transform.Translate
    local humanRotation = Helpers.Math.NormalizeEuler(Helpers.Math.QuatToEuler(rotationQuat))

    SaveLightTransform(uuid, translate, rotationQuat, humanRotation)
    BroadcastEntityTransformsAndOrbit(CreateTransforms(translate, rotationQuat, humanRotation))
    UpdatePositionsForSomeBS(true)
end)




--- Thank you Mazzle for pointing to the right place
-- Ext.Osiris.RegisterListener('EnteredTrigger', 2, "after", function(character, trigger)
--     DDump({character, trigger})
--     DPrint('DOESNT WORK NOOOOOOOOOOOOOOOOOOOOOOOOOOOOOOO')
-- end)



-- BGO_Main_A
-- CRE_Main_A
-- CTY_Main_A
-- END_Main
-- EPI_Main_A
-- INT_Main_A
-- IRN_Main_A
-- SCL_Main_A
-- WLD_Main_A