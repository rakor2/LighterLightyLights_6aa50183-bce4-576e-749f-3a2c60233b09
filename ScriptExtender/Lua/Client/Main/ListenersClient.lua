boneZoneInit = false
local HEIGHT_OFFSET  = 2
local MAX_DISTANCE   = 11
POGGERS = false



_GLL.DummyVeryOriginalTransforms = {}



local function PhotoModeExists()
    return Ext.Entity.GetAllEntitiesWithComponent('PhotoModeSession')[1] ~= nil
end



function FindNoesisPhotoMode()
    for i = 1, 50 do
        local Root = Ext.UI.GetRoot():Find("ContentRoot"):Child(i)
        if Root then
            local s, fileName = pcall(function() return Root.FileName end)
            if s and fileName == "Pages/PhotoMode.xaml" then
                return i
            end
        end
    end
end



function FindNoesisChildIndex(page)
    for i = 1, 50 do
        local Root = Ext.UI.GetRoot():Find("ContentRoot"):Child(i)
        if Root then
            local s, fileName = pcall(function() return Root.FileName end)
            if s and fileName == page then
                return i
            end
        end
    end
end



local function AttachWindowToEntity(window, targetTranslate, winSize)
    local pos = Screen.WorldToScreenPoint(targetTranslate)
    if not pos then window.Visible = false return end

    winSize = winSize or {0, 0}
    local center = {winSize[1] * 0.5, winSize[2] * 0.5}
    window:SetPos(Vec2.__sub({pos[1], pos[2]}, center))
end



local function createDummySelectionCheckbox(dummy, dummyId)
    E.checkAddTarget          = E.checkAddTarget or {}
    E.checkAddTarget[dummyId] = E.grpGizmoDummies:AddCheckbox(dummyId)

    UI:Config(E.checkAddTarget[dummyId], {
        SameLine = true,
        OnChange = function(e)
            if dummy.Dummy and dummy.Dummy.Entity and dummy.Dummy.Entity.Uuid then
                local uuid = dummy.Dummy.Entity.Uuid.EntityUuid

                if e.Checked then
                    _GLL.gizmo:AddTarget(dummy.Dummy.Entity)
                else
                    _GLL.gizmo:RemoveTarget(dummy.Dummy.Entity)
                end
            end
        end,
    })
end



local function CreateDummyFloatingWidget(dummy, dummyName)
    local wn = Ext.IMGUI.NewWindow(Ext.Math.Random(1, 100))
    wn.Visible       = false
    wn.NoDecoration  = true
    wn.AlwaysAutoResize = true
    ApplyStyle(wn, StyleSettings.selectedStyle)

    local x, y, z = table.unpack(dummy.DummyOriginalTransform.Transform.Translate)
    AttachWindowToEntity(wn, {x, y + HEIGHT_OFFSET, z})
    wn:AddText(dummyName)

    return wn
end



local function ApplySavedTransform(dummy, dummyId)
    if not (_GLL.SavedTransforms and _GLL.SavedTransforms[dummyId] and E.checkAutoSave.Checked) then return end
    local ST = _GLL.SavedTransforms[dummyId]
    Ext.Types.Unserialize(dummy.Visual.Visual.WorldTransform, ST)
    Ext.Types.Unserialize(dummy.DummyOriginalTransform.Transform, ST)
end



local function GetClientControlIndex()
    local entity = Ext.Entity.GetAllEntitiesWithComponent('ClientControl')[1]
    if entity then
        for id, dummy in pairs(_GLL.DummyNameMap) do
            if entity.Uuid.EntityUuid == dummy.Dummy.Entity.Uuid.EntityUuid then
                return table.find(_GLL.DummyNames, id) - 1
            end
        end
    else
        return 0
    end
end



function InitDummy(dummy)
    if dummy.Dummy and dummy.Dummy.Entity and dummy.Dummy.Entity.Uuid then
        local uuid     = dummy.Dummy.Entity.Uuid.EntityUuid
        -- DPrint(uuid)
        local name     = Dummy:Name(dummy)
        -- DPrint(name)
        local dummyId  = name .. '##' .. uuid
        -- DPrint(dummyId)


        _GLL.DummyVeryOriginalTransforms[uuid] = Ext.Types.Serialize(dummy.Transform.Transform)

        _GLL.DummyNameMap[dummyId] = dummy
        _GLL.DummyNames            = MapToArray(_GLL.DummyNameMap)

        local Options               = _GLL.DummyNames
        local SelectedIndex         =  GetClientControlIndex() or 0
        E.comboDummies.Options      =  Options
        E.cmbBoneDummies.Options    =  Options
        E.comboDummies.SelectedIndex     = SelectedIndex
        E.cmbBoneDummies.SelectedIndex  = SelectedIndex
        selectedCharacter = E.cmbBoneDummies.SelectedIndex + 1
        -- DPrint('InitDummy, character: %s', selectedCharacter)


        if Mods.GizmoLib then
            createDummySelectionCheckbox(dummy, dummyId)
        end

        local window = CreateDummyFloatingWidget(dummy, name)
        PM.DummyWidgets[dummyId] = {Window = window, Size = window.LastSize, Dummy = dummy, Name = name}

        GetGenomeVariablesIndicies(dummy)
        if not boneZoneInit then
            TableBoneValues(dummy)
        end

        ApplySavedTransform(dummy, dummyId)
    end
