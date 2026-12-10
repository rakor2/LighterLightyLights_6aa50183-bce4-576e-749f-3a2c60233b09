local xd


--- TBD: Lines
--- Instead of parsing through the whole bone transform table, catch only specific changes or the latest ones
--- Refactor whole bone table save/load/parse thing; remove 0 values to stop iterating them (holy, -1000ms incoming)
--- Add setting to split arms and shoulderd daojwhd back



local function StripToBoneName(varName)
    return varName:match('^(.+)_[^_]+$')
end



local TailSkeletonSpring = {
    ['63ac4e80-72f2-55bb-1fe7-eb8c7a7e020b'] = 'd31d958e-306a-c81c-50d2-5fd86749b48e', -- TIF_F_Tail_Base
    ['ffc0935c-375d-6f84-c13b-d545205f0301'] = '4c0140a2-6e9d-2aea-34a0-b4280e78b7d2', -- TIF_M_Tail_Base
    ['6906e3cc-7b8d-a860-dccf-9ad5c87f0e13'] = '0922a138-5ea8-1273-334f-80013492e0d3', -- TIF_FS_Tail_Base
    ['e79ec35d-aec2-59f7-3ad3-81fd9c2ccfae'] = '04f9b403-e37e-7fc4-973f-967e603989ff', -- TIF_MS_Tail_Base
    ['6c6547c2-ea33-c498-20e9-1e5447e2ab9a'] = '0922a138-5ea8-1273-334f-80013492e0d3', -- DGB_F_Tail_Base
    ['7b35abc8-bf7b-6810-e2a0-28091ecac7d1'] = '04f9b403-e37e-7fc4-973f-967e603989ff', -- DGB_M_Tail_Base
    ['a91e0478-7d63-8f19-1506-9f5d6e9ef5da'] = 'd31d958e-306a-c81c-50d2-5fd86749b48e', -- CAMBION_F_Tail_Base
    ['370eee4b-3ea4-dd11-51d6-a5d9f6d26154'] = '04f9b403-e37e-7fc4-973f-967e603989ff', -- CAMBION_M_Tail_Base


    --- Alternative Tiefling Tails. Why do you even need to override vanilla stuff for no reason????
    ['4167ba20-113d-4c51-b973-d173367a72c1'] = 'b6f919ed-adef-59a1-07fa-ed1424b05b26', -- TIF_MS_Tail_Base
    ['9b64e7a3-04ac-4dc9-a184-5fd8d7a4be1b'] = '0922a138-5ea8-1273-334f-80013492e0d3', -- TIF_FS_Tail_Base
    ['8a9a69e7-b789-4871-93f1-76d84698f7e1'] = '4c0140a2-6e9d-2aea-34a0-b4280e78b7d2', -- TIF_M_Tail_Base
    ['ee004136-1a22-4c20-84b6-892fc6f15acc'] = 'd31d958e-306a-c81c-50d2-5fd86749b48e', -- TIF_F_Tail_Base
}



local WingsSkeletonSpring = {
    ['178b0892-379d-e556-b885-013fbce194f1'] = '243ef878-ae25-a7ba-eb54-dddfcf8e33ed',
    ['ec6db21a-5772-8e78-a2c9-67022a323760'] = 'c3fbeaec-2c0e-7753-36a9-49d54caf37a9',
    ['d7545186-c2b4-d658-22b7-f30bdd8fd1a2'] = 'dfdba873-9f97-0fef-cf8a-26a5b9ee9c6b',
}


local TentaclesSkeletonSpring = {
    ['a81d5230-18e5-0a14-9732-021f235ef36a'] = '4ca070cb-c496-0c52-f401-b0ea969c4423',
    ['9e88d017-d42d-ea31-dd1e-446e314db630'] = '4ca070cb-c496-0c52-f401-b0ea969c4423',
    ['ff5c6d9d-16ef-5d97-5b01-ca07ec5c390f'] = '4ca070cb-c496-0c52-f401-b0ea969c4423',
}


local DickSkeletonSpring = {
    ['4d3627bc-ccbc-e855-6b4f-d5d74d715d22'] = '0769aad9-a023-11fa-b671-43385e04b2de',
    ['eccc7e98-f303-0bc1-0450-bf0d7120d55e'] = '04687e0b-d8c8-4488-0576-ec5ca98d0a5c',
    ['35e347bc-dd74-7e7e-2fb8-a2de0c8be49a'] = '88043e1e-81f0-c165-ea77-a196c809c7f2',
    ['be442c7c-a48d-5aad-3a7e-fc50eec96385'] = 'aa35d713-ce95-9d5e-d6a5-c96a52e3b5fa',
}



HairSkeletonSpring = {}



function GetHairSprings()
    local Origins = Ext.Entity.GetAllEntitiesWithComponent('Origin')

    for _, origin in pairs(Origins) do
        if Entity:hasVisual(origin) then
            for attIndex, attachment in pairs(origin.Visual.Visual.Attachments) do
                local vr = attachment.Visual.VisualResource

                if vr and vr.Slot then
                    if vr.Slot:lower():find('hair') then
                        if vr.SkeletonResource ~= '' then
                            local skRes = Ext.Resource.Get(vr.SkeletonResource, 'Skeleton')

                            if skRes.SpringResourceID then
                                if HairSkeletonSpring[vr.SkeletonResource] ~= nil then
                                    return DPrint('Hair already exists')
                                else
                                    HairSkeletonSpring[vr.SkeletonResource] = skRes.SpringResourceID
                                    return HairSkeletonSpring
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end



function DisableTailPhysics()
    for resource, tailSpring in pairs(TailSkeletonSpring) do
        if Ext.Resource.Get(resource, 'Skeleton') then
            Ext.Resource.Get(resource, 'Skeleton').SpringResourceID = ''
        end
    end
end



function EnableTailPhysics()
    for resource, tailSpring in pairs(TailSkeletonSpring) do
        if Ext.Resource.Get(resource, 'Skeleton') then
            Ext.Resource.Get(resource, 'Skeleton').SpringResourceID = tailSpring
        end
    end
end



function DisableHairPhysics()
    for skRes, springUuid in pairs(HairSkeletonSpring) do
        Ext.Resource.Get(skRes, 'Skeleton').SpringResourceID = ''
    end
end



function EnableHairPhysics()
    for skRes, springUuid in pairs(HairSkeletonSpring) do
        Ext.Resource.Get(skRes, 'Skeleton').SpringResourceID = springUuid
    end
end



function DisableTentPhysics()
    for skRes, springUuid in pairs(TentaclesSkeletonSpring) do
        Ext.Resource.Get(skRes, 'Skeleton').SpringResourceID = ''
    end
end



function EnableTentPhysics()
    for skRes, springUuid in pairs(TentaclesSkeletonSpring) do
        Ext.Resource.Get(skRes, 'Skeleton').SpringResourceID = springUuid
    end
end



function DisableWingsPhysics()
    for resource, tailSpring in pairs(WingsSkeletonSpring) do
        if Ext.Resource.Get(resource, 'Skeleton') then
            Ext.Resource.Get(resource, 'Skeleton').SpringResourceID = ''
        end
    end
end



function EnableWingsPhysics()
    for resource, wingSpring in pairs(WingsSkeletonSpring) do
        if Ext.Resource.Get(resource, 'Skeleton') then
            Ext.Resource.Get(resource, 'Skeleton').SpringResourceID = wingSpring
        end
    end
end



function DisableDickPhysics()
    for resource, tailSpring in pairs(DickSkeletonSpring) do
        if Ext.Resource.Get(resource, 'Skeleton') then
            Ext.Resource.Get(resource, 'Skeleton').SpringResourceID = ''
        end
    end
end



function EnableDickPhysics()
    for resource, dickSpring in pairs(DickSkeletonSpring) do
        if Ext.Resource.Get(resource, 'Skeleton') then
            Ext.Resource.Get(resource, 'Skeleton').SpringResourceID = dickSpring
        end
    end
end


function LoadPoseList()
    local PoseList = Ext.IO.LoadFile('LightyLights/Poses/_POSE_LIST.json')
    if PoseList then
        local parsed = Ext.Json.Parse(PoseList)
        _GLL.SavedPoses = {}
        for catName, poses in pairs(parsed) do
            _GLL.SavedPoses[catName .. ' | Local'] = poses
        end
    end
end
LoadPoseList()



local IndexNameMap = {}
local NameIndexMap = {}
local HasIndexNameMap = {}

function GetGenomeVariablesIndicies(entity)
    if not HasIndexNameMap[entity] then
        if entity.AnimationBlueprint then
            local Variables = entity.AnimationBlueprint.Resource.Blueprints[1].Variables
            IndexNameMap[entity] = {}
            NameIndexMap[entity] = {}

            for index, var in ipairs(Variables) do
                index = tostring(index)
                IndexNameMap[entity][index] = var.Name
                NameIndexMap[entity][var.Name] = index --- monkaSTEER
            end

            HasIndexNameMap[entity] = true
        end
    end
    return IndexNameMap[entity]
end



function SetValueToGenomeVariable(entity, varName, value)
    if entity.AnimationBlueprint then
        GetGenomeVariablesIndicies(entity)

        local index = NameIndexMap[entity] and NameIndexMap[entity][varName]
        local Variables = entity.AnimationBlueprint.Instance.Variables
        local var = index and Variables[index]

        if var then
            local varType = var.Type -- TBD: CHECK IK FEET BUG
            Variables[index] = {Type = varType, Value = value}
            return Variables[index]
        end
    end
end



function GetValueFromGenomeVariable(entity, varName)
    if varName and entity.AnimationBlueprint then
        GetGenomeVariablesIndicies(entity)

        local index = NameIndexMap[entity] and NameIndexMap[entity][varName]
        if index then
            return entity.AnimationBlueprint.Instance.Variables[index]
        end
    end
end



_GLL.PoseValues = {}

local rad = math.pi / 180
local Axes = {{1,0,0}, {0,1,0}, {0,0,1}}

local function eulerToQuatOrder(HV, seq)
    local q = {0, 0, 0, 1}
    for _, i in ipairs(seq) do
        q = Ext.Math.QuatMul(q, Ext.Math.QuatRotateAxisAngle({0,0,0,1}, Axes[i], HV[i] * rad))
    end
    return q
end

local function atan2Safe(y, x)
    if x > 0 then return math.atan(y / x) end
    if x < 0 and y >= 0 then return math.atan(y / x) + math.pi end
    if x < 0 then return math.atan(y / x) - math.pi end
    if y > 0 then return math.pi / 2 end
    if y < 0 then return -math.pi / 2 end
    return 0
end

