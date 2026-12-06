local PHYS_FLAG = Ext.Enums.PhysicsGroupFlags.Group08 | Ext.Enums.PhysicsGroupFlags.Item
local PHYS_TYPE = Ext.Enums.PhysicsType.Dynamic | Ext.Enums.PhysicsType.Static
local PHYS_FLAG_EXCLUDE = 0
local JOINT_VISUAL_ROTATION = Ext.Math.QuatRotateAxisAngle({ 0, 0, 0, 1 }, { 0, 1, 0 }, math.rad(90))
-- _DS(Ext.Level.TestSphere(_C().HasDummy.Entity.Visual.Visual.WorldTransform.Translate, 1, Ext.Enums.PhysicsType.Dynamic, Ext.Enums.PhysicsGroupFlags.Group08, 0))

--- Partially slopified after major rework

UnderEditing          = {}
JointCharacterBoneMap = {}
AvailableJoint        = {}
JointUuidBoneNameMap  = {}
JointUuidEntityMap    = {}
BoneNameJointUuidMap  = {}


BoneGizmo = BoneGizmo or {
    ownerUuid = nil,
    dummy = nil,
    joints = {},
    transformCache = {},
    syncTickKey = 'LL_BoneGizmoSync',
}



BoneGizmo.SyncIntervalTicks = Settings.bzTickInterval or 10
BoneGizmo.syncTickCount = 0



local function copy3(v)
    return { v[1], v[2], v[3] }
end



local function copy4(v)
    return { v[1], v[2], v[3], v[4] }
end



local function copyTransform(transform)
    return {
        Translate = copy3(transform.Translate),
        RotationQuat = copy4(transform.RotationQuat),
        Scale = copy3(transform.Scale),
    }
end



local function transformsDiffer(a, b)
    if not a or not b then return true end
    for _, field in ipairs({ 'Translate', 'RotationQuat', 'Scale' }) do
        local av, bv = a[field], b[field]
        if not av or not bv then return true end
        for i = 1, #av do
            if math.abs(av[i] - bv[i]) > 0.0001 then return true end
        end
    end
    return false
end



function isUnderEditing(boneName)
    return UnderEditing[boneName] == true
end



function RayCastAllColliders(entity)
    if not entity or not entity.Transform then return nil end
    -- DPrint('RayCastAllColliders')
    local Translate = entity.Visual.Visual.WorldTransform.Translate
    return Ext.Level.TestSphere(Translate, 1, PHYS_TYPE, PHYS_FLAG, PHYS_FLAG_EXCLUDE)
end



function GetAllCollidersPosition(entity)
    local hit = RayCastAllColliders(entity)
    -- DPrint('hit')
    -- DDump(hit)
    if not hit or not hit.Shapes then return nil end
    local result = {}
    for _, hitShape in pairs(hit.Shapes) do
        -- DPrint(hitShape.PhysicsObject.Entity)
        local physicsEntity = hitShape.PhysicsObject and hitShape.PhysicsObject.Entity
        if physicsEntity and physicsEntity.Dummy then
            local ownerUuid = Entity:GetUuid(physicsEntity.Dummy.Entity)
            -- DPrint('GetAllCollidersPosition')
            -- DPrint(ownerUuid)
            if ownerUuid then
                result[ownerUuid] = result[ownerUuid] or {}
                for _, shape in pairs(hitShape.PhysicsObject.Shapes or {}) do
                    if shape.Name and shape.Translate and shape.Rotation and shape.Scale then
                        -- DPrint(shape.Name)
                        result[ownerUuid][shape.Name] = {
                            Translate = copy3(shape.Translate),
                            RotationQuat = copy4(shape.Rotation),
                            Scale = copy3(shape.Scale),
                        }
                    end
                end
            end
        end
    end
    return result
end



local function resetLocalRegistry()
    UnderEditing = {}
    JointCharacterBoneMap = {}
    AvailableJoint = {}
    JointUuidBoneNameMap = {}
    BoneNameJointUuidMap = {}
    JointUuidEntityMap = {}
    BoneGizmo.joints = {}
    BoneGizmo.transformCache = {}
    BoneGizmo.ownerUuid = nil
    BoneGizmo.dummy = nil
    BoneGizmo.customJoints = {}
    BoneGizmo.customNames = {}
    BoneGizmo.handleCache = {}
end



function SetJointTransform(transform, ownerUuid, boneName, jointUuid)
    local joint = JointUuidEntityMap[jointUuid] or Ext.Entity.Get(jointUuid)
    if not joint or not transform or not joint.Visual or not joint.Visual.Visual then return false end

    JointUuidEntityMap[jointUuid] = joint
    local renderable = joint.Visual.Visual.ObjectDescs and joint.Visual.Visual.ObjectDescs[1]
        and joint.Visual.Visual.ObjectDescs[1].Renderable
    if not renderable then return false end

    local visualTransform = {
        Translate = copy3(transform.Translate),
        RotationQuat = Ext.Math.QuatMul(transform.RotationQuat, JOINT_VISUAL_ROTATION),
        Scale = copy3(transform.Scale),
    }
    renderable.WorldTransform = visualTransform
    Ext.OnNextTick(function()
        ReplicateTransform(joint, visualTransform)
    end)
    return true