end



local function UpdateFloatingWidgets()
    if not E.checkDummiesPop.Checked then return end

    for _, key in ipairs(E.comboDummies.Options) do
        local entry = PM.DummyWidgets[key]
        local x, y, z = table.unpack(entry.Dummy.Visual.Visual.WorldTransform.Translate)
        local Target   = {x, y + HEIGHT_OFFSET, z}
        local CamPos   = Camera:GetActiveCamera().Transform.Transform.Translate
        local distance = Ext.Math.Distance(Target, CamPos)

        entry.Window.Visible = distance < MAX_DISTANCE
        AttachWindowToEntity(entry.Window, Target, entry.Size)
    end
end



local function OnPhotoModeTick()
    -- syncDofDistance()
    UpdateFloatingWidgets()
end



-- Ext.Entity.OnCreate('PhotoModeSession', function(e)
--     DPrint('LAKJDWBNAWKLJNd')
--     OnTicks(4, function()
--         Ext.UI.GetRoot():Find("ContentRoot"):Child(25).DataContext.Mode = 'Gameplay'
--         _DS(Ext.UI.GetRoot():Find("ContentRoot"):Child(25).DataContext:GetAllProperties())
--         DDump(Ext.UI.GetRoot():Find("ContentRoot"):Child(25).DataContext.Mode)
--     end)
-- end)




local RacesBodiesSoftBodyMap = {
    ['ELF_F'] = 'b4ca3561-5ba1-ff85-c5b7-5264be36ef5e', -- elf f
    ['ELF_FS'] = 'b7b91cad-ec64-ea16-0d2b-2d2f99ffbfb9', -- elf f

    ['ELF_M'] = 'a973acc9-ee37-2196-2211-7370ee7c251e', -- elf m
    ['ELF_MS'] = '14801e95-c925-7dbc-826b-93405ba6798e', -- elf m

    ['HEL_F'] = 'b4ca3561-5ba1-ff85-c5b7-5264be36ef5e', -- half elf f
    ['HEL_FS'] = 'b7b91cad-ec64-ea16-0d2b-2d2f99ffbfb9', -- half elf f

    ['HEL_M'] = 'a973acc9-ee37-2196-2211-7370ee7c251e', -- half elf m
    ['HEL_MS'] = '14801e95-c925-7dbc-826b-93405ba6798e', -- half elf m

    ['HUM_F'] = 'b4ca3561-5ba1-ff85-c5b7-5264be36ef5e', -- human f
    ['HUM_FS'] = 'b7b91cad-ec64-ea16-0d2b-2d2f99ffbfb9', -- human f

    ['HUM_M'] = 'a973acc9-ee37-2196-2211-7370ee7c251e', -- human m
    ['HUM_MS'] = '14801e95-c925-7dbc-826b-93405ba6798e', -- human m

    ['TIF_F'] = 'b4ca3561-5ba1-ff85-c5b7-5264be36ef5e', -- tif f
    ['TIF_FS'] = 'b7b91cad-ec64-ea16-0d2b-2d2f99ffbfb9', -- tif f

    ['TIF_M'] = 'a973acc9-ee37-2196-2211-7370ee7c251e', -- tif m
    ['TIF_MS'] = '14801e95-c925-7dbc-826b-93405ba6798e', -- tif m

    ['GTY_F'] = '019dba78-00bd-b512-8e6b-ae377cee9237', -- gith f
    ['GTY_M'] = '8662c0ed-2249-0e15-0961-9ce4d6d8da8f', -- gith m

    ['DWR_F'] = '72e92b53-f661-62a0-7fa0-245c1541a898', -- dwarf f
    ['DWR_M'] = '8662c0ed-2249-0e15-0961-9ce4d6d8da8f', -- dwarf m

    ['GNO_F'] = '72e92b53-f661-62a0-7fa0-245c1541a898', -- gnome f
    ['GNO_M'] = '8662c0ed-2249-0e15-0961-9ce4d6d8da8f', -- gnome m

    ['DGB_F'] = '24dd4241-a752-25c1-3532-49d466a3bedb', -- dgb f
    ['DGB_M'] = '310c4176-8fb5-5382-8a70-92935cc82f6f', -- dgb m

    ['HRC_F'] = 'b7b91cad-ec64-ea16-0d2b-2d2f99ffbfb9', -- orc f
    ['HRC_M'] = '14801e95-c925-7dbc-826b-93405ba6798e', -- orc m


    ['MFL_M'] = '7f2c1205-e5ee-83cd-85db-0271da172928', -- mfl
    ['MFLP'] = 'b7724b79-4bba-5aba-1869-ff6e56201594', -- mflp (gty m)

    -- Drow shared with ELF
    -- Duergar shared with DWR
    -- Fem brainer shared with GTY M

    -- ['TIF_F_Tail'] = '71a5a2b9-2d5e-b917-b8e2-037284941e10',


}



