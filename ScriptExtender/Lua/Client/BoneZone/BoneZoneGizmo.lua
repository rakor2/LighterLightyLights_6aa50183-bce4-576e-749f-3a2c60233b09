local PHYS_FLAG = Ext.Enums.PhysicsGroupFlags.Group08 | Ext.Enums.PhysicsGroupFlags.Item
local PHYS_TYPE = Ext.Enums.PhysicsType.Dynamic | Ext.Enums.PhysicsType.Static
local PHYS_FLAG_EXCLUDE = 0
local JOINT_VISUAL_ROTATION = Ext.Math.QuatRotateAxisAngle({ 0, 0, 0, 1 }, { 0, 1, 0 }, math.rad(90))
local HANDLE_TYPE = Ext.Enums.PhysicsType.Dynamic
local HANDLE_FLAG = Ext.Enums.PhysicsGroupFlags.Item
local POSITION_EPS = 0.0001
local ORIGIN_EPS = 0.001
local FINGER_KINDS = { 'All', 'Thumb', 'Index', 'Middle', 'Ring', 'Pinky' }
local FINGER_HANDLE_UP = 0.18
local FINGER_HANDLE_STEP = 0.03
local FINGER_HANDLE_BACK = 0.13

ORIGIN_MAP = { 2, 3, 1 }
ORIGIN_SIGN = { 1, -1, -1 }

UnderEditing = {}
JointCharacterBoneMap = {}
AvailableJoint = {}
JointUuidBoneNameMap = {}
JointUuidEntityMap = {}
BoneNameJointUuidMap = {}

BoneGizmo = BoneGizmo or {}
BoneGizmo.ownerUuid = nil
BoneGizmo.dummy = nil
BoneGizmo.joints = BoneGizmo.joints or {}
BoneGizmo.customJoints = BoneGizmo.customJoints or {}
BoneGizmo.customNames = BoneGizmo.customNames or {}
BoneGizmo.currentTransforms = nil
BoneGizmo.syncTickKey = 'LL_BoneGizmoSync'
BoneGizmo.syncTickCount = 0
BoneGizmo.SyncIntervalTicks = Settings.bzTickInterval or 10

local fingerFrames = {}

local ALLOWED_BONES = {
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
}

local TWIST_MID = {
    Shoulder_L_Twist_01 = { 'Shoulder_L', 'Shoulder_L_Twist_02' },
    Shoulder_R_Twist_01 = { 'Shoulder_R', 'Shoulder_R_Twist_02' },
    Hip_L_Twist_01      = { 'Hip_L', 'Hip_L_Twist_02' },
    Hip_R_Twist_01      = { 'Hip_R', 'Hip_R_Twist_02' },
}

local function copy3(v)
    return { v[1], v[2], v[3] }
end

local function copy4(v)
    return { v[1], v[2], v[3], v[4] }
end

local function unit3(v)
    local l = math.sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3])
    if l < POSITION_EPS then return nil end
    return { v[1] / l, v[2] / l, v[3] / l }
end

local function pointDistance2(a, b)
    local dx, dy, dz = a[1] - b[1], a[2] - b[2], a[3] - b[3]
    return dx * dx + dy * dy + dz * dz
end

local function jointScale()
    local s = Settings.jointScale or 0.4
    return { s, s, s }
end

local function visualOf(tr)
    return {
        Translate = copy3(tr.Translate),
        RotationQuat = Ext.Math.QuatMul(tr.RotationQuat, JOINT_VISUAL_ROTATION),
        Scale = jointScale(),
    }
end

local function jointNeedsUpdate(jointUuid, tr)
    local cur = GetJointTransform(jointUuid)
    if not cur or not cur.Translate or not cur.RotationQuat then return true end
    local want = visualOf(tr)
    for i = 1, 3 do
        if math.abs(cur.Translate[i] - want.Translate[i]) > POSITION_EPS then return true end
    end
    local dot = 0
    for i = 1, 4 do
        dot = dot + cur.RotationQuat[i] * want.RotationQuat[i]
    end
    return math.abs(dot) < 0.9999
end

local function resetRegistry()
    UnderEditing = {}
    JointCharacterBoneMap = {}
    AvailableJoint = {}
    JointUuidBoneNameMap = {}
    JointUuidEntityMap = {}
    BoneNameJointUuidMap = {}
    BoneGizmo.joints = {}
    BoneGizmo.customJoints = {}
    BoneGizmo.customNames = {}
    BoneGizmo.currentTransforms = nil
    BoneGizmo.ownerUuid = nil
    BoneGizmo.dummy = nil
    fingerFrames = {}
