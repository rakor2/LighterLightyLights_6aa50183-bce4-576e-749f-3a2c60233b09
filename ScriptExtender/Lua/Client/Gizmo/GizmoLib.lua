gizmoLibError = false

if Mods.GizmoLib then
    Utils:StripPrefixes(Mods.LL2, Mods.GizmoLib)
    GL_GLOBALS = Mods.GizmoLib.GL_GLOBALS

    function initGizmoLibColors()
        local toolbar = GL_GLOBALS and GL_GLOBALS.TransformToolbar
        if not toolbar then return end
        toolbar.TopToolBar:SetColor('WindowBg', Style.Colors.windowBg)
        toolbar.TopToolBar:SetColor('Text', Style.Colors.textColor)
        toolbar.TopToolBar:SetColor('FrameBg', Style.Colors.frameBg)
        toolbar.TopToolBar:SetColor('TextDisabled', Style.Colors.textDisabled)
        toolbar.TopToolBar:SetColor('Button', Style.Colors.button)
        local special = Style.Colors.special or Style.Colors.button
        toolbar.CloseButton:SetColor('Button', special)
        toolbar.CloseButton:SetColor('ButtonActive', Style.Colors.buttonActive)
        toolbar.CloseButton:SetColor('ButtonHovered', Style.Colors.buttonHovered)
        Mods.GizmoLib.MCM.Set('boxsel_border_color', special)
    end


    function IsLight(uuid)
        if _GLL.LightParametersClient[uuid] then return true end
    end


    _GLL.gizmo = API.CreateManipulator()
    _GLL.boneGizmo = API.CreateManipulator({
        GizmoSize = 0.06,
        QuadInset = 0.3,
        QuadSize = 0.1
    })
    _GLL.boneGizmo:SetSpace('Local')

    local edit = { active = nil }

    local IDENT = { 0, 0, 0, 1 }
    local UP = { 0, 1, 0 }
    local RIGHT = { 1, 0, 0 }
    local MIRROR_TRANS = { -1, -1, -1 }
    ORIGIN_KEY = [[Fake_Dummy_Root]]

    local FINGER_MAX = math.rad(90)
    local FINGER_AXIS = { 0, 0, 1 }
    local FINGER_RANGE = 0.1
    local FINGER_CURL_MIN = -5.0
    local FINGER_CURL_MAX = 5.0
    local FINGER_SPREAD_MAX = math.rad(15)
    local FINGER_SPREAD_RANGE = 0.5
    local FINGER_SPREAD_AXIS = { 0, 1, 0 }
    local FINGER_PREFIX = {
        Thumb = 'ThumbFinger', Index = 'IndexFinger', Middle = 'MiddleFinger',
        Ring = 'RingFinger', Pinky = 'PinkyFinger',
    }
    local FINGER_SPREAD_BONES = {
        ThumbFinger1 = true, IndexFinger1 = true, MiddleFinger1 = true,
        RingFinger0 = true, PinkyFinger0 = true,
    }
    local FINGER_SEGMENT_FACTOR = { [0] = 0.1, [1] = 0.9, [2] = 0.6, [3] = 0.4 }
    local FINGER_THUMB_FACTOR = 0.5

    local ROOT_CHILDREN = { 'Spine1_M', 'Hip_L', 'Hip_R' }
    local SPINE_BONES = { Spine1_M = true, Spine2_M = true, Chest_M = true }
    local CHAIN_SNAP = {
        'Root_M', 'Spine1_M', 'Spine2_M', 'Chest_M',
        'Hip_L', 'Knee_L', 'Ankle_L', 'Toes_L',
        'Hip_R', 'Knee_R', 'Ankle_R', 'Toes_R',
    }

    local CHAIN_OF = {
        Wrist_L    = { chain = { 'Shoulder_L', 'Elbow_L', 'Wrist_L' }, idx = 3 },
        Wrist_R    = { chain = { 'Shoulder_R', 'Elbow_R', 'Wrist_R' }, idx = 3 },
        Ankle_L    = { chain = { 'Hip_L', 'Knee_L', 'Ankle_L' },       idx = 3 },
        Ankle_R    = { chain = { 'Hip_R', 'Knee_R', 'Ankle_R' },       idx = 3 },
        Scapula_L  = { chain = { 'Shoulder_L', 'Elbow_L', 'Wrist_L' }, idx = 0, flag = 'bzLockWrist' },
        Scapula_R  = { chain = { 'Shoulder_R', 'Elbow_R', 'Wrist_R' }, idx = 0, flag = 'bzLockWrist' },
        Shoulder_L = { chain = { 'Shoulder_L', 'Elbow_L', 'Wrist_L' }, idx = 1, flag = 'bzLockWrist' },
        Elbow_L    = { chain = { 'Shoulder_L', 'Elbow_L', 'Wrist_L' }, idx = 2, flag = 'bzLockWrist' },
        Shoulder_R = { chain = { 'Shoulder_R', 'Elbow_R', 'Wrist_R' }, idx = 1, flag = 'bzLockWrist' },
        Elbow_R    = { chain = { 'Shoulder_R', 'Elbow_R', 'Wrist_R' }, idx = 2, flag = 'bzLockWrist' },
        Hip_L      = { chain = { 'Hip_L', 'Knee_L', 'Ankle_L' },       idx = 1, flag = 'bzLockAnkle' },
        Knee_L     = { chain = { 'Hip_L', 'Knee_L', 'Ankle_L' },       idx = 2, flag = 'bzLockAnkle' },
        Hip_R      = { chain = { 'Hip_R', 'Knee_R', 'Ankle_R' },       idx = 1, flag = 'bzLockAnkle' },
        Knee_R     = { chain = { 'Hip_R', 'Knee_R', 'Ankle_R' },       idx = 2, flag = 'bzLockAnkle' },
    }

    local sessionVisuals = {}
    local writeCache = {}
    local partnerCache = {}
    local partnerVarCache = {}
    local chainNamesCache = {}
    local fingerBonesCache = {}
    local fingerInfoCache = {}
    local fingerLastCurl = {}
    local fingerLastSpread = {}
    local fingerBase = {}
    local syncPending = false

    local function copy3(v) return { v[1], v[2], v[3] } end
    local function copy4(v) return { v[1], v[2], v[3], v[4] } end
    local function quatInverse(q) return { -q[1], -q[2], -q[3], q[4] } end

    local function nq(q)
        if not q then return { 0, 0, 0, 1 } end
        local l = math.sqrt(q[1] * q[1] + q[2] * q[2] + q[3] * q[3] + q[4] * q[4])
        if l < 0.0001 then return { 0, 0, 0, 1 } end
        return { q[1] / l, q[2] / l, q[3] / l, q[4] / l }
    end

    local function qmul(a, b) return nq(Ext.Math.QuatMul(a, b)) end
    local function qinv(q) return nq(quatInverse(q)) end

    local function vsub(a, b) return Ext.Math.Sub(a, b) end
    local function vadd(a, b) return Ext.Math.Add(a, b) end
    local function vmul(a, n) return Ext.Math.Mul(a, n) end
    local function vlen(a) return Ext.Math.Length(a) end
    local function vdot(a, b) return Ext.Math.Dot(a, b) end
    local function vcross(a, b)
        return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] }
    end

    local function gizmoVectorToPose(v)
        return { v[3], v[2], -v[1] }
    end

    local function gizmoQuatToPose(q)
        if not q then return { 0, 0, 0, 1 } end
        return { q[3], q[2], -q[1], q[4] }
    end

    local function isMidlineBone(boneName)
        return boneName ~= nil and boneName:match('_M$') ~= nil
    end

    local function isBoneJoint(jointUuid)
        return jointUuid and JointUuidBoneNameMap and JointUuidBoneNameMap[jointUuid] ~= nil
    end

    local function poseValue(ownerUuid, varName, default)
        local value = _GLL.PoseValues[ownerUuid] and _GLL.PoseValues[ownerUuid][varName]
        return value and value.HumanValue and copy3(value.HumanValue) or default
    end

    local function poseQuat(ownerUuid, varName)
        local value = _GLL.PoseValues[ownerUuid] and _GLL.PoseValues[ownerUuid][varName]
        if value and value.Quats then return copy4(value.Quats) end
        if value and value.HumanValue then return EulerToQuat(value.HumanValue) end
        return { 0, 0, 0, 1 }
    end

    local function fromTo(a, b)
        local la, lb = vlen(a), vlen(b)
        if la < 0.0001 or lb < 0.0001 then return IDENT end
        return nq(Ext.Math.QuatFromToRotation(vmul(a, 1 / la), vmul(b, 1 / lb)))
    end

    local function rotAbout(p, q, v)
        return vadd(p, Ext.Math.QuatRotate(q, vsub(v, p)))
    end

    local function perpTo(v, forward)
        if not v then return nil end
        local p = vsub(v, vmul(forward, vdot(v, forward)))
        local l = vlen(p)
        if l < 0.0001 then return nil end
        return vmul(p, 1 / l)
    end

    local function unitOrNil(v)
        local l = vlen(v)
        if l < 0.0001 then return nil end
        return vmul(v, 1 / l)
    end

    local function ikSolve(root, target, a, b, hint, fallbackPole)
        local toT = vsub(target, root)
        local tl = vlen(toT)
        if tl < 0.0001 then return nil end
        local forward = vmul(toT, 1 / tl)
        local dist = math.max(0.0001, math.min(a + b - 0.0001, tl))

        local pole = perpTo(fallbackPole, forward)
            or perpTo(hint, forward)
            or perpTo(vcross(forward, UP), forward)
            or perpTo(vcross(forward, RIGHT), forward)
        if not pole then return nil end

        local cosA = math.max(-1, math.min(1, (a * a + dist * dist - b * b) / (2 * a * dist)))
        local sinA = math.sqrt(math.max(0, 1 - cosA * cosA))
        local mid = vadd(root, vadd(vmul(forward, a * cosA), vmul(pole, a * sinA)))

        local toE = vsub(target, mid)
        local el = vlen(toE)
        local dirE = el > 0.0001 and vmul(toE, 1 / el) or forward
        return mid, vadd(mid, vmul(dirE, b)), pole
    end

    local function bendPole(p1, p2, p3)
        local fw = unitOrNil(vsub(p3, p1))
        if not fw then return nil end
        return perpTo(vsub(p2, p1), fw)
    end

    local function partnerName(boneName)
        local c = partnerCache[boneName]
        if c == nil then
            local s, n = boneName:gsub('_L$', '_R')
            if n == 0 then s, n = boneName:gsub('_R$', '_L') end
            if n == 0 then s, n = boneName:gsub('_L_', '_R_') end
            if n == 0 then s, n = boneName:gsub('_R_', '_L_') end
            c = n > 0 and s or false
            partnerCache[boneName] = c
        end
        return c or nil
    end

    local function partnerVar(varName)
        local c = partnerVarCache[varName]
        if c == nil then
            local bone, suffix = varName:match('^(.-)(_Trans)$')
            if not bone then bone, suffix = varName:match('^(.-)(_Rot)$') end
            local pn = bone and partnerName(bone)
            c = pn and (pn .. suffix) or false
            partnerVarCache[varName] = c
        end
        return c or nil
    end

    local function chainNamesFor(boneName)
        local cached = chainNamesCache[boneName]
        if cached then return cached end
        local names = { boneName }
        local def = CHAIN_OF[boneName]
        for _, name in ipairs(def and def.chain or {}) do names[#names + 1] = name end
        chainNamesCache[boneName] = names
        return names
    end

    local function fingerBonesFor(key)
        local cached = fingerBonesCache[key]
        if cached then return cached end
        local kind, side = key:match('^Fingers_(%a+)_([LR])$')
        if not kind then return nil end
        local out = {}
        for _, name in ipairs(BodyBones.Hands) do
            if name:match('_' .. side .. '$') and (kind == 'All' or name:match('^' .. FINGER_PREFIX[kind])) then
                out[#out + 1] = name
            end
        end
        fingerBonesCache[key] = out
        return out
    end

    local function fingerInfo(bone)
        local info = fingerInfoCache[bone]
        if not info then
            local seg = tonumber(bone:match('Finger(%d)_'))
            local base = bone:match('^(%a+%d)_')
            local factor = seg and FINGER_SEGMENT_FACTOR[seg] or 1.0

            if bone:match('^ThumbFinger') then
                factor = factor * FINGER_THUMB_FACTOR
            end

            info = {
                factor = factor,
                spread = base ~= nil and FINGER_SPREAD_BONES[base] == true,
            }
            fingerInfoCache[bone] = info
        end
        return info
    end

    local function fingerDelta(curl)
        return Ext.Math.QuatRotateAxisAngle(IDENT, FINGER_AXIS, FINGER_MAX * curl)
    end

    local function fingerBaseOf(ownerUuid, b)
        if not fingerBase[b] then
            fingerBase[b] = poseQuat(ownerUuid, b .. '_Rot')
        end
        return fingerBase[b]
    end

    local function jointVisual(boneName)
        local v = sessionVisuals[boneName]
        if v == nil then
            local j = BoneGizmo.joints[boneName]
            v = (j and GetJointTransform(j)) or false
            sessionVisuals[boneName] = v
        end
        return v or nil
    end

    local function vecSame(a, b)
        if #a ~= #b then return false end
        for i = 1, #a do
            if math.abs(a[i] - b[i]) > 1e-6 then return false end
        end
        return true
    end

    local function setPose(varName, value)
        local last = writeCache[varName]
        if last and vecSame(last, value) then return end
        local stored = {}
        for i = 1, #value do stored[i] = value[i] end
        writeCache[varName] = stored
        SetValueToVarAndTableIt(varName, value, 'gizmo')
    end

    local function symmetryOn()
        return _GLL.States.bzSymmetry == true
    end

    local function mirrorChainPoses(names, poses)
        if not symmetryOn() then return end
        for i = 1, #names do
            local pn = partnerName(names[i])
            if pn and poses[i] then
                setPose(pn .. '_Rot', poses[i])
            end
        end
    end

    local function clampToReach(ik, pos)
        local v = vsub(ik.lockTarget, pos)
        local d = vlen(v)
        local reach = (ik.a + ik.b) * 0.999
        if d <= reach then return pos end
        return vsub(ik.lockTarget, vmul(v, reach / d))
    end

    local function atan2Safe(y, x)
        if x > 0 then return math.atan(y / x) end
        if x < 0 and y >= 0 then return math.atan(y / x) + math.pi end
        if x < 0 then return math.atan(y / x) - math.pi end
        if y > 0 then return math.pi / 2 end
        if y < 0 then return -math.pi / 2 end
        return 0
    end

    local function swingTwist(aimOld, poleOld, aimNew, poleNew)
        local ao, an = unitOrNil(aimOld), unitOrNil(aimNew)
        if not ao or not an then return IDENT end

        local swing = fromTo(ao, an)
        local po = poleOld and perpTo(poleOld, ao)
        local pn = poleNew and perpTo(poleNew, an)
        if not po or not pn then return swing end

        local pr = perpTo(Ext.Math.QuatRotate(swing, po), an)
        if not pr then return swing end

        local ang = atan2Safe(vdot(vcross(pr, pn), an), vdot(pr, pn))
        local twist = Ext.Math.QuatRotateAxisAngle(IDENT, an, ang)
        return qmul(twist, swing)
    end

    local function writeTranslation(state, current)
        local worldDelta = {
            current.Translate[1] - state.startVisual.Translate[1],
            current.Translate[2] - state.startVisual.Translate[2],
            current.Translate[3] - state.startVisual.Translate[3],
        }
        local localDelta = Ext.Math.QuatRotate(state.startInvRaw, worldDelta)
        local poseDelta = gizmoVectorToPose(localDelta)
        local value = {
            state.startTranslation[1] + poseDelta[1],
            state.startTranslation[2] + poseDelta[2],
            state.startTranslation[3] + poseDelta[3],
        }
        setPose(state.varName, value)

        local pn = partnerName(state.boneName)
        if symmetryOn() and pn and not isMidlineBone(state.boneName) then
            setPose(pn .. '_Trans', {
                value[1] * MIRROR_TRANS[1],
                value[2] * MIRROR_TRANS[2],
                value[3] * MIRROR_TRANS[3],
            })
        end
    end

    local function writeOwnRotation(state, current)
        local curQuat = current.RotationQuat or IDENT
        local localDelta = nq(Ext.Math.QuatMul(state.startInvRaw, nq(copy4(curQuat))))
        local result = nq(Ext.Math.QuatMul(state.startRotation, gizmoQuatToPose(localDelta)))
        setPose(state.varName, result)

        if symmetryOn() and not isMidlineBone(state.boneName) then
            local pn = partnerName(state.boneName)
            if pn then setPose(pn .. '_Rot', result) end
        end
    end

    local function writeChainPose(ik, rootRes, midRes, skipMirror)
        setPose(ik.names[1] .. '_Rot', rootRes)
        setPose(ik.names[2] .. '_Rot', midRes)
        if not skipMirror then
            mirrorChainPoses({ ik.names[1], ik.names[2] }, { rootRes, midRes })
        end
    end

    local function ikBegin(state, force)
        local def = CHAIN_OF[state.boneName]
        if not def then return end

        if def.idx == 3 then
            if state.mode ~= 'Move' or not _GLL.States.boneIKEnabled or not _GLL.States.boneIKRotationEnabled then return end
        elseif not force and not _GLL.States[def.flag] then
            return
        end

        local chain = def.chain
        local pos, rot = {}, {}
        for i, name in ipairs(chain) do
            local t = jointVisual(name)
            if not t then return end
            pos[i] = copy3(t.Translate)
            rot[i] = nq(copy4(t.RotationQuat))
        end

        local a = vlen(vsub(pos[2], pos[1]))
        local b = vlen(vsub(pos[3], pos[2]))
        if a < 0.0001 or b < 0.0001 then return end

        local scapT = nil
        if chain[1]:find('Shoulder') ~= nil then
            local side = state.boneName:match('_(%a)$')
            scapT = jointVisual('Scapula_' .. side)
        end

        local scap0 = scapT and nq(copy4(scapT.RotationQuat)) or IDENT
        local scap0Inv = qinv(scap0)
        local r0Inv = { qinv(rot[1]), qinv(rot[2]), qinv(rot[3]) }
        local rootOld = qmul(scap0Inv, rot[1])
        local midOld = qmul(r0Inv[1], rot[2])
        local rootVar = chain[1] .. '_Rot'
        local midVar = chain[2] .. '_Rot'

        state.ik = {
            idx = def.idx,
            names = chain,
            a = a,
            b = b,
            p0 = pos,
            r0 = rot,
            r0Inv = r0Inv,
            hint = vsub(pos[2], pos[1]),
            lockTarget = copy3(pos[3]),
            pivot = scapT and copy3(scapT.Translate) or copy3(pos[1]),
            scap0 = scap0,
            scap0Inv = scap0Inv,
            rootOldInv = qinv(rootOld),
            midOldInv = qinv(midOld),
            ankleOffInv = qinv(qmul(r0Inv[2], rot[3])),
            poseRoot = poseQuat(state.ownerUuid, rootVar),
            poseMid = poseQuat(state.ownerUuid, midVar),
            lastPole = bendPole(pos[1], pos[2], pos[3]),
            pole0 = bendPole(pos[1], pos[2], pos[3]),
        }
        state.chainVars = { rootVar, midVar }

        CaptureOldValue(state.ownerUuid, rootVar)
        CaptureOldValue(state.ownerUuid, midVar)
        local pr, pm = partnerVar(rootVar), partnerVar(midVar)
        if pr then CaptureOldValue(state.ownerUuid, pr) end
        if pm then CaptureOldValue(state.ownerUuid, pm) end
    end

    local function ikFrame(state, cur)
        local ik = state.ik
        local k = ik.idx
        local p0, r0 = ik.p0, ik.r0

        local dT = vsub(cur.Translate, state.startVisual.Translate)
        local qT = qmul(nq(cur.RotationQuat), state.startInv)

        local B, W = {}, {}
        local S1 = ik.scap0
        local target, hint

        if state.mode == 'Move' then
            if k <= 1 then
                for i = 1, 3 do B[i] = vadd(p0[i], dT) end
                W[1], W[2] = r0[1], r0[2]
                target = ik.lockTarget
                hint = ik.hint
            elseif k == 2 then
                B[1], B[2], B[3] = p0[1], p0[2], p0[3]
                W[1], W[2] = r0[1], r0[2]
                target = ik.lockTarget
                hint = vsub(cur.Translate, B[1])
            else
                B[1], B[2], B[3] = p0[1], p0[2], p0[3]
                W[1], W[2] = r0[1], r0[2]
                target = cur.Translate
                hint = ik.hint
            end
        else
            if k == 0 then
                S1 = qmul(qT, ik.scap0)
                for i = 1, 3 do B[i] = rotAbout(ik.pivot, qT, p0[i]) end
                W[1], W[2] = qmul(qT, r0[1]), qmul(qT, r0[2])
                hint = vsub(B[2], B[1])
            elseif k == 1 then
                B[1] = p0[1]
                B[2] = rotAbout(p0[1], qT, p0[2])
                B[3] = rotAbout(p0[1], qT, p0[3])
                W[1], W[2] = qmul(qT, r0[1]), qmul(qT, r0[2])
                hint = vsub(B[2], B[1])
            else
                B[1], B[2] = p0[1], p0[2]
                B[3] = rotAbout(p0[2], qT, p0[3])
                W[1], W[2] = r0[1], qmul(qT, r0[2])
                hint = vsub(B[2], B[1])
            end
            target = ik.lockTarget
        end

        local fallback = ik.lastPole
        if state.mode == 'Rotate' and k <= 1 and ik.pole0 then
            fallback = Ext.Math.QuatRotate(qT, ik.pole0)
        elseif state.mode == 'Move' and k == 2 then
            fallback = nil
        end
        local mid, endp, pole = ikSolve(B[1], target, ik.a, ik.b, hint, fallback)
        if not mid then return end
        ik.lastPole = pole

        local poleOld = bendPole(B[1], B[2], B[3]) or pole
        local rootD = swingTwist(vsub(B[2], B[1]), poleOld, vsub(mid, B[1]), pole)
        local midD = swingTwist(
            Ext.Math.QuatRotate(rootD, vsub(B[3], B[2])),
            Ext.Math.QuatRotate(rootD, poleOld),
            vsub(endp, mid),
            pole
        )
        local T1 = qmul(rootD, W[1])
        local T2 = qmul(midD, qmul(rootD, W[2]))

        local S1inv = (S1 == ik.scap0) and ik.scap0Inv or qinv(S1)
        local rootNew = qmul(S1inv, T1)
        local rootDelta = qmul(ik.rootOldInv, rootNew)

        local midNew = qmul(qinv(T1), T2)
        local midDelta = qmul(ik.midOldInv, midNew)

        local rootRes = qmul(ik.poseRoot, gizmoQuatToPose(rootDelta))
        local midRes = qmul(ik.poseMid, gizmoQuatToPose(midDelta))

        writeChainPose(ik, rootRes, midRes, state.noMirror)
    end

    local function rootCompensationBegin(state)
        if state.boneName ~= 'Root_M' or state.mode ~= 'Rotate' or not _GLL.States.bzLockRoot then return end

        local rc = { startPose = nq(copy4(state.startRotation)), children = {} }

        state.chainVars = state.chainVars or {}
        table.insert(state.chainVars, 'Root_M_Rot')
        CaptureOldValue(state.ownerUuid, 'Root_M_Rot')

        for _, name in ipairs(ROOT_CHILDREN) do
            local rotVar = name .. '_Rot'
            local transVar = name .. '_Trans'
            local t = jointVisual(name)
            local startVisualRot = t and nq(copy4(t.RotationQuat)) or IDENT
            table.insert(rc.children, {
                rotVar = rotVar,
                startPose = nq(poseQuat(state.ownerUuid, rotVar)),
                startVisualRot = startVisualRot,
                startVisualRotInv = qinv(startVisualRot),
            })
            table.insert(state.chainVars, rotVar)
            table.insert(state.chainVars, transVar)
            CaptureOldValue(state.ownerUuid, rotVar)
            CaptureOldValue(state.ownerUuid, transVar)
        end

        state.rootComp = rc
    end

    local function writeRootPose(state, rootPose, cur)
        local rc = state.rootComp
        local newRoot = nq(rootPose)
        setPose('Root_M_Rot', newRoot)

        local dW = qmul(nq(copy4(cur.RotationQuat)), state.startInv)
        local dWInv = qinv(dW)
        for _, c in ipairs(rc.children) do
            local D = qmul(c.startVisualRotInv, qmul(dWInv, c.startVisualRot))
            setPose(c.rotVar, nq(Ext.Math.QuatMul(c.startPose, gizmoQuatToPose(D))))
        end

        if symmetryOn() then
            local mirrorRoot = getSymmetryVarName('Root_M_Rot')
            if mirrorRoot then setPose(mirrorRoot, newRoot) end
        end
    end

    local function addChainVars(state, names)
        state.chainVars = state.chainVars or {}
        for _, v in ipairs(names) do
            table.insert(state.chainVars, v)
        end
    end

    local function armSpineBegin(state)
        state.spineArms = nil

        if state.boneName == 'Root_M' then
            local want = (state.mode == 'Rotate' and _GLL.States.bzLockRoot)
                or (state.mode == 'Move' and _GLL.States.bzRootMoveLegs)
            if not want then return end
            state.spineArms = {}
            for _, side in ipairs({ 'L', 'R' }) do
                local sub = { boneName = 'Hip_' .. side, isLeg = true, mode = state.mode, ownerUuid = state.ownerUuid }
                ikBegin(sub, true)
                if sub.ik then
                    local ankleN, toesN = 'Ankle_' .. side, 'Toes_' .. side
                    local at = jointVisual(ankleN)
                    local tt = jointVisual(toesN)
                    if at and tt then
                        local toesVis = nq(copy4(tt.RotationQuat))
                        sub.foot = {
                            side = side,
                            anklePose = poseQuat(state.ownerUuid, ankleN .. '_Rot'),
                            toesPose = poseQuat(state.ownerUuid, toesN .. '_Rot'),
                            ankleVis = nq(copy4(at.RotationQuat)),
                            toesVis = toesVis,
                            toesOffInv = qinv(qmul(sub.ik.r0Inv[3], toesVis)),
                        }
                        addChainVars(state, { ankleN .. '_Rot', toesN .. '_Rot' })
                        CaptureOldValue(state.ownerUuid, ankleN .. '_Rot')
                        CaptureOldValue(state.ownerUuid, toesN .. '_Rot')
                    end
                    table.insert(state.spineArms, sub)
                    addChainVars(state, { 'Hip_' .. side .. '_Rot', 'Knee_' .. side .. '_Rot' })
                end
            end
            return
        end

        if not SPINE_BONES[state.boneName] or not _GLL.States.bzLockWrist then return end
        state.spineArms = {}
        for _, side in ipairs({ 'L', 'R' }) do
            local sub = { boneName = 'Shoulder_' .. side, isLeg = false, mode = state.mode, ownerUuid = state.ownerUuid }
            ikBegin(sub)
            if sub.ik then
                table.insert(state.spineArms, sub)
                addChainVars(state, sub.chainVars)
            end
        end
    end

    local function armSpineFollow(state, cur)
        if not state.spineArms then return end
        local isRot = state.mode == 'Rotate'
        local dT = vsub(cur.Translate, state.startVisual.Translate)
        local qT = qmul(nq(cur.RotationQuat), state.startInv)
        local qTInv = qinv(qT)
        local pivot = state.startVisual.Translate

        for _, sub in ipairs(state.spineArms) do
            local ik = sub.ik
            local p0, r0 = ik.p0, ik.r0
            local isLeg = sub.isLeg

            local B = {}
            local S1, W1, W2
            if isRot then
                if isLeg then
                    for i = 1, 3 do B[i] = p0[i] end
                    S1 = ik.scap0
                    W1, W2 = r0[1], r0[2]
                else
                    for i = 1, 3 do B[i] = rotAbout(pivot, qT, p0[i]) end
                    S1 = qmul(qT, ik.scap0)
                    W1, W2 = qmul(qT, r0[1]), qmul(qT, r0[2])
                end
            else
                for i = 1, 3 do B[i] = vadd(p0[i], dT) end
                S1 = ik.scap0
                W1, W2 = r0[1], r0[2]
            end

            local hint = vsub(B[2], B[1])
            local fallback = ik.lastPole
            if isRot and ik.pole0 and not isLeg then
                fallback = Ext.Math.QuatRotate(qT, ik.pole0)
            end

            local mid, endp, pole = ikSolve(B[1], ik.lockTarget, ik.a, ik.b, hint, fallback)
            if mid then
                ik.lastPole = pole

                local poleOld = bendPole(B[1], B[2], B[3]) or pole
                local rootD = swingTwist(vsub(B[2], B[1]), poleOld, vsub(mid, B[1]), pole)
                if isLeg and isRot then rootD = IDENT end
                local midD = swingTwist(
                    Ext.Math.QuatRotate(rootD, vsub(B[3], B[2])),
                    Ext.Math.QuatRotate(rootD, poleOld),
                    vsub(endp, mid),
                    pole
                )
                local T1 = qmul(rootD, W1)
                local T2 = qmul(midD, qmul(rootD, W2))

                local S1inv = (S1 == ik.scap0) and ik.scap0Inv or qinv(S1)
                local rootNew = qmul(S1inv, T1)
                local rootDelta = qmul(ik.rootOldInv, rootNew)
                local midNew = qmul(qinv(T1), T2)
                local midDelta = qmul(ik.midOldInv, midNew)

                local rootRes = qmul(ik.poseRoot, gizmoQuatToPose(rootDelta))
                local midRes = qmul(ik.poseMid, gizmoQuatToPose(midDelta))
                if isLeg and isRot then
                    setPose(ik.names[2] .. '_Rot', midRes)
                else
                    writeChainPose(ik, rootRes, midRes, true)
                end

                local f = sub.foot
                if isLeg and f then
                    local ankleWorld = qmul(qTInv, f.ankleVis)
                    local ankleDelta = qmul(ik.ankleOffInv, qmul(qinv(T2), ankleWorld))
                    setPose('Ankle_' .. f.side .. '_Rot',
                        nq(Ext.Math.QuatMul(f.anklePose, gizmoQuatToPose(ankleDelta))))

                    local toesWorld = qmul(qTInv, f.toesVis)
                    local toesDelta = qmul(f.toesOffInv, qmul(qinv(ankleWorld), toesWorld))
                    setPose('Toes_' .. f.side .. '_Rot',
                        nq(Ext.Math.QuatMul(f.toesPose, gizmoQuatToPose(toesDelta))))
                end
            end
        end
    end

    local function refreshPoseFromGenome()
        local entity = getSelectedDummy()
        if entity then
            TableBoneValues(entity)
        end
    end

    local function startFingerEdit(jointUuid, key, ownerUuid)
        local bones = fingerBonesFor(key)
        if not bones or #bones == 0 then return end

        local all, seen = {}, {}
        for _, b in ipairs(bones) do
            if not seen[b] then seen[b] = true; all[#all + 1] = b end
            local pn = symmetryOn() and partnerName(b)
            if pn and not seen[pn] then seen[pn] = true; all[#all + 1] = pn end
        end

        local rest, vars = {}, {}
        for _, b in ipairs(all) do
            rest[b] = poseQuat(ownerUuid, b .. '_Rot')
            vars[#vars + 1] = b .. '_Rot'
            CaptureOldValue(ownerUuid, b .. '_Rot')
        end

        local first = bones[1]
        local t = GetJointTransform(jointUuid)
        UnderEditing[key] = true
        edit.active = {
            finger = true,
            key = key,
            side = key:match('_([LR])$'),
            jointUuid = jointUuid,
            ownerUuid = ownerUuid,
            bones = all,
            rest = rest,
            vars = vars,
            moved = false,
            startY = t and t.Translate[2] or 0,
            startX = t and t.Translate[1] or 0,
            prevCurl = 0,
            prevSpread = 0,
            curl = 0,
            spread = 0,
        }
    end

    local function applyFingerEdit(state, cur)
        state.moved = true

        local relCurl = (cur.Translate[2] - state.startY) / FINGER_RANGE
        local curl = math.max(FINGER_CURL_MIN, math.min(FINGER_CURL_MAX, state.prevCurl + relCurl))
        local relSpread = (cur.Translate[1] - state.startX) / FINGER_SPREAD_RANGE
        local spread = math.max(-2, math.min(2, state.prevSpread + relSpread))

        local y = state.startY + (curl - state.prevCurl) * FINGER_RANGE
        local x = state.startX + (spread - state.prevSpread) * FINGER_SPREAD_RANGE
        if math.abs(y - cur.Translate[2]) > 1e-4 or math.abs(x - cur.Translate[1]) > 1e-4 then
            SetJointTransform({
                Translate = { x, y, cur.Translate[3] },
                RotationQuat = { 0, 0, 0, 1 },
                Scale = { 1, 1, 1 },
            }, state.ownerUuid, state.key, state.jointUuid)
        end

        state.curl = curl
        state.spread = spread
        local spreadD = Ext.Math.QuatRotateAxisAngle(IDENT, FINGER_SPREAD_AXIS, FINGER_SPREAD_MAX * spread)
        for _, b in ipairs(state.bones) do
            local info = fingerInfo(b)
            local d = fingerDelta(curl * info.factor)
            if info.spread then d = qmul(d, spreadD) end
            setPose(b .. '_Rot', qmul(state.rest[b], d))
        end
        if _GLL.States.bzHideJoints then
            SetJointScale(0)
            _GLL.States.bzJointsAreHidden = true
        end
    end

    local function writeOriginTranslation(state, current)
        local worldDelta = vsub(current.Translate, state.startVisual.Translate)
        local localDelta = Ext.Math.QuatRotate(qinv(state.entityRot), worldDelta)
        setPose(state.varName, {
            state.startTranslation[1] + ORIGIN_SIGN[1] * localDelta[ORIGIN_MAP[1]],
            state.startTranslation[2] + ORIGIN_SIGN[2] * localDelta[ORIGIN_MAP[2]],
            state.startTranslation[3] + ORIGIN_SIGN[3] * localDelta[ORIGIN_MAP[3]],
        })
    end

    local function originRotationAxis(axis)
        local inv = 0
        for i = 1, 3 do
            for j = i + 1, 3 do
                if ORIGIN_MAP[i] > ORIGIN_MAP[j] then inv = inv + 1 end
            end
        end
        local det = ((inv % 2 == 0) and 1 or -1) * ORIGIN_SIGN[1] * ORIGIN_SIGN[2] * ORIGIN_SIGN[3]
        local out = { 0, 0, 0 }
        for i = 1, 3 do
            out[i] = det * ORIGIN_SIGN[i] * axis[ORIGIN_MAP[i]]
        end
        return out
    end

    local function writeOriginRotation(state, current)
        local dq = qmul(nq(copy4(current.RotationQuat)), state.startInv)
        local lq = qmul(qinv(state.entityRot), qmul(dq, state.entityRot))

        local w = math.max(-1, math.min(1, lq[4]))
        local angle = 2 * math.acos(w)
        local s = math.sqrt(math.max(0, 1 - w * w))
        local D = { 0, 0, 0, 1 }
        if s > 1e-6 and angle > 1e-6 then
            local a = { lq[1] / s, lq[2] / s, lq[3] / s }
            D = Ext.Math.QuatRotateAxisAngle(IDENT, originRotationAxis(a), angle)
        end

        setPose('Root_M_Rot', nq(qmul(D, state.startRotation)))
    end

    local function writeOriginPose(state, cur, mode)
        if mode == 'Rotate' then
            writeOriginRotation(state, cur)
        else
            writeOriginTranslation(state, cur)
        end
    end

    local function startOriginEdit(jointUuid, ownerUuid)
        local t = GetJointTransform(jointUuid)
        if not t then return end
        CaptureOldValue(ownerUuid, 'Root_M_Trans')
        CaptureOldValue(ownerUuid, 'Root_M_Rot')
        UnderEditing[ORIGIN_KEY] = true
        local startVisualRot = copy4(t.RotationQuat)
        local base = BoneGizmo.dummy and BoneGizmo.dummy.Visual and BoneGizmo.dummy.Visual.Visual and BoneGizmo.dummy.Visual.Visual.WorldTransform
        local r = base and base.RotationQuat
        edit.active = {
            origin = true,
            key = ORIGIN_KEY,
            jointUuid = jointUuid,
            ownerUuid = ownerUuid,
            boneName = 'Root_M',
            mode = 'Move',
            varName = 'Root_M_Trans',
            vars = { 'Root_M_Trans', 'Root_M_Rot' },
            moved = false,
            startVisual = {
                Translate = copy3(t.Translate),
                RotationQuat = startVisualRot,
            },
            startInv = qinv(startVisualRot),
            startInvRaw = quatInverse(startVisualRot),
            startTranslation = poseValue(ownerUuid, 'Root_M_Trans', { 0, 0, 0 }),
            startRotation = poseQuat(ownerUuid, 'Root_M_Rot'),
            entityRot = r and copy4(r) or { 0, 0, 0, 1 },
        }
    end

    local function startEdit(data)
        if _GLL.States.bzPerformance then
            _GLL.States.bzLockUpdate = true
        end
        if not data or data.Manipulator ~= _GLL.boneGizmo then return end
        sessionVisuals = {}
        writeCache = {}

        local target = data and data.Targets and data.Targets[1]
        local jointUuid = target and target.Guid
        local key = jointUuid and BoneGizmo.customNames and BoneGizmo.customNames[jointUuid]
        if key then
            if BoneGizmo.ownerUuid then
                if key == ORIGIN_KEY then
                    startOriginEdit(jointUuid, BoneGizmo.ownerUuid)
                else
                    startFingerEdit(jointUuid, key, BoneGizmo.ownerUuid)
                end
            end
            return
        end
        if not isBoneJoint(jointUuid) then return end
        refreshPoseFromGenome()
        UpdateJoints(BoneGizmo.dummy)

        local ownerUuid = BoneGizmo and BoneGizmo.ownerUuid or getSelectedDummyOwnerUuid()
        local boneName = JointUuidBoneNameMap[jointUuid]
        local visualTransform = data.StartTransforms and data.StartTransforms[jointUuid] or GetJointTransform(jointUuid)
        if not ownerUuid or not boneName or not visualTransform then return end

        UnderEditing[boneName] = true
        local startVisualRot = copy4(visualTransform.RotationQuat)
        edit.active = {
            jointUuid = jointUuid,
            ownerUuid = ownerUuid,
            boneName = boneName,
            mode = nil,
            varName = nil,
            chainVars = nil,
            ik = nil,
            startVisual = {
                Translate = copy3(visualTransform.Translate),
                RotationQuat = startVisualRot,
            },
            startInv = qinv(startVisualRot),
            startInvRaw = quatInverse(startVisualRot),
            startTranslation = poseValue(ownerUuid, boneName .. '_Trans', { 0, 0, 0 }),
            startRotation = poseQuat(ownerUuid, boneName .. '_Rot'),
        }
    end

    local function snapshotChain(state)
        state.chainVars = state.chainVars or {}
        for _, bone in ipairs(CHAIN_SNAP) do
            for _, suf in ipairs({ '_Rot', '_Trans' }) do
                local v = bone .. suf
                CaptureOldValue(state.ownerUuid, v)
                table.insert(state.chainVars, v)
            end
        end
    end

    local function mirrorChainAtStart(state, names)
        if not symmetryOn() then return end
        for _, name in ipairs(names) do
            local pn = partnerName(name)
            if pn and not isMidlineBone(name) then
                setPose(pn .. '_Rot', poseQuat(state.ownerUuid, name .. '_Rot'))
                local src = poseValue(state.ownerUuid, name .. '_Trans', { 0, 0, 0 })
                setPose(pn .. '_Trans', {
                    src[1] * MIRROR_TRANS[1],
                    src[2] * MIRROR_TRANS[2],
                    src[3] * MIRROR_TRANS[3],
                })
            end
        end
    end

    local function beginMode(state, mode)
        if state.mode then return state.mode == mode end
        if mode ~= 'Move' and mode ~= 'Rotate' then return false end

        state.mode = mode
        state.varName = state.boneName .. (mode == 'Move' and '_Trans' or '_Rot')
        CaptureOldValue(state.ownerUuid, state.varName)

        local names = chainNamesFor(state.boneName)
        local seen, toCapture = {}, {}
        local function addCapture(v)
            if v and not seen[v] then
                seen[v] = true
                toCapture[#toCapture + 1] = v
            end
        end
        addCapture(partnerVar(state.varName))
        for _, name in ipairs(names) do
            addCapture(partnerVar(name .. '_Trans'))
            addCapture(partnerVar(name .. '_Rot'))
        end
        for _, pv in ipairs(toCapture) do
            CaptureOldValue(state.ownerUuid, pv)
        end

        mirrorChainAtStart(state, names)

        ikBegin(state)
        rootCompensationBegin(state)
        armSpineBegin(state)
        snapshotChain(state)
        return true
    end

    local function syncDummyTargets(data)
        for _, target in pairs(data.Targets or {}) do
            local entity = target.Guid and Ext.Entity.Get(target.Guid)
            if entity and entity.HasDummy then
                local dummy = entity.HasDummy.Entity
                local visual = dummy and dummy.Visual and dummy.Visual.Visual
                if visual and dummy.DummyOriginalTransform then
                    local serialized = Ext.Types.Serialize(visual.WorldTransform)
                    Ext.Types.Unserialize(dummy.DummyOriginalTransform.Transform, serialized)
                    local selected = E.comboDummies and E.comboDummies.Options and E.comboDummies.Options[selectedCharacter]
                    if selected then _GLL.SavedDummyScale[selected] = serialized.Scale end
                end
            end
        end
    end

    local syncTickCallback = function()
        syncPending = false
        if BoneGizmo and BoneGizmo.dummy then UpdateJoints(BoneGizmo.dummy) end
    end

    local function scheduleJointSync()
        if syncPending then return end
        syncPending = true
        Ext.OnNextTick(syncTickCallback)
    end

    local function commitEdit(state, unlockKey, vars)
        UnderEditing[unlockKey] = nil
        HistorySnapshot(state.ownerUuid, vars)
        SetVarValuesToSliders()
        edit.active = nil
        scheduleJointSync()
    end

    local function collectVars(state)
        local vars, seen = {}, {}
        local function add(v)
            if v and not seen[v] then
                seen[v] = true
                vars[#vars + 1] = v
            end
        end
        add(state.varName)
        for _, v in ipairs(state.chainVars or {}) do add(v) end
        local base = {}
        for i, v in ipairs(vars) do base[i] = v end
        for _, v in ipairs(base) do add(partnerVar(v)) end
        return vars
    end

    local function applyEdit(data)
        local uuid = data.Targets[1].Guid

        if IsLight(uuid) then
            local entity = Ext.Entity.Get(uuid)

            if data.Mode == 'Move' then
                if _GLL.States.lightGizmoLookAt then
                    MoveEntity(entity, nil, nil, nil, 'WorldGizmo2', 'Light')
                else
                    MoveEntity(entity, nil, nil, nil, 'WorldGizmo', 'Light')
                end
            elseif data.Mode == 'Rotate' then
                _GLL.RotDragValues[_GLL.selectedUuid] = _GLL.RotDragValues[_GLL.selectedUuid] or {0, 0, 0}

                local r = _GLL.RotDragValues[_GLL.selectedUuid]
                RotateEntityAbs(_GLL.selectedEntity, r[1], r[2], r[3], 'RotateGizmo')
            end
        end

        local state = edit.active
        if not data or data.Manipulator ~= _GLL.boneGizmo then return end
        if not state then
            syncDummyTargets(data)
            return
        end
        if state.finger then
            local cur = GetJointTransform(state.jointUuid)
            if cur then applyFingerEdit(state, cur) end
            return
        end
        if state.origin then
            local cur = GetJointTransform(state.jointUuid)
            if cur then
                state.moved = true
                if data.Mode == 'Rotate' then _GLL.boneGizmo:SetSpace('World') end
                writeOriginPose(state, cur, data.Mode)
            end
            return
        end
        if not beginMode(state, data.Mode) then return end
        local current = GetJointTransform(state.jointUuid)
        if not current then return end

        if state.mode == 'Move' then
            if state.ik and state.ik.idx == 1 then
                current = {
                    Translate = clampToReach(state.ik, current.Translate),
                    RotationQuat = current.RotationQuat,
                }
            end
            if not state.ik or state.ik.idx < 3 then
                writeTranslation(state, current)
                if not state.ik and state.spineArms then
                    armSpineFollow(state, current)
                end
            end
            if state.ik then
                ikFrame(state, current)
                armSpineFollow(state, current)
            end

        elseif state.mode == 'Rotate' then
            if state.rootComp then
                local localDelta = nq(Ext.Math.QuatMul(
                    state.startInvRaw,
                    nq(copy4(current.RotationQuat))
                ))
                writeRootPose(state, qmul(state.startRotation, gizmoQuatToPose(localDelta)), current)
                armSpineFollow(state, state.startVisual)
                if _GLL.States.bzHideJoints then
                    SetJointScale(0)
                    _GLL.States.bzJointsAreHidden = true
                end
                return
            end
            if state.ik then
                if state.ik.idx == 0 then
                    writeOwnRotation(state, current)
                end
                ikFrame(state, current)
                if _GLL.States.bzHideJoints then
                    SetJointScale(0)
                    _GLL.States.bzJointsAreHidden = true
                end
                return
            end
            writeOwnRotation(state, current)
            armSpineFollow(state, current)
        end

        if _GLL.States.bzHideJoints then
            SetJointScale(0)
            _GLL.States.bzJointsAreHidden = true
        end

    end

    local function finishEdit(data)
        if _GLL.States.bzPerformance then
            _GLL.States.bzLockUpdate = false
        end
        local state = edit.active
        if not state or not data or data.Manipulator ~= _GLL.boneGizmo then UpdateJoints(BoneGizmo.dummy) return end

        if state.finger then
            local cur = GetJointTransform(state.jointUuid)
            if cur then applyFingerEdit(state, cur) end
            if state.moved then
                fingerLastCurl[state.key] = state.curl
                fingerLastSpread[state.key] = state.spread
            end
            ResetFingerHandle(state.key)
            commitEdit(state, state.key, state.vars)
            SetJointScale(Settings.jointScale)
            return
        end

        if state.origin then
            local cur = GetJointTransform(state.jointUuid)
            if state.moved and cur then writeOriginPose(state, cur, data.Mode) end
            commitEdit(state, ORIGIN_KEY, state.vars)
            return
        end

        local endTransform = data.EndTransforms and data.EndTransforms[state.jointUuid]
        local resetRotation = data.Mode == 'Rotate' and endTransform and endTransform.RotationQuat
            and math.abs(endTransform.RotationQuat[1]) < 0.0001
            and math.abs(endTransform.RotationQuat[2]) < 0.0001
            and math.abs(endTransform.RotationQuat[3]) < 0.0001
            and math.abs(endTransform.RotationQuat[4] - 1) < 0.0001
        if resetRotation then
            beginMode(state, 'Rotate')
            if state.rootComp then
                writeRootPose(state, { 0, 0, 0, 1 }, state.startVisual)
                armSpineFollow(state, state.startVisual)
            else
                setPose(state.boneName .. '_Rot', { 0, 0, 0, 1 })
            end
        else
            applyEdit(data)
        end

        commitEdit(state, state.boneName, collectVars(state))

        OnTicks(3, function() UpdateJoints(BoneGizmo.dummy) end)
        SetJointScale(Settings.jointScale)
    end

    API.Events.OnTransformStart:Subscribe(startEdit)
    API.Events.OnTransformApplied:Subscribe(applyEdit)
    API.Events.OnTransformEnd:Subscribe(finishEdit)
    API.Events.OnModeChanged:Subscribe(function(mode)
        _GLL.States.gizmoMode = mode

        if _GLL.States.gizmoMode == 'Move' and
            (_GLL.selectedBone == 'Wrist_L'
                or _GLL.selectedBone == 'Wrist_R'
                or _GLL.selectedBone == 'Ankle_L'
                or _GLL.selectedBone == 'Ankle_R')
        then
            _GLL.boneGizmo:SetSpace('World')
        else
            _GLL.boneGizmo:SetSpace('Local')
        end
    end)

    API.Events.OnSpaceChanged:Subscribe(function(space)
        _GLL.States.gizmoSpace = space
    end)

    API.Events.OnClearSelection:Subscribe(function()
        if _GLL.States.inPhotoMode then _GLL.GizmoDummySelections = {} end
    end)

    API.Events.OnMoveToCursor:Subscribe(function()
        if not _GLL.States.inPhotoMode then return end
        for _, dummy in pairs(Dummy:GetAll()) do
            local visual = dummy.Visual and dummy.Visual.Visual
            if visual and dummy.DummyOriginalTransform then
                local serialized = Ext.Types.Serialize(visual.WorldTransform)
                Ext.Types.Unserialize(dummy.DummyOriginalTransform.Transform, serialized)
            end
        end
        OnTicks(3, function() UpdateJoints(BoneGizmo.dummy) end)
    end)
end