end



function GetJointTransform(jointUuid)
    local joint = JointUuidEntityMap[jointUuid] or Ext.Entity.Get(jointUuid)
    local renderable = joint and joint.Visual and joint.Visual.Visual
        and joint.Visual.Visual.ObjectDescs and joint.Visual.Visual.ObjectDescs[1]
        and joint.Visual.Visual.ObjectDescs[1].Renderable
    return renderable and renderable.WorldTransform or nil
end

local TWIST_MID = {
    Shoulder_L_Twist_01 = { 'Shoulder_L', 'Shoulder_L_Twist_02' },
    Shoulder_R_Twist_01 = { 'Shoulder_R', 'Shoulder_R_Twist_02' },
    Hip_L_Twist_01      = { 'Hip_L', 'Hip_L_Twist_02' },
    Hip_R_Twist_01      = { 'Hip_R', 'Hip_R_Twist_02' },
}

local function twistVisualTransform(transforms, boneName, transform)
    local p = TWIST_MID[boneName]
    if not p or not transforms then return transform end
    local a, b = transforms[p[1]], transforms[p[2]]
    if not a or not b then return transform end
    return {
        Translate = {
            (a.Translate[1] + b.Translate[1]) * 0.5,
            (a.Translate[2] + b.Translate[2]) * 0.5,
            (a.Translate[3] + b.Translate[3]) * 0.5,
        },
        RotationQuat = transform.RotationQuat,
        Scale = transform.Scale,
    }
end


local FINGER_KINDS = { 'All', 'Thumb', 'Index', 'Middle', 'Ring', 'Pinky' }
local FINGER_BASE_Y = 0.25
local FINGER_STEP_Y = 0.08

local FINGER_HANDLE_RADIUS = 0.07
local FINGER_HANDLE_WRIST_UP = 0.25

local FINGER_ANCHOR = {
    Thumb  = 'ThumbFinger2',
    Index  = 'IndexFinger2',
    Middle = 'MiddleFinger2',
    Ring   = 'RingFinger2',
    Pinky  = 'PinkyFinger2',
}

FINGER_HANDLE_UP = 0.180
FINGER_HANDLE_STEP = 0.030
BACK_OFFSET = 0.130

local FINGER_LOCAL_LINE = {}

local function qconj(q)
    return { -q[1], -q[2], -q[3], q[4] }
end

local function fingerLocalLine(transforms, side)
    local wrist = transforms['Wrist_' .. side]
    local elbow = transforms['Elbow_' .. side]
    if not wrist then return nil end

    local dir
    if elbow then
        local d = {
            wrist.Translate[1] - elbow.Translate[1],
            wrist.Translate[2] - elbow.Translate[2],
            wrist.Translate[3] - elbow.Translate[3],
        }
        local len = math.sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3])
        if len > 0.0001 then dir = { d[1] / len, d[2] / len, d[3] / len } end
    end
    dir = dir or { side == 'L' and 1 or -1, 0, 0 }

    local inv = qconj(wrist.RotationQuat)
    return {
        dir = Ext.Math.QuatRotate(inv, dir),
        up = Ext.Math.QuatRotate(inv, { 0, 1, 0 }),
    }
end

local function fingerHandleTransform(transforms, key)
    local kind, side = key:match('^Fingers_(%a+)_([LR])$')
    if not kind then return nil end

    local wrist = transforms['Wrist_' .. side]
    if not wrist then return nil end

    if not FINGER_LOCAL_LINE[side] then
        FINGER_LOCAL_LINE[side] = fingerLocalLine(transforms, side)
    end
    local line = FINGER_LOCAL_LINE[side]
    if not line then return nil end

    local idx = 1
    for i, k in ipairs(FINGER_KINDS) do
        if k == kind then idx = i end
    end
    local along = (idx - 3.5) * FINGER_HANDLE_STEP
    along = along + BACK_OFFSET

    local local_off = {
        line.dir[1] * along + line.up[1] * FINGER_HANDLE_UP,
        line.dir[2] * along + line.up[2] * FINGER_HANDLE_UP,
        line.dir[3] * along + line.up[3] * FINGER_HANDLE_UP,
    }
    local off = Ext.Math.QuatRotate(wrist.RotationQuat, local_off)

    local p = wrist.Translate
    return {
        Translate = { p[1] + off[1], p[2] + off[2], p[3] + off[3] },
        RotationQuat = { 0, 0, 0, 1 },
        Scale = { 1, 1, 1 },
    }
end

local FINGER_HANDLE_TYPE = Ext.Enums.PhysicsType.Dynamic
local FINGER_HANDLE_FLAGS = Ext.Enums.PhysicsGroupFlags.Item

