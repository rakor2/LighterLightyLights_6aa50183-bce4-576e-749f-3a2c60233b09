Settings.folderName = 'LightyLights'
Settings:AddDefaultSettings({
    {'openByDefaultPMCamera',   false},
    {'openByDefaultPMInfo',     false},
    {'openByDefaultPMPos',      false},
    {'openByDefaultPMRot',      false},
    {'openByDefaultPMScale',    false},
    {'openByDefaultPMLook',     false},
    {'openByDefaultPMSave',     false},
    {'openByDefaultMainGen',    false},
    {'openByDefaultMainPoint',  false},
    {'openByDefaultMainSpot',   false},
    {'openByDefaultMainDir',    false},
    {'openByDefaultMainAdd',    false},
    {'openByDefaultMainWorld',  false},
    {'openByDefaultMainChar',   false},
    {'openByDefaultMainRot',    false},
    {'openByDefaultBZInfo',     true},
    {'defaultLightType',        'Point'},
    {'biggerPicker',            false},
    {'markerScale',             0.699999988079071},
    {'fadeTime',                0.150},
    {'defaultCameraSpeed',      6},
    {'lightSetupState',         false},
    {'markerOff',               false},
    {'stickToggleOff',          false},
    {'RecentColors',            {}},
    {'anlApplyDelay',           {500,0,0,0}},
    {'defaultGradient',         7},
    {'lockCrystalToWhite',      false},
    {'readTheRules',            false},
    {'colorfulMarkers',         true},
    {'pmInitDelay',             {35,0,0,0}},
    {'bzScaleEnabled',          false},
    {'autoDisablePhys',         false},
    {'darkVisionState',         false},
    {'cameraOffset',            0.002},
    {'lightCreateDelay',        0},
    {'showFloats',              false},
    {'showDualPane',            true},
    {'showOld',                 false},
    {'orbitHeightOffset',       1.3},
    {'autoOpenToolbar',         true},
    {'fadeableDistance',        5000},
    {'fadeableBatchSize',       10},
    {'fadeableTickInterval',    10},
    {'disableCrowd',            false},
    {'degenExtendedScriptExtender', false},
    {'allowMirror',             true},
    {'devel',                   false},
    {'allBones',                false},
    {'bzTickInterval',          10},
    {'jointScale',              0.4},
})
Settings:Initialize()




Ext.RegisterConsoleCommand('ll_dev', function(_, enabled)
    Settings.devel = enabled
    Settings:Save()
end)