end

function isUnderEditing(boneName)
    return UnderEditing[boneName] == true
end

function RayCastAllColliders(entity)
    if not entity or not entity.Transform then return nil end
    local translate = entity.Visual.Visual.WorldTransform.Translate
    return Ext.Level.TestSphere(translate, 1, PHYS_TYPE, PHYS_FLAG, PHYS_FLAG_EXCLUDE)
end

function GetAllCollidersPosition(entity)
    local hit = RayCastAllColliders(entity)
    if not hit or not hit.Shapes then return nil end
    local result = {}
    for _, hitShape in pairs(hit.Shapes) do
        local physicsEntity = hitShape.PhysicsObject and hitShape.PhysicsObject.Entity
        if physicsEntity and physicsEntity.Dummy then
            local ownerUuid = Entity:GetUuid(physicsEntity.Dummy.Entity)
            if ownerUuid then
                result[ownerUuid] = result[ownerUuid] or {}
                for _, shape in pairs(hitShape.PhysicsObject.Shapes or {}) do
                    if shape.Name and shape.Translate and shape.Rotation and shape.Scale then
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

function SetJointTransform(transform, ownerUuid, name, jointUuid)
    local joint = JointUuidEntityMap[jointUuid] or Ext.Entity.Get(jointUuid)
    local objectDescs = joint and joint.Visual and joint.Visual.Visual and joint.Visual.Visual.ObjectDescs
    local renderable = objectDescs and objectDescs[1] and objectDescs[1].Renderable
    if not renderable or not transform then return false end

    JointUuidEntityMap[jointUuid] = joint
    local visual = visualOf(transform)
    renderable.WorldTransform = visual
    Ext.OnNextTick(function()
        ReplicateTransform(joint, visual)
    end)
    return true
end

function GetJointTransform(jointUuid)
    local joint = JointUuidEntityMap[jointUuid] or Ext.Entity.Get(jointUuid)
    local objectDescs = joint and joint.Visual and joint.Visual.Visual and joint.Visual.Visual.ObjectDescs
    local renderable = objectDescs and objectDescs[1] and objectDescs[1].Renderable
    return renderable and renderable.WorldTransform or nil
end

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

local function qconj(q)
    return { -q[1], -q[2], -q[3], q[4] }
end

local function fingerLocalLine(transforms, side)
    local wrist = transforms['Wrist_' .. side]
    local elbow = transforms['Elbow_' .. side]
    if not wrist then return nil end

    local dir = nil
    if elbow then
        dir = unit3({
            wrist.Translate[1] - elbow.Translate[1],
            wrist.Translate[2] - elbow.Translate[2],
            wrist.Translate[3] - elbow.Translate[3],
        })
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

    fingerFrames[side] = fingerFrames[side] or fingerLocalLine(transforms, side)
    local line = fingerFrames[side]
    if not line then return nil end

    local idx = 1
    for i, k in ipairs(FINGER_KINDS) do
        if k == kind then idx = i end
    end
    local along = (idx - 3.5) * FINGER_HANDLE_STEP + FINGER_HANDLE_BACK

    local localOff = {
        line.dir[1] * along + line.up[1] * FINGER_HANDLE_UP,
        line.dir[2] * along + line.up[2] * FINGER_HANDLE_UP,
        line.dir[3] * along + line.up[3] * FINGER_HANDLE_UP,
    }
    local off = Ext.Math.QuatRotate(wrist.RotationQuat, localOff)

    local p = wrist.Translate
    return {
        Translate = { p[1] + off[1], p[2] + off[2], p[3] + off[3] },
        RotationQuat = { 0, 0, 0, 1 },
        Scale = { 1, 1, 1 },
    }
end

local function registerCustomJoint(ownerUuid, name, jointUuid, transform)
    local joint = Ext.Entity.Get(jointUuid)
    if not joint then return false end
    BoneGizmo.customJoints[name] = jointUuid
    BoneGizmo.customNames[jointUuid] = name
    JointUuidEntityMap[jointUuid] = joint
    return SetJointTransform(transform, ownerUuid, name, jointUuid)
end