function GetSelectedFingerHandle()
    if not BoneGizmo.customNames then return nil end
    local ray = Screen:ScreenToWorldRay()
    local hits = ray and ray:IntersectAll(_, FINGER_HANDLE_TYPE, FINGER_HANDLE_FLAGS, PHYS_FLAG_EXCLUDE)
    local hit = hits and hits[1]
    local shapes = hit and hit.Position and hit.Position[1] and hit.Position[1].Shapes
    if not shapes then return nil end

    local bestUuid, bestD = nil, 0.1 * 0.1
    for _, s in ipairs(shapes) do
        if s.Name == 'BZ_Joint' and s.PhysicsObject and s.PhysicsObject.Entity then
            local uuid = Entity:GetUuid(s.PhysicsObject.Entity)
            if uuid and BoneGizmo.customNames[uuid] then return uuid end

            -- Запасной вариант: ближайшая ручка к центру шейпа.
            local c = s.Translate
            for jUuid in pairs(BoneGizmo.customNames) do
                local tr = GetJointTransform(jUuid)
                if tr and tr.Translate then
                    local dx = tr.Translate[1] - c[1]
                    local dy = tr.Translate[2] - c[2]
                    local dz = tr.Translate[3] - c[3]
                    local d = dx * dx + dy * dy + dz * dz
                    if d < bestD then bestD, bestUuid = d, jUuid end
                end
            end
        end
    end
    return bestUuid
end

local function registerCustomJoint(ownerUuid, name, jointUuid, transform)
    local joint = Ext.Entity.Get(jointUuid)
    if not joint then return false end
    BoneGizmo.customJoints[name] = jointUuid
    BoneGizmo.customNames[jointUuid] = name
    JointUuidEntityMap[jointUuid] = joint
    return SetJointTransform(transform, ownerUuid, name, jointUuid)
end

local FINGER_HANDLE_BASE = {}

local function createFingerHandles(ownerUuid, transforms)
    FINGER_LOCAL_LINE = {}
    for _, side in ipairs({ 'L', 'R' }) do
        for _, kind in ipairs(FINGER_KINDS) do
            local key = 'Fingers_' .. kind .. '_' .. side
            local tr = fingerHandleTransform(transforms, key)
            if tr then
                FINGER_HANDLE_BASE[key] = tr
                Ch.CreateJoint:RequestToServer({ uuid = ownerUuid }, function(jointUuid)
                    if not jointUuid or BoneGizmo.ownerUuid ~= ownerUuid then return end
                    Helpers.Timer:OnTicks(5, function()
                        registerCustomJoint(ownerUuid, key, jointUuid, tr)
                    end)
                end)
            end
        end
    end
end

function ResetFingerHandle(key)
    local uuid = BoneGizmo.customJoints and BoneGizmo.customJoints[key]
    if BoneGizmo.handleCache then BoneGizmo.handleCache[key] = nil end
    if uuid and BoneGizmo.ownerUuid then
        local tr = fingerHandleTransform(BoneGizmo.currentTransforms or {}, key)
        if tr then SetJointTransform(tr, BoneGizmo.ownerUuid, key, uuid) end
    end
end

function SelectFingerHandle(key)
    local uuid = BoneGizmo.customJoints and BoneGizmo.customJoints[key]
    if not uuid or not _GLL.boneGizmo then return end
    _GLL.boneGizmo:SetSpace('World')
    _GLL.boneGizmo:SetMode('Move')
    _GLL.States.gizmoMode = 'Move'
    _GLL.boneGizmo:Select({ uuid })
    E.txtSelectedBone.Label = key
end

local function updateFingerHandles(transforms)
    for key, jointUuid in pairs(BoneGizmo.customJoints) do
        if not UnderEditing[key] then
            local tr = fingerHandleTransform(transforms, key)
            if tr and transformsDiffer(BoneGizmo.handleCache[key], tr) then
                SetJointTransform(tr, BoneGizmo.ownerUuid, key, jointUuid)
                BoneGizmo.handleCache[key] = copyTransform(tr)
            end
        end
    end
end

local ORIGIN_NAME = 'Origin_M'

local ORIGIN_MAP = { 2, 3, 1 }
local ORIGIN_SIGN = { 1, -1, -1 }

local function originTransform(ownerUuid)
    local ent = Ext.Entity.Get(ownerUuid)
    local t = ent and ent.Transform and ent.Transform.Transform
    if not t then return nil end

    local pv = _GLL.PoseValues and _GLL.PoseValues[ownerUuid] and _GLL.PoseValues[ownerUuid]['Root_M_Trans']
    local pose = (pv and pv.HumanValue) or { 0, 0, 0 }
    local localOff = { 0, 0, 0 }
    for i = 1, 3 do
        localOff[ORIGIN_MAP[i]] = ORIGIN_SIGN[i] * pose[i]
    end
    local off = Ext.Math.QuatRotate(t.RotationQuat, localOff)

    return {
        Translate = { t.Translate[1] + off[1], t.Translate[2] + off[2], t.Translate[3] + off[3] },
        RotationQuat = { t.RotationQuat[1], t.RotationQuat[2], t.RotationQuat[3], t.RotationQuat[4] },
        Scale = { 1, 1, 1 },
    }
end