local function quatToMat(q)
    local x, y, z, w = q[1], q[2], q[3], q[4]
    local n = math.sqrt(x*x + y*y + z*z + w*w)
    x, y, z, w = x/n, y/n, z/n, w/n
    return {
        {1 - 2*(y*y + z*z), 2*(x*y - z*w),     2*(x*z + y*w)},
        {2*(x*y + z*w),     1 - 2*(x*x + z*z), 2*(y*z - x*w)},
        {2*(x*z - y*w),     2*(y*z + x*w),     1 - 2*(x*x + y*y)},
    }
end

local function quatToEulerZYX(q)
    local R = quatToMat(q)
    local sy = math.max(-1, math.min(1, -R[3][1]))
    local y = math.asin(sy)
    local x, z
    if math.abs(sy) < 0.9999 then
        x = atan2Safe(R[3][2], R[3][3])
        z = atan2Safe(R[2][1], R[1][1])
    else
        x = 0
        z = atan2Safe(-R[1][2], R[2][2])
    end
    return { x / rad, y / rad, z / rad }
end

function EulerToQuat(HV)
    local qx = Ext.Math.QuatRotateAxisAngle({0,0,0,1}, Axes[1], HV[1] * rad)
    local qy = Ext.Math.QuatRotateAxisAngle({0,0,0,1}, Axes[2], HV[2] * rad)
    local qz = Ext.Math.QuatRotateAxisAngle({0,0,0,1}, Axes[3], HV[3] * rad)
    return Ext.Math.QuatMul(Ext.Math.QuatMul(qz, qy), qx)
end

--- Jank to fix my promt engineering fuck up pepeLaugh
function DetectEulerOrder(pose)
    local votes = { xyz = 0, zyx = 0 }
    local seqs = { xyz = {1, 2, 3}, zyx = {3, 2, 1} }
    for varName, v in pairs(pose) do
        if varName:find('_Rot$') and type(v) == 'table' and v.HumanValue and v.Quats and #v.HumanValue >= 3 then
            for name, seq in pairs(seqs) do
                local q = eulerToQuatOrder(v.HumanValue, seq)
                local dot = 0
                for i = 1, 4 do dot = dot + q[i] * v.Quats[i] end
                if math.abs(dot) > 0.999 then votes[name] = votes[name] + 1 end
            end
        end
    end
    return votes.xyz > votes.zyx and 'xyz' or 'zyx'
end

function ConvertPoseToZYX(pose)
    for varName, v in pairs(pose) do
        if varName:find('_Rot$') and type(v) == 'table' then
            if v.Quats then
                v.HumanValue = quatToEulerZYX(v.Quats)
            elseif v.HumanValue and #v.HumanValue >= 3 then
                local q = eulerToQuatOrder(v.HumanValue, {1, 2, 3})
                v.Quats = q
                v.HumanValue = quatToEulerZYX(q)
            end
        end
    end
end

function LoadPoseTable(pose)
    if DetectEulerOrder(pose) == 'xyz' then
        ConvertPoseToZYX(pose)
    end
    return pose
end



local poggers = 0

function SetValueToVarAndTableIt(varName, value, type)
    local characterUuid = getSelectedDummyOwnerUuid()
    local entity = getSelectedDummy()
    Utils:EnsureTable(_GLL.PoseValues, characterUuid, varName)

    local newValue

    if varName:find('_Trans') or varName:find('_Scale') then
        newValue = {value[1], value[2], value[3]}
        _GLL.PoseValues[characterUuid][varName]['HumanValue'] = value
    else
        if type == 'gizmo' then
            local Euler = quatToEulerZYX(value)
            _GLL.PoseValues[characterUuid][varName]['Quats']      = value
            _GLL.PoseValues[characterUuid][varName]['HumanValue'] = Euler
            newValue = value
        else
            local Q = EulerToQuat(value)
            _GLL.PoseValues[characterUuid][varName]['Quats']      = Q
            _GLL.PoseValues[characterUuid][varName]['HumanValue'] = value
            newValue = Q
        end
    end

    SetValueToGenomeVariable(entity, varName, newValue)
    -- _GLL.States.bzLastModifiedVar = varName
end



function SetVarValuesToSliders()
    local characterUuid = getSelectedDummyOwnerUuid()

    local function restoreGroup(slTable, postfix, defaultValue)
        for boneGroupName, BoneCategories in pairs(AllBones) do
            for boneCategory, Bones in pairs(BoneCategories) do
                for _, boneName in pairs(Bones) do
                    local varName = boneName .. postfix
                    local poseData = _GLL.PoseValues[characterUuid] and _GLL.PoseValues[characterUuid][varName]

                    for i = 1, 3 do
                        local sl = slTable[varName .. '_' .. i]
                        if sl then
                            if not _GLL.PoseValues[characterUuid] then
                                sl.Value = {0, 0, 0, 0}
                            elseif poseData and poseData.HumanValue then
                                if postfix == '_Trans' or postfix == '_Scale' then
                                    sl.Value = {poseData.HumanValue[i] * 100, 0, 0, 0}
                                else
                                    sl.Value = {poseData.HumanValue[i], 0, 0, 0}
                                end
                            else
                                sl.Value = {defaultValue, 0, 0, 0}
                            end
                        end
                    end
                end
            end
        end
    end

    restoreGroup(E.slBZ, '_Trans', 0)
    restoreGroup(E.slBZ, '_Rot',   0)
    restoreGroup(E.slBZ, '_Scale', 1)
end



function ResetSliderValue()
    for _, varName in ipairs(AllBonesArray) do
        local defaultValue = varName:find('_Scale') and 1 or 0

        for i = 1, 3 do
            local sl = E.slBZ[varName .. '_' .. i]
            if sl then
                sl.Value = {defaultValue, 0, 0, 0}
            end
        end
    end
end



function SetValuesToVars(entity)
    local entity = entity or getSelectedDummy()
    local characterUuid = entity.Dummy
            and entity.Dummy.Entity.Uuid
            and entity.Dummy.Entity.Uuid.EntityUuid or getSelectedDummyOwnerUuid()

    if _GLL.PoseValues[characterUuid] then
        for varName, value in pairs(_GLL.PoseValues[characterUuid]) do
            if varName and value then
                if varName:find('_Scale') or varName:find('_Trans') then
                    newValue = {value.HumanValue[1], value.HumanValue[2], value.HumanValue[3]}
                else
                    newValue = value.Quats
                end

                SetValueToGenomeVariable(entity, varName, newValue)
            end
        end
    end
end



function AddVarNameToPoseValues(characterUuid, varName)
    EnsureTable(_GLL.PoseValues, characterUuid, varName)
    if not _GLL.PoseValues[characterUuid][varName]['HumanValue'] then
        if varName:find('_Scale') then
            _GLL.PoseValues[characterUuid][varName]['HumanValue'] = {1,1,1}
        else
            _GLL.PoseValues[characterUuid][varName]['HumanValue'] = {0,0,0}
        end
    end
end



local Postfixes = {'_Trans', '_Rot', '_Scale'}

function ResetAllBones(dummy)
    local ownerUuid

    if dummy then
        local owner = Dummy:Owner(dummy)
        ownerUuid = owner.Uuid.EntityUuid
    end

    local uuid = ownerUuid or getSelectedDummyOwnerUuid()
    -- if uuid then
    --     for _, postfix in pairs(Postfixes) do
    --         for boneGroupName, BoneCategories in pairs(AllBones) do
    --             for boneCategory, Bones in pairs(BoneCategories) do
    --                 for _, boneName in pairs(Bones) do
    --                 end
    --             end
    --         end
    --     end
    -- end

    -- local value
    -- for _, postfix in pairs(Postfixes) do
    --     for boneGroupName, BoneCategories in pairs(AllBones) do
    --         for boneCategory, Bones in pairs(BoneCategories) do
    --             for _, boneName in pairs(Bones) do
    --                 local varName = boneName .. postfix

    --                 -- CaptureOldValue(uuid, boneName .. postfix)

    --                 if varName:find('_Scale') then
    --                     value = {1,1,1,0}
    --                     SetValueToVarAndTableIt(varName, value)
    --                 elseif varName:find('_Rot') then
    --                     Utils:EnsureTable(_GLL.PoseValues, uuid, varName)
    --                     _GLL.PoseValues[uuid][varName] = {Quats = {0,0,0,1}, HumanValue = {0,0,0}}
    --                     SetValueToGenomeVariable(getSelectedDummy(), varName, {0,0,0,1})
    --                 else
    --                     value = {0,0,0,0}
    --                     SetValueToVarAndTableIt(varName, value)
    --                 end
    --             end
    --         end
    --     end
    -- end
    local value
        for _, varName in pairs(AllBonesArray) do
            local Q = _GLL.PoseValues and _GLL.PoseValues[uuid] and _GLL.PoseValues[uuid][varName] and _GLL.PoseValues[uuid][varName].Quats
            local HV = _GLL.PoseValues and _GLL.PoseValues[uuid] and _GLL.PoseValues[uuid][varName] and _GLL.PoseValues[uuid][varName].HumanValue

            if not TableEqual(Q, {0,0,0,1})
                and not TableEqual(Q,  {1,1,1,0}) --- fudge up from earlier implementation
                and not TableEqual(HV, {0,0,0})
                and not TableEqual(HV, {1,1,1})
            then
                -- DPrint('Reset: %s', varName)
                -- CaptureOldValue(uuid, boneName .. postfix)
            if varName:find('_Scale') then
                value = {1,1,1}
            elseif varName:find('_Rot') then
                value = {0,0,0}
                -- Utils:EnsureTable(_GLL.PoseValues, uuid, varName)
                -- _GLL.PoseValues[uuid][varName] = {Quats = {0,0,0,1}, HumanValue = {0,0,0}}
                -- SetValueToGenomeVariable(getSelectedDummy(), varName, {0,0,0,1})
            else -- _Trans
                value = {0,0,0}
            end
            SetValueToVarAndTableIt(varName, value)
        else
            -- DPrint('Skipped: %s', varName)
        end
    end
    -- SetVarValuesToSliders()
    -- HistorySnapshotIK()
end