local function spawnCustomJoint(ownerUuid, name, transformFn)
    Ch.CreateJoint:RequestToServer({ uuid = ownerUuid }, function(jointUuid)
        if not jointUuid or BoneGizmo.ownerUuid ~= ownerUuid then return end
        local tries = 30
        local function attempt()
            if BoneGizmo.ownerUuid ~= ownerUuid then return end
            if Ext.Entity.Get(jointUuid) then
                local tr = transformFn()
                if tr then registerCustomJoint(ownerUuid, name, jointUuid, tr) end
            elseif tries > 0 then
                tries = tries - 1
                Helpers.Timer:OnTicks(5, attempt)
            end
        end
        Helpers.Timer:OnTicks(5, attempt)
    end)
end

local function createFingerHandles(ownerUuid, transforms)
    fingerFrames = {}
    for _, side in ipairs({ 'L', 'R' }) do
        for _, kind in ipairs(FINGER_KINDS) do
            local key = 'Fingers_' .. kind .. '_' .. side
            if fingerHandleTransform(transforms, key) then
                spawnCustomJoint(ownerUuid, key, function()
                    return fingerHandleTransform(BoneGizmo.currentTransforms or transforms, key)
                end)
            end
        end
    end
end

function ResetFingerHandle(key)
    local uuid = BoneGizmo.customJoints[key]
    local tr = uuid and BoneGizmo.currentTransforms and fingerHandleTransform(BoneGizmo.currentTransforms, key)
    if tr then SetJointTransform(tr, BoneGizmo.ownerUuid, key, uuid) end
end

function SelectFingerHandle(key)
    local uuid = BoneGizmo.customJoints[key]
    if not uuid or not _GLL.boneGizmo then return end
    _GLL.boneGizmo:SetSpace('World')
    _GLL.boneGizmo:SetMode('Move')
    _GLL.States.gizmoMode = 'Move'
    _GLL.boneGizmo:Select({ uuid })
    E.txtSelectedBone.Label = key
end

function GetSelectedFingerHandle()
    local ray = Screen:ScreenToWorldRay()
    local hits = ray and ray:IntersectAll(_, HANDLE_TYPE, HANDLE_FLAG, PHYS_FLAG_EXCLUDE)
    if not hits then return nil end

    local bestUuid, bestD = nil, 0.1 * 0.1
    for _, hit in ipairs(hits) do
        local shapes = hit.Position and hit.Position[1] and hit.Position[1].Shapes or {}
        for _, s in ipairs(shapes) do
            if s.Name == 'BZ_Joint' and s.PhysicsObject and s.PhysicsObject.Entity then
                local uuid = Entity:GetUuid(s.PhysicsObject.Entity)
                if uuid and BoneGizmo.customNames[uuid] then return uuid end

                for jUuid in pairs(BoneGizmo.customNames) do
                    local tr = GetJointTransform(jUuid)
                    if tr and tr.Translate then
                        local d = pointDistance2(tr.Translate, s.Translate)
                        if d < bestD then bestD, bestUuid = d, jUuid end
                    end
                end
            end
        end
    end
    return bestUuid
end

local function originBaseTransform(ownerUuid)
    local visual = BoneGizmo.dummy and BoneGizmo.dummy.Visual and BoneGizmo.dummy.Visual.Visual
    local wt = visual and visual.WorldTransform
    if wt and wt.Translate and wt.RotationQuat then return wt end
    local ent = Ext.Entity.Get(ownerUuid)
    return ent and ent.Transform and ent.Transform.Transform or nil
end

local function originTransform(ownerUuid)
    local t = originBaseTransform(ownerUuid)
    if not t then return nil end

    local pv = _GLL.PoseValues and _GLL.PoseValues[ownerUuid] and _GLL.PoseValues[ownerUuid]['Root_M_Trans']
    local pose = pv and pv.HumanValue or { 0, 0, 0 }
    local localOff = { 0, 0, 0 }
    for i = 1, 3 do
        localOff[ORIGIN_MAP[i]] = ORIGIN_SIGN[i] * pose[i]
    end
    local off = Ext.Math.QuatRotate(t.RotationQuat, localOff)

    return {
        Translate = { t.Translate[1] + off[1], t.Translate[2] + off[2], t.Translate[3] + off[3] },
        RotationQuat = copy4(t.RotationQuat),
        Scale = { 1, 1, 1 },
    }
end

local function createOriginJoint(ownerUuid)
    spawnCustomJoint(ownerUuid, ORIGIN_KEY, function()
        return originTransform(ownerUuid)
    end)
end