local function createOriginJoint(ownerUuid)
    local tr = originTransform(ownerUuid)
    if not tr then return end
    Ch.CreateJoint:RequestToServer({ uuid = ownerUuid }, function(jointUuid)
        if not jointUuid or BoneGizmo.ownerUuid ~= ownerUuid then return end
        local tries = 30
        local function tryRegister()
            if BoneGizmo.ownerUuid ~= ownerUuid then return end
            if Ext.Entity.Get(jointUuid) then
                registerCustomJoint(ownerUuid, ORIGIN_NAME, jointUuid, tr)
            elseif tries > 0 then
                tries = tries - 1
                Helpers.Timer:OnTicks(5, tryRegister)
            end
        end
        Helpers.Timer:OnTicks(5, tryRegister)
    end)
end

local ORIGIN_EPS = 0.001

local function originDiffers(jointUuid, tr)
    local cur = GetJointTransform(jointUuid)
    if not cur or not cur.Translate then return true end
    local a, b = cur.Translate, tr.Translate
    return math.abs(a[1] - b[1]) > ORIGIN_EPS
        or math.abs(a[2] - b[2]) > ORIGIN_EPS
        or math.abs(a[3] - b[3]) > ORIGIN_EPS
end

local function updateOriginJoint()
    local uuid = BoneGizmo.customJoints and BoneGizmo.customJoints[ORIGIN_NAME]
    if not uuid or UnderEditing[ORIGIN_NAME] then return end
    local tr = originTransform(BoneGizmo.ownerUuid)
    if tr and originDiffers(uuid, tr) then
        SetJointTransform(tr, BoneGizmo.ownerUuid, ORIGIN_NAME, uuid)
    end
end

function UpdateJoints(entity)
    if not BoneGizmo.ownerUuid then return end
    local allTransforms = GetAllCollidersPosition(entity or BoneGizmo.dummy)
    local transforms = allTransforms and allTransforms[BoneGizmo.ownerUuid]
    if not transforms then return end

    for boneName, jointUuid in pairs(BoneGizmo.joints) do
        if not UnderEditing[boneName] then
            local transform = transforms[boneName]
            if transform and transformsDiffer(BoneGizmo.transformCache[boneName], transform) then
                local visual = twistVisualTransform(transforms, boneName, transform)
                if SetJointTransform(visual, BoneGizmo.ownerUuid, boneName, jointUuid) then
                    BoneGizmo.transformCache[boneName] = copyTransform(transform)
                end
            end
        end
    end
    BoneGizmo.currentTransforms = transforms
    updateFingerHandles(transforms)
    updateOriginJoint()
    SetJointsScale()
    SetJointsColor()
end



function JointLoopStop()
    Utils:SubUnsubToTick(0, BoneGizmo.syncTickKey)
end



local function startJointLoop()
    Utils:SubUnsubToTick(1, BoneGizmo.syncTickKey, function()
        BoneGizmo.syncTickCount = BoneGizmo.syncTickCount + 1
        if BoneGizmo.syncTickCount >= Settings.bzTickInterval then
            BoneGizmo.syncTickCount = 0
            if BoneGizmo.dummy then UpdateJoints(BoneGizmo.dummy) end
        end
    end)
end



local function registerJoint(ownerUuid, boneName, jointUuid, transform, transforms)
    local joint = Ext.Entity.Get(jointUuid)
    if not joint then return false end

    BoneGizmo.joints[boneName] = jointUuid
    JointCharacterBoneMap[ownerUuid] = JointCharacterBoneMap[ownerUuid] or {}
    JointCharacterBoneMap[ownerUuid][boneName] = jointUuid
    JointUuidBoneNameMap[jointUuid] = boneName
    JointUuidEntityMap[jointUuid] = joint
    BoneNameJointUuidMap[boneName] = jointUuid
    AvailableJoint[jointUuid] = false
    local visual = twistVisualTransform(transforms, boneName, transform)
    if SetJointTransform(visual, ownerUuid, boneName, jointUuid) then
        BoneGizmo.transformCache[boneName] = copyTransform(transform)
    end
    return true
end