function ResetBonesForCategory(boneGroupName, boneCategory)
    if not _GLL.States.inPhotoMode then return end
    local uuid = getSelectedDummyOwnerUuid()
    local BoneCategories = AllBones[boneGroupName]
    local Bones = BoneCategories[boneCategory]

    if uuid then
        for _, postfix in pairs(Postfixes) do
            for _, boneName in pairs(Bones) do
                CaptureOldValue(uuid, boneName .. postfix)
            end
        end
    end

    for _, postfix in pairs(Postfixes) do
        for _, boneName in pairs(Bones) do
            local varName = boneName .. postfix
            if varName:find('_Rot') then
                local u = uuid or getSelectedDummyOwnerUuid()
                Utils:EnsureTable(_GLL.PoseValues, u, varName)
                _GLL.PoseValues[u][varName] = {Quats = {0,0,0,1}, HumanValue = {0,0,0}}
                SetValueToGenomeVariable(getSelectedDummy(), varName, {0,0,0,1})
            else
                local value = varName:find('_Scale') and {1,1,1,0} or {0,0,0,0}
                SetValueToVarAndTableIt(varName, value)
            end
        end
    end
    OnTicks(10, function() UpdateJoints(BoneGizmo.dummy) end)
    SetVarValuesToSliders()
    if uuid then HistorySnapshotIK() end
end



function ResetBonesForGroup(boneGroupName)
    if not _GLL.States.inPhotoMode then return end
    local uuid = getSelectedDummyOwnerUuid()
    local BoneCategories = AllBones[boneGroupName]

    if uuid then
        for _, postfix in pairs(Postfixes) do
            for boneCategory, Bones in pairs(BoneCategories) do
                for _, boneName in pairs(Bones) do
                    CaptureOldValue(uuid, boneName .. postfix)
                end
            end
        end
    end

    for _, postfix in pairs(Postfixes) do
        for boneCategory, Bones in pairs(BoneCategories) do
            for _, boneName in pairs(Bones) do
                local varName = boneName .. postfix
                if varName:find('_Rot') then
                    local u = uuid or getSelectedDummyOwnerUuid()
                    Utils:EnsureTable(_GLL.PoseValues, u, varName)
                    _GLL.PoseValues[u][varName] = {Quats = {0,0,0,1}, HumanValue = {0,0,0}}
                    SetValueToGenomeVariable(getSelectedDummy(), varName, {0,0,0,1})
                else
                    local value = varName:find('_Scale') and {1,1,1,0} or {0,0,0,0}
                    SetValueToVarAndTableIt(varName, value)
                end
            end
        end
    end
    OnTicks(10, function() UpdateJoints(BoneGizmo.dummy) end)
    SetVarValuesToSliders()
    if uuid then HistorySnapshotIK() end
end



function TableBoneValues(entity)
    -- DPrint('TableBoneValues')
    local entity = entity or getSelectedDummy()
    local characterUuid = getDummyOwnerUuid(entity)
    -- local varName

    for _, varName in pairs(AllBonesArray) do
    -- for _, postfix in pairs(Postfixes) do
    --     for boneGroupName, BoneCategories in pairs(AllBones) do
    --         for boneCategory, Bones in pairs(BoneCategories) do
    --             for _, boneName in pairs(Bones) do
    --                 varName = boneName .. postfix
                    local value = GetValueFromGenomeVariable(entity, varName)
                    if value and not value == {1,1,1} or not value == {0,0,0} then

                        -- DDump(value)

                        Utils:EnsureTable(_GLL.PoseValues, characterUuid, varName)
        -- DPrint('3')

                        if value.Type == 'Rotator3' then
        -- DPrint('4')

                            local HumanValue = Helpers.Math.QuatToEuler(value.Value)
                            _GLL.PoseValues[characterUuid][varName]['Quats'] = value.Value
                            _GLL.PoseValues[characterUuid][varName]['HumanValue'] = HumanValue
                        else
        -- DPrint('5')

                            _GLL.PoseValues[characterUuid][varName]['HumanValue'] = value.Value
                        end
                    end
                end
            -- end
        -- end
    -- end
    return _GLL.PoseValues
end



function StripDefaultBoneValues(uuid)
    local PV = _GLL.PoseValues[uuid]
    if not PV then return end
    local Out = {}
    for varName, data in pairs(PV) do
        local HV = data and data.HumanValue
        if HV then
            local isDefault
            if varName:find('_Scale') then
                isDefault = (HV[1] == 1 and HV[2] == 1 and HV[3] == 1)
            else
                isDefault = (HV[1] == 0 and HV[2] == 0 and HV[3] == 0)
            end
            if not isDefault then
                Out[varName] = data
            end
        end
    end
    return Out
end



MAX_TRANS = 300
MIN_TRANS = -MAX_TRANS

MAX_ROT = 180
MIN_ROT = -MAX_ROT

MAX_SCALE = 500
MIN_SCALE = 0


PRECISE_ROT = 0.1
PRECOSE_TRANS_SCALE = 0.001



function createStepButtons(parent, slider, fn)
    local btnMinus = parent:AddButton('<')
        UI:Config(btnMinus, {
            SameLine = true,
            OnClick = function()
                if not _GLL.States.inPhotoMode then return end
                fn(-1)
            end
        })

    local btnPlus = parent:AddButton('>')
        UI:Config(btnPlus, {
            SameLine = true,
            OnClick = function()
                if not _GLL.States.inPhotoMode then return end
                fn(1)
            end
        })
end



function createResetButton(parent, slider, fn)
    local btnReset = parent:AddButton('r')
        UI:Config(btnReset, {
            SameLine = true,
            OnClick = function()
                if not _GLL.States.inPhotoMode then return end
                fn()
            end
        })
end



local function getLipSymmetry(varName)
    local name, number, transformType = varName:match('([^_]+)_(%d+)_(.+)')
    number = tonumber(number)

    local newNumber = 12 - number
    local zeroedNumber = string.format('%02d', newNumber)

    return name .. '_' .. zeroedNumber .. '_' .. transformType
end



function getBoneSide(boneName)
    if boneName:match('_L$') or boneName:match('_[Ll]$') or boneName:match('^.*_[Ll]_') or boneName:match('[_%-]l[_%-]') then
        return 'L'
    elseif boneName:match('_R$') or boneName:match('_[Rr]$') or boneName:match('^.*_[Rr]_') or boneName:match('[_%-]r[_%-]') then
        return 'R'
    end
    return nil
end



function getSymmetryVarName(varName)

    if varName:find('lip') then
        varName = getLipSymmetry(varName)
        return varName
    else
    ---slop
        local mirror = {R='L', L='R', r='l', l='r'}
        local varName, n = varName:gsub('_([RLrl])$', function(s) return '_'..mirror[s] end)

        if n == 0 then
            varName = (varName:gsub('_([RLrl])_', function(s) return '_'..mirror[s]..'_' end, 1))
        end

        return varName
    end
end



local Facial = {}

local function facialTable()
    for boneGroup, Bones in pairs(FacialBones) do
        for _, boneName in pairs(Bones) do
            table.insert(Facial, boneName)
        end
    end
end
facialTable()



function SetSymmetry(characterUuid, varName, axisIndex, value)
    local mirrorVar = getSymmetryVarName(varName)
    if mirrorVar == varName then return end
    AddVarNameToPoseValues(characterUuid, mirrorVar)
    CaptureOldValue(characterUuid, mirrorVar)

    ---I WANT TO CRY
    local invert
    local isPiercing  = mirrorVar:find('piercing') and true or false
    local isFacial    = table.find(Facial, StripToBoneName(varName)) and true or false
    local isCheek     = mirrorVar:find('cheek') and true or false
    local isSmile     = mirrorVar:find('smile') and true or false
    local isChin      = mirrorVar:find('chin') and true or false
    local isBrow      = mirrorVar:find('brow') and true or false
    local isLip       = mirrorVar:find('lip') and true or false
    local isEye       = (mirrorVar:find('eye_l') or mirrorVar:find('eye_r') and not (mirrorVar:find('lid') or mirrorVar:find('corner'))) and true or false
    local isLid       = (mirrorVar:find('lid') or mirrorVar:find('corner')) and true or false
    local isTongue    = mirrorVar:find('tongue') and true or false

    local isRot = mirrorVar:find('_Rot')

    if axisIndex == 1 then
        invert = isFacial and not (isEye or isBrow or isCheek or isChin or isPiercing or isLip or isTongue)
    elseif axisIndex == 2 then
        invert = isFacial and not isEye
    else --- axisIndex == 3
        invert = isFacial and not (isEye or isLid or isSmile)
    end

    if not isRot then invert = not invert end

    if invert then value = -value end

    -- DPrint('isFacial: %s, isEye: %s, invert: %s', isFacial, isEye, invert)

    if mirrorVar:find('_Trans') or mirrorVar:find('_Scale') then
        value = value/100
    end

    _GLL.PoseValues[characterUuid][mirrorVar]['HumanValue'][axisIndex] = value
    SetValueToVarAndTableIt(mirrorVar, _GLL.PoseValues[characterUuid][mirrorVar]['HumanValue'])

    E.slBZ[mirrorVar .. '_' .. axisIndex].Value = {value, 0,0,0}
end



SliderConfigs = {
    X  = {label = 'Up/Down',    type = 'Translate', postfix = '_Trans', index = 1, min = MIN_TRANS, max = MAX_TRANS, default = 0},
    Y  = {label = 'Forw/Backw', type = 'Translate', postfix = '_Trans', index = 2, min = MIN_TRANS, max = MAX_TRANS, default = 0},
    Z  = {label = 'Left/Right', type = 'Translate', postfix = '_Trans', index = 3, min = MIN_TRANS, max = MAX_TRANS, default = 0},

    RX = {label = 'Yaw',   type = 'Rotation',  postfix = '_Rot',   index = 1, min = MIN_ROT,   max = MAX_ROT,   default = 0},
    RY = {label = 'Roll',  type = 'Rotation',  postfix = '_Rot',   index = 2, min = MIN_ROT,   max = MAX_ROT,   default = 0},
    RZ = {label = 'Pitch', type = 'Rotation',  postfix = '_Rot',   index = 3, min = MIN_ROT,   max = MAX_ROT,   default = 0},

    SX = {label = 'Width',  type = 'Scale',     postfix = '_Scale', index = 1, min = MIN_SCALE, max = MAX_SCALE, default = 1},
    SY = {label = 'Length', type = 'Scale',     postfix = '_Scale', index = 2, min = MIN_SCALE, max = MAX_SCALE, default = 1},
    SZ = {label = 'Height', type = 'Scale',     postfix = '_Scale', index = 3, min = MIN_SCALE, max = MAX_SCALE, default = 1},
}