local function updateCustomJoints(transforms)
    for key, jointUuid in pairs(BoneGizmo.customJoints) do
        if not UnderEditing[key] then
            local tr
            if key == ORIGIN_KEY then
                tr = originTransform(BoneGizmo.ownerUuid)
            else
                tr = fingerHandleTransform(transforms, key)
            end
            if tr and jointNeedsUpdate(jointUuid, tr) then
                SetJointTransform(tr, BoneGizmo.ownerUuid, key, jointUuid)
            end
        end
    end
end



_GLL.States.bzPerformance = false
_GLL.States.bzLockUpdate = false



function UpdateJoints(entity)
    if not BoneGizmo.ownerUuid then return end

    -- DPrint('UpdateJoints')

    local allTransforms = GetAllCollidersPosition(entity or BoneGizmo.dummy)
    local transforms = allTransforms and allTransforms[BoneGizmo.ownerUuid]
    if not transforms then return end

    BoneGizmo.currentTransforms = transforms
    for boneName, jointUuid in pairs(BoneGizmo.joints) do
        if not UnderEditing[boneName] then
            local transform = transforms[boneName]
            if transform then
                local target = twistVisualTransform(transforms, boneName, transform)
                if jointNeedsUpdate(jointUuid, target) then
                    SetJointTransform(target, BoneGizmo.ownerUuid, boneName, jointUuid)
                end
            end
        end
    end
    updateCustomJoints(transforms)
    SetJointsColor()
end

function JointLoopStop()
    Utils:SubUnsubToTick(0, BoneGizmo.syncTickKey)
end

local function startJointLoop()
    if not _GLL.States.bzPerformance then
        Utils:SubUnsubToTick(1, BoneGizmo.syncTickKey, function()
            -- DPrint('Just tick')
            -- if not _GLL.States.bzPerformance then
                -- DPrint('Not just tick')
                BoneGizmo.syncTickCount = BoneGizmo.syncTickCount + 1
                if BoneGizmo.syncTickCount >= (Settings.bzTickInterval or 10) then
                    BoneGizmo.syncTickCount = 0
                    if BoneGizmo.dummy then UpdateJoints(BoneGizmo.dummy) end
                end
            -- end
        end)
    else
        OnTicks(30, function()
            UpdateJoints(BoneGizmo.dummy)
        end)
    end
end

local function registerBoneJoint(ownerUuid, boneName, jointUuid, transform, transforms)
    local joint = Ext.Entity.Get(jointUuid)
    if not joint then return false end

    BoneGizmo.joints[boneName] = jointUuid
    JointCharacterBoneMap[ownerUuid] = JointCharacterBoneMap[ownerUuid] or {}
    JointCharacterBoneMap[ownerUuid][boneName] = jointUuid
    JointUuidBoneNameMap[jointUuid] = boneName
    JointUuidEntityMap[jointUuid] = joint
    BoneNameJointUuidMap[boneName] = jointUuid
    AvailableJoint[jointUuid] = false
    SetJointTransform(twistVisualTransform(transforms, boneName, transform), ownerUuid, boneName, jointUuid)
    return true
end

function CreateJoints(entity)
    if not entity then return end
    local ownerUuid = getDummyOwnerUuid(entity)
    local allTransforms = GetAllCollidersPosition(entity)
    local transforms = allTransforms and ownerUuid and allTransforms[ownerUuid]
    if not transforms then return end

    resetRegistry()
    BoneGizmo.ownerUuid = ownerUuid
    BoneGizmo.dummy = entity
    BoneGizmo.currentTransforms = transforms
    JointCharacterBoneMap[ownerUuid] = {}

    for boneName, transform in pairs(transforms) do
        if ALLOWED_BONES[boneName] then
            Ch.CreateJoint:RequestToServer({ uuid = ownerUuid }, function(jointUuid)
                if not jointUuid or BoneGizmo.ownerUuid ~= ownerUuid then return end
                Helpers.Timer:OnTicks(5, function()
                    registerBoneJoint(ownerUuid, boneName, jointUuid, transform, transforms)
                end)
            end)
        end
    end

    if _GLL.States.fingerHandles then
        createFingerHandles(ownerUuid, transforms)
    end
    createOriginJoint(ownerUuid)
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
    resetRegistry()
end

function DeleteJoint()
    JointLoopStop()
    Ch.DeleteJoints:SendToServer({})
    resetRegistry()
end

function RayCastCollider()
    local ray = Screen:ScreenToWorldRay()
    return ray and ray:IntersectAll(_, PHYS_TYPE, PHYS_FLAG, PHYS_FLAG_EXCLUDE) or nil