local AllowedBonesTempGarbo = {
    ['Root_M'] = true,
    ['Spine1_M'] = true,
    ['Spine2_M'] = true,
    ['Chest_M'] = true,
    ['Neck_M'] = true,
    ['Head_M'] = true,
    ['Scapula_L'] = true,
    ['Shoulder_L'] = true,
    ['Shoulder_L_Twist_01'] = true,
    ['Shoulder_L_Twist_02'] = true,
    ['Shoulder_Twist_L'] = true,
    ['Elbow_L'] = true,
    ['Elbow_Twist_L'] = true,
    ['Wrist_L'] = true,
    ['Scapula_R'] = true,
    ['Shoulder_R'] = true,
    ['Shoulder_R_Twist_01'] = true,
    ['Shoulder_R_Twist_02'] = true,
    ['Shoulder_Twist_R'] = true,
    ['Elbow_R'] = true,
    ['Elbow_Twist_R'] = true,
    ['Wrist_R'] = true,
    ['ThumbFinger1_L'] = true,
    ['ThumbFinger2_L'] = true,
    ['ThumbFinger3_L'] = true,
    ['IndexFinger1_L'] = true,
    ['IndexFinger2_L'] = true,
    ['IndexFinger3_L'] = true,
    ['MiddleFinger1_L'] = true,
    ['MiddleFinger2_L'] = true,
    ['MiddleFinger3_L'] = true,
    ['RingFinger0_L'] = true,
    ['RingFinger1_L'] = true,
    ['RingFinger2_L'] = true,
    ['RingFinger3_L'] = true,
    ['PinkyFinger0_L'] = true,
    ['PinkyFinger1_L'] = true,
    ['PinkyFinger2_L'] = true,
    ['PinkyFinger3_L'] = true,
    ['ThumbFinger1_R'] = true,
    ['ThumbFinger2_R'] = true,
    ['ThumbFinger3_R'] = true,
    ['IndexFinger1_R'] = true,
    ['IndexFinger2_R'] = true,
    ['IndexFinger3_R'] = true,
    ['MiddleFinger1_R'] = true,
    ['MiddleFinger2_R'] = true,
    ['MiddleFinger3_R'] = true,
    ['RingFinger0_R'] = true,
    ['RingFinger1_R'] = true,
    ['RingFinger2_R'] = true,
    ['RingFinger3_R'] = true,
    ['PinkyFinger0_R'] = true,
    ['PinkyFinger1_R'] = true,
    ['PinkyFinger2_R'] = true,
    ['PinkyFinger3_R'] = true,
    ['Hip_L'] = true,
    ['Hip_L_Twist_01'] = true,
    ['Hip_L_Twist_02'] = true,
    ['Knee_L'] = true,
    ['Ankle_L'] = true,
    ['Toes_L'] = true,
    ['Hip_R'] = true,
    ['Hip_R_Twist_01'] = true,
    ['Hip_R_Twist_02'] = true,
    ['Knee_R'] = true,
    ['Ankle_R'] = true,
    ['Toes_R'] = true,
    -- ['Penis1_M'] = true,
    -- ['Dummy_Root'] = true,
}


function CreateJoints(entity)
    if not entity then return end
    local ownerUuid = getDummyOwnerUuid(entity)

    -- DPrint('CreateJoints')
    -- DPrint(ownerUuid)

    local allTransforms = GetAllCollidersPosition(entity)

    -- DPrint('allTransforms')
    -- DDump(allTransforms)

    local transforms = allTransforms and allTransforms[ownerUuid]

    if not ownerUuid or not transforms then return end

    resetLocalRegistry()
    BoneGizmo.ownerUuid = ownerUuid
    BoneGizmo.dummy = entity
    JointCharacterBoneMap[ownerUuid] = {}

    for boneName, transform in pairs(transforms) do
        if AllowedBonesTempGarbo[boneName] then
            Ch.CreateJoint:RequestToServer({ uuid = ownerUuid }, function(jointUuid)
                if not jointUuid or BoneGizmo.ownerUuid ~= ownerUuid then return end
                Helpers.Timer:OnTicks(5, function()
                    registerJoint(ownerUuid, boneName, jointUuid, transform, transforms)
                end)
            end)
        end
    end
    if _GLL.States.fingerHandles then
        createFingerHandles(ownerUuid, transforms)
    end
    createOriginJoint(ownerUuid)
    -- DPrint('startJointLoop')
    startJointLoop()
end



function JointLoopOnce(entity)
    CreateJoints(entity)
end



function SetJointTransformForBone(boneName)
    local jointUuid = BoneGizmo.joints[boneName]
    if not jointUuid then return end
    local allTransforms = GetAllCollidersPosition(BoneGizmo.dummy)
    local transforms = allTransforms and allTransforms[BoneGizmo.ownerUuid]
    local transform = transforms and transforms[boneName]
    if transform then
        SetJointTransform(twistVisualTransform(transforms, boneName, transform), BoneGizmo.ownerUuid, boneName, jointUuid)
    end
end


function ResetAllJoints()
    JointLoopStop()
    resetLocalRegistry()
end



function DeleteJoint()
    JointLoopStop()
    Ch.DeleteJoints:SendToServer({})
    resetLocalRegistry()
end



function RayCastCollider()
    local ray = Screen:ScreenToWorldRay()
    return ray and ray:IntersectAll(_, PHYS_TYPE, PHYS_FLAG, PHYS_FLAG_EXCLUDE) or nil
end



function GetSelectedColliderJointEntity()
    if not BoneGizmo.ownerUuid then return nil end
    local hit = RayCastCollider()
    local shapes = hit and hit[1] and hit[1].Position and hit[1].Position[1] and hit[1].Position[1].Shapes
    if not shapes then return nil end

    for _, shape in ipairs(shapes) do
        local physicsEntity = shape.PhysicsObject and shape.PhysicsObject.Entity
        if physicsEntity and physicsEntity.Dummy then
            local ownerUuid = Entity:GetUuid(physicsEntity.Dummy.Entity)
            if ownerUuid == BoneGizmo.ownerUuid then
                return BoneGizmo.joints[shape.Name]
            end
        end
    end
    return nil
end

function SelectOriginJoint()
    local uuid = BoneGizmo.customJoints and BoneGizmo.customJoints['Origin_M']
    if not uuid then
        DPrint('[ORIGIN] джоинт ещё не зарегистрирован')
        return
    end
    if _GLL.boneGizmo then
        _GLL.boneGizmo:SetSpace('World')
        _GLL.boneGizmo:SetMode('Move')
        _GLL.States.gizmoMode = 'Move'
        _GLL.boneGizmo:Select({ uuid })
    end
    E.txtSelectedBone.Label = 'Origin_M'
