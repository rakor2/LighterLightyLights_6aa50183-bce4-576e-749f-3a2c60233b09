_GLL.CreatedLightsClient = {} --UNUSED

_GLL.LightsUuidNameMap = {}
_GLL.LightsNames = {}
_GLL.LightParametersClient = {}

_GLL.States.allowLightCreation = {}

_GLL.selectedUuid = nil
_GLL.selectedEntity = nil
_GLL.selectedLightEntity = nil

_GLL.syncedSelectedIndex = 0

DEFAULT_MARKER_SCALE = 0.699999988079071
nameIndex = 0



--- TBD: Remove these
-- E = {
--     slIntLightType,
--     pickerLightColor,
--     slLightIntensity,
--     slLightTemp,
--     slLightRadius,
--     slLightOuterAngle,
--     slLightInnerAngle,
--     checkLightFill,
--     checkLightChannel,
--     slLightScattering,
--     slLightEdgeSharp,
-- }

-- ER = {
--     btnLightIntensityReset,
--     btnLightTempReset,
--     btnLightRadiusReset,
--     btnLightOuterReset,
--     btnLightInnerReset,
--     btnLightScatterReset,
--     btnLightSharpReset,
-- }

ER = {}

-- local OPENQUESTIONMARK = false
IMGUI:AntiStupiditySystem()



function LLMCM(mt2)
    LLMCM = mt2

    local WIN_SIZE

    local version = table.concat(Ext.Mod.GetMod(ModuleUUID).Info.ModVersion, ".") .. ''
    local rngMax = #MOTD
    funnyModNameXd = MOTD[Ext.Math.Random(1, rngMax)] .. ' ' .. '[' .. version .. ']'

    mw = Ext.IMGUI.NewWindow(funnyModNameXd)
    mw.Font = 'Font'
    mw.Open = Settings.OPENQUESTIONMARK
    mw.Closeable = true
    ViewportSize = Ext.IMGUI.GetViewportSize()
    mw:SetPos({ViewportSize[1] / 6, ViewportSize[2] / 10})

    local FULLHD_SUB

    if Settings.showDualPane then
        FULLHD_SUB = 50
        WIN_SIZE = {940, 1000}
    else
        FULLHD_SUB = 0
        WIN_SIZE = {760, 1000}
    end

    if ViewportSize[1] <= 1920 and ViewportSize[2] <= 1080 then
        mw:SetSize({WIN_SIZE[1] - 170 - FULLHD_SUB, WIN_SIZE[2] - 200})
        COMBO_WIDTH = 565
    else
        mw:SetSize(WIN_SIZE)
        COMBO_WIDTH = 556
    end

    mw.AlwaysAutoResize = false
    mw.Scaling = 'Scaled'
    mw.Visible = true
    mw.Closeable = true
    mw.OnClose = function()
        mw.Open = false
    end


    local btnOpen = mt2:AddButton(Loca('Open'))
        UI:Config(btnOpen, {
            OnClick   = function()
                mw.Open = not mw.Open
                if Changelog:ShouldShow() then
                    Changelog:CreateWindow('Lighty Lights')
                end
                SelectLightingFromCurrentTrigger()
                SelectAtmosphereFromCurrentTrigger()
            end
        })



    local btnLog = mt2:AddButton(Loca('Show changelog'))
    btnLog.OnClick = function()
        Changelog:CreateWindow('Lighty Lights')
    end



    local styleCombo = mt2:AddCombo(Loca('Style'))
        UI:Config(styleCombo, {
            Options       = StyleNames,
            SelectedIndex = StyleSettings.selectedStyle - 1,
            OnChange      = function(widget)
                StyleSettings.selectedStyle = widget.SelectedIndex + 1
                ApplyStyle(mw, StyleSettings.selectedStyle)

                if Settings.showDualPane then
                    JankUpdateChildWindowColor()
                end

                ResetBoneZoneTab()

                if windowNotification then
                    E.checkSelectedLightNotification.Checked = false
                    windowNotification:Destroy()
                    CreateLightNumberNotification()
                end

                Settings:Save()

                if Mods.Mazzle_Docs and API and API.Rebuild then
                    initMazzleColors()
                    API.Rebuild('LL2', 'Lighty Lights Elucidator')
                end

            end
        })


    if Mods.GizmoLib and Mods.GizmoLib.GL_GLOBALS then
        Utils:StripPrefixes(Mods.LL2, Mods.GizmoLib)
        GL_GLOBALS = Mods.GizmoLib.GL_GLOBALS
    end

    ApplyStyle(mw, StyleSettings.selectedStyle)
    MainWindow(mw)
end





