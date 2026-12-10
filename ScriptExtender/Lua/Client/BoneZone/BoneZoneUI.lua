function BoneZoneAgree(p)
    if not Settings.readTheRules then
        DPrint([[User haven't agreed]])

        local txtRule = p:AddText([[
By using this mod to create and share poses, I agree that my all created
and shared poses must be licensed under CC BY-SA 4.0 and cannot be restricted
from modification by others.]])

        local checkRule = p:AddButton('I agree')
        UI:Config(checkRule, {
            OnClick = function(e)
                Settings.readTheRules = true
                Settings:Save()

                Imgui.ClearChildren(p)

                if Settings.showFloats then
                    AddTabMenuItem(E.menuBoneZone, 'Boner', E.tabItemBZ)
                    AddTabMenuItem(E.menuBoneZone, 'Pose manager', E.tabItemBZSaved)
                    AddTabMenuItem(E.menuBoneZone, 'Attachies', E.tabItemBZAtt)

                elseif Settings.showDualPane then
                    E['itemUser agreement']:Destroy()
                    AddTreeItem(E.grpJank, 'Boner', E.tabItemBZ)
                    AddTreeItem(E.grpJank, 'Pose manager', E.tabItemBZSaved)
                    AddTreeItem(E.grpJank, 'Attachies', E.tabItemBZAtt)
                else
                    E.tabItemBZ.Visible = true
                    E.tabItemBZSaved.Visible = true
                    E.tabItemBZAtt.Visible = true
                end

            end
        })
    end
end



function BoneZoneTab(p)

    function CreateSelectedBonesPopup(boneName)
        local boneName = boneName or 'None'
        wSelectedBone =  Ext.IMGUI.NewWindow('Selected bone')
        wSelectedBone.Visible = false
        ApplyStyle(wSelectedBone, StyleSettings.selectedStyle)
        local p = wSelectedBone
        local ViewportSize = Ext.IMGUI.GetViewportSize()
        p:SetPos({ViewportSize[1] / 2, ViewportSize[2] / 2 - 500})
        p.NoDecoration = true

        E.txtSelectedBone = p:AddText(boneName)
        wSelectedBone.AlwaysAutoResize = true


        E.checkSwitchMode2 = p:AddCheckbox('Bone Gizmo mode')
            UI:Config(E.checkSwitchMode2, {
                Checked = _GLL.States.boneMode,
                OnChange = function(e)
                    if e.Checked then
                        _GLL.gizmo:SetActive(false)
                        _GLL.boneGizmo:SetActive(true)
                    else
                        _GLL.boneGizmo:SetActive(false)
                        _GLL.gizmo:SetActive(true)
                    end
                    _GLL.States.boneMode = e.Checked
                end
            })



        E.checkSymm2 = p:AddCheckbox('Symmetry|Alt+F')
            UI:Config(E.checkSymm2, {
                SameLine = false,
                OnChange = function(e)
                    _GLL.States.bzSymmetry = e.Checked
                    E.checkSymm2.Checked = e.Checked
                    E.checkSymm.Checked = e.Checked
                end
            })

    end
    CreateSelectedBonesPopup()



    local txtBone = p:AddSeparatorText('Boning tab')
    _GLL.States.bonesUnlocked = false

    E.collapseBZGuide = p:AddCollapsingHeader('Bone Zone Info [must read]')
    E.collapseBZGuide.DefaultOpen = Settings.openByDefaultBZInfo

    E.txtBZGuide = E.collapseBZGuide:AddText([[
x - delete (double-click)
o - overwrite saved pose (double-click)
m - apply pose as mask (overlay onto current pose)
e - export category as mod (double-click)

Deleted poses are not fully removed automatically.
Please delete them manually from:
AppData\Local\Larian Studios\Baldur's Gate 3\Script Extender\LightyLights\Poses\

If you plan to export poses, please be respectful to others and
help keep the experience good for everyone, I recommend to follow
Larian's animation naming convention (partially).

For singular character: HUM_F_BendOver_Left
Where HUM - race, F - body type, BendOver - action, Left - direction of the actions (optional)

For multiple characters pose: HUM_F_BendOver_A, HUM_F_BendOver_B
Where A, B, C, D, etc. represent each character.

For individual body parts: HUM_F_Mask_Hand_Fist
Where Mask - keyword for mask, Hand - body part, Fist - action

You can find all races and body types on the BG3 Community Wiki:
]])
    local link = E.collapseBZGuide:AddInputText('copy me')
    link.Text = 'https://wiki.bg3.community/en/Information/races'
    E.collapseBZGuide:AddDummy(1,20)



    function UpdateBZDummyCombo(e)
        selectedCharacter = E.cmbBoneDummies.SelectedIndex + 1
        DPrint('UpdateBZDummyCombo, character: %s', selectedCharacter)
        SetVarValuesToSliders()
        E.comboDummies.SelectedIndex = e.SelectedIndex
        LoadAttachState(getSelectedDummy())
    end



    E.cmbBoneDummies = p:AddCombo('Dummies')
        UI:Config(E.cmbBoneDummies, {
            SelectedIndex = E.comboDummies.SelectedIndex or 0,
            Options = {'Not in Photo Mode'},
            HeightLargest = true,
            SameLine = false,
            OnChange = function(e)
                if not _GLL.States.inPhotoMode then return end
                UpdateDummyCombo(e)
            end
        })
    selectedCharacter = E.cmbBoneDummies.SelectedIndex + 1



    E.collapsePhys = p:AddCollapsingHeader('Disable physics')

    E.collapsePhys:AddText('You need to disable before entering photo mode')


    E.checkAutoTail = E.collapsePhys:AddCheckbox('Tail')
    E.checkAutoTail.Checked = Settings.autoDisablePhys or false

    E.checkAutoHair  = E.collapsePhys:AddCheckbox('Hair')
    -- E.checkAutoHair.SameLine = true
    E.checkAutoHair.Disabled = true

    E.checkAutoTent  = E.collapsePhys:AddCheckbox('Tentacles')
    -- E.checkAutoTent.SameLine = true

    E.checkAutoWings = E.collapsePhys:AddCheckbox('Wings')

    E.checkAutoDick  = E.collapsePhys:AddCheckbox('Dick')
    -- E.checkAutoDick.SameLine = true




    p:AddDummy(0, 20)
    p:AddSeparatorText('Info')

    p:AddText([[    If you want to make a pose from scratch,
    you should start from this T-Pose IMP_Rig_TPose.]])

    p:AddDummy(1,10)
    p:AddText([[    You can change gradient color in the settings.]])


    p:AddDummy(0, 20)
    p:AddSeparatorText('Garbo 2')



    E.btnTposeQSAT = p:AddButton('TPOSE [You need QSAT for this to work]')
            UI:Config(E.btnTposeQSAT, {
                SameLine = false,
                OnClick = function(e)
                    if not Mods.QSAT then E.btnTposeQSAT.Label = 'You need QSAT mod for this to work' return end
                    local dummy = getSelectedDummy()
                    local id = Mods.QSAT._GLL.OriginNames[Mods.QSAT.E.comboCharacters.SelectedIndex + 1]

                    for _, AnimationSet in pairs(Mods.QSAT.BaseBodyAnimationSets) do
                        Mods.QSAT.SkizzingSataning(
                            AnimationSet,
                            Mods.QSAT._GLL.CharacterBodyMapKeyMap[id],
                            'db3f767f-c553-e9b2-3a2a-08037bd484a1',
                            ''
                        )
                    end

                    if _GLL.States.inPhotoMode then
                        dummy.DummyAnimationState.State.PhotoModeState = 'AnimationPlaying'
                        dummy.DummyAnimationState.State.Pose = Mods.QSAT._GLL.CharacterBodyMapKeyMap[id]
                        dummy:MarkChanged('DummyAnimationState')
                    end
                end
            })



    E.btnResetBpnes = p:AddButton('Reset all')
    local resetId = UI:CreateConfirmButton(p, E.btnResetBpnes, 'Reset all', function()
        ResetAllBones()
        SetVarValuesToSliders()
        OnTicks(3, function() UpdateJoints(BoneGizmo.dummy) end)
    end)
        UI:Config(E.btnResetBpnes, {
            OnClick = function()
                if not _GLL.States.inPhotoMode then return end
                UI:Confirm(E.btnResetBpnes, resetId, 60)
            end
        })



    E.btnUndo = p:AddButton('Undo|Shift+Z')
        UI:Config(E.btnUndo, {
            SameLine = false,
            OnClick = function()
                HistoryUndo()
            end
        })



    E.btnRedo = p:AddButton('Redo|Shift+X')
        UI:Config(E.btnRedo, {
            SameLine = true,
            OnClick = function()
                HistoryRedo()
            end
        })



    E.btnQuickSave = p:AddButton('QuickSave|Shift+S')
        UI:Config(E.btnQuickSave, {
            OnClick = function()
                BZ.QuickSave()
            end
        })


    p:AddDummy(0, 20)
    p:AddSeparatorText('Bone gizmo')

    local collapse = p:AddCollapsingHeader('How to use')
    local xdddddd = collapse:AddText([[
0. Requires latest Mazzle's Manipulator (GizmoLib)
1. Select a hotkey for Select bone in MCM (I have LMB).
1.5 Since GizmoLib/Realm Builder also use LMB, I rebound them to Alt + LMB
2. Enable bone gizmo.
3. Hover over needed joint.
4. Press your hotkey to select the bone.
5. Rotate and move the gizmo.

A small popup appears when you enable bone gizmo.
It has Bone gizmo mode checkbox to switch between moving characters
and controlling bones. You can't have both at the same time.

Supported body types: all the main races and brainers
Attachments are not suppported due to.

There's IK and stuff, I believe in you guys, you got it! Good luck!]])


    E.checkBoneGizmo = p:AddCheckbox('Enable bone gizmo')
        UI:Config(E.checkBoneGizmo, {
            SameLine = false,
            OnChange = function(e)
                if not _GLL.States.inPhotoMode or not _GLL.boneGizmo then e.Checked = false return end

                if Mods.GizmoLib and not _GLL.gizmo then
                    UI:TempText(nil, [[GIZMO NOT FOUND. TRY PLACING GIZMO LIB WAY ABOVE
LIGHTY LIGHTS IF YOU HAVEN'T YET]], 500, {1, 0.1, 0.1, 1}, true, 'Error')
                    DError([[GIZMO NOT FOUND. TRY PLACING GIZMO LIB WAY ABOVE LIGHTY LIGHTS IF YOU HAVEN'T YET]])
                    e.Checked = false
                    return
                end

                _GLL.States.boneMode = true
                wSelectedBone.Visible = e.Checked

                if e.Checked then
                    JointLoopOnce(getSelectedDummy())
                    _GLL.gizmo:SetActive(false)
                    _GLL.boneGizmo:SetActive(true)
                    _GLL.boneGizmo:SetSpace('Local')
                    _GLL.boneGizmo:SetMode('Rotate')
                    _GLL.States.gizmoMode = 'Rotate'
                else
                    DeleteJoint()
                    _GLL.gizmo:SetActive(true)
                    _GLL.boneGizmo:SetActive(false)
                end

                E.checkSwitchMode2.Checked = e.Checked
            end
        })


    p:AddSeparator('')

    -- E.btnStuckJoints = p:AddButton('Delete stuck joints')
    -- E.btnStuckJoints.OnClick = function() Ch.DeleteJoints:SendToServer('all') end


    E.btnDeleteStuckJoints = p:AddButton('Delete stuck joints')
    local resetId = UI:CreateConfirmButton(p, E.btnDeleteStuckJoints, 'Delete stuck joints', function()
        Ch.DeleteJoints:SendToServer('all')
    end)
        UI:Config(E.btnDeleteStuckJoints, {
            OnClick = function()
                if not _GLL.States.inPhotoMode then return end
                UI:Confirm(E.btnDeleteStuckJoints, resetId, 60)
            end
        })


    p:AddSeparator('')


    _GLL.States.boneIKEnabled = true

    E.checkBoneIK = p:AddCheckbox('IK for Wrists and Ankles [recommended to keep it on]')
        E.checkBoneIK.Checked = true
            UI:Config(E.checkBoneIK, {
                SameLine = false,
                OnChange = function(e)
                    _GLL.States.bzLockWrist     = e.Checked
                    _GLL.States.bzLockAnkle     = e.Checked
                    _GLL.States.bzLockRoot      = e.Checked
                    _GLL.States.bzLockRoot      = e.Checked
                    _GLL.States.bzRootMoveLegs  = e.Checked
                    _GLL.States.boneIKEnabled   = e.Checked

                    E.checkLockWrist.Checked    = e.Checked
                    E.checkLockRoot.Checked     = e.Checked
                    E.checkLockAnkle.Checked    = e.Checked
                    E.checkLockRoot.Checked     = e.Checked
                    E.checkRootMoveLegs.Checked = e.Checked
                end
            })

    p:AddSeparator('')


    E.checkFingerHandles = p:AddCheckbox([[Finger "IK" controls]])
        UI:Config(E.checkFingerHandles, {
            SameLine = false,
            OnChange = function(e)
                _GLL.States.fingerHandles = e.Checked
                if E.checkBoneGizmo.Checked then
                    DeleteJoint()
                    JointLoopOnce(getSelectedDummy())
                end
            end,
        })

    p:AddText([[Y (green) controls bending, X (red) (sometimes Z (blue) controls side rotation)]])

    p:AddSeparator('')

    _GLL.States.bzLockWrist = true

    E.checkLockWrist = p:AddCheckbox('Lock hands')
        UI:Config(E.checkLockWrist, {
            Checked = _GLL.States.bzLockWrist,
            OnChange = function(e) _GLL.States.bzLockWrist = e.Checked end,
        })



    _GLL.States.bzLockAnkle = true

    E.checkLockAnkle = p:AddCheckbox('Lock feet')
        UI:Config(E.checkLockAnkle, {
            SameLine = true,
            Checked = _GLL.States.bzLockAnkle,
            OnChange = function(e) _GLL.States.bzLockAnkle = e.Checked end,
        })


    p:AddText([[Unlocked means that if you rotate for example shoulder/hip upwards,
hand/foot will rotate with the whole arm. If it's locked, hand/foot will stay at its position]])



    p:AddSeparator('')


    _GLL.States.bzLockRoot = true

    E.checkLockRoot = p:AddCheckbox('Lock root')
        UI:Config(E.checkLockRoot, {
            Checked = _GLL.States.bzLockRoot,
            OnChange = function(e) _GLL.States.bzLockRoot = e.Checked end,
        })


    p:AddText([[Locked root means that root_m bone will rotate on its own,
and won't rotate whole character]])

    p:AddSeparator('')


    _GLL.States.bzRootMoveLegs = true


    E.checkRootMoveLegs = p:AddCheckbox('Lock legs')
        UI:Config(E.checkRootMoveLegs, {
            Checked = _GLL.States.bzRootMoveLegs,
            OnChange = function(e) _GLL.States.bzRootMoveLegs = e.Checked end,
        })


    p:AddText([[Locked legs means that when you move root_m,
legs will bend and stick to the "ground"]])


    p:AddSeparator('')


    local btnOrigin = p:AddButton('Select Fake dummy root')
    btnOrigin.OnClick = function() SelectOriginJoint() end

    p:AddText([[Fake dummy root is like that circle in the blender rig.
Used for moving and rotating characters within the pose]])



    p:AddSeparator('')


    _GLL.States.boneIKRotationEnabled = true


    -- E.checkBoneIKRotation = p:AddCheckbox('IK rotation')
    -- E.checkBoneIKRotation.Checked = true
    -- UI:Config(E.checkBoneIKRotation, {
    --     SameLine = false,
    --     OnChange = function(e)
    --         _GLL.States.boneIKRotationEnabled = e.Checked
    --     end
    -- })


    E.slJointScale = p:AddSlider('Joint scale', Settings.jointScale, 0.01, 0.4)
        UI:Config(E.slJointScale, {
            Value = {Settings.jointScale, 0,0,0},
            OnChange = function(e)
                Settings.jointScale = e.Value[1]
                Settings:Save()
            end
        })



    E.slHandleUP = p:AddDrag([[Finger IK joints distance above hands]], 0.1, 0.01, 1)
        UI:Config(E.slHandleUP, {
            -- Value = {Settings.jointScale, 0,0,0},
            OnChange = function(e)
                FINGER_HANDLE_UP = e.Value[1]
                -- Settings:Save()
            end
        })


     E.slHandleStep = p:AddDrag([[Finger IK joints distance between joints]], 0.1, 0.01, 1)
        UI:Config(E.slHandleStep, {
            -- Value = {Settings.jointScale, 0,0,0},
            OnChange = function(e)
                FINGER_HANDLE_STEP = e.Value[1]
                -- Settings:Save()
            end
        })


     E.slBackOffst = p:AddDrag([[Finger IK joints positions along arm]], 0.1, -1, 1)
        UI:Config(E.slBackOffst, {
            -- Value = {Settings.jointScale, 0,0,0},
            OnChange = function(e)
                BACK_OFFSET = e.Value[1]
                -- Settings:Save()
            end
        })


    p:AddSeparator('')


    _GLL.States.bzPerformance = true

    E.checkPerfor = p:AddCheckbox('Performance mode')
        UI:Config(E.checkPerfor, {
            Checked = _GLL.States.bzPerformance,
            OnChange = function(e) _GLL.States.bzPerformance = e.Checked end,
        })

    p:AddSeparator('')



    _GLL.States.bzHideJoints = true

    E.checkHideJoints = p:AddCheckbox('Hide joints while draging')
        UI:Config(E.checkHideJoints, {
            Checked = _GLL.States.bzHideJoints,
            OnChange = function(e) _GLL.States.bzHideJoints = e.Checked end,
        })

    p:AddSeparator('')


    _GLL.States.bzSymmetry = false

    E.checkSymm = p:AddCheckbox('Symmetry|Alt+F')
        UI:Config(E.checkSymm, {
            SameLine = false,
            OnChange = function(e)
                _GLL.States.bzSymmetry = e.Checked
                E.checkSymm2.Checked = e.Checked
            end
        })



    bns = p:AddGroup('Bones')


    E.inputSearchBones = bns:AddInputText('')
        UI:Config(E.inputSearchBones, {
            Hint = 'head m for bone or arms for whole tree',
            OnChange = function(e)
                FilterBones(E.inputSearchBones.Text)
            end
        })

    E.btnClearSearchBones = bns:AddButton('Clear')
    E.btnClearSearchBones.SameLine = true
    E.btnClearSearchBones.OnClick = function() E.inputSearchBones.Text = ''; FilterBones(E.inputSearchBones.Text) end





    E.btnPose       = {}
    E.btnX2         = {}
    E.btnUpd        = {}
    E.btnMask       = {}
    E.btnExp        = {}
    E.slBZ          = {}
    E.collapseGroup = {}
    E.treeCategory  = {}
    E.collapseBone  = {}
    E.btnSelectBone = {}
    E.treeTrans     = {}
    E.treeRot       = {}
    E.treeScale     = {}
    E.btnX          = {}
    E.catTree       = {}



    if Settings.bzScaleEnabled then --- Disabled due to Larian being Larian
        AxesNames.Scale = {'SX','SY','SZ'}
    else
        AxesNames.Scale = nil
    end
    SaveCategories = {}


    ActiveGradient = Style.Gradients[Settings.defaultGradient] or Style.Gradients[7]

    --- MAIN BONES TREES INITIALIZATION
    --- MAIN BONES TREES INITIALIZATION
    --- MAIN BONES TREES INITIALIZATION

    CreateContolsForEachBoneGroupAndColorize()

    local additionalGroup = bns:AddCollapsingHeader('Additional')

    local collapseIK = additionalGroup:AddTree('BonesBodyKindaIK')

    for _, chainDef in ipairs(IKChains) do
        CreateIKControls(collapseIK, chainDef)
    end
    collapseIK:AddSeparator()



    ---TBD: Temporal garbo
    local treeLockedRootM = additionalGroup:AddTree('Root_M_Locked')

    local txt = treeLockedRootM:AddText('THIS IS GARBO, BE CAREFUL')

    local treeLRMRot = treeLockedRootM:AddTree('Rotation')
    treeLRMRot.DefaultOpen = true
    treeLRMRot.IDContext   = Ext.Math.Random(1, 10000000)


    local function negativeTbl(tbl)
        return Vector.Mul(tbl, {-1, -1, -1, 0})
    end



    E.slLockedRootM = treeLRMRot:AddDrag('RootM', 0, MAX_ROT, MIN_ROT, 1)
        UI:Config(E.slLockedRootM, {
            Components = 3,
            OnChange = function(e)
                SetValueToVarAndTableIt('Root_M_Rot', e.Value)
                SetValueToVarAndTableIt('Spine1_M_Rot', negativeTbl(e.Value))

                SetVarValuesToSliders()

            end
        })



    E.slLockedRootMH = treeLRMRot:AddDrag('RootMHips', 0, MAX_ROT, MIN_ROT, 1)
        UI:Config(E.slLockedRootMH, {
            Components = 3,
            OnChange = function(e)
                SetValueToVarAndTableIt('Root_M_Rot', e.Value)
                SetValueToVarAndTableIt('Spine1_M_Rot', negativeTbl(e.Value))

                local Value = e.Value
                local c = {Value[1], -Value[2], -Value[3]}

                SetValueToVarAndTableIt('Hip_L_Rot', c)

                local Value = e.Value
                local c = {-Value[1], Value[2], -Value[3]}

                SetValueToVarAndTableIt('Hip_R_Rot', c)

                SetVarValuesToSliders()

            end
        })



    E.slLockedRootM = treeLRMRot:AddDrag('RootM', 0, MAX_ROT, MIN_ROT, 1)
        UI:Config(E.slLockedRootM, {
            Components = 3,
            OnChange = function(e)
                SetValueToVarAndTableIt('Root_M_Rot', e.Value)
                SetValueToVarAndTableIt('Spine1_M_Rot', negativeTbl(e.Value))

                SetVarValuesToSliders()

            end
        })



    additionalGroup:AddSeparator()

end





function BoneZoneSaved(p)
    p:AddSeparatorText('Saved poses and stuff')


    E.inputSearch = p:AddInputText('Search')
        UI:Config(E.inputSearch, {
            OnChange = function(e)
                FilterPoses(E.inputSearch.Text)
            end
        })



    E.comboCats = p:AddCombo('Category')
        UI:Config(E.comboCats, {
            Options = SaveCategories,
            SelectedIndex = 0
        })



    E.inputPoseName = p:AddInputText('')



    _GLL.SavedPoses = _GLL.SavedPoses or {}

    E.btnSavePose = p:AddButton('Save pose')
        UI:Config(E.btnSavePose, {
            SameLine = true,
            OnClick = function(e)
                if not _GLL.States.inPhotoMode then return end

                local catName = UI:SelectedOpt(E.comboCats)
                local poseName = E.inputPoseName.Text
                if poseName == '' then return end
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
                    return DPrint('Pose already added')
                end

            end
        })



    E.btnLoadPose = p:AddButton('Load pose')
        UI:Config(E.btnLoadPose, {
            SameLine = true,
            OnClick = function(e)
                local catName = UI:SelectedOpt(E.comboCats)
                local poseName = E.inputPoseName.Text
                local poseDoesntExist = AddPoseToList(catName, poseName)

                if poseDoesntExist then
                    LoadPoseList()
                    CreateCategoryTree(catName)
                    CreatePoseButton(catName, poseName)
                end
            end
        })



    E.inputCatName = p:AddInputText('')



    E.btnAddCat = p:AddButton('Add category')
        UI:Config(E.btnAddCat, {
            SameLine = true,
            OnClick = function(e)
                if E.inputCatName.Text == '' then return end
                local catName = E.inputCatName.Text .. ' | Local'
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
        })



    E.checkPoseUpd = p:AddCheckbox('Blender to Bone Zone')
        UI:Config(E.checkPoseUpd, {
            OnChange = function(e)
                local ticks = 0
                local uuid = getSelectedDummyOwnerUuid()

                if e.Checked then
                    DPrint('Fetching started')
                    Utils:SubUnsubToTick(1, 'POSEFILEFETCH', function()
                        ticks = ticks + 1
                        if ticks % E.slFetchInterval.Value[1] == 1 then
                            DPrint('Fetched')
                            -- local poseName = E.inputPoseName.Text
                            local poseName = 'BBZ'
                            -- ResetAllBones()
                            local File = Ext.IO.LoadFile('LightyLights/Poses/Blender/' .. poseName .. '.json')
                            if File then
                                local SavedPose = Ext.Json.Parse(File)
                                _GLL.PoseValues[uuid] = SavedPose
                                SetValuesToVars()
                            else
                                DPrint('No file')
                            end
                        end
                    end)
                else
                    SetVarValuesToSliders()
                    DPrint('Fetching stopped')
                    Utils:SubUnsubToTick(0, 'POSEFILEFETCH', _)
                end
            end
        })

    E.slFetchInterval = p:AddSliderInt('Update interval', 10, 2, 100, 1)

    E.savedPoseParent = p:AddChildWindow('Saved poses')
    E.savedPoseParent:SetColor('ChildBg', Style.Colors.childBg)

    E.savedPoseParent.Size = {-1, 500}



    function CreateCategoriesAndButtons()
        local CategoryOrder = {}

        for catName, Poses in pairs(_GLL.SavedPoses) do
            table.insert(CategoryOrder, catName)
        end
        table.sort(CategoryOrder)

        for _, catName in pairs(CategoryOrder) do
            CreateCategoryTree(catName)
            for _, poseName in pairs(_GLL.SavedPoses[catName]) do
                CreatePoseButton(catName, poseName)
            end
        end
    end
    CreateCategoriesAndButtons()

    -- Test = {
    --     Categories = {'PETR', 'DANI', 'MooN'},
    --     Poses = {
    --         PETR = {'xd', 'XDDD'},
    --         DANI = {'RAR', 'CATHUG'},
    --         MooN = {'Kiss', ':xd:'}
    --     }
    -- }
end



function BoneZoneAtt(p)
    p:AddSeparatorText('Attachies')

    E.btnGetDaggers = p:AddButton([[Get Daniela's daggers]])
        UI:Config(E.btnGetDaggers, {
            OnClick = function(e)
                Ch.GetDaggers:SendToServer({})
            end
        })



    E.inputAttachItem = p:AddInputText('')
    E.inputAttachItem.SameLine = false



    E.checkAttachies = p:AddCheckbox('')
        UI:Config(E.checkAttachies, {
            SameLine = true,
            OnChange = function(e)
                if not _GLL.States.inPhotoMode then e.Checked = false return end
                tickAttach(e, 'Main')
                SaveAttachState(getSelectedDummy())
            end
        })



    p:AddText('Main hand').SameLine = true



    E.slAttachScale = p:AddDrag('', 1, 0.001, 1000, 1)
        UI:Config(E.slAttachScale, {
            OnChange = function(e)
                if not _GLL.States.inPhotoMode then e.Value = {1,0,0,0} return end
                ScaleAttachment('Main', e.Value[1]/100)
                SaveAttachState(getSelectedDummy())
            end
        })



    p:AddDummy(40,0).SameLine = true
    p:AddText('Main scale').SameLine = true



    E.inputAttachItemOff = p:AddInputText('')
    E.inputAttachItemOff.SameLine = false



    E.checkAttachiesOff = p:AddCheckbox('')
    UI:Config(E.checkAttachiesOff, {
        SameLine = true,
        OnChange = function(e)
            if not _GLL.States.inPhotoMode then e.Checked = false return end
            tickAttach(e, 'Off')
            SaveAttachState(getSelectedDummy())
        end
    })



    p:AddText('Off hand').SameLine = true



    E.slAttachScaleOff = p:AddDrag('', 1, 0.001, 1000, 1)
        UI:Config(E.slAttachScaleOff, {
            OnChange = function(e)
                if not _GLL.States.inPhotoMode then e.Value = {1,0,0,0} return end
                ScaleAttachment('Off', e.Value[1]/100)
                SaveAttachState(getSelectedDummy())
            end
        })

    p:AddDummy(40,0).SameLine = true
    p:AddText('Off scale').SameLine = true

    p:AddText('Dummy_R/L_Hand bones to control item position')

    p:AddSeparatorText('How to use')

    local inputGuide = p:AddInputText('w')
    inputGuide.Multiline = true
    inputGuide.ReadOnly = true
    inputGuide.ItemWidth = 800
    inputGuide.Text = [[1. Verify in MCM what are your keybinds for the attachments.
2. Create/drop your object on the floor.
3. Press "Get Daniela's Daggers", you will receive two invisible weapons.
4. Equip them and unseathe them with U key.
5. Enter photomode, verify in Bone Zone tab
     that you're selecting your character in the dummy dropdown.
6. Hover your cursor over the object and press the keys you set in MCM.
7. The name of the object will appear in the attachies,
     check the corresponding box and it will equip.
8. Use the scale sliders if you wish to.
9. Position with Dummy_R/L_Hand bones.]]

end