end

function GizmoSelect(jointUuid)
    local jointUuid = jointUuid or GetSelectedColliderJointEntity()
    local handle = GetSelectedFingerHandle()
    if handle and _GLL.boneGizmo then
        _GLL.boneGizmo:SetSpace('World')
        _GLL.boneGizmo:SetMode('Move')
        _GLL.States.gizmoMode = 'Move'
        _GLL.boneGizmo:Select({ handle })
        E.txtSelectedBone.Label = BoneGizmo.customNames[handle]
        return handle
    end
    BoneGizmo.highlightBone = jointUuid and JointUuidBoneNameMap[jointUuid] or nil
    SetJointsColor()

    if not jointUuid or not _GLL.boneGizmo then return nil end

    local boneName = JointUuidBoneNameMap[jointUuid]

    if _GLL.boneGizmo.Destroyed then
        _GLL.boneGizmo = API.CreateManipulator({
            GizmoSize = 0.06,
            QuadInset = 0.3,
            QuadSize = 0.1
        })
        _GLL.boneGizmo:SetSpace('Local')
    end

    if _GLL.States.gizmoMode == 'Move' and
        (boneName == 'Wrist_L'
            or boneName == 'Wrist_R'
            or boneName == 'Ankle_L'
            or boneName == 'Ankle_R')
    then
        _GLL.boneGizmo:SetSpace('World')
    else
        _GLL.boneGizmo:SetSpace('Local')
    end

    _GLL.boneGizmo:Select({jointUuid})
    E.txtSelectedBone.Label = boneName
    _GLL.selectedBone = boneName
    return jointUuid
end


function GizmoCycleMode()
    if _GLL.boneGizmo then _GLL.boneGizmo:CycleMode() end
end



function AddBoneToSelection()
    local jointUuid = GetSelectedColliderJointEntity()
    if jointUuid and _GLL.boneGizmo then _GLL.boneGizmo:AddTarget(jointUuid) end
end



function ReplicateTransform(entity, transform)
    local uuid = Entity:GetUuid(entity)
    if uuid then Ch.ReplicateTransform:SendToServer({ uuid = uuid, Transform = transform }) end
end



function PopulateJointUuidEntityMap(jointUuid)
    JointUuidEntityMap[jointUuid] = Ext.Entity.Get(jointUuid)
end



function SetJointsScale(s)
    local s = Settings.jointScale or 0.4
    for k, v in pairs(JointUuidEntityMap) do
        if HasVisual(v) then
            v.Visual.Visual:SetWorldScale({s, s, s})
        end
    end
end