function createBoneSlider(parent, boneName, axis)
    local Config  = SliderConfigs[axis]
    local slider  = parent:AddDrag('', Config.default, Config.min, Config.max)
    local varName = boneName .. Config.postfix

    E.slBZ[varName .. '_' .. Config.index] = slider

    UI:Config(slider, {
        OnChange = function(e)
            if not _GLL.States.inPhotoMode then slider.Value = {0,0,0,0} return end
            local characterUuid = getSelectedDummyOwnerUuid()
            -- DPrint('createBoneSlider, characterUuid: %s', characterUuid)
            AddVarNameToPoseValues(characterUuid, varName)
            CaptureOldValue(characterUuid, varName)

            if Config.postfix == '_Trans' or Config.postfix == '_Scale' then
                local humanVal = Config.postfix == '_Trans'
                    and e.Value[1]/100
                    or  e.Value[1]

                _GLL.PoseValues[characterUuid][varName]['HumanValue'][Config.index] = humanVal
                SetValueToVarAndTableIt(varName, _GLL.PoseValues[characterUuid][varName]['HumanValue'])
                -- SetValueToVarAndTableIt(varName, humanVal)

                if _GLL.States.bzSymmetry then
                    SetSymmetry(characterUuid, varName, Config.index, e.Value[1])
                end
            else
                local HV = _GLL.PoseValues[characterUuid][varName]['HumanValue']
                HV[Config.index] = e.Value[1]

                local newQuat = EulerToQuat(HV)

                _GLL.PoseValues[characterUuid][varName]['Quats'] = newQuat
                SetValueToGenomeVariable(getSelectedDummy(), varName, newQuat)
                -- _GLL.States.bzLastModifiedVar = varName

                if _GLL.States.bzSymmetry then
                    SetSymmetry(characterUuid, varName, Config.index, e.Value[1])
                end
            end

            OnTicks(3, function() UpdateJoints(BoneGizmo.dummy) end)

            Utils:AntiSpam(400, function()
                DDebug('BONE SNAPSHOTTED')
                local Vars = {varName}
                if _GLL.States.bzSymmetry then
                    table.insert(Vars, getSymmetryVarName(varName))
                end
                HistorySnapshot(characterUuid, Vars)
            end)

        end
    })

    return slider, varName, axis, Config.index
end



AxesNames = {
    Translate = {'X','Y','Z'},
    Rotation  = {'RX','RY','RZ'},
}




function CreateControls2(boneGroupName, boneCategory, boneName)
    local catKey = boneGroupName .. '_' .. boneCategory


    if not E.collapseGroup[boneGroupName] then
        E.collapseGroup[boneGroupName] = bns:AddCollapsingHeader(boneGroupName)
    end

    if not E.treeCategory[catKey] then
        E.treeCategory[catKey] = E.collapseGroup[boneGroupName]:AddTree(boneCategory)
    end

    E.collapseBone[boneName] = E.treeCategory[catKey]:AddCollapsingHeader(boneName)

    E.btnSelectBone[boneName] = E.collapseBone[boneName]:AddButton('Select for gizmo')
        UI:Config(E.btnSelectBone[boneName], {
            OnClick = function()
                GizmoSelect(BoneNameJointUuidMap[boneName])
            end
        })

    for transformType, Axes in pairs(AxesNames) do
        local tree = E.collapseBone[boneName]:AddTree(transformType)
        if transformType == 'Rotation' or (transformType == 'Translate' and boneName:find('lip')) then tree.DefaultOpen = true end
        tree.IDContext = Ext.Math.Random(1,10000000)

        for _, axis in ipairs(Axes) do
            local slider, varName, axisName, axisIndex = createBoneSlider(tree, boneName, axis)
            local step = varName:find('_Rot') and PRECISE_ROT or PRECOSE_TRANS_SCALE
            local defaultValue = varName:find('_Scale') and 1 or 0

            createResetButton(tree, slider, function()
                local characterUuid = getSelectedDummyOwnerUuid()
                CaptureOldValue(characterUuid, varName)

                if varName:find('_Rot') then
                    Utils:EnsureTable(_GLL.PoseValues, characterUuid, varName)
                    local HV = _GLL.PoseValues[characterUuid][varName]['HumanValue'] or {0, 0, 0}
                    HV[axisIndex] = 0
                    slider.Value = {0, 0, 0, 0}

                    local newQuat = EulerToQuat(HV)

                    _GLL.PoseValues[characterUuid][varName]['Quats']      = newQuat
                    _GLL.PoseValues[characterUuid][varName]['HumanValue'] = HV
                    SetValueToGenomeVariable(getSelectedDummy(), varName, newQuat)
                else
                    local Value = _GLL.PoseValues[characterUuid] and
                                  _GLL.PoseValues[characterUuid][varName] and
                                  _GLL.PoseValues[characterUuid][varName]['HumanValue'] or
                                  {defaultValue, defaultValue, defaultValue}
                    Value[axisIndex] = defaultValue
                    slider.Value = {defaultValue, 0, 0, 0}
                    SetValueToVarAndTableIt(varName, {Value[1], Value[2], Value[3]})
                end

                local Vars = {varName}

                if _GLL.States.bzSymmetry then
                    SetSymmetry(characterUuid, varName, axisIndex, defaultValue)
                    table.insert(Vars, getSymmetryVarName(varName))
                end

                HistorySnapshot(characterUuid, Vars)
            end)


            tree:AddText(SliderConfigs[axis].label).SameLine = true
        end
    end
end



function ApplySplitColor(boneName, color, colorHovered)
    BoneState[boneName] = 0

    local xd = E.collapseBone[boneName]
    xd:SetColor('Header',        color)
    xd:SetColor('HeaderHovered', colorHovered)
    xd:SetColor("Text", {1,1,1,1})

    xd.OnRightClick = function(e)
        BoneState[boneName] = (BoneState[boneName] + 1) % 2
        if BoneState[boneName] == 0 then
            xd:SetColor('Header',        color)
            xd:SetColor('HeaderHovered', colorHovered)
        elseif BoneState[boneName] == 1 then
            xd:SetColor('Header',        Style.Colors.header)
            xd:SetColor('HeaderHovered', Style.Colors.headerHovered)
        end
    end
end



local function SplitColor(Bones)
    for _, boneName in ipairs(Bones) do
        local color
        local colorHovered
        local side = getBoneSide(boneName)

        if side == 'L' then
            color        = Vector.__mul(Style.Colors.special, {0.5, 0.5, 0.7, 1})
            colorHovered = Vector.__mul(Style.Colors.special, {0.6, 0.6, 0.8, 1})
        elseif side == 'R' then
            color        = Vector.__mul(Style.Colors.special, {0.7, 0.5, 0.4, 1})
            colorHovered = Vector.__mul(Style.Colors.special, {0.8, 0.6, 0.5, 1})
        else
            color        = Vector.__mul(Style.Colors.special, {0.5, 0.6, 0.5, 1})
            colorHovered = Vector.__mul(Style.Colors.special, {0.6, 0.7, 0.6, 1})
        end

        ApplySplitColor(boneName, color, colorHovered)
    end
end



local function GradientColor(Bones)
    local boneCnt = #Bones

    for k, boneName in ipairs(Bones) do
        local color, colorHovered = ActiveGradient(k, boneCnt)
        ApplySplitColor(boneName, color, colorHovered)
    end
end