function MainWindow(mw)

    local Groups = {}

    function AddGroup(parent, lavel, tabFn)
        local grpTab = parent:AddGroup(lavel)

        grpTab.Visible = false
        Groups[lavel] = grpTab
        tabFn(grpTab)

        return grpTab
    end


    function HideGroups()
        for _, grp in pairs(Groups) do
            grp.Visible = false
        end
    end


    function AddItemToMenu(menu, label, grpTab)
        E['item' .. label] = menu:AddItem(label)

        E['item' .. label].OnClick = function()
            HideGroups()
            grpTab.Visible = true
            mw:SetScroll({0, 0})
        end

        return E['item' .. label]
    end


    function AddSelectableToPane(leftPane, label, grpTab)
        leftPane:AddDummy(4,0)

        E['item' .. label] = leftPane:AddSelectable(Loca(label))
        E['item' .. label].SameLine = true

        E['item' .. label].OnClick = function()
            E['item' .. label].Selected = false
            HideGroups()
            grpTab.Visible = true
            mw:SetScroll({0, 0})
        end

        return E['item' .. label]
    end



    function MainWindowTabs(mw)
        E.mainTabBar = mw:AddTabBar('LL')


        -- Lights
        E.tabItemLL = E.mainTabBar:AddTabItem('Lighty Lights')
        E.tabItemLL:AddSeparator('')

        E.barMain = E.tabItemLL:AddTabBar('Create')

        E.tabItemMain = E.barMain:AddTabItem(Loca('Lights'))

        --- idk wtf is going on, it's just can keep up with initizlizations or something
        if gizmoLibError then
            local txt = E.tabItemMain:AddText('IF YOU SEE THIS TRY PUTTING LIGHTY LIGHTS MUCH LOWER THAN GIZMOLIB')
            return
        end

        MainTab(E.tabItemMain)

        E.tabItemOP = E.barMain:AddTabItem(Loca('Origin Point'))
        Origin2PointTab(E.tabItemOP)

        E.tabItemGobo = E.barMain:AddTabItem(Loca('Gobo'))
        Gobo2Tab(E.tabItemGobo)

        E.tabItemSaver = E.barMain:AddTabItem(Loca('Saver'))
        Saver2Tab(E.tabItemSaver)


        -- Anl
        E.tabItemAnlM = E.mainTabBar:AddTabItem(Loca('AnL'))
        E.tabItemAnlM:AddSeparator('')

        E.barAnl = E.tabItemAnlM:AddTabBar('AnL2')

        E.tabItemAnl = E.barAnl:AddTabItem(Loca('Basic'))
        Anal3Tab(E.tabItemAnl)

        E.tabItemAnlParams = E.barAnl:AddTabItem(Loca('Advanced'))
        AnalParamsTab(E.tabItemAnlParams)


        -- PM
        E.tabItemPM = E.mainTabBar:AddTabItem(Loca('Photo Mode'))
        E.tabItemPM:AddSeparator('')

        E.barPM = E.tabItemPM:AddTabBar('xd')

        E.tabItemDum = E.barPM:AddTabItem(Loca('Dummies'))
        BetterPMDummy(E.tabItemDum)

        E.tabItemEnb = E.barPM:AddTabItem(Loca('Environment'))
        BetterPMTab(E.tabItemEnb)

        E.tabItemCam = E.barPM:AddTabItem(Loca('Camera'))
        BetterPMCam(E.tabItemCam)


        -- Bone Zone
        E.tabItemBZM = E.mainTabBar:AddTabItem(Loca('Bone Zone'))
        E.tabItemBZM:AddSeparator('')

        E.barBZ = E.tabItemBZM:AddTabBar('awdawdawdawd')

        if not Settings.readTheRules then
            E.tabItemBZA = E.barBZ:AddTabItem(Loca('User agreement'))
            BoneZoneAgree(E.tabItemBZA)
        end

        E.tabItemBZ = E.barBZ:AddTabItem(Loca('Boner'))
        E.tabItemBZ.Visible = Settings.readTheRules
        BoneZoneTab(E.tabItemBZ)

        E.tabItemBZSaved = E.barBZ:AddTabItem(Loca('Pose manager'))
        E.tabItemBZSaved.Visible = Settings.readTheRules
        BoneZoneSaved(E.tabItemBZSaved)

        E.tabItemBZAtt = E.barBZ:AddTabItem(Loca('Attachies'))
        E.tabItemBZAtt.Visible = Settings.readTheRules
        BoneZoneAtt(E.tabItemBZAtt)


        -- Useful
        E.tabItemUse = E.mainTabBar:AddTabItem(Loca('Useful'))
        E.tabItemUse:AddSeparator('')

        E.barUse = E.tabItemUse:AddTabBar('xd3dddddddddddddddddddddd')

        E.tabUtils = E.barUse:AddTabItem(Loca('Useful'))
        Utils2Tab(E.tabUtils)

        E.tabUtilsStatus = E.barUse:AddTabItem(Loca('Status manager'))
        UsefulStatus(E.tabUtilsStatus)

        E.tabUtilsTodo = E.barUse:AddTabItem(Loca('Todo'))
        Todo2App(E.tabUtilsTodo)


        -- Settings
        E.settingsTab = E.mainTabBar:AddTabItem(Loca('Settings'))
        E.settingsTab:AddSeparator('')

        Settings2Tab(E.settingsTab)
    end



    function MainWindowFloats(mw)
        local function AddMenuToMainMenu(label, Groups)
            E['menu' .. label] = E.mainMainMenu:AddMenu(Loca(label))
            for _, grp in ipairs(Groups) do
                AddItemToMenu(E['menu' .. label], grp[1], grp[2])
            end
        end


        E.mainMainMenu = mw:AddMainMenu('awdawd')

        -- Lights
        E.tabItemMain      = AddGroup(mw, 'Lights',       MainTab)
        E.tabItemOP        = AddGroup(mw, 'Origin Point', Origin2PointTab)
        E.tabItemGobo      = AddGroup(mw, 'Gobo',         Gobo2Tab)
        E.tabItemSaver     = AddGroup(mw, 'Saver',        Saver2Tab)


        -- AnL
        E.tabItemAnl       = AddGroup(mw, 'Basic',    Anal3Tab)
        E.tabItemAnlParams = AddGroup(mw, 'Advanced', AnalParamsTab)


        -- Photo Mode
        E.tabItemDum = AddGroup(mw, 'Dummies',     BetterPMDummy)
        E.tabItemEnb = AddGroup(mw, 'Environment', BetterPMTab)
        E.tabItemCam = AddGroup(mw, 'Camera',      BetterPMCam)


        -- Bone Zone
        if not Settings.readTheRules then
            E.tabItemBZA = AddGroup(mw, 'User agreement', BoneZoneAgree)
        end

        E.tabItemBZ      = AddGroup(mw, 'Boner',        BoneZoneTab)
        E.tabItemBZSaved = AddGroup(mw, 'Pose manager', BoneZoneSaved)
        E.tabItemBZAtt   = AddGroup(mw, 'Attachies',    BoneZoneAtt)


        -- Useful
        E.tabUtils       = AddGroup(mw, 'Useful',         Utils2Tab)
        E.tabUtilsStatus = AddGroup(mw, 'Status manager', UsefulStatus)
        E.tabUtilsTodo   = AddGroup(mw, 'Todo',           Todo2App)


        -- Settings
        E.settingsTab = AddGroup(mw, 'Settings', Settings2Tab)



        if gizmoLibError then
            E.tabItemMain.Visible = true
            E.tabItemMain:AddText('IF YOU SEE THIS TRY PUTTING LIGHTY LIGHTS MUCH LOWER THAN GIZMOLIB')
            return
        end


        -- Lights
        AddMenuToMainMenu('Lighty Lights', {
            {'Lights',       E.tabItemMain},
            {'Origin Point', E.tabItemOP},
            {'Gobo',         E.tabItemGobo},
            {'Saver',        E.tabItemSaver}
        })


        -- AnL
        AddMenuToMainMenu('AnL', {
            {'Basic',    E.tabItemAnl},
            {'Advanced', E.tabItemAnlParams}
        })


        -- Photo Mode

        AddMenuToMainMenu('Photo Mode', {
            {'Dummies',     E.tabItemDum},
            {'Environment', E.tabItemEnb},
            {'Camera',      E.tabItemCam}
        })

        -- Bone Zone
        E.menuBoneZone = E.mainMainMenu:AddMenu('Bone Zone')

        if not Settings.readTheRules then
            AddItemToMenu(E.menuBoneZone, 'Bone Zone [User agreement]', E.tabItemBZA)
        else
            AddItemToMenu(E.menuBoneZone, 'Boner', E.tabItemBZ)
            AddItemToMenu(E.menuBoneZone, 'Pose manager', E.tabItemBZSaved)
            AddItemToMenu(E.menuBoneZone, 'Attachies', E.tabItemBZAtt)
        end


        -- Useful
        AddMenuToMainMenu('Useful', {
            {'Useful',         E.tabUtils},
            {'Status manager', E.tabUtilsStatus},
            {'Todo',           E.tabUtilsTodo}
        })


        -- Settings
        local menuSettings = E.mainMainMenu:AddMenu(Loca('Settings'))
        AddItemToMenu(menuSettings, 'Settings', E.settingsTab)


        E.tabItemMain.Visible = true
    end



    function MainWindowDualPane(mw)
        local tbl = mw:AddTable('dual', 2)
        tbl:AddColumn('colxd', 'WidthFixed', 180)
        tbl:AddColumn('colxd2', 'WidthStretch')

        local row = tbl:AddRow()
        local cellLeft = row:AddCell()
        local cellRight = row:AddCell()

        local sub4 = 0.02
        local CWColro = Vector.__add(Style.Colors.windowBg, {sub4, sub4, sub4, 0})


        E.cWLeft = cellLeft:AddChildWindow('colleft')
        E.cWLeft:SetColor('ChildBg', CWColro)

        E.cWRight = cellRight:AddChildWindow('colright')
        E.cWRight:SetColor('ChildBg', CWColro)


        -- Lights
        E.tabItemMain  = AddGroup(E.cWRight, 'Lights',       MainTab)
        E.tabItemOP    = AddGroup(E.cWRight, 'Origin Point', Origin2PointTab)
        E.tabItemGobo  = AddGroup(E.cWRight, 'Gobo',         Gobo2Tab)
        E.tabItemSaver = AddGroup(E.cWRight, 'Saver',        Saver2Tab)


        -- AnL
        E.tabItemAnl       = AddGroup(E.cWRight, 'Basic',    Anal3Tab)
        E.tabItemAnlParams = AddGroup(E.cWRight, 'Advanced', AnalParamsTab)


        -- Photo Mode
        E.tabItemDum = AddGroup(E.cWRight, 'Dummies',     BetterPMDummy)
        E.tabItemEnb = AddGroup(E.cWRight, 'Environment', BetterPMTab)
        E.tabItemCam = AddGroup(E.cWRight, 'Camera',      BetterPMCam)


        -- Bone Zone
        if not Settings.readTheRules then
            E.tabItemBZA = AddGroup(E.cWRight, 'User agreement', BoneZoneAgree)
        end

        E.tabItemBZ      = AddGroup(E.cWRight, 'Boner',        BoneZoneTab)
        E.tabItemBZSaved = AddGroup(E.cWRight, 'Pose manager', BoneZoneSaved)
        E.tabItemBZAtt   = AddGroup(E.cWRight, 'Attachies',    BoneZoneAtt)


        -- Useful
        E.tabUtils       = AddGroup(E.cWRight, 'Useful',         Utils2Tab)
        E.tabUtilsStatus = AddGroup(E.cWRight, 'Status manager', UsefulStatus)
        E.tabUtilsTodo   = AddGroup(E.cWRight, 'Todo',           Todo2App)


        -- Settings
        E.settingsTab = AddGroup(E.cWRight, 'Settings', Settings2Tab)


        if gizmoLibError then
            E.tabItemMain.Visible = true
            E.tabItemMain:AddText('IF YOU SEE THIS TRY PUTTING LIGHTY LIGHTS MUCH LOWER THAN GIZMOLIB')
            return
        end


        -- Lights
        E.cWLeft:AddSeparatorText('Lighty Lights')

        AddSelectableToPane(E.cWLeft, 'Lights',       E.tabItemMain)
        AddSelectableToPane(E.cWLeft, 'Origin Point', E.tabItemOP)
        AddSelectableToPane(E.cWLeft, 'Gobo',         E.tabItemGobo)
        AddSelectableToPane(E.cWLeft, 'Saver',        E.tabItemSaver)


        -- AnL
        E.cWLeft:AddSeparatorText('AnL')

        AddSelectableToPane(E.cWLeft, 'Basic',    E.tabItemAnl)
        AddSelectableToPane(E.cWLeft, 'Advanced', E.tabItemAnlParams)


        -- Photo Mode
        E.cWLeft:AddSeparatorText('Photo Mode')

        AddSelectableToPane(E.cWLeft, 'Dummies',     E.tabItemDum)
        AddSelectableToPane(E.cWLeft, 'Environment', E.tabItemEnb)
        AddSelectableToPane(E.cWLeft, 'Camera',      E.tabItemCam)


        -- Bone Zone
        E.cWLeft:AddSeparatorText('Bone Zone')

        E.grpJank = E.cWLeft:AddGroup('janmk')

        if not Settings.readTheRules then
            AddSelectableToPane(E.grpJank, 'User agreement', E.tabItemBZA)
        else
            AddSelectableToPane(E.grpJank, 'Boner',        E.tabItemBZ)
            AddSelectableToPane(E.grpJank, 'Pose manager', E.tabItemBZSaved)
            AddSelectableToPane(E.grpJank, 'Attachies',    E.tabItemBZAtt)
        end


        -- Useful
        E.cWLeft:AddSeparatorText('Useful')

        AddSelectableToPane(E.cWLeft, 'Useful',         E.tabUtils)
        AddSelectableToPane(E.cWLeft, 'Status manager', E.tabUtilsStatus)
        AddSelectableToPane(E.cWLeft, 'Todo',           E.tabUtilsTodo)


        -- Settings
        E.cWLeft:AddSeparatorText('Settings')

        AddSelectableToPane(E.cWLeft, 'Settings', E.settingsTab)

        E.tabItemMain.Visible = true
    end



    function ButtonSizes()
        for _, element in pairs(ER) do
            element.Size = {180/Style.buttonScale, 39/Style.buttonScale}
        end
    end



    function FunnyStuff()
        local AllWidgets = {}

        for _, widget in pairs(E) do
            table.insert(AllWidgets, widget)
        end

        for _, widget in pairs(ER) do
            table.insert(AllWidgets, widget)
        end

        for _, widget in pairs(AllWidgets) do
            widget.OnHoverEnter = function()
                local elementType = tostring(widget):match('^(%w+)')

                if elementType == 'Button' then
                    Imgui.FadeColor(widget, 'Button', Style.Colors.buttonHovered, Style.Colors.button, Settings.fadeTime)

                elseif elementType == 'Checkbox' then
                    Imgui.FadeColor(widget, 'FrameBg', Style.Colors.frameBgHovered, Style.Colors.frameBg, Settings.fadeTime)

                elseif elementType == 'SliderScalar' or elementType == 'SliderInt' then
                    Imgui.FadeColor(widget, 'FrameBg', Style.Colors.frameBgHovered, Style.Colors.frameBg, Settings.fadeTime)
                    Imgui.FadeColor(widget, 'FrameBgHovered', Style.Colors.frameBgHovered, Style.Colors.frameBgHovered, Settings.fadeTime)

                elseif elementType == 'InputText' then
                    Imgui.FadeColor(widget, 'FrameBg', Style.Colors.frameBgHovered, Style.Colors.frameBg, Settings.fadeTime)

                elseif elementType == 'ColorEdit' then
                    Imgui.FadeColor(widget, 'FrameBg', Style.Colors.frameBgHovered, Style.Colors.frameBg, Settings.fadeTime)

                elseif elementType == 'Combo' then
                    Imgui.FadeColor(widget, 'FrameBg', Style.Colors.frameBgHovered, Style.Colors.frameBg, Settings.fadeTime)

                elseif elementType == 'TabItem' then
                    Imgui.FadeColor(widget, 'TabActive', Style.Colors.tabHovered, Style.Colors.tabActive, Settings.fadeTime)
                    -- Imgui.FadeColor(e, 'TabHovered', Style.Colors.tabHovered, Style.Colors.tab, Settings.fadeTime)
                    Imgui.FadeColor(widget, 'Tab', Style.Colors.tabHovered, Style.Colors.tab, Settings.fadeTime)

                elseif elementType == 'CollapsingHeader' then
                    Imgui.FadeColor(widget, 'Header', Style.Colors.headerHovered, Style.Colors.header, Settings.fadeTime)

                elseif elementType == 'Selectable' then
                    local sub = 0.2
                    Imgui.FadeColor(widget, 'HeaderHovered', Style.Colors.special, Vector.__sub(Style.Colors.special, {sub, sub, sub, 0}), Settings.fadeTime)

                elseif elementType == 'Menu' then
                    local sub = 0.3
                    local sub2 = 0.4
                    Imgui.FadeColor(widget, 'HeaderHovered', Vector.__sub(Style.Colors.special, {sub2, sub2, sub2, 0}), Vector.__sub(Style.Colors.special, {sub, sub, sub, 0}), Settings.fadeTime)
                end
            end
        end
    end



    function JankUpdateChildWindowColor()
        --- TBD: temp
        local sub4 = 0.02
        local CWColro = Vector.__add(Style.Colors.windowBg, {sub4, sub4, sub4, 0})
        E.cWLeft:SetColor('ChildBg', CWColro)
        E.cWRight:SetColor('ChildBg', CWColro)
        winLtnFav:SetColor('ChildBg', Style.Colors.childBg)
        winAtmFav:SetColor('ChildBg', Style.Colors.childBg)
        cWLtn:SetColor('ChildBg', Style.Colors.childBg)
        cWAtm:SetColor('ChildBg', Style.Colors.childBg)
        E.savedPoseParent:SetColor('ChildBg', Style.Colors.childBg)
        E.winStatuses:SetColor('ChildBg', Style.Colors.childBg)
        saveLoadWindow:SetColor('ChildBg', Style.Colors.childBg)
    end


    do
        Settings:Load()

        if Settings.showDualPane then
            MainWindowDualPane(mw)
        elseif Settings.showFloats then
            MainWindowFloats(mw)
        else
            MainWindowTabs(mw)
        end

        FunnyStuff()
        ButtonSizes()
    end