end

function GetSelectedColliderJointEntity()
    if not BoneGizmo.ownerUuid then return nil end
    for _, hit in ipairs(RayCastCollider() or {}) do
        local shapes = hit.Position and hit.Position[1] and hit.Position[1].Shapes or {}
        for _, shape in ipairs(shapes) do
            local physicsEntity = shape.PhysicsObject and shape.PhysicsObject.Entity
            if physicsEntity and physicsEntity.Dummy then
                local ownerUuid = Entity:GetUuid(physicsEntity.Dummy.Entity)
                local joint = ownerUuid == BoneGizmo.ownerUuid and BoneGizmo.joints[shape.Name]
                if joint then return joint end
            end
        end
    end
    return nil
end

function GizmoSelect(jointUuid)
    local handle = GetSelectedFingerHandle()
    if handle and _GLL.boneGizmo then
        _GLL.boneGizmo:SetSpace('World')
        _GLL.boneGizmo:SetMode('Move')
        _GLL.States.gizmoMode = 'Move'
        _GLL.boneGizmo:Select({ handle })
        E.txtSelectedBone.Label = BoneGizmo.customNames[handle]
        return handle
    end

    local jointUuid = jointUuid or GetSelectedColliderJointEntity()
    BoneGizmo.highlightBone = jointUuid and JointUuidBoneNameMap[jointUuid] or nil
    SetJointsColor()
    if not jointUuid or not _GLL.boneGizmo then return nil end

    local boneName = JointUuidBoneNameMap[jointUuid]
    if _GLL.boneGizmo.Destroyed then
        _GLL.boneGizmo = API.CreateManipulator({
            GizmoSize = 0.06,
            QuadInset = 0.3,
            QuadSize = 0.1,
        })
    end

    local worldBone = boneName == 'Wrist_L' or boneName == 'Wrist_R' or boneName == 'Ankle_L' or boneName == 'Ankle_R'
    _GLL.boneGizmo:SetSpace((_GLL.States.gizmoMode == 'Move' and worldBone) and 'World' or 'Local')
    _GLL.boneGizmo:Select({ jointUuid })
    E.txtSelectedBone.Label = boneName
    _GLL.selectedBone = boneName
    return jointUuid
end

function SelectOriginJoint()
    local uuid = BoneGizmo.customJoints[ORIGIN_KEY]
    if not uuid or not _GLL.boneGizmo then return end
    _GLL.boneGizmo:SetSpace('World')
    _GLL.boneGizmo:SetMode('Move')
    _GLL.States.gizmoMode = 'Move'
    _GLL.boneGizmo:Select({ uuid })
    E.txtSelectedBone.Label = ORIGIN_KEY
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

local BoneColors = {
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
}

local JOINT_IDLE_COLOR = { 1.0, 1.0, 1.0, 0.25 }

local HANDLE_COLORS = {
    All    = { 1.00, 1.00, 1.00, 1 },
    Thumb  = { 1.00, 0.60, 0.20, 1 },
    Index  = { 0.20, 0.90, 0.30, 1 },
    Middle = { 0.20, 0.60, 1.00, 1 },
    Ring   = { 0.80, 0.30, 1.00, 1 },
    Pinky  = { 1.00, 0.30, 0.60, 1 },
}

local PART_HUE = {
    Spine = { 0.11, 0.20 },
    ArmL  = { 0.48, 0.72 },
    ArmR  = { 0.78, 1.00 },
    LegL  = { 0.24, 0.60 },
    LegR  = { 0.02, 0.28 },
}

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
        if name == boneName then return BodyBones.Spine end
    end

    local side = sideOf(boneName)
    if not side then return nil end

    for _, name in ipairs(BodyBones.Arms) do
        if name == boneName then return armWithFingers(side) end
    end
    for _, name in ipairs(BodyBones.Hands) do
        if name == boneName then return armWithFingers(side) end
    end
    for _, name in ipairs(BodyBones.Legs) do
        if name == boneName then return filterSide(BodyBones.Legs, side) end
    end
    return nil
end

local function isFinger(name)
    return name:match('Finger') ~= nil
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


function SetJointScale(s)
    for jointUuid, ent in pairs(JointUuidEntityMap) do
        -- local ent = Ext.Entity.Get(jointUuid)
        if ent and HasVisual(ent) then
            ent.Visual.Visual:SetWorldScale({s, s, s})
        end
    end
end