--- TBD: USE AS ALLOWED BONES AS WELL (PROBABLY)
BoneColors = {
    ['Root_M']    = { 1.00, 0.84, 0.00, 1 },
    ['Spine1_M']  = { 1.00, 0.84, 0.00, 1 },
    ['Spine2_M']  = { 1.00, 0.84, 0.00, 1 },
    ['Chest_M']   = { 1.00, 0.84, 0.00, 1 },
    ['Neck_M']    = { 1.00, 0.84, 0.00, 1 },
    ['Head_M']    = { 1.00, 0.84, 0.00, 1 },

    ['Scapula_L']             = { 0.00, 0.90, 0.90, 1 },
    ['Shoulder_L']            = { 0.00, 0.90, 0.90, 1 },
    ['Shoulder_L_Twist_01']   = { 0.00, 0.90, 0.90, 1 },
    ['Shoulder_L_Twist_02']   = { 0.00, 0.90, 0.90, 1 },
    ['Shoulder_Twist_L']      = { 0.00, 0.90, 0.90, 1 },
    ['Elbow_L']               = { 0.00, 0.90, 0.90, 1 },
    ['Elbow_Twist_L']         = { 0.00, 0.90, 0.90, 1 },
    ['Wrist_L']               = { 0.00, 0.90, 0.90, 1 },

    ['Scapula_R']             = { 0.00, 0.35, 0.60, 1 },
    ['Shoulder_R']            = { 0.00, 0.35, 0.60, 1 },
    ['Shoulder_R_Twist_01']   = { 0.00, 0.35, 0.60, 1 },
    ['Shoulder_R_Twist_02']   = { 0.00, 0.35, 0.60, 1 },
    ['Shoulder_Twist_R']      = { 0.00, 0.35, 0.60, 1 },
    ['Elbow_R']               = { 0.00, 0.35, 0.60, 1 },
    ['Elbow_Twist_R']         = { 0.00, 0.35, 0.60, 1 },
    ['Wrist_R']               = { 0.00, 0.35, 0.60, 1 },

    ['ThumbFinger1_L']   = { 0.40, 0.70, 1.00, 1 },
    ['ThumbFinger2_L']   = { 0.34, 0.60, 0.88, 1 },
    ['ThumbFinger3_L']   = { 0.28, 0.50, 0.76, 1 },

    ['IndexFinger1_L']   = { 0.10, 0.60, 1.00, 1 },
    ['IndexFinger2_L']   = { 0.08, 0.51, 0.88, 1 },
    ['IndexFinger3_L']   = { 0.06, 0.42, 0.76, 1 },

    ['MiddleFinger1_L']  = { 0.00, 0.35, 0.95, 1 },
    ['MiddleFinger2_L']  = { 0.00, 0.29, 0.83, 1 },
    ['MiddleFinger3_L']  = { 0.00, 0.23, 0.71, 1 },

    ['RingFinger0_L']    = { 0.10, 0.15, 0.70, 1 },
    ['RingFinger1_L']    = { 0.08, 0.12, 0.60, 1 },
    ['RingFinger2_L']    = { 0.06, 0.09, 0.50, 1 },
    ['RingFinger3_L']    = { 0.04, 0.06, 0.40, 1 },

    ['PinkyFinger0_L']   = { 0.55, 0.70, 0.90, 1 },
    ['PinkyFinger1_L']   = { 0.47, 0.60, 0.78, 1 },
    ['PinkyFinger2_L']   = { 0.39, 0.50, 0.66, 1 },
    ['PinkyFinger3_L']   = { 0.31, 0.40, 0.54, 1 },

    ['ThumbFinger1_R']   = { 1.00, 0.60, 0.50, 1 },
    ['ThumbFinger2_R']   = { 0.88, 0.52, 0.44, 1 },
    ['ThumbFinger3_R']   = { 0.76, 0.44, 0.38, 1 },

    ['IndexFinger1_R']   = { 1.00, 0.35, 0.25, 1 },
    ['IndexFinger2_R']   = { 0.88, 0.30, 0.22, 1 },
    ['IndexFinger3_R']   = { 0.76, 0.25, 0.19, 1 },

    ['MiddleFinger1_R']  = { 0.95, 0.10, 0.10, 1 },
    ['MiddleFinger2_R']  = { 0.83, 0.08, 0.08, 1 },
    ['MiddleFinger3_R']  = { 0.71, 0.06, 0.06, 1 },

    ['RingFinger0_R']    = { 0.65, 0.08, 0.15, 1 },
    ['RingFinger1_R']    = { 0.55, 0.06, 0.12, 1 },
    ['RingFinger2_R']    = { 0.45, 0.04, 0.09, 1 },
    ['RingFinger3_R']    = { 0.35, 0.02, 0.06, 1 },

    ['PinkyFinger0_R']   = { 1.00, 0.50, 0.45, 1 },
    ['PinkyFinger1_R']   = { 0.88, 0.44, 0.40, 1 },
    ['PinkyFinger2_R']   = { 0.76, 0.38, 0.35, 1 },
    ['PinkyFinger3_R']   = { 0.64, 0.32, 0.30, 1 },

    ['Hip_L']            = { 0.40, 1.00, 0.20, 1 },
    ['Hip_L_Twist_01']   = { 0.40, 1.00, 0.20, 1 },
    ['Hip_L_Twist_02']   = { 0.40, 1.00, 0.20, 1 },
    ['Knee_L']           = { 0.40, 1.00, 0.20, 1 },
    ['Ankle_L']          = { 0.40, 1.00, 0.20, 1 },
    ['Toes_L']           = { 0.40, 1.00, 0.20, 1 },

    ['Hip_R']            = { 0.10, 0.45, 0.05, 1 },
    ['Hip_R_Twist_01']   = { 0.10, 0.45, 0.05, 1 },
    ['Hip_R_Twist_02']   = { 0.10, 0.45, 0.05, 1 },
    ['Knee_R']           = { 0.10, 0.45, 0.05, 1 },
    ['Ankle_R']          = { 0.10, 0.45, 0.05, 1 },
    ['Toes_R']           = { 0.10, 0.45, 0.05, 1 },
    ['Toes_R']           = { 0.10, 0.45, 0.05, 1 },

}


-- getBoneSide(boneName)
-- function SetJointsColor()
--     for k, v in pairs(JointUuidBoneNameMap) do
--         local ent = Ext.Entity.Get(k)
--         if  BoneColors[v] and HasVisual(ent) then
--             ent.Visual.Visual.ObjectDescs[1].Renderable.ActiveMaterial:SetVector4('Color', BoneColors[v])
--         end
--     end
-- end

local JOINT_IDLE_COLOR = { 1.0, 1.0, 1.0, 0.25 }
local JOINT_SELECTED_COLOR = { 1.0, 0.95, 0.30, 1.0 }

local function sideOf(name)
    return name:match('_([LR])_') or name:match('_([LR])$')
end

local function filterSide(list, side)
    local out = {}
    for _, name in ipairs(list) do
        if sideOf(name) == side then
            table.insert(out, name)
        end
    end
    return out
end

local function armWithFingers(side)
    local out = filterSide(BodyBones.Arms, side)
    for _, name in ipairs(filterSide(BodyBones.Hands, side)) do
        table.insert(out, name)
    end
    return out
end