function GradientSplitColor(Bones)
    local LeftBones, RightBones, CenterBones = {}, {}, {}

    for _, boneName in ipairs(Bones) do
        local side = getBoneSide(boneName)
        if     side == 'L' then table.insert(LeftBones,   boneName)
        elseif side == 'R' then table.insert(RightBones,  boneName)
        else                    table.insert(CenterBones, boneName)
        end
    end

    for k, boneName in ipairs(LeftBones) do
        local color, colorHovered = ActiveGradient(k, #LeftBones)
        ApplySplitColor(boneName,
            Vector.__mul(color,        {0.8, 0.7, 1.0, 1}),
            Vector.__mul(colorHovered, {0.8, 0.7, 1.0, 1})
        )
    end

    for k, boneName in ipairs(RightBones) do
        local color, colorHovered = ActiveGradient(k, #RightBones)
        ApplySplitColor(boneName,
            Vector.__mul(color,        {1.0, 0.9, 0.9, 1}),
            Vector.__mul(colorHovered, {1.0, 0.9, 0.9, 1})
        )
    end

    for k, boneName in ipairs(CenterBones) do
        local color, colorHovered = ActiveGradient(k, #CenterBones)
        ApplySplitColor(boneName,
            Vector.__mul(color,        {0.7, 0.7, 0.7, 1}),
            Vector.__mul(colorHovered, {0.7, 0.7, 0.7, 1})
        )
    end
end



function ResetBoneZoneTab()
    Imgui.ClearChildren(E.tabItemBZ)

    ---TBD: Should have put all elements to a sub table smhing my head
    E.btnPose          = nil
    E.btnX2            = nil
    E.btnUpd           = nil
    E.btnMask          = nil
    E.btnExp           = nil
    E.slBZ             = nil
    E.collapseGroup    = nil
    E.treeCategory     = nil
    E.collapseBone     = nil
    E.btnSelectBone    = nil

    E.treeTrans        = nil
    E.treeRot          = nil
    E.treeScale        = nil

    E.btnX             = nil
    E.catTree          = nil
    E.inputSearchBones = nil

    Helpers.Timer:OnTicks(10, function()
        ActiveGradient = Style.Gradients[E.comboGradients.SelectedIndex + 1] or Style.Gradients[Settings.defaultGradient] or Style.Gradients[7]
    end)

    Helpers.Timer:OnTicks(20, function ()
        BoneZoneTab(E.tabItemBZ)
    end)
end



function CreateContolsForEachBoneGroupAndColorize()
    BoneState = {}
    BoneTreeColors = {}

    for _, boneGroupName in ipairs(GroupOrder) do
        local BoneCategories = AllBones[boneGroupName]

        if BoneCategories then
            for _, boneCategory in ipairs(CategoryOrder) do
                local Bones = BoneCategories[boneCategory]

                if Bones then
                    for _, boneName in ipairs(Bones) do
                        CreateControls2(boneGroupName, boneCategory, boneName)
                    end

                    -- GradientColor(Bones)
                    -- SplitColor(Bones)
                    GradientSplitColor(Bones)
                end

                local catKey = boneGroupName .. '_' .. boneCategory
                if E.treeCategory[catKey] then
                    E.treeCategory[catKey]:AddSeparator()

                    local catResetId
                    local catResetBtn = E.treeCategory[catKey]:AddButton('Reset ' .. boneCategory)
                    catResetId = UI:CreateConfirmButton(
                        E.treeCategory[catKey],
                        catResetBtn,
                        'Reset ' .. boneCategory,
                        function()
                            ResetBonesForCategory(boneGroupName, boneCategory)
                        end
                    )
                    UI:Config(catResetBtn, {
                        OnClick = function()
                            UI:Confirm(catResetBtn, catResetId, 1000)
                        end
                    })

                    -- local btn = E.treeCategory[catKey]:AddButton('Collapse')
                    -- btn.SameLine = true
                    -- btn.OnClick = function() E.treeCategory[catKey]:SetOpen(false) end

                end
            end
        end

        if E.collapseGroup[boneGroupName] then
            E.collapseGroup[boneGroupName]:AddSeparator()

            local grpResetId
            local grpResetBtn = E.collapseGroup[boneGroupName]:AddButton('Reset ' .. boneGroupName)
            grpResetId = UI:CreateConfirmButton(
                E.collapseGroup[boneGroupName],
                grpResetBtn,
                'Reset ' .. boneGroupName,
                function()
                    ResetBonesForGroup(boneGroupName)
                end
            )
            UI:Config(grpResetBtn, {
                OnClick = function()
                    UI:Confirm(grpResetBtn, grpResetId, 1000)
                end
            })


        end
    end
end



function AddPoseToList(catName, poseName)
    for savedCatName, SavedPoseNames in pairs(_GLL.SavedPoses) do
        for _, savedPoseName in pairs(SavedPoseNames) do
            if poseName == savedPoseName then
                DPrint('Pose already added')
                return false
            end
        end
    end

    table.insert(_GLL.SavedPoses[catName], poseName)
    StripAndSavePoseList()
    return true
end



local function StripAndSavePoseList()
    local ToSave = {}
    for catName, poses in pairs(_GLL.SavedPoses) do
        local stripCatName = catName:gsub(' | Local$', ''):gsub(' | Shared$', '')
        if not _GLL.ModPosePaths or not next(_GLL.ModPosePaths) or not catName:find('| Shared') then
            ToSave[stripCatName] = poses
        end
    end
    Ext.IO.SaveFile('LightyLights/Poses/_POSE_LIST.json', Ext.Json.Stringify(ToSave))
end



local function DeleteCategoryOrPose(typeThing, catName, poseName)
    if typeThing == 'Category' then
        _GLL.SavedPoses[catName] = nil
    else
        local index = table.find(_GLL.SavedPoses[catName], poseName)
        table.remove(_GLL.SavedPoses[catName], index)
    end
    StripAndSavePoseList()
end



SaveCategories = {}
local IDCat = {}
local IDPoses = {}
local Window = {}

function CreateCategoryTree(catName)
    local stripCatName = catName:gsub(' | Local$', ''):gsub(' | Shared$', '')
    IDCat[catName] = IDCat[catName] or {}
    if E.catTree[catName] then return end

    E.btnX[catName] = E.savedPoseParent:AddButton('x')
    local xd = Ext.Math.Random(1, 100000)
    IDCat[catName][xd] = UI:CreateConfirmButton(
        E.savedPoseParent,
        E.btnX[catName],
        'x',
        function()
            local index = table.find(SaveCategories, catName)
            table.remove(SaveCategories, index)
            E.comboCats.Options = SaveCategories

            if IDPoses[catName] then
                for poseName, _ in pairs(IDPoses[catName]) do
                    E.btnPose[poseName]:Destroy()
                    E.btnX2[poseName]:Destroy()
                    E.btnPose[poseName] = nil
                    E.btnX2[poseName]   = nil
                end
                IDPoses[catName] = nil
            end

            DeleteCategoryOrPose('Category', catName)

            E.catTree[catName]:Destroy()
            E.btnX[catName]:Destroy()
            E.btnExp[catName]:Destroy()
            E.catTree[catName] = nil
            E.btnExp[catName] = nil
            E.btnX[catName]    = nil

            IDCat[catName][xd] = nil
        end
    )

        UI:Config(E.btnX[catName], {
            OnClick = function(e)
                UI:Confirm(E.btnX[catName], IDCat[catName][xd])
            end
        })



    E.btnExp[catName] = E.savedPoseParent:AddButton('e')
    E.btnExp[catName].SameLine = true

    if catName:find('Shared') then E.btnExp[catName].Disabled = true end

    local xd = Ext.Math.Random(1, 100000)

    IDCat[catName][xd] = UI:CreateConfirmButton(
        E.savedPoseParent,
        E.btnExp[catName],
        'e',
        function()
            if Window[catName] then return end
            Window[catName] = Window[catName] or {}

            Window[catName] = Ext.IMGUI.NewWindow('Export' .. ' ' .. stripCatName .. ' ' .. '##' .. xd)
            local w = Window[catName]

            w.Open = true
            w.Closeable = true
            w:SetSize({500, 500})
            w.AlwaysAutoResize = true
            ApplyStyle(w, StyleSettings.selectedStyle)

            w.OnClose = function(e)
                Window[catName] = nil
            end

            local treelsx = w:AddSeparatorText('Generate folder and meta.lsx')
            local txtAgree = w:AddText([[Note that you agreed your poses can be freely modified and shared]])

            E.inputPackAuthor = w:AddInputText('Author')
            E.inputPackAuthor.CharsNoBlank = true


            E.inputPackName   = w:AddInputText('Pak name')
            E.inputPackName.CharsNoBlank = true


            E.inputPackVersion = w:AddInputText('Version')
            E.inputPackVersion.Text = '1.0.0.0'
            E.inputPackVersion.CharsDecimal = true
            E.inputPackVersion.CharsNoBlank = true


            --- Thx, Mr.Clanker for stings and math FeelsStrongMan
            --- I could just ask scripting nerds, but I'm shy :)
            E.btnGenPack = w:AddButton('Export')
                UI:Config(E.btnGenPack, {
                    OnClick = function()
                        local author  = E.inputPackAuthor.Text
                        local name    = E.inputPackName.Text
                        local version = E.inputPackVersion.Text

                        if author == '' then return DPrint('Author is required') end
                        if name == '' then return DPrint('Name is required') end

                        local uuid = string.format('%08x-%04x-%04x-%04x-%012x',
                            Ext.Math.Random(0, 0xFFFFFFFF),
                            Ext.Math.Random(0, 0xFFFF),
                            Ext.Math.Random(0, 0xFFFF),
                            Ext.Math.Random(0, 0xFFFF),
                            Ext.Math.Random(0, 0xFFFFFFFFFFFF)
                        )

                        local maj, min, pat, bld = version:match('(%d+)%.(%d+)%.(%d+)%.(%d+)')
                        maj = tonumber(maj) or 1
                        min = tonumber(min) or 0
                        pat = tonumber(pat) or 0
                        bld = tonumber(bld) or 0
                        local version64 = maj * (2^55) + min * (2^47) + pat * (2^31) + bld


                        --- Ok, this is easy, I could learn it myself, smh
                        local xml = string.format([[<?xml version="1.0" encoding="UTF-8"?>
        <save>
            <version major="4" minor="8" revision="0" build="200"/>
            <region id="Config">
                <node id="root">
                    <children>
                        <node id="Conflicts"/>
                        <node id="Dependencies">
                            <children>
                            </children>
                        </node>
                        <node id="ModuleInfo">
                            <attribute id="Author" type="LSString" value="%s"/>
                            <attribute id="CharacterCreationLevelName" type="FixedString" value=""/>
                            <attribute id="Description" type="LSString" value=""/>
                            <attribute id="FileSize" type="uint64" value="0"/>
                            <attribute id="Folder" type="LSString" value="%s"/>
                            <attribute id="LobbyLevelName" type="FixedString" value=""/>
                            <attribute id="MD5" type="LSString" value=""/>
                            <attribute id="MenuLevelName" type="FixedString" value=""/>
                            <attribute id="Name" type="LSString" value="%s"/>
                            <attribute id="NumPlayers" type="uint8" value="4"/>
                            <attribute id="PhotoBooth" type="FixedString" value=""/>
                            <attribute id="PublishHandle" type="uint64" value="0"/>
                            <attribute id="StartupLevelName" type="FixedString" value=""/>
                            <attribute id="UUID" type="FixedString" value="%s"/>
                            <attribute id="Version64" type="int64" value="%d"/>
                            <children>
                                <node id="PublishVersion">
                                    <attribute id="Version64" type="int64" value="%d"/>
                                </node>
                                <node id="Scripts"/>
                            </children>
                        </node>
                    </children>
                </node>
            </region>
        </save>]], author, name, name, uuid, version64, version64)

                        Ext.IO.SaveFile('LightyLights/Poses/!1a_Generated/'.. name .. '/Mods/' .. name .. '/meta.lsx', xml)

                        local ExportPoseList = {}

                        ExportPoseList[stripCatName] = _GLL.SavedPoses[catName]

                        for _, poseName in pairs(_GLL.SavedPoses[catName]) do
                            if poseName ~= '' then
                                local Pose = Ext.IO.LoadFile('LightyLights/Poses/'.. stripCatName .. '/' .. poseName .. '.json')
                                if Pose then
                                    Ext.IO.SaveFile('LightyLights/Poses/!1a_Generated/' .. name ..
                                        '/Mods/' .. name .. '/' .. poseName .. '.json', Pose)
                                end
                            end
                        end

                        Ext.IO.SaveFile('LightyLights/Poses/!1a_Generated/' .. name ..
                            '/Mods/' .. name .. '/_POSE_LIST.json', Ext.Json.Stringify(ExportPoseList))
                        ExportPoseList = {}
                    end
                })

        local collapseGuide = w:AddCollapsingHeader('How to use')
        collapseGuide.DefaultOpen = true
        local txt = collapseGuide:AddText([[Enter author name.
Enter pose pak name (.pak name, pose pack name is category name).
Do not use spaces, special characters, only letters and _.
Enter version with dots, i.e., 2.3.6.0 or 6.6.6.6.
Export.
In windows press Win + R.
In the opened lil window paste this path.]])

        local inputGuide = collapseGuide:AddInputText('copy me')
        inputGuide.Text = [[%LocalAppData%\Larian Studios\Baldur's Gate 3\Script Extender\LightyLights\Poses\!1a_Generated\]]

        local txt = collapseGuide:AddText([[Find your saved pose pack.
Pak it with LSLib or Multitool. How to pak:]])

        local inputGuide2 = collapseGuide:AddInputText('copy me##2')
        inputGuide2.Text = [[https://bg3.wiki/wiki/Modding:Packaging_mods]]

        local txt = collapseGuide:AddText([[
For example you have !1a_Generated/DaniSexGoddes/Mods/DaniSexGoddes/meta.lsx,
in LSLib choose first DaniSexGoddes folder or
in Multitool drag and drop first DaniSexGoddes folder as well.
Share the pak if LSLib or archive if Multitool.
Paks have to be placed below Lighty Lights.

You can't have your local and shared poses at the same time.
Pose manager prevents duplicated poses.
To test your pak, you need to comment out or temporary remove
your poses in _POSE_LIST.json in \LightyLights\Poses\)]])
        end
    )

        UI:Config(E.btnExp[catName], {
            OnClick = function(e)
                UI:Confirm(E.btnExp[catName], IDCat[catName][xd])
            end
        })




    E.catTree[catName] = E.savedPoseParent:AddTree(catName)
        UI:Config(E.catTree[catName], { SameLine = true })



    table.insert(SaveCategories, catName)
    E.comboCats.Options = SaveCategories
    return true
end



local function localPosePath(catName, poseName)
    local folder = catName:gsub(' | Local$', ''):gsub(' | Shared$', '')
    return string.format('LightyLights/Poses/%s/%s.json', folder, poseName)
end


--- TBD: Localized buttons
function CreatePoseButton(catName, poseName)
    if E.btnPose[poseName] then return false end
    if not E.catTree and not E.catTree[catName] then return fasle end


    IDPoses[catName] = IDPoses[catName] or {}
    IDPoses[catName][poseName] = IDPoses[catName][poseName] or {}

    E.btnX2[poseName] = E.catTree[catName]:AddButton('x')
    E.btnX2[poseName].IDContext = Ext.Math.Random(1,10000)
    local xd = Ext.Math.Random(1,10000)
    IDPoses[catName][poseName][xd] = UI:CreateConfirmButton(
        E.catTree[catName],
        E.btnX2[poseName],
        'x',
        function()
            DeleteCategoryOrPose('Pose', catName, poseName)

            E.btnPose[poseName]:Destroy()
            E.btnX2[poseName]:Destroy()
            E.btnUpd[poseName]:Destroy()
            if E.btnMask and E.btnMask[poseName] then
                E.btnMask[poseName]:Destroy()
                E.btnMask[poseName] = nil
            end
            E.btnUpd[poseName]  = nil
            E.btnPose[poseName] = nil
            E.btnX2[poseName] = nil
            IDPoses[catName][poseName] = nil
        end
    )

        UI:Config(E.btnX2[poseName], {
            OnClick = function(e)
                UI:Confirm(E.btnX2[poseName], IDPoses[catName][poseName][xd])
            end
        })


    E.btnUpd[poseName] = E.catTree[catName]:AddButton('o')
    E.btnUpd[poseName].SameLine = true
    local xd = Ext.Math.Random(1,10000)
    IDPoses[catName][poseName][xd] = UI:CreateConfirmButton(
        E.catTree[catName],
        E.btnUpd[poseName],
        'o',
        function()
            TableBoneValues()
            Ext.IO.SaveFile(localPosePath(catName, poseName),
                Ext.Json.Stringify(StripDefaultBoneValues(getSelectedDummyOwnerUuid())))
        end
    )

        UI:Config(E.btnUpd[poseName], {
            SameLine = true,
            OnClick = function(e)
                UI:Confirm(E.btnUpd[poseName], IDPoses[catName][poseName][xd])
            end
        })


    E.btnMask = E.btnMask or {}
    E.btnMask[poseName] = E.catTree[catName]:AddButton('m')
        UI:Config(E.btnMask[poseName], {
            SameLine = true,
            OnClick = function(e)
                ApplyPoseMask(poseName, catName)
            end
        })



    _GLL.currentPose = nil

    E.btnPose[poseName] = E.catTree[catName]:AddButton(poseName)
        UI:Config(E.btnPose[poseName], {
            SameLine = true,
            Size = {-1, 39},
            OnClick = function(e)
                if not _GLL.States.inPhotoMode then return end

                ResetAllBones()

                local PoseFile
                if _GLL.ModPosePaths[poseName] then
                    PoseFile = Ext.IO.LoadFile(_GLL.ModPosePaths[poseName], 'data')
                else
                    PoseFile = Ext.IO.LoadFile(localPosePath(catName, poseName))
                        or Ext.IO.LoadFile('LightyLights/Poses/' .. poseName .. '.json')
                end
                if not PoseFile then return DPrint('Pose file not found: ' .. poseName) end
                local SavedPose = Ext.Json.Parse(PoseFile)
                _GLL.PoseValues[getSelectedDummyOwnerUuid()] = LoadPoseTable(SavedPose)

                _GLL.currentPose = poseName

                OnTicks(10, function() UpdateJoints(BoneGizmo.dummy) end)
                SetVarValuesToSliders()
                SetValuesToVars()
            end
        })
    return true
end



function ApplyPoseMask(poseName, catName)
    if not _GLL.States.inPhotoMode then return end

    local PoseFile
    if _GLL.ModPosePaths and _GLL.ModPosePaths[poseName] then
        PoseFile = Ext.IO.LoadFile(_GLL.ModPosePaths[poseName], 'data')
    else
        PoseFile = Ext.IO.LoadFile(localPosePath(catName, poseName))
               or Ext.IO.LoadFile('LightyLights/Poses/' .. poseName .. '.json')
    end

    if not PoseFile then return DPrint('Pose not found: ' .. poseName) end

    local MaskPose   = Ext.Json.Parse(PoseFile)
    local uuid       = getSelectedDummyOwnerUuid()

    _GLL.PoseValues[uuid] = _GLL.PoseValues[uuid] or {}

    for varName, Mask in pairs(MaskPose) do
        local HV = Mask.HumanValue
        if HV then
            local isDefault
            if varName:find('_Scale') then
                isDefault = (HV[1] == 1 and HV[2] == 1 and HV[3] == 1)
            else
                isDefault = (HV[1] == 0 and HV[2] == 0 and HV[3] == 0)
            end

            if not isDefault then
                Utils:EnsureTable(_GLL.PoseValues, uuid, varName)
                if varName:find('_Rot') then
                    local q = EulerToQuat(HV)
                    _GLL.PoseValues[uuid][varName]['Quats']      = q
                    _GLL.PoseValues[uuid][varName]['HumanValue'] = {HV[1], HV[2], HV[3]}
                    SetValueToGenomeVariable(getSelectedDummy(), varName, q)
                else
                    _GLL.PoseValues[uuid][varName]['HumanValue'] = {HV[1], HV[2], HV[3]}
                    SetValueToGenomeVariable(getSelectedDummy(), varName, {HV[1], HV[2], HV[3]})
                end
            end
        end
    end

    OnTicks(3, function() UpdateJoints(BoneGizmo.dummy) end)
    SetVarValuesToSliders()
end



function FilterPoses(searchText)
    searchText = searchText:lower()

    for catName, _ in pairs(E.catTree) do
        local categoryMatch = catName:lower():find(searchText, 1, true) ~= nil
        local hasFilteredPose = false

        if IDPoses[catName] then
            for poseName, _ in pairs(IDPoses[catName]) do
                local poseMatch = poseName:lower():find(searchText, 1, true) ~= nil

                if E.btnPose[poseName] and E.btnX2[poseName] then
                    if searchText == '' or poseMatch then
                        E.btnPose[poseName].Visible = true
                        E.btnX2[poseName].Visible = true
                        E.btnUpd[poseName].Visible = true
                        if E.btnMask and E.btnMask[poseName] then E.btnMask[poseName].Visible = true end
                        hasFilteredPose = true
                    else
                        E.btnPose[poseName].Visible = false
                        E.btnX2[poseName].Visible = false
                        E.btnUpd[poseName].Visible = false
                        if E.btnMask and E.btnMask[poseName] then E.btnMask[poseName].Visible = false end
                    end
                end
            end
        end

        if E.catTree[catName] and type(E.catTree[catName]) == 'userdata' and E.btnX[catName] then
            if searchText == '' or hasFilteredPose then
                E.catTree[catName].Visible = true
                E.btnX[catName].Visible = true
                E.btnExp[catName].Visible = true
            else
                E.catTree[catName].Visible = false
                E.btnX[catName].Visible = false
                E.btnExp[catName].Visible = false
            end
        end
    end
end



IKChains = {
    {label = 'Arm R',            bones = {'Shoulder_R', 'Elbow_R'}},
    {label = 'Arm L',            bones = {'Shoulder_L', 'Elbow_L'}},
    {label = 'Leg R',            bones = {'Hip_R',      'Knee_R' }},
    {label = 'Leg L',            bones = {'Hip_L',      'Knee_L' }},

    {label = 'Thumb L',          bones = {'ThumbFinger1_L',  'ThumbFinger2_L',  'ThumbFinger3_L' }},
    {label = 'Thumb L Reduced',  bones = {'ThumbFinger1_L',  'ThumbFinger2_L'}},
    {label = 'Index L',          bones = {'IndexFinger1_L',  'IndexFinger2_L',  'IndexFinger3_L' }},
    {label = 'Middle L',         bones = {'MiddleFinger1_L', 'MiddleFinger2_L', 'MiddleFinger3_L'}},
    {label = 'Ring L',           bones = {'RingFinger1_L',   'RingFinger2_L',   'RingFinger3_L'  }},
    {label = 'Pinky L',          bones = {'PinkyFinger1_L',  'PinkyFinger2_L',  'PinkyFinger3_L' }},

    {label = 'Thumb R',          bones = {'ThumbFinger1_R',  'ThumbFinger2_R',  'ThumbFinger3_R' }},
    {label = 'Thumb R Reduced',  bones = {'ThumbFinger1_R',  'ThumbFinger2_R'}},
    {label = 'Index R',          bones = {'IndexFinger1_R',  'IndexFinger2_R',  'IndexFinger3_R' }},
    {label = 'Middle R',         bones = {'MiddleFinger1_R', 'MiddleFinger2_R', 'MiddleFinger3_R'}},
    {label = 'Ring R',           bones = {'RingFinger1_R',   'RingFinger2_R',   'RingFinger3_R'  }},
    {label = 'Pinky R',          bones = {'PinkyFinger1_R',  'PinkyFinger2_R',  'PinkyFinger3_R' }},

    {label = 'All Fingers L',    multiBones = {'Thumb L', 'Index L', 'Middle L', 'Ring L', 'Pinky L'}},
    {label = 'All Fingers R',    multiBones = {'Thumb R', 'Index R', 'Middle R', 'Ring R', 'Pinky R'}},
}



local function resolveMultiChains(multiBones)
    local result = {}
    for _, targetLabel in ipairs(multiBones) do
        for _, chain in ipairs(IKChains) do
            if chain.label == targetLabel then
                table.insert(result, chain.bones)
                break
            end
        end
    end
    return result
end



local IKFalloff = 0.4
local IKFalloffFingers = 1

function ApplyProportionalIK(chain, axisDelta, axisIndex)
    local n = #chain
    local characterUuid = getSelectedDummyOwnerUuid()

    for i = n, 1, -1 do
        local bone = chain[i]
        local falloff = bone:find('Finger') and IKFalloffFingers or IKFalloff

        local influence = falloff ^ (n - i) --- Thx Mr.Clanker, I'm still too uneducated Gladge
        local varName = bone .. '_Rot'

        Utils:EnsureTable(_GLL.PoseValues, characterUuid, varName)

        local CurrentValue = _GLL.PoseValues[characterUuid][varName]
        local Value = (CurrentValue and CurrentValue.HumanValue) and
                    {CurrentValue.HumanValue[1], CurrentValue.HumanValue[2], CurrentValue.HumanValue[3]} or {0, 0, 0}

        CaptureOldValue(characterUuid, varName)

        Value[axisIndex] = Value[axisIndex] + axisDelta * influence
        SetValueToVarAndTableIt(varName, Value)

        if _GLL.States.bzSymmetry then
            SetSymmetry(characterUuid, varName, axisIndex, Value[axisIndex])
        end
    end
    SetVarValuesToSliders()
    OnTicks(3, function() UpdateJoints(BoneGizmo.dummy) end)
end



local function createIKSliders(parent, axisIndex, axisLabel, Value, fn)
    local slider = parent:AddSlider('', 0, MIN_ROT, MAX_ROT, 1)
    UI:Config(slider, {
        OnChange = function(e)
            if not _GLL.States.inPhotoMode then slider.Value = {0, 0, 0, 0} return end
            local newVal = e.Value[1]
            local delta  = newVal - Value[axisIndex]
            Value[axisIndex] = newVal
            fn(delta, axisIndex)

            Utils:AntiSpam(400, function()
                HistorySnapshotIK()
            end)
        end
    })
    createStepButtons(parent, slider, function(direction)
        Value[axisIndex] = Value[axisIndex] + PRECISE_ROT * direction
        slider.Value = {Value[axisIndex], 0, 0, 0}
        fn(direction + PRECISE_ROT, axisIndex)
    end)
    createResetButton(parent, slider, function()
        local delta = -Value[axisIndex]
        Value[axisIndex] = 0
        slider.Value = {0, 0, 0, 0}
        fn(delta, axisIndex)
    end)

    parent:AddText(axisLabel).SameLine = true
end



local function CreateIKSliders(parent, chain, axisIndex, axisLabel, Value)
    createIKSliders(parent, axisIndex, axisLabel, Value, function(delta, axis)
        ApplyProportionalIK(chain, delta, axis)
    end)
end



local function CreateIKSlidersMulti(parent, chains, axisIndex, axisLabel, Value)
    createIKSliders(parent, axisIndex, axisLabel, Value, function(delta, axis)
        for _, chain in ipairs(chains) do
            ApplyProportionalIK(chain, delta, axis)
        end
        -- local thumbValue = {Value[3] * 1, Value[2], Value[3]}
        -- SetValueToVarAndTableIt('ThumbFinger1_R_Rot', thumbValue)
    end)
end



function CreateIKControls(parent, IKChain)
    local label = parent:AddTree(IKChain.label)
    local Value = {0, 0, 0}

    if IKChain.multiBones then
        local chains = resolveMultiChains(IKChain.multiBones)
        CreateIKSlidersMulti(label, chains, 1, 'RX', Value)
        CreateIKSlidersMulti(label, chains, 2, 'RY', Value)
        CreateIKSlidersMulti(label, chains, 3, 'RZ', Value)
    else
        CreateIKSliders(label, IKChain.bones, 1, 'RX', Value)
        CreateIKSliders(label, IKChain.bones, 2, 'RY', Value)
        CreateIKSliders(label, IKChain.bones, 3, 'RZ', Value)
    end
end



local AttachedEntities = {}
local AttachState = {}
local AttachOriginalTransform = {}


function AttachObjectToHand(hand, uuid, character)
    AttachedEntities[character] = AttachedEntities[character] or {}

    local s, err = pcall(function()
        AttachedEntities[character][hand] = Ext.Entity.Get(uuid)
    end)

    if err then DPrint('No UUID or UUID is invalid') end

    if s then
        local eq = character.ClientEquipmentVisuals.Equipment
        if eq.MeleeMainHand and eq.MeleeMainHand.SubVisuals[1] then
            local DummyTransform
            if hand == 'Main' then
                DummyTransform = eq.MeleeMainHand.SubVisuals[1].Visual.Visual.WorldTransform
            elseif hand == 'Off' then
                DummyTransform = eq.MeleeOffHand.SubVisuals[1].Visual.Visual.WorldTransform
            end
            AttachedEntities[character][hand].Visual.Visual:SetWorldRotate(DummyTransform.RotationQuat)
            AttachedEntities[character][hand].Visual.Visual:SetWorldTranslate(DummyTransform.Translate)
        end
    end
end



function ScaleAttachment(hand, value)
        local character = getSelectedDummy()
        local entity = AttachedEntities[character] and AttachedEntities[character][hand]
        if entity and entity.Visual then
            entity.Visual.Visual:SetWorldScale({value, value, value})
        end
    end



function tickAttach(e, hand)
    local character = getSelectedDummy()
    local uuid = (hand == 'Main') and _GLL.selectedObjectMainUuid or _GLL.selectedObjectOffUuid
    local key  = 'LL_Attachies_' .. hand .. '_' .. tostring(character)
    local entity = Ext.Entity.Get(uuid)

    if e.Checked and Entity:hasVisual(entity) then
        if not _GLL.States.inPhotoMode then e.Checked = false return end

        local WT = entity.Visual.Visual.WorldTransform
        AttachOriginalTransform[uuid] = {
            Rotate    = {WT.RotationQuat[1], WT.RotationQuat[2], WT.RotationQuat[3], WT.RotationQuat[4]},
            Translate = {WT.Translate[1],    WT.Translate[2],    WT.Translate[3]},
            Scale     = {WT.Scale[1],        WT.Scale[2],        WT.Scale[3]},
        }

        Utils:SubUnsubToTick(1, key, function()
            if _GLL.States.inPhotoMode then
                AttachObjectToHand(hand, uuid, character)
            else
                Utils:SubUnsubToTick(0, key, _)
                if getSelectedDummy() == character then
                    e.Checked = false
                end
            end
        end)
    else
        Utils:SubUnsubToTick(0, key, _)

        local Orig = AttachOriginalTransform[uuid]
        if Orig then
            entity.Visual.Visual:SetWorldRotate(Orig.Rotate)
            entity.Visual.Visual:SetWorldTranslate(Orig.Translate)
            entity.Visual.Visual:SetWorldScale(Orig.Scale)
        end
    end
    SaveAttachState(character)
end



function DetachAllAttachies()
    for _, hand in ipairs({'Main', 'Off'}) do
        local e = hand == 'Main' and E.checkAttachies or E.checkAttachiesOff
        if e.Checked then
            e.Checked = false
            local character = getSelectedDummy()
            local uuid = hand == 'Main' and _GLL.selectedObjectMainUuid or _GLL.selectedObjectOffUuid
            local key  = 'LL_Attachies_' .. hand .. '_' .. tostring(character)

            Utils:SubUnsubToTick(0, key, _)

            local Orig = uuid and AttachOriginalTransform[uuid]
            if Orig then
                local entity = Ext.Entity.Get(uuid)
                entity.Visual.Visual:SetWorldRotate(Orig.Rotate)
                entity.Visual.Visual:SetWorldTranslate(Orig.Translate)
                entity.Visual.Visual:SetWorldScale(Orig.Scale)
                AttachOriginalTransform[uuid] = nil
            end
        end
    end

    AttachedEntities        = {}
    AttachOriginalTransform = {}
end



function SaveAttachState(character)
    if not _GLL.States.inPhotoMode then return end
    local uuid = getDummyOwnerUuid(character)
    AttachState[uuid] = {
        mainChecked = E.checkAttachies.Checked,
        mainUuid    = E.inputAttachItem.Text,
        mainScale   = E.slAttachScale.Value[1],
        offChecked  = E.checkAttachiesOff.Checked,
        offUuid     = E.inputAttachItemOff.Text,
        offScale    = E.slAttachScaleOff.Value[1],
    }
end



function LoadAttachState(character)
    local uuid = getDummyOwnerUuid(character)
    local xd = AttachState[uuid]

    if xd then
        E.checkAttachies.Checked     = xd.mainChecked
        E.inputAttachItem.Text       = xd.mainUuid
        E.slAttachScale.Value        = {xd.mainScale, 0, 0, 0}

        E.checkAttachiesOff.Checked  = xd.offChecked
        E.inputAttachItemOff.Text    = xd.offUuid
        E.slAttachScaleOff.Value     = {xd.offScale, 0, 0, 0}
    else
        E.checkAttachies.Checked     = false
        E.inputAttachItem.Text       = ''
        E.slAttachScale.Value        = {1, 0, 0, 0}

        E.checkAttachiesOff.Checked  = false
        E.inputAttachItemOff.Text    = ''
        E.slAttachScaleOff.Value     = {1, 0, 0, 0}
    end
end



local selectedItem

function SelectItemAsAttachable(hand)
    DDebug('SelectItemAsAttachable()')
    local selectedItem = Utils:GetMouseoverObject()
    if not selectedItem then return end

    if selectedItem.Scenery then
        DDebug('Item is Scenery, skip')
        return
    end

    local name = selectedItem.DisplayName and selectedItem.DisplayName.Name:Get() or 'Unknown'

    if hand == 'Main' then
        _GLL.selectedObjectMainUuid = selectedItem.Uuid.EntityUuid
        E.inputAttachItem.Text = name
    else
        _GLL.selectedObjectOffUuid = selectedItem.Uuid.EntityUuid
        E.inputAttachItemOff.Text = name
    end

    return selectedItem.Uuid.EntityUuid, name
end



--- MCM yoink
_GLL.ModPosePaths = _GLL.ModPosePaths or {}

function getJsons()
    for _, modUUID in pairs(Ext.Mod.GetLoadOrder()) do
        local mod = Ext.Mod.GetMod(modUUID)
        local modDir = mod.Info.Directory
        local configPath = string.format("Mods/%s/_POSE_LIST.json", modDir)
        local InputFile = Ext.IO.LoadFile(configPath, 'data')

        if InputFile then
            local config = Ext.Json.Parse(InputFile)
            if config then
                for catName, poseNames in pairs(config) do

                    local sharedCatName = catName .. ' | Shared'
                    _GLL.SavedPoses = _GLL.SavedPoses or {}
                    _GLL.SavedPoses[sharedCatName] = _GLL.SavedPoses[sharedCatName] or {}

                    for _, poseName in pairs(poseNames) do
                        if not table.find(_GLL.SavedPoses[sharedCatName], poseName) then
                            table.insert(_GLL.SavedPoses[sharedCatName], poseName)
                            _GLL.ModPosePaths[poseName] = string.format("Mods/%s/%s.json", modDir, poseName)
                        end
                    end
                end
            end
        end
    end
end
getJsons()



function FilterBones(searchText)
    searchText = searchText:lower():gsub('_', ' ')

    for boneGroupName, BoneCategories in pairs(AllBones) do
        local groupHasMatch = false
        local groupMatch = searchText == '' or boneGroupName:lower():gsub('_', ' '):find(searchText, 1, true) ~= nil

        for boneCategory, Bones in pairs(BoneCategories) do
            local catKey = boneGroupName .. '_' .. boneCategory
            local catMatch = groupMatch or boneCategory:lower():gsub('_', ' '):find(searchText, 1, true) ~= nil
            local catHasMatch = false

            for _, boneName in pairs(Bones) do
                if E.collapseBone[boneName] then
                    local boneMatch = catMatch or boneName:lower():gsub('_', ' '):find(searchText, 1, true) ~= nil

                    E.collapseBone[boneName].Visible = boneMatch

                    if boneMatch then
                        catHasMatch = true
                    end
                end
            end

            if E.treeCategory[catKey] then
                E.treeCategory[catKey].Visible = catHasMatch
            end

            if catHasMatch then
                groupHasMatch = true
            end
        end

        if E.collapseGroup[boneGroupName] then
            E.collapseGroup[boneGroupName].Visible = groupHasMatch
        end
    end
end




BZ = {}

function BZ.QuickSave()
    if not _GLL.States.inPhotoMode then return end
    if not _GLL.PoseValues[getSelectedDummyOwnerUuid()] then return end

    local poseName = _GLL.DummyNames[selectedCharacter]
    local catName = 'QuickSave | Local'

    if not E.catTree[catName] then
        local catName = 'QuickSave | Local'
        CreateCategoryTree(catName)
        E.comboCats.SelectedIndex = (table.find(SaveCategories, catName) or 1) - 1
        E.inputCatName.Text = ''

        _GLL.SavedPoses[catName] = _GLL.SavedPoses[catName] or {}

        local ToSave = {}
        for k, v in pairs(_GLL.SavedPoses) do
            if not k:find('| Shared') then
                ToSave[k:gsub(' | Local$', '')] = v
            end
        end
        Ext.IO.SaveFile('LightyLights/Poses/_POSE_LIST.json', Ext.Json.Stringify(ToSave))
    end

    local poseDoesntExist = CreatePoseButton(catName, poseName)

    if poseDoesntExist then
        TableBoneValues()
        Ext.IO.SaveFile('LightyLights/Poses/' .. catName:gsub(' | Local$', '') .. '/' .. poseName .. '.json',
            Ext.Json.Stringify(StripDefaultBoneValues(getSelectedDummyOwnerUuid())))

        _GLL.SavedPoses[catName] = _GLL.SavedPoses[catName] or {}

        if not table.find(_GLL.SavedPoses[catName], poseName) then
            table.insert(_GLL.SavedPoses[catName], poseName)
        else
            return DPrint('Pose already added')
        end

        local ToSave = {}
        for k, v in pairs(_GLL.SavedPoses) do
            if not k:find('| Shared') then
                ToSave[k:gsub(' | Local$', '')] = v
            end
        end
        Ext.IO.SaveFile('LightyLights/Poses/_POSE_LIST.json', Ext.Json.Stringify(ToSave))
    else
        TableBoneValues()
        Ext.IO.SaveFile(localPosePath(catName, poseName),
            Ext.Json.Stringify(StripDefaultBoneValues(getSelectedDummyOwnerUuid())))
    end
end


function BZ.QuickLoad()
    if not _GLL.States.inPhotoMode then return end

    local poseName = _GLL.DummyNames[selectedCharacter]
    local catName = 'QuickSave'

    ResetAllBones()

    local PoseFile
    if _GLL.ModPosePaths[poseName] then
        PoseFile = Ext.IO.LoadFile(_GLL.ModPosePaths[poseName], 'data')
    else
        PoseFile = Ext.IO.LoadFile(localPosePath(catName, poseName))
            or Ext.IO.LoadFile('LightyLights/Poses/' .. poseName .. '.json')
    end
    if not PoseFile then return DPrint('Pose file not found: ' .. poseName) end
    local SavedPose = Ext.Json.Parse(PoseFile)
    _GLL.PoseValues[getSelectedDummyOwnerUuid()] = LoadPoseTable(SavedPose)

    _GLL.currentPose = poseName

    SetVarValuesToSliders()
    SetValuesToVars()
end





--- I'm still to uneducated, for now I'll let it slop
local BZ_HISTORY_MAX = 100

_GLL.BZHistory      = _GLL.BZHistory      or {}
_GLL.BZHistoryIndex = _GLL.BZHistoryIndex or {}
_GLL.BZOldValues    = _GLL.BZOldValues    or {}



function CaptureOldValue(uuid, varName)
    _GLL.BZOldValues[uuid] = _GLL.BZOldValues[uuid] or {}
    if _GLL.BZOldValues[uuid][varName] then return end


    local cur = _GLL.PoseValues[uuid] and _GLL.PoseValues[uuid][varName]
    if cur and cur.HumanValue then
        _GLL.BZOldValues[uuid][varName] = {cur.HumanValue[1], cur.HumanValue[2], cur.HumanValue[3]}
    else
        local default = varName:find('_Scale') and {1,1,1} or {0,0,0}
        _GLL.BZOldValues[uuid][varName] = default
    end
    -- DDump(_GLL.BZOldValues[uuid][varName])
end



function HistorySnapshot(uuid, varNames)
    if not uuid or not varNames then return end

    if type(varNames) == 'string' then
        varNames = {varNames}
    end

    local oldValues = _GLL.BZOldValues[uuid]
    if not oldValues then return end

    local diffs = {}

    for _, varName in ipairs(varNames) do
        local old = oldValues[varName]
        if old then
            local cur = _GLL.PoseValues[uuid] and _GLL.PoseValues[uuid][varName]
            if cur and cur.HumanValue then
                local new = {cur.HumanValue[1], cur.HumanValue[2], cur.HumanValue[3]}

                if old[1] ~= new[1] or old[2] ~= new[2] or old[3] ~= new[3] then
                    table.insert(diffs, {varName = varName, old = old, new = new})
                end
            end

            oldValues[varName] = nil
        end
    end

    if #diffs == 0 then return end

    _GLL.BZHistory[uuid]      = _GLL.BZHistory[uuid]      or {}
    _GLL.BZHistoryIndex[uuid] = _GLL.BZHistoryIndex[uuid] or 0

    local history = _GLL.BZHistory[uuid]
    local index   = _GLL.BZHistoryIndex[uuid]

    while #history > index do
        table.remove(history)
    end

    if #history >= BZ_HISTORY_MAX then
        table.remove(history, 1)
        index = index - 1
    end

    local entry = (#diffs == 1) and diffs[1] or diffs

    table.insert(history, entry)
    _GLL.BZHistoryIndex[uuid] = #history
end



function HistorySnapshotIK()
    local uuid = getSelectedDummyOwnerUuid()
    if not uuid then return end

    local oldValues = _GLL.BZOldValues[uuid]
    if not oldValues then return end

    _GLL.BZHistory[uuid]      = _GLL.BZHistory[uuid]      or {}
    _GLL.BZHistoryIndex[uuid] = _GLL.BZHistoryIndex[uuid] or 0

    local history = _GLL.BZHistory[uuid]
    local index   = _GLL.BZHistoryIndex[uuid]

    local diffs = {}
    for varName, old in pairs(oldValues) do
        local cur = _GLL.PoseValues[uuid] and _GLL.PoseValues[uuid][varName]
        if cur and cur.HumanValue then
            local new = {cur.HumanValue[1], cur.HumanValue[2], cur.HumanValue[3]}
            if old[1] ~= new[1] or old[2] ~= new[2] or old[3] ~= new[3] then
                table.insert(diffs, {varName = varName, old = old, new = new})
            end
        end
    end

    if #diffs == 0 then return end

    while #history > index do table.remove(history) end
    if #history >= BZ_HISTORY_MAX then
        table.remove(history, 1)
        index = index - 1
    end

    table.insert(history, diffs)
    _GLL.BZHistoryIndex[uuid] = #history

    _GLL.BZOldValues[uuid] = {}
end



local function ApplyDiff(uuid, entry, direction)
    local diffs = entry.varName and {entry} or entry

    for _, diff in ipairs(diffs) do
        local value = direction == 'undo' and diff.old or diff.new
        SetValueToVarAndTableIt(diff.varName, value)
    end

    SetVarValuesToSliders()
    SetValuesToVars()
    OnTicks(5, function() UpdateJoints(BoneGizmo.dummy) end)
end



function HistoryUndo()
    if not _GLL.States.inPhotoMode then return end
    if Utils.antiSpam then DPrint([[CAN'T DO, Wating for snapshot]]) return end

    local uuid = getSelectedDummyOwnerUuid()
    if not uuid then return end

    _GLL.BZHistory[uuid]      = _GLL.BZHistory[uuid]      or {}
    _GLL.BZHistoryIndex[uuid] = _GLL.BZHistoryIndex[uuid] or 0

    local index = _GLL.BZHistoryIndex[uuid]
    if index < 1 then DPrint('Nothing to undo') return end

    ApplyDiff(uuid, _GLL.BZHistory[uuid][index], 'undo')
    _GLL.BZHistoryIndex[uuid] = index - 1
    DPrint('Undo (' .. _GLL.BZHistoryIndex[uuid] .. '/' .. #_GLL.BZHistory[uuid] .. ')')
end



function HistoryRedo()
    if not _GLL.States.inPhotoMode then return end
    if Utils.antiSpam then DPrint([[CAN'T DO, Wating for snapshot]]) return end

    local uuid = getSelectedDummyOwnerUuid()
    if not uuid then return end

    _GLL.BZHistory[uuid]      = _GLL.BZHistory[uuid]      or {}
    _GLL.BZHistoryIndex[uuid] = _GLL.BZHistoryIndex[uuid] or 0

    local history = _GLL.BZHistory[uuid]
    local index   = _GLL.BZHistoryIndex[uuid]

    if index >= #history then DPrint('Nothing to redo') return end

    _GLL.BZHistoryIndex[uuid] = index + 1
    ApplyDiff(uuid, history[_GLL.BZHistoryIndex[uuid]], 'redo')
    DPrint('Redo (' .. _GLL.BZHistoryIndex[uuid] .. '/' .. #history .. ')')
end