local function SkeletonBase(path)
    return path and path:match('([^/]+)_Base')
end



local function Race(base)
    return base and (base:match('^(MFLP)') or base:match('^([^_]+_[^_]+)'))
end


function AssignSoftBody(entity)
    if not HasVisual(entity) then return end

    local visual = entity.Visual.Visual
    local slots = visual.SkeletonSlots
    local attachments = visual.Attachments
    if not slots or not slots[1] or not attachments then return end

    local bodyBase = SkeletonBase(slots[1].Skeleton.SkeletonContent.Name)
    local bodySoftId = RacesBodiesSoftBodyMap[Race(bodyBase)]
    if not bodySoftId then return end

    for k, att in pairs(attachments) do
        local attSlot = att.Visual and att.Visual.SkeletonSlots and att.Visual.SkeletonSlots[1]
        local attSkeleton = attSlot and attSlot.Skeleton.SkeletonContent
        local attBase = attSkeleton and SkeletonBase(attSkeleton.Name)

        local softId = RacesBodiesSoftBodyMap[attBase] or bodySoftId

        if k == 1 or (attBase and attBase == bodyBase) then
            att.Visual.VisualResource.SoftbodyResourceID = softId
        elseif attBase and RacesBodiesSoftBodyMap[attBase] then
            att.Visual.VisualResource.SoftbodyResourceID = RacesBodiesSoftBodyMap[attBase]
        end
    end
end


-- function AssignSoftBody2(entity)
--     -- if HasVisual(entity) then
--         local Names = GetSkeletonNames(entity)
--         entity.Visual.Visual.Attachments[1].Visual.VisualResource.SoftbodyResourceID = RacesBodiesSoftBodyMap[]
--         -- entity.Visual.Visual.Attachments[1].Visual.VisualResource.SoftbodyResourceID = '0c36a889-a3bd-6ebb-1137-e6ebb6acc6f2'
--     -- end

--     for k, v in pairs(entity.Visual.Visual.Attachments) do
--         local Skeleton = v.Visual.SkeletonSlots and v.Visual.SkeletonSlots[1] and v.Visual.SkeletonSlots[1].Skeleton
--         local name = Skeleton.SkeletonContent.Name
--     end
-- end



DefaultSoftBodyUuid = {}

function DoSomePhysiscsBS(assign)
    local Origins = GetOrigins()
    for k, origing in pairs(Origins) do
        if HasVisual(origing) then
            local x = Ext.Types.Serialize(origing.CharacterCreationAppearance.Visuals)

            if assign then
                DefaultSoftBodyUuid[origing.Uuid.EntityUuid] = origing.Visual.Visual.Attachments[1].Visual.VisualResource.SoftbodyResourceID
                AssignSoftBody(origing)
                table.insert(x, 'a8ed2d1f-4719-42fb-bc8a-080e6e58bfc0')
            else
                for i = #x, 1, -1 do
                    if x[i] == 'a8ed2d1f-4719-42fb-bc8a-080e6e58bfc0' then
                        table.remove(x, i)
                    end
                end
                origing.Visual.Visual.Attachments[1].Visual.VisualResource.SoftbodyResourceID = DefaultSoftBodyUuid[origing.Uuid.EntityUuid]
            end

            Ext.Types.Unserialize(origing.CharacterCreationAppearance.Visuals, x)
            -- DDump(v.CharacterCreationAppearance.Visuals)
            -- DDump(DefaultSoftBodyUuid)
        end
    end
end


-- a8ed2d1f-4719-42fb-bc8a-080e6e58bfc0

