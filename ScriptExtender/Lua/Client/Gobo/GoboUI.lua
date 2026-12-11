function GetSelectedGoboEntity()
    if not _GLL.selectedUuid then return end
    local goboUuid = _GLL.GoboByLight[_GLL.selectedUuid]
    return goboUuid and Ext.Entity.Get(goboUuid)
end



function HideGobo()
    local entity = GetSelectedGoboEntity()
    if entity and entity.Visual then
        local defaultScale = 0.07
        local scaleX = entity.Visual.Visual.WorldTransform.Scale[1]
        local newScaleX = scaleX == 0 and defaultScale or 0
        entity.Visual.Visual:SetWorldScale({newScaleX, newScaleX, newScaleX})
    end
end



local function GetCreateGoboData()
    return {
        goboGuid = _GLL.selectedGobo,
        distance = E.goboDistanceSlider.Value[1],
        rotation = _GLL.GoboRotDragValues[_GLL.selectedUuid],
    }
end



local function OnGoboCreated(Response)
    if not Response then return end
    _GLL.GoboByLight[_GLL.selectedUuid] = Response
    _GLL.selectedGoboUuid = Response
end


function Gobo2Tab(p)
    local GoboNames = {}


    p:AddSeparatorText('adawd')

    for uuid, name in pairs(GoboUuidNameMap) do
        table.insert(GoboNames, name)
    end
    table.sort(GoboNames)



    for uuid, name in pairs(GoboUuidNameMap) do
        if name == GoboNames[1] then
            _GLL.selectedGobo = uuid
        end
    end



    E.comboIHateCombos2 = p:AddCombo('')
        UI:Config(E.comboIHateCombos2, {
            Options       = _GLL.LightsNames,
            SelectedIndex = _GLL.syncedSelectedIndex,
            OnChange      = function(e)
                if not _GLL.selectedUuid then return end

                _GLL.syncedSelectedIndex = E.comboIHateCombos2.SelectedIndex
                E.comboIHateCombos.SelectedIndex = _GLL.syncedSelectedIndex
                SelectLight()
            end
        })



    E.txtCreateLight2 = p:AddText('Created lights')
        UI:Config(E.txtCreateLight2, { SameLine = true })



    local function ReCreateGobo()
        for guid, name in pairs(GoboUuidNameMap) do
            if name == E.goboList.Options[E.goboList.SelectedIndex + 1] then
                _GLL.selectedGobo = guid
            end
        end

        _GLL.GoboByLight[_GLL.selectedUuid] = nil
        Ch.DeleteGobo:SendToServer({})

        Helpers.Timer:OnTicks(3, function()
            Ch.CreateGobo:RequestToServer(GetCreateGoboData(), OnGoboCreated)
        end)
    end



    E.goboList = p:AddCombo('')
        UI:Config(E.goboList, {
            HeightLargest = true,
            Options      = GoboNames,
            SelectedIndex = 0,
            OnChange     = function(e)
                if not _GLL.selectedUuid then return end
                ReCreateGobo()
            end,
            OnRightClick = function(e)
                if not _GLL.selectedUuid then return end
                ReCreateGobo()
            end
        })



    E.goboPrev = p:AddButton('<')
        UI:Config(E.goboPrev, {
            SameLine  = true,
            OnClick   = function(e)
                if not _GLL.selectedUuid then return end
                UI:PrevOption(E.goboList)
                ReCreateGobo()
            end
        })



    E.goboNext = p:AddButton('>')
        UI:Config(E.goboNext, {
            SameLine  = true,
            OnClick   = function(e)
                if not _GLL.selectedUuid then return end
                UI:NextOption(E.goboList)
                ReCreateGobo()
            end
        })



    textMask = p:AddText('Masks')
        UI:Config(textMask, { SameLine = true })



    E.goboDistanceSlider = p:AddSlider('Distance', 0.1, 0.1, 10, 1)
        UI:Config(E.goboDistanceSlider, {
            OnChange  = function(e)
                if not _GLL.selectedUuid then return end
                _GLL.GoboDistValues[_GLL.selectedUuid] = e.Value[1]
                local Data = {
                    step   = 1,
                    offset = e.Value[1],
                }
                Ch.GoboTranslate:SendToServer(Data)
            end
        })



    local function SetGoboRotation(index, axis, value)
        if not _GLL.selectedUuid then return end
        _GLL.GoboRotDragValues[_GLL.selectedUuid] = _GLL.GoboRotDragValues[_GLL.selectedUuid] or {0, 0, 0}
        _GLL.GoboRotDragValues[_GLL.selectedUuid][index] = value
        RotateEntity(GetSelectedGoboEntity(), axis, value, 1, 'Gobo')
    end



    E.goboRotPitchSlider = p:AddDrag('Pitch', 0.1, 0, 360)
        UI:Config(E.goboRotPitchSlider, {
            WrapAround   = true,
            Value        = {0, 0, 0, 0},
            OnChange     = function(e)
                SetGoboRotation(1, 'x', e.Value[1])
            end,
            OnRightClick = function(e)
                E.goboRotPitchSlider.Value = {0, 0, 0, 0}
                SetGoboRotation(1, 'x', 0)
            end,
            Tooltip      = [[    Right click resets to 0    ]]
        })



    E.goboRotYawSlider = p:AddDrag('Yaw', 0.1, 0, 360)
        UI:Config(E.goboRotYawSlider, {
            WrapAround   = true,
            Value        = {0, 0, 0, 0},
            OnChange     = function(e)
                SetGoboRotation(2, 'y', e.Value[1])
            end,
            OnRightClick = function(e)
                E.goboRotYawSlider.Value = {0, 0, 0, 0}
                SetGoboRotation(2, 'y', 0)
            end,
            Tooltip      = [[    Right click resets to 0    ]]
        })



    E.goboRotRollSlider = p:AddDrag('Roll', 0.1, 0, 360)
        UI:Config(E.goboRotRollSlider, {
            WrapAround   = true,
            Value        = {0, 0, 0, 0},
            OnChange     = function(e)
                SetGoboRotation(3, 'z', e.Value[1])
            end,
            OnRightClick = function(e)
                E.goboRotRollSlider.Value = {0, 0, 0, 0}
                SetGoboRotation(3, 'z', 0)
            end,
            Tooltip      = [[    Right click resets to 0    ]]
        })



    E.btnResetGoboRot = p:AddButton('Reset rotation')
        UI:Config(E.btnResetGoboRot, {
            OnClick   = function()
                if not _GLL.selectedUuid then return end
                _GLL.GoboRotDragValues[_GLL.selectedUuid] = {0, 0, 0}
                E.goboRotPitchSlider.Value = {0, 0, 0, 0}
                E.goboRotYawSlider.Value   = {0, 0, 0, 0}
                E.goboRotRollSlider.Value  = {0, 0, 0, 0}
                RotateEntity(GetSelectedGoboEntity(), nil, nil, nil, 'Gobo')
            end
        })


    E.createGoboButton = p:AddButton('Create gobo')
        UI:Config(E.createGoboButton, {
            OnClick   = function()
                if not _GLL.selectedUuid then return end
                Ch.CreateGobo:RequestToServer(GetCreateGoboData(), OnGoboCreated)
            end
        })



    E.deleteGoboButton = p:AddButton('Delete')
        UI:Config(E.deleteGoboButton, {
            SameLine  = true,
            OnClick   = function()
                if _GLL.selectedUuid then _GLL.GoboByLight[_GLL.selectedUuid] = nil end
                Ch.DeleteGobo:SendToServer('Single')
            end
        })



    E.deleteGoboButtonAll = p:AddButton('Delete all')
        UI:Config(E.deleteGoboButtonAll, {
            SameLine  = true,
            OnClick   = function()
                _GLL.GoboByLight = {}
                Ch.DeleteGobo:SendToServer('All')
            end
        })



    E.btnHideGobo = p:AddButton('Hide')
        UI:Config(E.btnHideGobo, {
            SameLine  = false,
            OnClick   = function()
                HideGobo()
            end
        })
end