end



function MainTab(p)
    -- local rngMax = #MOTD
    -- p:AddSeparatorText(MOTD[Ext.Math.Random(1, rngMax)])

    local Xdddd = {
        'Alt + Q previous light, Alt + E next light',
        'Daniela is the best',
        'Read changelog lazy bones',
        'Alt + C duplicate light',
        'Alt + X toggle light',
        'Alt + R stick light to camera',
        [[Don't use Point light for everything]],
        [[Try gobos with scattering]],
        [[Use scattering fill-light. Changes light fall off]],
        [[Disable lights around characters (CharacterLight) in Useful Tab]],
        [[Play with AnL more]],
        [[Try gobos]],
        [[Use Origin point]],
        [[Don't use Point light for everything]],
        [[Save lights to try a different set up, if you don't like it, you can just load back]],
        [[To place any object in hands use Attachies in Bone Zone tab]],
    }

    local rngMax2 = #Xdddd
    p:AddSeparatorText(Xdddd[Ext.Math.Random(1, rngMax2)])

    E.checkTypePoint = p:AddCheckbox(Loca('Point'))
        UI:Config(E.checkTypePoint, {
            Checked  = Settings.defaultLightType == 'Point',
            OnChange = function()
                _GLL.selectedLightType = 'Point' -- 0
                E.checkTypeSpot.Checked = false
                E.checkTypeDir.Checked  = false
            end
        })



    E.checkTypeSpot = p:AddCheckbox(Loca('Spotlight'))
        UI:Config(E.checkTypeSpot, {
            Checked  = Settings.defaultLightType == 'Spotlight',
            SameLine = true,
            OnChange = function()
                _GLL.selectedLightType = 'Spotlight' -- 1
                E.checkTypePoint.Checked = false
                E.checkTypeDir.Checked   = false
            end
        })



    E.checkTypeDir = p:AddCheckbox(Loca('Directional'))
        UI:Config(E.checkTypeDir, {
            Checked  = Settings.defaultLightType == 'Directional',
            SameLine = true,
            OnChange = function()
                _GLL.selectedLightType = 'Directional' -- 2
                E.checkTypePoint.Checked = false
                E.checkTypeSpot.Checked  = false
            end
        })



    E.btnCreate2 = p:AddButton(Loca('Create'))
        UI:Config(E.btnCreate2, {
            SameLine = true,
            OnClick  = function()
                local lt = 'Point'
                if _GLL.selectedLightType == 'Spotlight'   then lt = 'Spot' end
                if _GLL.selectedLightType == 'Directional' then lt = 'Direction' end

                local Template = Ext.Template.GetRootTemplate('aca228c3-f0c5-41e0-bc00-d11ddee12ed0')
                Template.LightType = lt
                Template.Color = {1,1,1}
                Template.Radius = 6
                -- DPrint('Button | Creating with: %s, selected: %s', lt, _GLL.selectedLightType)
                CreateLight()
            end,
            Tooltip = [[    Creates a light with selected type		]]
        })

    E.grpErr = p:AddGroup('Error')


    E.comboIHateCombos = p:AddCombo('')
        UI:Config(E.comboIHateCombos, {
            Options       = _GLL.LightsNames,
            SelectedIndex = _GLL.syncedSelectedIndex,
            ItemWidth     = COMBO_WIDTH,
            OnChange      = function(e)
                _GLL.syncedSelectedIndex = E.comboIHateCombos.SelectedIndex
                E.comboIHateCombos2.SelectedIndex = _GLL.syncedSelectedIndex
                -- E.checkGroup.Checked = _GLL.LightsToInclude[getSelectedUuid()] or false
                SelectLight()
            end,
            Tooltip = [[    A list of all created lights		]]
        })



    --- for keybind
    function prevOptionBtn()
        local element = E.comboIHateCombos
        if element.SelectedIndex < 1 then
            element.SelectedIndex = #element.Options - 1
        else
            element.SelectedIndex = element.SelectedIndex - 1
        end
        _GLL.syncedSelectedIndex = element.SelectedIndex
        E.comboIHateCombos2.SelectedIndex = _GLL.syncedSelectedIndex
        -- E.checkGroup.Checked = _GLL.LightsToInclude[getSelectedUuid()] or false
        SelectLight()
    end



    E.btnOptionsPrev = p:AddButton('<')
        UI:Config(E.btnOptionsPrev, {
            SameLine  = true,
            OnClick   = function(e)
                if not _GLL.selectedUuid then return end
                prevOptionBtn()
            end,
            Tooltip = [[    Previous light		]]
        })



    --- for keybind
    function nextOptionBtn()
        local element = E.comboIHateCombos
        if element.SelectedIndex > #element.Options - 2 then
            element.SelectedIndex = 0
        else
            element.SelectedIndex = element.SelectedIndex + 1
        end
        _GLL.syncedSelectedIndex = element.SelectedIndex
        E.comboIHateCombos2.SelectedIndex = _GLL.syncedSelectedIndex
        -- E.checkGroup.Checked = _GLL.LightsToInclude[getSelectedUuid()] or false
        SelectLight()
    end



    E.btnOptionsNext = p:AddButton('>')
        UI:Config(E.btnOptionsNext, {
            SameLine  = true,
            OnClick   = function(e)
                if not _GLL.selectedUuid then return end
                nextOptionBtn()
            end,
            Tooltip = [[    Next light		]]
        })



    txtCreateLight = p:AddText(Loca('Created lights'))
        UI:Config(txtCreateLight, { SameLine = true })



    E.inputRename = p:AddInputText('')
        UI:Config(E.inputRename, {
            IDContext = 'adawdawdawdawd',
            Disabled  = false
        })



    E.btnRenameLight = p:AddButton(Loca('Rename'))
        UI:Config(E.btnRenameLight, {
            SameLine = true,
            Disabled = false,
            OnClick  = function()
                if not _GLL.selectedUuid then return end

                local lightEntity = getSelectedLightEntity()

                for k, light in pairs(_GLL.LightsUuidNameMap) do
                    if light.name == E.comboIHateCombos.Options[E.comboIHateCombos.SelectedIndex + 1] then
                        local index = light.nameIndex
                        --- TBD: temporary
                        local type_ = getSelectedLightType()
                        if lightEntity.LightChannelFlag == 255 then
                            light.name = '+' .. ' ' ..  '#' .. index .. ' ' .. type_ .. ' ' .. E.inputRename.Text
                        else
                            lightEntity.LightChannelFlag = 0
                            light.name = '-' .. ' ' ..  '#' .. index .. ' ' .. type_ .. ' ' .. E.inputRename.Text
                        end
                    end
                end
                E.inputRename.Text = ''
                UpdateCreatedLightsCombo()
            end
        })



    ER.btnDelete = p:AddButton(Loca('Delete'))
        UI:Config(ER.btnDelete, {
            OnClick = function()
                DeleteLight()
            end
        })



    local confirmTimer
    ER.btnDeleteAll = p:AddButton(Loca('Delete all'))
        UI:Config(ER.btnDeleteAll, {
            SameLine = true,
            OnClick  = function()
                ER.btnDeleteAll.Visible = false
                ER.btnConfirmDeleteAll.Visible = true

                confirmTimer = Ext.Timer.WaitFor(1000, function()
                    ER.btnConfirmDeleteAll.Visible = false
                    ER.btnDeleteAll.Visible = true
                end)
            end
        })



    ER.btnConfirmDeleteAll = p:AddButton(Loca('Confirm'))
    ER.btnConfirmDeleteAll.Visible = false
        UI:Config(ER.btnConfirmDeleteAll, {
            SameLine = true,
            OnClick  = function()
                E.checkStick.Checked = false

                Ch.DeleteGobo:SendToServer('All')
                Ch.DeleteLight:SendToServer('All')

                _GLL.CreatedLightsServer  = {}
                _GLL.LightsUuidNameMap    = {}
                _GLL.LightsNames          = {}
                _GLL.LightParametersClient = {}
                _GLL.GoboByLight          = {}
                _GLL.selectedUuid         = nil
                _GLL.selectedEntity       = nil
                _GLL.markerUuid           = nil
                _GLL.HiddenLights         = {}
                _GLL.markerEntity         = nil
                nameIndex = 0

                Ch.CurrentEntityTransform:SendToServer(nil)

                UpdateCreatedLightsCombo()
                UpdateTranformInfo(0, 0, 0, 0, 0, 0)
                textFunc.Label = 'Attenuation'

                GatherLightsAndMarkers()

                Ext.Timer.Cancel(confirmTimer)

                ER.btnDeleteAll.Visible        = true
                ER.btnConfirmDeleteAll.Visible = false
            end
        })
    Style.buttonConfirm.default(ER.btnConfirmDeleteAll)



    ER.btnDuplicate = p:AddButton(Loca('Duplicate'))
        UI:Config(ER.btnDuplicate, {
            SameLine = true,
            Disabled = false,
            OnClick  = function()
                if not _GLL.selectedUuid then return end
                DuplicateLight()
                -- E.checkGroup.Checked = false
            end
        })



    E.checkSelectedLightNotification = p:AddCheckbox(Loca('Selected light popup'))
        UI:Config(E.checkSelectedLightNotification, {
            SameLine = true,
            OnChange = function(e)
                windowNotification.Visible = E.checkSelectedLightNotification.Checked
            end,
            Tooltip = [[    A small popup that show currently selected light		]]
        })



    --- for keybind
    function toggleLightBtn()
        local lightEntity  = getSelectedLightEntity()
        local selectedUuid = getSelectedUuid()

        if lightEntity then
            local flag        = lightEntity.LightChannelFlag ~= 0
            local flag2       = not flag
            local scattering  = lightEntity.ScatteringIntensityScale ~= 0
            local scattering2 = not scattering

            if flag2 then
                local savedFlag = _GLL.LightParametersClient[selectedUuid].LightChannelFlag
                lightEntity.LightChannelFlag = (savedFlag ~= nil) and savedFlag or 255
            else
                lightEntity.LightChannelFlag = 0
            end

            if scattering2 and _GLL.LightParametersClient[selectedUuid].ScatteringIntensityScale then
                local value = _GLL.LightParametersClient[selectedUuid].ScatteringIntensityScale
                lightEntity.ScatteringIntensityScale = value
            else
                lightEntity.ScatteringIntensityScale = 0
            end

            UpdateVisibilityStateToNames(getSelectedLightName(), flag2)
        end
    end


    local function SetLightHidden(uuid, hidden)
        local lightEntity = getLightEntity(uuid)
        if not lightEntity then return end

        if hidden then
            if _GLL.HiddenLights[uuid] then return end
            _GLL.HiddenLights[uuid] = {
                LightChannelFlag         = lightEntity.LightChannelFlag,
                ScatteringIntensityScale = lightEntity.ScatteringIntensityScale,
            }
            lightEntity.LightChannelFlag         = 0
            lightEntity.ScatteringIntensityScale = 0
        else
            local Saved = _GLL.HiddenLights[uuid]
            if not Saved then return end
            lightEntity.LightChannelFlag         = Saved.LightChannelFlag ~= 0 and Saved.LightChannelFlag or 255
            lightEntity.ScatteringIntensityScale = Saved.ScatteringIntensityScale
            _GLL.HiddenLights[uuid] = nil
        end
    end



    local function SetLightNameState(uuid, visible)
        for _, light in pairs(_GLL.LightsUuidNameMap) do
            if light.uuid == uuid then
                light.name = (visible and '+ ' or '- ') .. light.name:gsub('^[+-]%s+', '')
            end
        end
    end



    --- for keybind
    function toggleLightBtn()
        local selectedUuid = getSelectedUuid()
        if not selectedUuid then return end

        local hide = not _GLL.HiddenLights[selectedUuid]
        SetLightHidden(selectedUuid, hide)
        SetLightNameState(selectedUuid, not hide)
        UpdateCreatedLightsCombo()
    end



    --- for keybind
    function toggleAllLightsBtn()
        local anyVisible = false
        for uuid in pairs(_GLL.CreatedLightsServer) do
            if not _GLL.HiddenLights[uuid] then
                anyVisible = true
                break
            end
        end

        for uuid in pairs(_GLL.CreatedLightsServer) do
            SetLightHidden(uuid, anyVisible)
            SetLightNameState(uuid, not anyVisible)
        end

        UpdateCreatedLightsCombo()
    end


    E.toggleLightButton = p:AddButton(Loca('Toggle light'))
        UI:Config(E.toggleLightButton, {
            OnClick   = function()
                if not _GLL.selectedUuid then return end
                toggleLightBtn()
            end,
            Tooltip = [[    Toggles selected light		]]
        })



    E.toggleLightsButton = p:AddButton(Loca('Toggle all'))
        UI:Config(E.toggleLightsButton, {
            SameLine  = true,
            OnClick   = function()
                if not _GLL.selectedUuid then return end
                toggleAllLightsBtn()
            end,
            Tooltip = [[    Toggles all lights		]]
        })



    E.toggleMarkerButton = p:AddButton(Loca('Toggle marker'))
        UI:Config(E.toggleMarkerButton, {
            SameLine  = true,
            OnClick   = function()
                if not _GLL.selectedUuid then return end
                ToggleMarker(_GLL.markerUuid)
            end,
            Tooltip = [[    Toggles marker		]]
        })



    E.toggleAllMarkersButton = p:AddButton(Loca('Toggle all'))
        UI:Config(E.toggleAllMarkersButton, {
            SameLine  = true,
            OnClick   = function()
                if not _GLL.selectedUuid then return end
                Ch.MarkerHandler:RequestToServer({}, function(Response)
                end)
            end,
            Tooltip = [[    Toggles markers for all lights		]]
        })



    E.btnMazzleBeam = p:AddButton(Loca('Mazzle beams'))
        UI:Config(E.btnMazzleBeam, {
            SameLine = true,
            OnClick  = function()
                if not _GLL.selectedUuid then return end
                Ch.MazzleBeam:SendToServer({})
            end,
            Tooltip = [[    A beam that kinda shows light direction		]]
        })



    ---------------------------------------------------------
    p:AddSeparatorText(Loca('Parameters'))
    ---------------------------------------------------------

    local txtttt = p:AddText([[    Drag sliders (without middle thingy) support
    Shift + Drag, Alt + Drag, Shift + Alt + Drag]])

    local txtttt = p:AddText([[    Double click to enter value manually]])

    E.collapseParameters = p:AddCollapsingHeader(Loca('Main parameters'))
    E.collapseParameters.DefaultOpen = true



    E.treeGen = E.collapseParameters:AddTree(Loca('General'))
    E.treeGen.DefaultOpen = Settings.openByDefaultMainGen



    E.slIntLightType = E.treeGen:AddSliderInt('', 0, 0, 2, 1)
        UI:Config(E.slIntLightType, {
            OnChange  = function(e)
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    SetLightType(e.Value[1])

                    -- TBD: temporary
                    local selectedName = getSelectedLightName()
                    if selectedName and (selectedName:find('Point') or selectedName:find('Spotlight') or selectedName:find('Directional')) then
                        if e.Value[1] == 0 then localLightType = 'Point' end
                        if e.Value[1] == 1 then localLightType = 'Spotlight' end
                        if e.Value[1] == 2 then localLightType = 'Directional'
                            -- E.slRotRollSlider.Disabled = false
                            -- E.btnRot_Rp.Disabled = false
                            -- E.btnRot_Rm.Disabled = false
                        else
                            -- E.slRotRollSlider.Disabled = true
                            -- E.btnRot_Rp.Disabled = true
                            -- E.btnRot_Rm.Disabled = true
                        end

                        local lightEntity = getSelectedLightEntity()

                        if not lightEntity then return end

                        if lightEntity.LightChannelFlag == 255 then
                            local newName = _GLL.LightsUuidNameMap[E.comboIHateCombos.SelectedIndex + 1].name
                            newName = newName:gsub('Point', localLightType):gsub('Spotlight', localLightType):gsub('Directional', localLightType)
                            _GLL.LightsUuidNameMap[E.comboIHateCombos.SelectedIndex + 1].name = newName
                        else
                            lightEntity.LightChannelFlag = 0
                            local newName = _GLL.LightsUuidNameMap[E.comboIHateCombos.SelectedIndex + 1].name
                            newName = newName:gsub('Point', localLightType):gsub('Spotlight', localLightType):gsub('Directional', localLightType)
                            _GLL.LightsUuidNameMap[E.comboIHateCombos.SelectedIndex + 1].name = newName
                        end
                        UpdateCreatedLightsCombo()
                    end
                end
            end,
            Tooltip = [[    0 - Point, 1 - Spotlight, 3 - Directional		]]
        })



    textLightType = E.treeGen:AddText('Type')
        UI:Config(textLightType, {SameLine = true,
            Tooltip = [[    0 - Point, 1 - Spotlight, 3 - Directional		]]})



    if Settings.biggerPicker then
        E.pickerLightColor = E.treeGen:AddColorPicker('')
        textPicker = E.treeGen:AddText('xd')
            UI:Config(textPicker, { SameLine = true })
    else
        E.pickerLightColor = E.treeGen:AddColorEdit('')
        textPicker = E.treeGen:AddText(Loca('Color (lick me)'))
            UI:Config(textPicker, { SameLine = true })
    end


    Settings.RecentColors = Settings.RecentColors or {}
    E.recentPickers = {}

    for i = 1, 12 do
        local picker = E.treeGen:AddColorEdit('')
            UI:Config(picker, {
                NoAlpha    = true,
                Float      = false,
                InputRGB   = true,
                DisplayHex = true,
                NoInputs   = true,
                SameLine   = i > 1,
                Color      = Settings.RecentColors[tostring(i)] or {0, 0, 0, 1},
                OnChange   = function(e)
                    Settings.RecentColors[tostring(i)] = {e.Color[1], e.Color[2], e.Color[3], 1}
                    Settings:Save()
                end
            })

        E.recentPickers[i] = picker
    end


    E.txtSaveColor = E.treeGen:AddText(Loca('Saved colors'))
        UI:Config(E.txtSaveColor, { SameLine = true })

    E.pickerLightColor.NoAlpha     = true
    E.pickerLightColor.Float       = false
    E.pickerLightColor.InputRGB    = true
    E.pickerLightColor.DisplayHex  = true
    E.pickerLightColor.OnChange    = function(e)
        if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
            SetLightColor({e.Color[1], e.Color[2], e.Color[3]})
        end
    end



    E.slLightIntensity = E.treeGen:AddSlider('', 1, 0, 60, 1)
        UI:Config(E.slLightIntensity, {
            IDContext   = 'lkjanerfliuaern',
            Logarithmic = true,
            OnChange    = function(e)
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    SetLightIntensity(e.Value[1])
                end
            end
        })



    ER.btnLightIntensityReset = E.treeGen:AddButton(Loca('Power'))
        UI:Config(ER.btnLightIntensityReset, {
            SameLine = true,
            OnClick  = function()
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    E.slLightIntensity.Value = {1, 0, 0, 0}
                    SetLightIntensity(E.slLightIntensity.Value[1])
                end
            end
        })



    E.slLightTemp = E.treeGen:AddSlider('', 5600, 1000, 40000)
        UI:Config(E.slLightTemp, {
            OnChange    = function(e)
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    local Color = Math.KelvinToRGB(e.Value[1])
                    SetLightColor({Color[1], Color[2], Color[3]})
                    E.pickerLightColor.Color = {Color[1], Color[2], Color[3], 0}
                    _GLL.LightParametersClient[_GLL.selectedUuid].Temperature = e.Value[1] --This is just for the slider
                end
            end
        })



    ER.btnLightTempReset = E.treeGen:AddButton(Loca('Temperature'))
        UI:Config(ER.btnLightTempReset, {
            SameLine = true,
            OnClick  = function()
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    E.slLightTemp.Value = {5600, 0, 0, 0}
                    _GLL.LightParametersClient[_GLL.selectedUuid].Temperature = 5600
                    SetLightColor({1, 0.93, 0.88})
                end
            end
        })



    E.slLightRadius = E.treeGen:AddDrag('', 1000, 0, 60*DRAG_SENSE)
        UI:Config(E.slLightRadius, {
            OnChange    = function(e)
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    SetLightRadius(e.Value[1]/DRAG_SENSE)
                end
            end
        })



    ER.btnLightRadiusReset = E.treeGen:AddButton(Loca('Distance'))
        UI:Config(ER.btnLightRadiusReset, {
            SameLine = true,
            OnClick  = function()
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    E.slLightRadius.Value = {1, 0, 0, 0}
                    SetLightRadius(E.slLightRadius.Value[1])
                end
            end
        })



    E.checkLightChannel = E.treeGen:AddSliderInt('', 1, 1, 3, 1)
        UI:Config(E.checkLightChannel, {
            IDContext = 'dojandoajwind',
            OnChange  = function(e)
                SetLightChannel(e.Value[1])
            end,
            Tooltip = [[    What object is affected by light		]]
        })



    textChannel = E.treeGen:AddText(Loca('Light channel'))
        UI:Config(textChannel, {SameLine = true, Tooltip = [[    What object is affected by light		]]})



    E.slLightScattering = E.treeGen:AddDrag('', 100, 0, 1000*DRAG_SENSE)
        UI:Config(E.slLightScattering, {
            OnChange = function(e)
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    SetLightScattering(e.Value[1]/DRAG_SENSE)
                end
            end
        })



    ER.btnLightScatterReset = E.treeGen:AddButton(Loca('Scattering'))
        UI:Config(ER.btnLightScatterReset, {
            SameLine = true,
            OnClick  = function()
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    E.slLightScattering.Value = {0, 0, 0, 0}
                    SetLightScattering(E.slLightScattering.Value[1])
                end
            end
        })



    E.checkLightFill = E.treeGen:AddCheckbox(Loca('Scattering fill-light'))
        UI:Config(E.checkLightFill, {
            Checked  = true,
            OnChange = function()
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    SetLightFill(E.checkLightFill.Checked and 184 or 56)
                end
            end,
            Tooltip = [[    Changes light fall-off. For example useful when you have a point light
    really close to an object, and its intensity is too high]]
        })



    E.treeGen:AddSeparator('')



    E.treePoint = E.collapseParameters:AddTree(Loca('Point'))
        UI:Config(E.treePoint, {
            IDContext   = 'soawdawddkfn',
            DefaultOpen = Settings.openByDefaultMainPoint
        })



    function SetLightEdgeSharp(value)
        local lightEntity = getSelectedLightEntity()
        if lightEntity and value then
            lightEntity.EdgeSharpening = value
            _GLL.LightParametersClient[_GLL.selectedUuid].EdgeSharpening = value
        end
    end



    E.slLightEdgeSharp = E.treePoint:AddSlider('', 0, 0, 1, 1)
        UI:Config(E.slLightEdgeSharp, {
            IDContext   = 'sdfwerw34',
            Logarithmic = false,
            OnChange    = function(e)
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    SetLightEdgeSharp(e.Value[1])
                end
            end
        })



    ER.btnLightSharpReset = E.treePoint:AddButton(Loca('Sharpening'))
        UI:Config(ER.btnLightSharpReset, {
            SameLine = true,
            OnClick  = function()
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    E.slLightEdgeSharp.Value = {0, 0, 0, 0}
                    SetLightEdgeSharp(E.slLightEdgeSharp.Value[1])
                end
            end
        })



    E.treeSpot = E.collapseParameters:AddTree(Loca('Spotlight'))
        UI:Config(E.treeSpot, {
            IDContext   = 'sodkfn',
            DefaultOpen = Settings.openByDefaultMainSpot
        })



    E.slLightOuterAngle = E.treeSpot:AddSlider('', 45, 0, 179, 1)
        UI:Config(E.slLightOuterAngle, {
            OnChange  = function(e)
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    SetLightOuterAngle(e.Value[1])
                end
            end
        })



    ER.btnLightOuterReset = E.treeSpot:AddButton(Loca('Outer angle'))
        UI:Config(ER.btnLightOuterReset, {
            SameLine = true,
            OnClick  = function()
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    E.slLightOuterAngle.Value = {45, 0, 0, 0}
                    SetLightOuterAngle(E.slLightOuterAngle.Value[1])
                end
            end
        })



    E.slLightInnerAngle = E.treeSpot:AddSlider('', 1, 0, 179, 1)
        UI:Config(E.slLightInnerAngle, {
            OnChange  = function(e)
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    SetLightInnerAngle(e.Value[1])
                end
            end
        })



    ER.btnLightInnerReset = E.treeSpot:AddButton(Loca('Inner angle'))
        UI:Config(ER.btnLightInnerReset, {
            SameLine = true,
            OnClick  = function()
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    E.slLightInnerAngle.Value = {1, 0, 0, 0}
                    SetLightInnerAngle(E.slLightInnerAngle.Value[1])
                end
            end
        })



    E.treeSpot:AddSeparator('')



    E.treeDir = E.collapseParameters:AddTree(Loca('Directional'))
        UI:Config(E.treeDir, {
            IDContext   = 'sodsdfkfn',
            DefaultOpen = Settings.openByDefaultMainDir
        })



    E.slLightDirEnd = E.treeDir:AddDrag(Loca('Falloff front'), 0, 0, 20, 1)
        UI:Config(E.slLightDirEnd, {
            IDContext = 'olkjsdeafoiuzsrenbf',
            OnChange  = function(e)
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    SetLightDirectionalParameters('DirectionLightAttenuationEnd', e.Value[1])
                end
            end
        })



    E.slLightDirSide = E.treeDir:AddDrag(Loca('Falloff back'), 0, 0, 20, 1)
        UI:Config(E.slLightDirSide, {
            IDContext = 'o12312',
            OnChange  = function(e)
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    SetLightDirectionalParameters('DirectionLightAttenuationSide', e.Value[1])
                end
            end
        })



    E.slLightDirSide2 = E.treeDir:AddDrag(Loca('Falloff sides'), 0, 0, 10, 1)
        UI:Config(E.slLightDirSide2, {
            IDContext = 'asdaw',
            OnChange  = function(e)
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    SetLightDirectionalParameters('DirectionLightAttenuationSide2', e.Value[1])
                end
            end
        })



    E.slIntLightDirFunc = E.treeDir:AddSliderInt('', 0, 0, 3, 1)
        UI:Config(E.slIntLightDirFunc, {
            IDContext = 'olkjsdsseafoiuzsrenbf',
            OnChange  = function(e)
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    SetLightDirectionalParameters('DirectionLightAttenuationFunction', e.Value[1])
                end
            end
        })



    textFunc = E.treeDir:AddText(Loca('Attenuation'))
        UI:Config(textFunc, { SameLine = true })



    E.slLightDirDim = E.treeDir:AddDrag(Loca('Width/Height/Length'), 0, 0, 100, 1)
        UI:Config(E.slLightDirDim, {
            IDContext   = 'lkasenfaolkejfn',
            Components  = 3,
            Value       = {5, 5, 15, 0},
            Logarithmic = true,
            OnChange    = function(e)
                if _GLL.selectedUuid and _GLL.LightParametersClient[_GLL.selectedUuid] then
                    SetLightDirectionalParameters('DirectionLightDimensions', {e.Value[1], e.Value[2], e.Value[3]})
                end
            end
        })



    ---------------------------------------------------------
    p:AddSeparatorText('Positioning')
    ---------------------------------------------------------



    ER.btnSavePos = p:AddButton(Loca('Save'))
        UI:Config(ER.btnSavePos, {
            OnClick = function(e)
                if not _GLL.selectedUuid then return end
                Ch.SaveLoadLightPos:SendToServer('Save')
            end,
            OnRightClick = function(e)
                if not _GLL.selectedUuid then return end
                Ch.SaveLoadLightPos:SendToServer('SaveAll')
            end,
            Tooltip = [[    Right click saves position for all lights		]]
        })



    ER.btnLoadPos = p:AddButton(Loca('Load'))
        UI:Config(ER.btnLoadPos, {
            SameLine = true,
            OnClick  = function(e)
                if not _GLL.selectedUuid then return end
                Ch.SaveLoadLightPos:SendToServer('Load')
            end,
            OnRightClick = function(e)
                if not _GLL.selectedUuid then return end
                Ch.SaveLoadLightPos:SendToServer('LoadAll')
            end,
            Tooltip = [[    Right click loads position for all lights		]]
        })



    ER.posReset = p:AddButton(Loca('Reset position'))
        UI:Config(ER.posReset, {
            IDContext = 'resetPos',
            SameLine  = true,
            OnClick   = function()
                MoveEntity(_GLL.selectedEntity, nil, 0, 0, 'World', 'Light')
                RotateEntity(_GLL.selectedEntity, nil, 0, 0, 'Light')
            end
        })



    ER.rotReset = p:AddButton(Loca('Reset rotation'))
        UI:Config(ER.rotReset, {
            IDContext = 'resetRos',
            SameLine  = true,
            OnClick   = function()
                RotateEntity(_GLL.selectedEntity, nil, 0, 0, 'Light')
            end
        })



    E.checkStick = p:AddCheckbox(Loca('Stick to camera'))
        UI:Config(E.checkStick, {
            OnChange = function(e)
                if not _GLL.selectedUuid then e.Checked = false return end
                StickToCamera()
            end
        })



    _GLL.States.lightGizmoLookAt = false

    E.checkGizmoLookAt = p:AddCheckbox(Loca('Light follow'))
        UI:Config(E.checkGizmoLookAt, {
            Checked = _GLL.States.lightGizmoLookAt,
            OnChange = function(e)
                if not _GLL.selectedUuid then e.Checked = false return end
                _GLL.States.lightGizmoLookAt = e.Checked
                MoveEntity(Ext.Entity.Get(_GLL.selectedUuid), nil, nil, nil, 'WorldGizmo2', 'Light')
            end
        })



    E.worldTree = p:AddCollapsingHeader(Loca('World relative'))
    E.worldTree.DefaultOpen = Settings.openByDefaultMainWorld



    E.slPosZSlider = E.worldTree:AddSlider('', 0, -1000, 1000, 0.1)
        UI:Config(E.slPosZSlider, {
            IDContext = 'NS',
            Value     = {0, 0, 0, 0},
            OnChange  = function()
                MoveEntity(_GLL.selectedEntity, 'z', E.slPosZSlider.Value[1], E.modPosSlider.Value[1], 'World', 'Light')
                E.slPosZSlider.Value = {0, 0, 0, 0}
            end
        })



    E.btnPosZ_S = E.worldTree:AddButton('<')
        UI:Config(E.btnPosZ_S, {
            IDContext = ' safj;woeifmn',
            SameLine  = true,
            OnClick   = function(e)
                MoveEntity(_GLL.selectedEntity, 'z', -100, E.modPosSlider.Value[1], 'World', 'Light')
            end
        })



    E.btnPosZ_N = E.worldTree:AddButton('>')
        UI:Config(E.btnPosZ_N, {
            IDContext = ' safj;awdawdwoeifmn',
            SameLine  = true,
            OnClick   = function(e)
                MoveEntity(_GLL.selectedEntity, 'z', 100, E.modPosSlider.Value[1], 'World', 'Light')
            end
        })



    local textZ = E.worldTree:AddText(Loca('South/North'))
        UI:Config(textZ, {
            IDContext = 'awdadwdawdawdawda',
            SameLine  = true
        })



    E.slPosYSlider = E.worldTree:AddSlider('', 0, -1000, 1000, 0.1)
        UI:Config(E.slPosYSlider, {
            IDContext = 'DU',
            Value     = {0, 0, 0, 0},
            OnChange  = function()
                MoveEntity(_GLL.selectedEntity, 'y', E.slPosYSlider.Value[1], E.modPosSlider.Value[1], 'World', 'Light')
                E.slPosYSlider.Value = {0, 0, 0, 0}
            end
        })



    E.btnPosY_D = E.worldTree:AddButton('<')
        UI:Config(E.btnPosY_D, {
            IDContext = ' safj;awffdawoeifmn',
            SameLine  = true,
            OnClick   = function(e)
                MoveEntity(_GLL.selectedEntity, 'y', -100, E.modPosSlider.Value[1], 'World', 'Light')
            end
        })



    E.btnPosY_U = E.worldTree:AddButton('>')
        UI:Config(E.btnPosY_U, {
            IDContext = ' safj;awdffaawdawwdwoeifmn',
            SameLine  = true,
            OnClick   = function(e)
                MoveEntity(_GLL.selectedEntity, 'y', 100, E.modPosSlider.Value[1], 'World', 'Light')
            end
        })



    local textY = E.worldTree:AddText(Loca('Down/Up'))
        UI:Config(textY, {
            IDContext = 'awdadwdawdawdawda',
            SameLine  = true
        })



    E.slPosXSlider = E.worldTree:AddSlider('', 0, -1000, 1000)
        UI:Config(E.slPosXSlider, {
            IDContext = 'WE',
            Value     = {0, 0, 0, 0},
            OnChange  = function()
                MoveEntity(_GLL.selectedEntity, 'x', E.slPosXSlider.Value[1], E.modPosSlider.Value[1], 'World', 'Light')
                E.slPosXSlider.Value = {0, 0, 0, 0}
            end
        })



    E.btnPosX_W = E.worldTree:AddButton('<')
        UI:Config(E.btnPosX_W, {
            IDContext = ' safj;awdawoeifmn',
            SameLine  = true,
            OnClick   = function(e)
                MoveEntity(_GLL.selectedEntity, 'x', -100, E.modPosSlider.Value[1], 'World', 'Light')
            end
        })



    E.btnPosX_E = E.worldTree:AddButton('>')
        UI:Config(E.btnPosX_E, {
            IDContext = ' safj;awdaawdawwdwoeifmn',
            SameLine  = true,
            OnClick   = function(e)
                MoveEntity(_GLL.selectedEntity, 'x', 100, E.modPosSlider.Value[1], 'World', 'Light')
            end
        })



    local textX = E.worldTree:AddText(Loca('West/East'))
        UI:Config(textX, {
            IDContext = 'awdawdawda',
            SameLine  = true
        })



    E.worldTree:AddSeparator('')



    E.orbitTree = p:AddCollapsingHeader(Loca('Character relative'))
    E.orbitTree.DefaultOpen = Settings.openByDefaultMainChar



    E.slPosOrbX = E.orbitTree:AddDrag('', 0, 0, 360)
        UI:Config(E.slPosOrbX, {
            WrapAround = true,
            Value     = {0, 0, 0, 0},
            OnChange  = function(e)
                if not _GLL.selectedUuid then return end

                MoveEntity(_GLL.selectedEntity, 'x', e.Value[1], E.modPosSlider.Value[1], 'Orbit', 'Light')
                _GLL.OrbitDragValues[getSelectedUuid()] = {E.slPosOrbX.Value[1], E.slPosOrbY.Value[1], E.slPosOrbZ.Value[1]}
            end
        })



    local textCCW = E.orbitTree:AddText(Loca('Ccw/Cw'))
        UI:Config(textCCW, { SameLine = true })



    E.slPosOrbY = E.orbitTree:AddDrag('', 0, -30000, 30000)
        UI:Config(E.slPosOrbY, {
            Value     = {200, 0, 0, 0},
            OnChange  = function(e)
                if not _GLL.selectedUuid then return end
                MoveEntity(_GLL.selectedEntity, 'y', e.Value[1], E.modPosSlider.Value[1], 'Orbit', 'Light')
                _GLL.OrbitDragValues[getSelectedUuid()] = {E.slPosOrbX.Value[1], E.slPosOrbY.Value[1], E.slPosOrbZ.Value[1]}
            end
        })



    local textDU = E.orbitTree:AddText(Loca('Down/Up'))
        UI:Config(textDU, { SameLine = true })



    E.slPosOrbZ = E.orbitTree:AddDrag('', 0, -30000, 30000)
        UI:Config(E.slPosOrbZ, {
            Value     = {200, 0, 0, 0},
            OnChange  = function(e)
                if not _GLL.selectedUuid then return end
                MoveEntity(_GLL.selectedEntity, 'z', e.Value[1], E.modPosSlider.Value[1], 'Orbit', 'Light')
                _GLL.OrbitDragValues[getSelectedUuid()] = {E.slPosOrbX.Value[1], E.slPosOrbY.Value[1], E.slPosOrbZ.Value[1]}
            end
        })



    local textCF = E.orbitTree:AddText(Loca('Close/Far'))
        UI:Config(textCF, { SameLine = true })



    -- local treexD = E.orbitTree:AddTree('Grouped')



    -- _GLL.LightsToInclude = {}



    -- E.checkGroup = treexD:AddCheckbox('Include selected light to the group')
    --     UI:Config(E.checkGroup, {
    --         OnChange = function(e)
    --             if not _GLL.selectedUuid then return end
    --             _GLL.LightsToInclude[getSelectedUuid()] = e.Checked
    --         end
    --     })



    -- local function MoveGrouped(axis, value)
    --     for lightUuid in pairs(_GLL.CreatedLightsServer) do
    --         if _GLL.LightsToInclude[lightUuid] then
    --             local lightEntity = Ext.Entity.Get(lightUuid)
    --             MoveEntity(lightEntity, axis, value, E.modPosSlider.Value[1], 'Orbit', 'Light')
    --         end
    --     end
    -- end



    -- E.slGroupX = treexD:AddSlider('', 0, -1000, 1000)
    --     UI:Config(E.slGroupX, {
    --         OnChange = function(e)
    --             if not _GLL.selectedUuid then return end
    --             MoveGrouped('x', e.Value[1])
    --             e.Value = {0, 0, 0, 0}
    --         end
    --     })



    -- E.btnGropuPosX_CW = treexD:AddButton('<')
    --     UI:Config(E.btnGropuPosX_CW, {
    --         SameLine = true,
    --         OnClick  = function(e)
    --             MoveGrouped('x', -100)
    --         end
    --     })



    -- E.btnGropuPosX_CCW = treexD:AddButton('>')
    --     UI:Config(E.btnGropuPosX_CCW, {
    --         SameLine = true,
    --         OnClick  = function(e)
    --             MoveGrouped('x', 100)
    --         end
    --     })



    -- local textCWCCW = treexD:AddText('Cw/Ccw')
    --     UI:Config(textCWCCW, { SameLine = true })



    -- E.slGroupZ = treexD:AddSlider('', 0, -1000, 1000)
    --     UI:Config(E.slGroupZ, {
    --         OnChange = function(e)
    --             MoveGrouped('z', e.Value[1])
    --             e.Value = {0, 0, 0, 0}
    --         end
    --     })



    -- E.btnGropuPosX_Down = treexD:AddButton('<')
    --     UI:Config(E.btnGropuPosX_Down, {
    --         SameLine = true,
    --         OnClick  = function(e)
    --             MoveGrouped('y', -100)
    --         end
    --     })



    -- E.btnGropuPosX_Up = treexD:AddButton('>')
    --     UI:Config(E.btnGropuPosX_Up, {
    --         SameLine = true,
    --         OnClick  = function(e)
    --             MoveGrouped('y', 100)
    --         end
    --     })



    -- local textDU = treexD:AddText('Down/Up')
    --     UI:Config(textDU, { SameLine = true })



    -- E.slGroupY = treexD:AddSlider('', 0, -1000, 1000, 0.1)
    --     UI:Config(E.slGroupY, {
    --         OnChange = function(e)
    --             MoveGrouped('y', e.Value[1])
    --             e.Value = {0, 0, 0, 0}
    --         end
    --     })



    -- E.btnGropuPosX_F = treexD:AddButton('<')
    --     UI:Config(E.btnGropuPosX_F, {
    --         SameLine = true,
    --         OnClick  = function(e)
    --             MoveGrouped('z', -100)
    --         end
    --     })



    -- E.btnGropuPosX_C = treexD:AddButton('>')
    --     UI:Config(E.btnGropuPosX_C, {
    --         SameLine = true,
    --         OnClick  = function(e)
    --             MoveGrouped('z', 100)
    --         end
    --     })



    -- local textCCF = treexD:AddText('Close/Far')
    --     UI:Config(textCCF, { SameLine = true })



    -- E.orbitTree:AddSeparator('')



    E.collapsRot = p:AddCollapsingHeader(Loca('Rotation'))
    E.collapsRot.DefaultOpen = Settings.openByDefaultMainRot



    E.slRotTiltSlider = E.collapsRot:AddDrag('', 0.1, 0, 360)
        UI:Config(E.slRotTiltSlider, {
            WrapAround   = true,
            Value        = {0, 0, 0, 0},
            OnChange     = function(e)
                if not _GLL.selectedUuid then return end
                _GLL.RotDragValues[_GLL.selectedUuid] = _GLL.RotDragValues[_GLL.selectedUuid] or {0, 0, 0}
                _GLL.RotDragValues[_GLL.selectedUuid][1] = e.Value[1]
                local r = _GLL.RotDragValues[_GLL.selectedUuid]
                RotateEntityAbs(_GLL.selectedEntity, r[1], r[2], r[3])
            end,
            OnRightClick = function(e)
                if not _GLL.selectedUuid then return end
                _GLL.RotDragValues[_GLL.selectedUuid] = _GLL.RotDragValues[_GLL.selectedUuid] or {0, 0, 0}
                _GLL.RotDragValues[_GLL.selectedUuid][1] = 0
                E.slRotTiltSlider.Value = {0, 0, 0, 0}
                local r = _GLL.RotDragValues[_GLL.selectedUuid]
                RotateEntityAbs(_GLL.selectedEntity, r[1], r[2], r[3])
            end,
            Tooltip = [[    Right click resets to 0		]]
        })



    rotTiltReset = E.collapsRot:AddText(Loca('Pitch'))
        UI:Config(rotTiltReset, {
            IDContext = 'resetPitch',
            SameLine  = true
        })



    E.slRotRollSlider = E.collapsRot:AddDrag('', 0.1, 0, 360)
        UI:Config(E.slRotRollSlider, {
            WrapAround   = true,
            Disabled     = false,
            Value        = {0, 0, 0, 0},
            OnChange     = function(e)
                if not _GLL.selectedUuid then return end
                _GLL.RotDragValues[_GLL.selectedUuid] = _GLL.RotDragValues[_GLL.selectedUuid] or {0, 0, 0}
                _GLL.RotDragValues[_GLL.selectedUuid][3] = e.Value[1]
                local r = _GLL.RotDragValues[_GLL.selectedUuid]
                RotateEntityAbs(_GLL.selectedEntity, r[1], r[2], r[3])
            end,
            OnRightClick = function(e)
                if not _GLL.selectedUuid then return end
                _GLL.RotDragValues[_GLL.selectedUuid] = _GLL.RotDragValues[_GLL.selectedUuid] or {0, 0, 0}
                _GLL.RotDragValues[_GLL.selectedUuid][3] = 0
                E.slRotRollSlider.Value = {0, 0, 0, 0}
                local r = _GLL.RotDragValues[_GLL.selectedUuid]
                RotateEntityAbs(_GLL.selectedEntity, r[1], r[2], r[3])
            end,
            Tooltip = [[    Right click resets to 0		]]
        })



    rotRollReset = E.collapsRot:AddText('Roll')
        UI:Config(rotRollReset, {
            IDContext = 'resetROll',
            SameLine  = true
        })



    E.slRotYawSlider = E.collapsRot:AddDrag('', 0.1, 0, 360)
        UI:Config(E.slRotYawSlider, {
            WrapAround   = true,
            Value        = {0, 0, 0, 0},
            OnChange     = function(e)
                if not _GLL.selectedUuid then return end
                _GLL.RotDragValues[_GLL.selectedUuid] = _GLL.RotDragValues[_GLL.selectedUuid] or {0, 0, 0}
                _GLL.RotDragValues[_GLL.selectedUuid][2] = e.Value[1]
                local r = _GLL.RotDragValues[_GLL.selectedUuid]
                RotateEntityAbs(_GLL.selectedEntity, r[1], r[2], r[3])
            end,
            OnRightClick = function(e)
                if not _GLL.selectedUuid then return end
                _GLL.RotDragValues[_GLL.selectedUuid] = _GLL.RotDragValues[_GLL.selectedUuid] or {0, 0, 0}
                _GLL.RotDragValues[_GLL.selectedUuid][2] = 0
                E.slRotYawSlider.Value = {0, 0, 0, 0}
                local r = _GLL.RotDragValues[_GLL.selectedUuid]
                RotateEntityAbs(_GLL.selectedEntity, r[1], r[2], r[3])
            end,
            Tooltip = [[    Right click resets to 0		]]
        })



    rotYawReset = E.collapsRot:AddText(Loca('Yaw'))
        UI:Config(rotYawReset, {
            IDContext = 'resetYaw',
            SameLine  = true
        })



    E.collapsRot:AddSeparator('')



    textPositionInfo = p:AddText('')
    textPositionInfo.Label = string.format('x: %.2f, y: %.2f, z: %.2f', 0, 0, 0)



    textRotationInfo = p:AddText('')
    textRotationInfo.Label = string.format('pitch: %.2f, roll: %.2f, yaw: %.2f', 0, 0, 0)



    ---------------------------------------------------------
    p:AddSeparatorText(Loca([[Position source]]))
    ---------------------------------------------------------



    E.checkOriginSrc = p:AddCheckbox(Loca('Origin point'))
        UI:Config(E.checkOriginSrc, {
            Disabled = false,
            OnChange = function(e)
                SourcePoint(e.Checked)
            end,
            Tooltip = [[    Origin point is the center of character relative controls		]]
        })



    E.checkCutsceneSrc = p:AddCheckbox(Loca('Cutscene'))
        UI:Config(E.checkCutsceneSrc, {
            SameLine = true,
            Disabled = false,
            OnChange = function(e)
                SourceCutscene(e.Checked)
            end,
            Tooltip = [[    Cutscene character is the center of character relative controls		]]
        })



    E.checkClientSrc = p:AddCheckbox(Loca('Client-side'))
        UI:Config(E.checkClientSrc, {
            SameLine = true,
            Disabled = false,
            OnChange = function(e)
                SourceClient(e.Checked)
            end,
            Tooltip = [[    Client-side character is the center of character relative controls		]]
        })



    ---------------------------------------------------------
    p:AddSeparatorText(Loca('Slider settings'))
    ---------------------------------------------------------



    local modPosDefault = 8000
    local modPos        = 50000
    local modRot        = 5000
    local modRotDefault = 1000



    E.modPosSlider = p:AddSlider('', modPosDefault, 0.1, modPos, 0)
        UI:Config(E.modPosSlider, {
            IDContext   = 'ModID',
            Value       = {modPosDefault, 0, 0, 0},
            Logarithmic = true
        })



    E.modPosReset = p:AddButton(Loca('How fast pos sliders'))
        UI:Config(E.modPosReset, {
            IDContext = 'MOdd',
            SameLine  = true,
            OnClick   = function()
                E.modPosSlider.Value = {modPosDefault, 0, 0, 0}
            end
        })



    E.modRotSlider = p:AddSlider('', modRotDefault, 0.1, modRot, 0)
        UI:Config(E.modRotSlider, {
            IDContext   = 'RotMiodID',
            Value       = {modRotDefault, 0, 0, 0},
            Logarithmic = true
        })



    E.modRotReset = p:AddButton(Loca('How fast rot sliders'))
        UI:Config(E.modRotReset, {
            IDContext = 'MOddRot',
            SameLine  = true,
            OnClick   = function()
                E.modRotSlider.Value = {modRotDefault, 0, 0, 0}
            end
        })



    E.orbitTree:AddSeparator()

    E.slOrbitHeightOffset = E.orbitTree:AddDrag('Height offset', 0, -10, 10)
        UI:Config(E.slOrbitHeightOffset, {
            Value        = {Settings.orbitHeightOffset or 1.3, 0, 0, 0},
            OnChange     = function(e)
                Settings.orbitHeightOffset = e.Value[1]
                Ch.OrbitHeightOffset:SendToServer(e.Value[1])
                Settings:Save()
            end,
            OnRightClick = function(e)
                E.slOrbitHeightOffset.Value = {1.3, 0, 0, 0}
                Settings.orbitHeightOffset = 1.3
                Ch.OrbitHeightOffset:SendToServer(1.3)
                Settings:Save()
            end,
            Tooltip      = [[    Height of the point lights look at. Right click resets to 1.3    ]]
        })



    POGGERS = true

end


MCM.InsertModMenuTab('Lighty Lights', LLMCM, ModuleUUID)


--[[
xd = {}
for k, v in pairs(Mods.LL2.E) do
    if v.Label then
        table.insert(xd, v.Label)
    end
end
table.sort(xd)
_D(xd)
]]--

Ext.RegisterConsoleCommand('lld', function (cmd, ...)
    DPrint('LightParametersClient-----------------------------')
    DDump(_GLL.LightParametersClient)
end)



Ext.RegisterConsoleCommand('lldg', function (cmd, ...)
    DPrint('Globals-----------------------------')
    DDump(LLGlobals)
end)



Ext.RegisterConsoleCommand('lldumpall', function (cmd, ...)
    DPrint('CreatedLightsServer ------------------------------')
    DDump(_GLL.CreatedLightsServer)
    DPrint('LightsUuidNameMap --------------------------------')
    DDump(_GLL.LightsUuidNameMap)
    DPrint('LightsNames --------------------------------------')
    DDump(_GLL.LightsNames)
    DPrint('LightParametersClient ----------------------------')
    DDump(_GLL.LightParametersClient)
    DPrint('selectedUuid -------------------------------------')
    DDump(_GLL.selectedUuid)
    DPrint('selectedEntity -----------------------------------')
    DDump(_GLL.selectedEntity)
    DPrint('markerUuid ---------------------------------------')
    DDump(_GLL.markerUuid)
    DPrint('nameIndex ----------------------------------------')
    DDump(nameIndex)
end)



Ext.RegisterConsoleCommand('ll_open', function()
    Settings.OPENQUESTIONMARK = true
    Settings:Save()
end)


Ext.RegisterConsoleCommand('ll_close', function()
    Settings.OPENQUESTIONMARK = false
    Settings:Save()
end)