function OnPhotoModeCreate()
    if gizmoLibError then return end

    DDebug('ENTERED PHOTOMODE')
    PM.DummyWidgets = {}

    DoSomePhysiscsBS(true)
    GetHairSprings()
    if E.checkAutoHair  and E.checkAutoHair.Checked  then DisableHairPhysics()  else EnableHairPhysics()  end
    if E.checkAutoTail  and E.checkAutoTail.Checked  then DisableTailPhysics()  else EnableTailPhysics()  end
    if E.checkAutoTent  and E.checkAutoTent.Checked  then DisableTentPhysics()  else EnableTentPhysics()  end
    if E.checkAutoWings and E.checkAutoWings.Checked then DisableWingsPhysics() else EnableWingsPhysics() end
    -- if E.checkAutoDick  and E.checkAutoDick.Checked  then DisableDickPhysics()  else EnableDickPhysics()  end

    Helpers.Timer:OnTicks(Settings.pmInitDelay[1], function()
        DDebug('PHOTOMODE BS START')

        if not _GLL.npmi then
            _GLL.npmi = FindNoesisPhotoMode()
        end


        if Settings.degenExtendedScriptExtender then
            Anl.Switch()
        end


        _GLL.States.inPhotoMode = true
        _GLL.DummyNameMap       = {}

        local Dummies = Dummy:GetAll()
        for _, dummy in pairs(Dummies) do
            InitDummy(dummy)
        end

        if Mods.GizmoLib then
            E.grpGizmoDummies:AddText(' | Gizmo selections').SameLine = true
        end

        Utils:SubUnsubToTick('sub', 'PhotoMode', OnPhotoModeTick)

        CharacterLightSetupState(Settings.lightSetupState)
        DarkVisionState(E.checkVision.Checked)
        UpdateCharacterInfo(E.comboDummies.SelectedIndex + 1)

        --- BoneZone
        if boneZoneInit then
            for _, dummy in pairs(Dummies) do
                SetValuesToVars(dummy)
            end
        end
        SetVarValuesToSliders()
        boneZoneInit = true


        --- Gizmo
        if Mods.GizmoLib then
            if Settings.autoOpenToolbar and _GLL.gizmo then
                _GLL.gizmo:SetActive(true)
            end
        end

        DDebug('PHOTOMODE BS END')
    end)
end



local function OnPhotoModeDestroy()
    if Settings.degenExtendedScriptExtender then
        OnTicks(6, function()
            Anl.Switch()
        end)
    end
    -- ANL.ApplyLighting()

    if gizmoLibError then return end
    if E.checkAutoTail.Checked then EnableTailPhysics() end

    DoSomePhysiscsBS(false)


    _GLL.States.inPhotoMode = false
    _GLL.DummyNameMap       = nil
    _GLL.DummyNames         = nil

    local NotIn = {'Not in Photo Mode'}
    E.comboDummies.Options    = NotIn
    E.cmbBoneDummies.Options  = NotIn
    E.comboDummies.SelectedIndex = 0
    E.cmbBoneDummies.SelectedIndex = 0

    UpdateCharacterInfo(nil)
    ResetSliderValue()

    E.checkDummiesPop.Checked = false
    for _, entry in pairs(PM.DummyWidgets) do
        entry.Window:Destroy()
    end

    _GLL.BZHistory      = {}
    _GLL.BZHistoryIndex = {}
    _GLL.BZOldValues    = {}

    DetachAllAttachies()
    Utils:SubUnsubToTick(0, 'PhotoMode')

    if Mods.GizmoLib then
        _GLL.GizmoDummySelections = {}
        GL_GLOBALS.TransformEditor.Target = {}

        Imgui.ClearChildren(E.grpGizmoDummies)

        _GLL.gizmo:SetActive(false)
        _GLL.gizmo:Clear()

        DeleteJoint()
        E.checkBoneGizmo.Checked = false
        E.checkSwitchMode2.Checked = false
        wSelectedBone.Visible = false
        _GLL.boneGizmo:SetActive(false)
    end

    E.checkPause.Checked = false
    _GLL.pauseEntity = nil
end



Ext.Entity.OnCreate('PhotoModeSession',  OnPhotoModeCreate)
Ext.Entity.OnDestroy('PhotoModeSession', OnPhotoModeDestroy)



Ext.Events.ResetCompleted:Subscribe(function()
    Helpers.Timer:OnTicks(10, function()
        if PhotoModeExists() then OnPhotoModeCreate() end
    end)
end)



Ext.Entity.OnChange('CCState', function()
    OnTicks(200, function()
        CharacterLightSetupState(Settings.lightSetupState)
    end)
end)



Ext.Entity.OnCreate('ClientControl', function(entity)
    _GLL.lastClientControlUuid = entity and entity and entity.Uuid and entity.Uuid.EntityUuid
    if mw and mw.Open then
        UpdateCurrentStatuses()
    end
end)



Ch.JumpFollow:SetHandler(function()
    OnTicks(100, function()
        CharacterLightSetupState(Settings.lightSetupState)
    end)
end)