local function chainForBone(boneName)
    if not boneName or not BodyBones then return nil end

    for _, name in ipairs(BodyBones.Spine) do
        if name == boneName then
            return BodyBones.Spine
        end
    end

    local side = sideOf(boneName)
    if not side then return nil end

    for _, name in ipairs(BodyBones.Arms) do
        if name == boneName then
            return armWithFingers(side)
        end
    end
    for _, name in ipairs(BodyBones.Hands) do
        if name == boneName then
            return armWithFingers(side)
        end
    end

    for _, name in ipairs(BodyBones.Legs) do
        if name == boneName then
            return filterSide(BodyBones.Legs, side)
        end
    end

    return nil
end

local HIGHLIGHT_FROM = { 1.00, 0.95, 0.30, 1 }
local HIGHLIGHT_TO   = { 1.00, 0.35, 0.10, 1 }

local function lerpColor(a, b, t)
    return {
        a[1] + (b[1] - a[1]) * t,
        a[2] + (b[2] - a[2]) * t,
        a[3] + (b[3] - a[3]) * t,
        a[4] + (b[4] - a[4]) * t,
    }
end

local function shadeOf(c, k)
    return { c[1] * k, c[2] * k, c[3] * k, c[4] }
end

local function lerpColor(a, b, t)
    return {
        a[1] + (b[1] - a[1]) * t,
        a[2] + (b[2] - a[2]) * t,
        a[3] + (b[3] - a[3]) * t,
        a[4] + (b[4] - a[4]) * t,
    }
end

local function isFinger(name)
    return name:match('Finger') ~= nil
end

local BRIGHTNESS = 1
local SHADE_END  = 0.15

local function brightOf(c, k)
    return {
        math.min(1, c[1] * k),
        math.min(1, c[2] * k),
        math.min(1, c[3] * k),
        c[4],
    }
end

local PART_HUE = {
    Spine = { 0.11, 0.20 },
    ArmL  = { 0.48, 0.72 },
    ArmR  = { 0.78, 1.00 },
    LegL  = { 0.24, 0.60 },
    LegR  = { 0.02, 0.28 },
}

local function hsvToRgb(h, s, v)
    local i = math.floor(h * 6) % 6
    local f = h * 6 - math.floor(h * 6)
    local p = v * (1 - s)
    local q = v * (1 - s * f)
    local t = v * (1 - s * (1 - f))
    local r, g, b
    if i == 0 then r, g, b = v, t, p
    elseif i == 1 then r, g, b = q, v, p
    elseif i == 2 then r, g, b = p, v, t
    elseif i == 3 then r, g, b = p, q, v
    elseif i == 4 then r, g, b = t, p, v
    else r, g, b = v, p, q end
    return { r, g, b, 1 }
end

local function partOf(name)
    if name:match('Root_M') or name:match('Spine') or name:match('Chest')
        or name:match('Neck') or name:match('Head') then
        return 'Spine'
    end
    local side = sideOf(name)
    if name:match('Hip') or name:match('Knee') or name:match('Ankle') or name:match('Toes') then
        return side == 'L' and 'LegL' or 'LegR'
    end
    if side == 'L' then return 'ArmL' end
    if side == 'R' then return 'ArmR' end
    return nil
end

local HANDLE_COLORS = {
    All    = { 1.00, 1.00, 1.00, 1 },
    Thumb  = { 1.00, 0.60, 0.20, 1 },
    Index  = { 0.20, 0.90, 0.30, 1 },
    Middle = { 0.20, 0.60, 1.00, 1 },
    Ring   = { 0.80, 0.30, 1.00, 1 },
    Pinky  = { 1.00, 0.30, 0.60, 1 },
}

local function setHandleColors()
    for jointUuid, key in pairs(BoneGizmo.customNames or {}) do
        local kind = key:match('^Fingers_(%a+)_')
        local ent = Ext.Entity.Get(jointUuid)
        if kind and HANDLE_COLORS[kind] and ent and HasVisual(ent) then
            ent.Visual.Visual.ObjectDescs[1].Renderable.ActiveMaterial:SetVector4('Color', HANDLE_COLORS[kind])
        end
    end
end

function SetJointsColor()
    local chain = chainForBone(BoneGizmo.highlightBone) or {}
    local color = {}

    local body = {}
    for _, name in ipairs(chain) do
        if not isFinger(name) then
            table.insert(body, name)
        end
    end

    local n = #body
    for i, name in ipairs(body) do
        local part = partOf(name)
        local range = part and PART_HUE[part]
        if range then
            local t = n > 1 and (i - 1) / (n - 1) or 0
            local h = range[1] + (range[2] - range[1]) * t
            local v = (i % 2 == 0) and 0.6 or 1.0
            color[name] = hsvToRgb(h, 1.0, v)
        end
    end

    for _, name in ipairs(chain) do
        if isFinger(name) and BoneColors[name] then
            color[name] = BoneColors[name]
        end
    end

    for jointUuid, boneName in pairs(JointUuidBoneNameMap) do
        local ent = Ext.Entity.Get(jointUuid)
        if ent and HasVisual(ent) then
            local mat = ent.Visual.Visual.ObjectDescs[1].Renderable.ActiveMaterial
            mat:SetVector4('Color', color[boneName] or JOINT_IDLE_COLOR)
        end
    end
    setHandleColors()
end