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

    _GLL.gizmo = API.CreateManipulator()
    _GLL.boneGizmo = API.CreateManipulator({
        GizmoSize = 0.06,
        QuadInset = 0.3,
        QuadSize = 0.1
    })
    _GLL.boneGizmo:SetSpace('Local')

    local edit = { active = nil }

    local function copy3(v) return { v[1], v[2], v[3] } end
    local function copy4(v) return { v[1], v[2], v[3], v[4] } end
    local function quatInverse(q) return { -q[1], -q[2], -q[3], q[4] } end

    -- GizmoLib's local frame is X=depth and Z=height, while BoneZone pose
    -- variables use Z=depth and X=height.  Y is height-independent in both.
    local function gizmoVectorToPose(v)
        return { v[3], v[2], -v[1] }
    end

    local function gizmoQuatToPose(q)
        if not q then return { 0, 0, 0, 1 } end
        return { q[3], q[2], -q[1], q[4] }
    end

    -- Отражение дельты вращения относительно покоя (ось Y - левый/правый).
    local function mirrorDeltaQ(d)
        return { -d[1], d[2], -d[3], d[4] }
    end

    -- Средняя линия (Spine, Chest, Root, Head): зеркальной кости нет.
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

    local function vsub(a, b) return Ext.Math.Sub(a, b) end
    local function vadd(a, b) return Ext.Math.Add(a, b) end
    local function vmul(a, n) return Ext.Math.Mul(a, n) end
    local function vlen(a) return Ext.Math.Length(a) end
    local function vdot(a, b) return Ext.Math.Dot(a, b) end
    local function vcross(a, b)
        return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] }
    end

    local IDENT = { 0, 0, 0, 1 }
    local UP = { 0, 1, 0 }
    local RIGHT = { 1, 0, 0 }

    -- Нормализация кватерниона: защита от накопления масштаба.
    local function nq(q)
        if not q then return { 0, 0, 0, 1 } end
        local l = math.sqrt(q[1] * q[1] + q[2] * q[2] + q[3] * q[3] + q[4] * q[4])
        if l < 0.0001 then return { 0, 0, 0, 1 } end
        return { q[1] / l, q[2] / l, q[3] / l, q[4] / l }
    end

    local function qmul(a, b) return nq(Ext.Math.QuatMul(a, b)) end
    local function qinv(q) return nq(quatInverse(q)) end

    -- Поворот от a к b. Нулевой вектор даёт тождественный поворот.
    local function fromTo(a, b)
        local la, lb = vlen(a), vlen(b)
        if la < 0.0001 or lb < 0.0001 then return IDENT end
        return nq(Ext.Math.QuatFromToRotation(vmul(a, 1 / la), vmul(b, 1 / lb)))
    end

    -- Поворот точки v вокруг p.
    local function rotAbout(p, q, v)
        return vadd(p, Ext.Math.QuatRotate(q, vsub(v, p)))
    end

    -- Перпендикуляр к forward в сторону v. nil, если v почти параллелен forward.
    local function perpTo(v, forward)
        if not v then return nil end
        local p = vsub(v, vmul(forward, vdot(v, forward)))
        local l = vlen(p)
        if l < 0.0001 then return nil end
        return vmul(p, 1 / l)
    end

    -- idx:
    --   0 = лопатка (поворачивает/двигает руку целиком)
    --   1 = корень (плечо/бедро)
    --   2 = середина (локоть/колено)
    --   3 = конечник (кисть/стопа)
    -- flag: чекбокс, при котором включается IK этой кости.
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

    -- Двухкостевой IK. Сторона изгиба: сначала последняя (fallbackPole, для непрерывности),
    -- потом подсказка hint (от старта драга), потом запасные векторы.
    -- Возвращает позицию середины, конечника и единичный вектор изгиба.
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

    local function unitOrNil(v)
        local l = vlen(v)
        if l < 0.0001 then return nil end
        return vmul(v, 1 / l)
    end

    -- Сторона изгиба для позы p1-p2-p3 (нормаль-направление колена/локтя).
    local function bendPole(p1, p2, p3)
        local fw = unitOrNil(vsub(p3, p1))
        if not fw then return nil end
        return perpTo(vsub(p2, p1), fw)
    end

    -- ===== Симметрия: отражаем МИРОВЫЕ изменения на партнёра =====
    -- Покой правой кости не является зеркалом левой, поэтому значения поз не отражаются:
    -- отражаем изменение движения и прикладываем его к стартовой позе партнёра.

    -- Отражение вектора (смещения) относительно плоскости с нормалью n.
    local function mirrorVec(v, n)
        return vsub(v, vmul(n, 2 * vdot(v, n)))
    end

    -- Отражение точки относительно плоскости симметрии (центр c, нормаль n).
    local function mirrorPoint(p, c, n)
        return vsub(p, vmul(n, 2 * vdot(vsub(p, c), n)))
    end

    -- Отражение вращения (псевдовектор): xyz -> -(v - 2(v.n)n), w без изменений.
    local function mirrorRot(q, n)
        local v = { q[1], q[2], q[3] }
        local r = vsub(v, vmul(n, 2 * vdot(v, n)))
        return nq({ -r[1], -r[2], -r[3], q[4] })
    end

    -- Имя парной кости. Сторона может стоять в конце (Shoulder_L, Elbow_Twist_L)
    -- или в середине (Shoulder_L_Twist_01, Hip_R_Twist_02).
    local function partnerName(boneName)
        local s, n = boneName:gsub('_L$', '_R')
        if n == 0 then s, n = boneName:gsub('_R$', '_L') end
        if n == 0 then s, n = boneName:gsub('_L_', '_R_') end
        if n == 0 then s, n = boneName:gsub('_R_', '_L_') end
        return n > 0 and s or nil
    end

    -- Имя парной переменной: Shoulder_L_Trans -> Shoulder_R_Trans, Hip_L_Twist_01_Rot -> Hip_R_Twist_01_Rot.
    -- Та же логика, что в записи, поэтому undo видит именно те переменные, которые пишутся.
    local function partnerVar(varName)
        local bone, suffix = varName:match('^(.-)(_Trans)$')
        if not bone then bone, suffix = varName:match('^(.-)(_Rot)$') end
        if not bone then return nil end
        local pn = partnerName(bone)
        return pn and (pn .. suffix) or nil
    end

    -- Плоскость симметрии: нормаль вдоль отрезка L-R, проходит через середину.
    local function symmetryPlane(pL, pR)
        local n = unitOrNil(vsub(pL, pR))
        if not n then return nil end
        return { c = vmul(vadd(pL, pR), 0.5), n = n }
    end

    -- Стартовые данные парной кости: визуальный поворот/позиция и позы из PoseValues.
    local function partnerSnap(ownerUuid, boneName)
        local pn = partnerName(boneName)
        local pj = pn and BoneGizmo.joints[pn]
        local tr = pj and GetJointTransform(pj)
        if not tr then return nil end
        return {
            name = pn,
            visualT = copy3(tr.Translate),
            visualR = nq(copy4(tr.RotationQuat)),
            trans = poseValue(ownerUuid, pn .. '_Trans', { 0, 0, 0 }),
            rot = poseQuat(ownerUuid, pn .. '_Rot'),
        }
    end

    -- Плоскость симметрии тела по тазу: не зависит от позы рук или ног.
    local function bodySymmetryPlane()
        local hl = BoneGizmo.joints['Hip_L']
        local hr = BoneGizmo.joints['Hip_R']
        local tl = hl and GetJointTransform(hl)
        local tr = hr and GetJointTransform(hr)
        if not tl or not tr then return nil end
        return symmetryPlane(tl.Translate, tr.Translate)
    end

    local function symmetrySnapshot(state)
        state.partner = partnerSnap(state.ownerUuid, state.boneName)
        state.plane = state.partner
            and (bodySymmetryPlane() or symmetryPlane(state.startVisual.Translate, state.partner.visualT))
            or nil
    end

    -- Для цепочки IK: партнёры плеча и локтя (или бедра и колена).
    local function partnerChainSnap(ownerUuid, names)
        local a = partnerSnap(ownerUuid, names[1])
        local b = partnerSnap(ownerUuid, names[2])
        if not a or not b then return nil end
        return { a, b }
    end

    -- atan2 через math.atan с одним аргументом (работает во всех версиях Lua).
    local function atan2Safe(y, x)
        if x > 0 then return math.atan(y / x) end
        if x < 0 and y >= 0 then return math.atan(y / x) + math.pi end
        if x < 0 then return math.atan(y / x) - math.pi end
        if y > 0 then return math.pi / 2 end
        if y < 0 then return -math.pi / 2 end
        return 0
    end

    -- Поворот, который переводит направление aimOld в aimNew и при этом переносит
    -- сторону изгиба poleOld в poleNew без проворота вокруг кости (swing + twist).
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

    -- Позиция бедра/плеча не дальше досягаемости стопы/кисти (цепочка не растягивается).
    local function clampToReach(ik, pos)
        local v = vsub(ik.lockTarget, pos)
        local d = vlen(v)
        local reach = (ik.a + ik.b) * 0.999
        if d <= reach then return pos end
        return vsub(ik.lockTarget, vmul(v, reach / d))
    end

    -- Зеркало позиции для локальных костей: левая и правая кость повёрнуты на 180° друг относительно друга,
    -- поэтому инвертируются все три оси. Wrist и Ankle гизмо работает в мировых осях, там только Y.
    local LOCAL_MIRROR_TRANS = { -1, -1, -1 }
    local WORLD_MIRROR_TRANS = { -1, -1, -1 }

    local function isWorldSpaceBone(boneName)
        return boneName:match('^Wrist_') ~= nil or boneName:match('^Ankle_') ~= nil
    end

    local function writeTranslation(state, current)
        local worldDelta = {
            current.Translate[1] - state.startVisual.Translate[1],
            current.Translate[2] - state.startVisual.Translate[2],
            current.Translate[3] - state.startVisual.Translate[3],
        }
        local localDelta = Ext.Math.QuatRotate(quatInverse(state.startVisual.RotationQuat), worldDelta)
        local poseDelta = gizmoVectorToPose(localDelta)
        local value = {
            state.startTranslation[1] + poseDelta[1],
            state.startTranslation[2] + poseDelta[2],
            state.startTranslation[3] + poseDelta[3],
        }
        SetValueToVarAndTableIt(state.varName, value, 'gizmo')

        local pn = partnerName(state.boneName)
        if _GLL.States.bzSymmetry and pn and not isMidlineBone(state.boneName) then
            local s = isWorldSpaceBone(state.boneName) and WORLD_MIRROR_TRANS or LOCAL_MIRROR_TRANS
            SetValueToVarAndTableIt(pn .. '_Trans', {
                value[1] * s[1],
                value[2] * s[2],
                value[3] * s[3],
            }, 'gizmo')
        end
    end

    local function writeOwnRotation(state, current)
        local curQuat = current.RotationQuat or IDENT
        local localDelta = nq(Ext.Math.QuatMul(quatInverse(state.startVisual.RotationQuat), nq(copy4(curQuat))))
        local result = nq(Ext.Math.QuatMul(state.startRotation, gizmoQuatToPose(localDelta)))
        SetValueToVarAndTableIt(state.varName, result, 'gizmo')

        local P = state.partner
        if _GLL.States.bzSymmetry and P and state.plane and not isMidlineBone(state.boneName) then
            local dL = qmul(nq(copy4(curQuat)), qinv(state.startVisual.RotationQuat))
            local dR = mirrorRot(dL, state.plane.n)
            local localP = qmul(qinv(P.visualR), qmul(dR, P.visualR))
            SetValueToVarAndTableIt(P.name .. '_Rot',
                nq(Ext.Math.QuatMul(P.rot, gizmoQuatToPose(localP))), 'gizmo')
        end
    end

    local function writeChainPose(ik, rootRes, midRes, skipMirror, T1, T2)
        local rootVar = ik.names[1] .. '_Rot'
        local midVar  = ik.names[2] .. '_Rot'
        SetValueToVarAndTableIt(rootVar, rootRes, 'gizmo')
        SetValueToVarAndTableIt(midVar, midRes, 'gizmo')

        local P = ik.partner
        if not _GLL.States.bzSymmetry or skipMirror or not P or not ik.mirrorN or not T1 then return end
        local n = ik.mirrorN

        -- Мировые изменения плеча и локтя после IK, отражённые на партнёра.
        local tS = qmul(mirrorRot(qmul(T1, qinv(ik.r0[1])), n), P[1].visualR)
        local tE = qmul(mirrorRot(qmul(T2, qinv(ik.r0[2])), n), P[2].visualR)

        local dRoot  = qmul(qinv(P[1].visualR), tS)
        local oldMid = qmul(qinv(P[1].visualR), P[2].visualR)
        local newMid = qmul(qinv(tS), tE)
        local dMid   = qmul(qinv(oldMid), newMid)

        SetValueToVarAndTableIt(P[1].name .. '_Rot',
            nq(Ext.Math.QuatMul(P[1].rot, gizmoQuatToPose(dRoot))), 'gizmo')
        SetValueToVarAndTableIt(P[2].name .. '_Rot',
            nq(Ext.Math.QuatMul(P[2].rot, gizmoQuatToPose(dMid))), 'gizmo')
    end

    -- Снимок цепочки на старте драга.
    local function ikBegin(state, force)
        local def = CHAIN_OF[state.boneName]
        if not def then return end

        if def.idx == 3 then
            if state.mode ~= 'Move' or not _GLL.States.boneIKEnabled or not _GLL.States.boneIKRotationEnabled then return end
        elseif not force and not _GLL.States[def.flag] then
            return
        end

        local pos, rot = {}, {}
        for i, name in ipairs(def.chain) do
            local j = BoneGizmo.joints[name]
            local t = j and GetJointTransform(j)
            if not t then return end
            pos[i] = copy3(t.Translate)
            rot[i] = nq(copy4(t.RotationQuat))
        end

        local a = vlen(vsub(pos[2], pos[1]))
        local b = vlen(vsub(pos[3], pos[2]))
        if a < 0.0001 or b < 0.0001 then return end

        -- Лопатка: родитель плеча. Для ног родитель не учитывается.
        local isArm = def.chain[1]:find('Shoulder') ~= nil
        local scapT = nil
        if isArm then
            local side = state.boneName:match('_(%a)$')
            local scapJoint = BoneGizmo.joints['Scapula_' .. side]
            scapT = scapJoint and GetJointTransform(scapJoint)
        end

        local rootVar = def.chain[1] .. '_Rot'
        local midVar  = def.chain[2] .. '_Rot'

        state.ik = {
            idx = def.idx,
            names = def.chain,
            a = a,
            b = b,
            p0 = pos,
            r0 = rot,
            hint = vsub(pos[2], pos[1]),
            lockTarget = copy3(pos[3]),
            pivot = scapT and copy3(scapT.Translate) or copy3(pos[1]),
            scap0 = scapT and nq(copy4(scapT.RotationQuat)) or IDENT,
            poseRoot = poseQuat(state.ownerUuid, rootVar),
            poseMid  = poseQuat(state.ownerUuid, midVar),
            lastPole = bendPole(pos[1], pos[2], pos[3]),
            pole0 = bendPole(pos[1], pos[2], pos[3]),
            rootTrans = poseValue(state.ownerUuid, def.chain[1] .. '_Trans', { 0, 0, 0 }),
            partner = partnerChainSnap(state.ownerUuid, def.chain),
            mirrorN = state.plane and state.plane.n,
        }
        state.chainVars = { rootVar, midVar }

        CaptureOldValue(state.ownerUuid, rootVar)
        CaptureOldValue(state.ownerUuid, midVar)
        for _, v in ipairs({ partnerVar(rootVar), partnerVar(midVar) }) do
            if v then CaptureOldValue(state.ownerUuid, v) end
        end
    end

    -- Один кадр драга. Решение от снимка и текущего смещения/поворота.
    local function ikFrame(state, cur)
        local ik = state.ik
        local k = ik.idx
        local p0, r0 = ik.p0, ik.r0

        local dT = vsub(cur.Translate, state.startVisual.Translate)
        local qT = qmul(nq(cur.RotationQuat), qinv(state.startVisual.RotationQuat))

        -- B: позиции цепочки до решения IK. W: мировые повороты плеча и локтя до решения.
        -- S1: новый мировой поворот лопатки (родителя плеча).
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
                -- Лопатка: вся рука поворачивается вокруг её сустава.
                S1 = qmul(qT, ik.scap0)
                for i = 1, 3 do B[i] = rotAbout(ik.pivot, qT, p0[i]) end
                W[1], W[2] = qmul(qT, r0[1]), qmul(qT, r0[2])
                hint = vsub(B[2], B[1])
            elseif k == 1 then
                -- Плечо: локоть и запястье поворачиваются вокруг плеча.
                B[1] = p0[1]
                B[2] = rotAbout(p0[1], qT, p0[2])
                B[3] = rotAbout(p0[1], qT, p0[3])
                W[1], W[2] = qmul(qT, r0[1]), qmul(qT, r0[2])
                hint = vsub(B[2], B[1])
            else
                -- Локоть: запястье поворачивается вокруг локтя.
                B[1], B[2] = p0[1], p0[2]
                B[3] = rotAbout(p0[2], qT, p0[3])
                W[1], W[2] = r0[1], qmul(qT, r0[2])
                hint = vsub(B[2], B[1])
            end
            target = ik.lockTarget
        end

        -- Сторона изгиба при вращении плеча/лопатки должна вращаться вместе с рукой,
        -- иначе IK держит локоть на старой стороне и плечо не поворачивается.
        -- pole0 хранит стартовую сторону, qT накапливается от старта, поэтому берём pole0, а не lastPole.
        local fallback = ik.lastPole
        if state.mode == 'Rotate' and k <= 1 and ik.pole0 then
            fallback = Ext.Math.QuatRotate(qT, ik.pole0)
        elseif state.mode == 'Move' and k == 2 then
            -- Колено/локоть тянем за курсором: сторона изгиба задаётся курсором, а не старой позой.
            fallback = nil
        end
        local mid, endp, pole = ikSolve(B[1], target, ik.a, ik.b, hint, fallback)
        if not mid then return end
        ik.lastPole = pole

        -- Сторона изгиба до решения (из позы, к которой привязаны W) и после.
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

        -- Позы относительно родителя (как в обычном вращении).
        -- Плечо: родитель - лопатка, старый мировой поворот S0 -> новый S1.
        local rootOld = qmul(qinv(ik.scap0), r0[1])
        local rootNew = qmul(qinv(S1), T1)
        local rootDelta = qmul(qinv(rootOld), rootNew)

        -- Локоть: родитель - плечо, старый r0[1] -> новый T1.
        local midOld = qmul(qinv(r0[1]), r0[2])
        local midNew = qmul(qinv(T1), T2)
        local midDelta = qmul(qinv(midOld), midNew)

        local rootRes = qmul(ik.poseRoot, gizmoQuatToPose(rootDelta))
        local midRes  = qmul(ik.poseMid,  gizmoQuatToPose(midDelta))

        -- Если партнёр решается отдельно (кисть/стопа), дельты на него не пишем.
        writeChainPose(ik, rootRes, midRes, state.noMirror or state.partnerIK ~= nil, T1, T2)
    end

    -- Root_M: вращение корня без поворота всего персонажа.
    -- Дочерние кости компенсируют ориентацию, чтобы остаться на месте.
    local ROOT_CHILDREN = { 'Spine1_M', 'Hip_L', 'Hip_R' }
    local MIRROR_CHILDREN_R = true

        -- Ось, по которой ноги повторяют вращение корня (мировые оси).
    local ROOT_FOLLOW_AXIS = {
        X = { 1, 0, 0 },
        Y = { 0, 1, 0 },
        Z = { 0, 0, 1 },
    }

    -- Проекция вращения на ось: оставляем только компоненту вокруг A.
    local function axisProject(dq, A)
        local d = dq[1] * A[1] + dq[2] * A[2] + dq[3] * A[3]
        return nq({ A[1] * d, A[2] * d, A[3] * d, dq[4] })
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
            local j = BoneGizmo.joints[name]
            local t = j and GetJointTransform(j)
            table.insert(rc.children, {
                rotVar = rotVar,
                startPose = nq(poseQuat(state.ownerUuid, rotVar)),
                startVisualRot = t and nq(copy4(t.RotationQuat)) or IDENT,
            })
            table.insert(state.chainVars, rotVar)
            table.insert(state.chainVars, transVar)
            CaptureOldValue(state.ownerUuid, rotVar)
            CaptureOldValue(state.ownerUuid, transVar)
        end

        state.rootComp = rc
    end

    local function gizmoFromPose(p)
        return { -p[3], p[2], p[1], p[4] }
    end

    local function writeRootPose(state, rootPose, cur)
        local rc = state.rootComp
        local newRoot = nq(rootPose)
        SetValueToVarAndTableIt('Root_M_Rot', newRoot, 'gizmo')

        local dW = qmul(nq(copy4(cur.RotationQuat)), qinv(nq(copy4(state.startVisual.RotationQuat))))
        for _, c in ipairs(rc.children) do
            local W = c.startVisualRot
            local D = qmul(qinv(W), qmul(qinv(dW), W))  -- мировая ориентация сохраняется
            SetValueToVarAndTableIt(c.rotVar, nq(Ext.Math.QuatMul(c.startPose, gizmoQuatToPose(D))), 'gizmo')
        end

        if _GLL.States.bzSymmetry then
            local mirrorRoot = getSymmetryVarName('Root_M_Rot')
            if mirrorRoot then SetValueToVarAndTableIt(mirrorRoot, newRoot, 'gizmo') end
        end
    end

    local SPINE_BONES = { Spine1_M = true, Spine2_M = true, Chest_M = true }

    -- Снимки IK рук на старте драга позвоночника (кисти будут зафиксированы).
    local SPINE_BONES = { Spine1_M = true, Spine2_M = true, Chest_M = true }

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
                local sub = { boneName = 'Hip_' .. side, mode = state.mode, ownerUuid = state.ownerUuid }
                ikBegin(sub, true)
                if sub.ik then
                    local side = sub.boneName:match('_(%a)$')
                    local ankleN, toesN = 'Ankle_' .. side, 'Toes_' .. side
                    local aj, tj = BoneGizmo.joints[ankleN], BoneGizmo.joints[toesN]
                    local at = aj and GetJointTransform(aj)
                    local tt = tj and GetJointTransform(tj)
                    if at and tt then
                        sub.foot = {
                            anklePose = poseQuat(state.ownerUuid, ankleN .. '_Rot'),
                            toesPose = poseQuat(state.ownerUuid, toesN .. '_Rot'),
                            ankleVis = nq(copy4(at.RotationQuat)),
                            toesVis = nq(copy4(tt.RotationQuat)),
                        }
                        state.chainVars = state.chainVars or {}
                        for _, v in ipairs({ ankleN .. '_Rot', toesN .. '_Rot' }) do
                            table.insert(state.chainVars, v)
                            CaptureOldValue(state.ownerUuid, v)
                        end
                    end
                    table.insert(state.spineArms, sub)
                    -- дальше существующий код: state.chainVars для sub.chainVars
                end
            end
            return
        end

        if not SPINE_BONES[state.boneName] or not _GLL.States.bzLockWrist then return end
        state.spineArms = {}
        for _, side in ipairs({ 'L', 'R' }) do
            local sub = { boneName = 'Shoulder_' .. side, mode = state.mode, ownerUuid = state.ownerUuid }
            ikBegin(sub)
            if sub.ik then
                table.insert(state.spineArms, sub)
                addChainVars(state, {
                    'Hip_' .. side .. '_Rot',
                    'Knee_' .. side .. '_Rot',
                })
            end
        end
    end

    local function armSpineFollow(state, cur)
        if not state.spineArms then return end
        local isRot = state.mode == 'Rotate'
        local dT = vsub(cur.Translate, state.startVisual.Translate)
        local qT = qmul(nq(cur.RotationQuat), qinv(state.startVisual.RotationQuat))
        local pivot = state.startVisual.Translate

        for _, sub in ipairs(state.spineArms) do
            local ik = sub.ik
            local p0, r0 = ik.p0, ik.r0
            local isLeg = sub.boneName:match('^Hip_') ~= nil

            local B, S1, W1, W2 = {}, nil, nil, nil
            if isRot then
                if isLeg then
                    for i = 1, 3 do B[i] = p0[i] end        -- бедро не двигается
                    S1 = ik.scap0
                    W1, W2 = r0[1], r0[2]                  -- ориентация бедра сохраняется компенсацией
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

                local rootOld = qmul(qinv(ik.scap0), r0[1])
                local rootNew = qmul(qinv(S1), T1)
                local rootDelta = qmul(qinv(rootOld), rootNew)

                local midOld = qmul(qinv(r0[1]), r0[2])
                local midNew = qmul(qinv(T1), T2)
                local midDelta = qmul(qinv(midOld), midNew)

                local rootRes = qmul(ik.poseRoot, gizmoQuatToPose(rootDelta))
                local midRes = qmul(ik.poseMid, gizmoQuatToPose(midDelta))
                if isLeg and isRot then
                    SetValueToVarAndTableIt(ik.names[2] .. '_Rot', midRes, 'gizmo')  -- только колено
                else
                    writeChainPose(ik, rootRes, midRes, true)
                end

                -- Ступня и пальцы сохраняют мировую ориентацию (параллельно виртуальной земле).
                local f = sub.foot
                if isLeg and f then
                    local side = sub.boneName:match('_(%a)$')

                    local ankleWorld = qmul(qinv(qT), f.ankleVis)
                    local ankleDelta = qmul(
                        qinv(qmul(qinv(r0[2]), r0[3])),
                        qmul(qinv(T2), ankleWorld)
                    )
                    SetValueToVarAndTableIt('Ankle_' .. side .. '_Rot',
                        nq(Ext.Math.QuatMul(f.anklePose, gizmoQuatToPose(ankleDelta))), 'gizmo')

                    local toesWorld = qmul(qinv(qT), f.toesVis)
                    local toesDelta = qmul(
                        qinv(qmul(qinv(r0[3]), f.toesVis)),
                        qmul(qinv(ankleWorld), toesWorld)
                    )
                    SetValueToVarAndTableIt('Toes_' .. side .. '_Rot',
                        nq(Ext.Math.QuatMul(f.toesPose, gizmoQuatToPose(toesDelta))), 'gizmo')
                end
            end
        end
    end

    -- Перед каждым драгом подтягиваем текущие позы персонажа из genome-переменных.
    -- Нужно после перезагрузки мода: иначе PoseValues пустой и IK стартует с нулевой позы.
    local function refreshPoseFromGenome()
        local entity = getSelectedDummy()
        if entity then
            TableBoneValues(entity)
        end
    end

        -- ===== Ручки пальцев =====
    local FINGER_MAX = math.rad(90)
    local FINGER_AXIS = { 0, 0, 1 }   -- ось сгиба пальцев в позе, проверить на руке
    local FINGER_RANGE = 0.1          -- высота ручки, на которой палец сгибается полностью
    local FINGER_PREFIX = {
        Thumb = 'ThumbFinger', Index = 'IndexFinger', Middle = 'MiddleFinger',
        Ring = 'RingFinger', Pinky = 'PinkyFinger',
    }

    -- Кости пальцев для ключа Fingers_<kind>_<side>. kind = All или имя пальца.
    local function fingerBonesFor(key)
        local kind, side = key:match('^Fingers_(%a+)_([LR])$')
        if not kind then return nil end
        local out = {}
        for _, name in ipairs(BodyBones.Hands) do
            if name:match('_' .. side .. '$') then
                if kind == 'All' or name:match('^' .. FINGER_PREFIX[kind]) then
                    table.insert(out, name)
                end
            end
        end
        return out
    end

    local fingerLastCurl = {}   -- последний применённый сгиб по каждой кости
    local FINGER_BACK = 0.5     -- на сколько можно выгнуть назад, доля от FINGER_RANGE
    local fingerLastSpread = {}   -- разведение по каждой кости
    local FINGER_SPREAD_MAX = math.rad(15)
    local FINGER_SPREAD_RANGE = 0.12           -- смещение ручки по X для полного разведения
    local FINGER_SPREAD_AXIS = { 0, 1, 0 }     -- ось разведения в позе; если не та, поменяйте на {1,0,0} или {0,0,1}
    -- Кости, которые разводятся вбок (основания пальцев). Остальные только сгибаются.
    local FINGER_SPREAD_BONES = {
        ThumbFinger1 = true, IndexFinger1 = true, MiddleFinger1 = true,
        RingFinger0 = true, PinkyFinger0 = true,
    }

    local function isSpreadBone(bone)
        local base = bone:match('^(%a+%d)_')
        return base ~= nil and FINGER_SPREAD_BONES[base] == true
    end


    local function fingerDelta(curl)
        return Ext.Math.QuatRotateAxisAngle(IDENT, FINGER_AXIS, FINGER_MAX * curl)
    end

    -- Коэффициент сгиба по сегменту пальца: 0 = пястная кость, 1..3 = фаланги (1 у основания, 3 у кончика).
    -- Меняйте значения, чтобы подстроить сгиб каждого сегмента.
    local FINGER_SEGMENT_FACTOR = {
        [0] = 0.1,   -- пястная кость (Finger0): двигает ладонь
        [1] = 0.9,   -- основание пальца
        [2] = 0.6,   -- средняя фаланга
        [3] = 0.4,   -- кончик
    }

    local function fingerBoneFactor(bone)
        local seg = tonumber(bone:match('Finger(%d)_'))
        return seg and FINGER_SEGMENT_FACTOR[seg] or 1.0
    end

    -- Знак сгиба: 1 для своей руки и для зеркальной при включённой симметрии, 0 - не двигать.
    local function fingerSign(state, bone)
        local bSide = bone:match('_([LR])$')
        if bSide == state.side then return 1 end
        if _GLL.States.bzSymmetry then return 1 end
        return 0
    end

        -- Пределы сгиба в долях FINGER_MAX: отрицательные значения - выгиб назад.
    local FINGER_CURL_MIN = -1.0
    local FINGER_CURL_MAX = 1.5

    -- Базовая поза пальца (без сгиба). Запоминается при первом касании, дальше не меняется.
    local fingerBase = {}
    local function fingerBaseOf(ownerUuid, b)
        if not fingerBase[b] then
            fingerBase[b] = poseQuat(ownerUuid, b .. '_Rot')
        end
        return fingerBase[b]
    end

    local function startFingerEdit(jointUuid, key, ownerUuid)
        local bones = fingerBonesFor(key)
        if not bones or #bones == 0 then return end

        local all, seen = {}, {}
        for _, b in ipairs(bones) do
            if not seen[b] then seen[b] = true; table.insert(all, b) end
            local pn = _GLL.States.bzSymmetry and partnerName(b)
            if pn and not seen[pn] then seen[pn] = true; table.insert(all, pn) end
        end

        local rest, vars = {}, {}
        for _, b in ipairs(all) do
            rest[b] = fingerBaseOf(ownerUuid, b)
            table.insert(vars, b .. '_Rot')
            CaptureOldValue(ownerUuid, b .. '_Rot')
        end

        -- Стартуем с последнего сохранённого сгиба этой руки (берём первую кость ручки).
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
            prevCurl = fingerLastCurl[first] or 0,
            prevSpread = fingerLastSpread[first] or 0,
            curl = fingerLastCurl[first] or 0,
            spread = fingerLastSpread[first] or 0,
        }
    end

    local function applyFingerEdit(state, cur)
        state.moved = true

        -- Сгиб: вертикаль ручки. Разведение: горизонталь ручки.
        local relCurl = (cur.Translate[2] - state.startY) / FINGER_RANGE
        local curl = math.max(FINGER_CURL_MIN, math.min(FINGER_CURL_MAX, state.prevCurl + relCurl))
        local relSpread = (cur.Translate[1] - state.startX) / FINGER_SPREAD_RANGE
        local spread = math.max(-1, math.min(1, state.prevSpread + relSpread))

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
            local curlD = fingerDelta(curl * fingerBoneFactor(b))
            local d = curlD
            if isSpreadBone(b) then
                d = qmul(curlD, spreadD)
            end
            SetValueToVarAndTableIt(b .. '_Rot', qmul(state.rest[b], d), 'gizmo')
        end
    end

    local function startEdit(data)
        if not data or data.Manipulator ~= _GLL.boneGizmo then return end
        local target = data and data.Targets and data.Targets[1]
        local jointUuid = target and target.Guid
        local key = jointUuid and BoneGizmo.customNames and BoneGizmo.customNames[jointUuid]
        if key then
            if BoneGizmo.ownerUuid then startFingerEdit(jointUuid, key, BoneGizmo.ownerUuid) end
            return
        end
        if not isBoneJoint(jointUuid) then return end
        refreshPoseFromGenome()

        local ownerUuid = BoneGizmo and BoneGizmo.ownerUuid or getSelectedDummyOwnerUuid()
        local boneName = JointUuidBoneNameMap[jointUuid]
        local visualTransform = data.StartTransforms and data.StartTransforms[jointUuid] or GetJointTransform(jointUuid)
        if not ownerUuid or not boneName or not visualTransform then return end

        UnderEditing[boneName] = true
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
                RotationQuat = copy4(visualTransform.RotationQuat),
            },
            startTranslation = poseValue(ownerUuid, boneName .. '_Trans', { 0, 0, 0 }),
            startRotation = poseQuat(ownerUuid, boneName .. '_Rot'),
        }
    end

    -- Симметрия включена: позиция оригинала копируется в зеркальную кость (Y - левый/правый).
    local function copyPositionToPartner(ownerUuid, boneName)
        if isMidlineBone(boneName) then return end
        local pn = partnerName(boneName)
        if not pn then return end
        local src = poseValue(ownerUuid, boneName .. '_Trans', { 0, 0, 0 })
        local s = isWorldSpaceBone(boneName) and WORLD_MIRROR_TRANS or LOCAL_MIRROR_TRANS
        SetValueToVarAndTableIt(pn .. '_Trans', {
            src[1] * s[1],
            src[2] * s[2],
            src[3] * s[3],
        }, 'gizmo')
    end

    local CHAIN_SNAP = {
        'Root_M', 'Spine1_M', 'Spine2_M', 'Chest_M',
        'Hip_L', 'Knee_L', 'Ankle_L', 'Toes_L',
        'Hip_R', 'Knee_R', 'Ankle_R', 'Toes_R',
    }

    -- Старые значения всех костей цепочки запоминаются до драга, чтобы undo вернул всю позу.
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

    local function beginMode(state, mode)
        if state.mode then return state.mode == mode end
        if mode ~= 'Move' and mode ~= 'Rotate' then return false end

        state.mode = mode
        state.varName = state.boneName .. (mode == 'Move' and '_Trans' or '_Rot')

        CaptureOldValue(state.ownerUuid, state.varName)

        -- Старые значения всех партнёров сохраняем до любой записи, иначе undo их не вернёт.
        local names = { state.boneName }
        local def = CHAIN_OF[state.boneName]
        for _, name in ipairs(def and def.chain or {}) do table.insert(names, name) end

        local seen = {}
        local toCapture = { partnerVar(state.varName) }
        for _, name in ipairs(names) do
            table.insert(toCapture, partnerVar(name .. '_Trans'))
        end
        for _, pv in ipairs(toCapture) do
            if pv and not seen[pv] then
                seen[pv] = true
                CaptureOldValue(state.ownerUuid, pv)
            end
        end

        -- Начальная синхронизация позиций партнёров при включённой симметрии.
        if _GLL.States.bzSymmetry then
            for _, name in ipairs(names) do
                copyPositionToPartner(state.ownerUuid, name)
            end
        end

        symmetrySnapshot(state)
        snapshotChain(state)
        ikBegin(state)
                -- Кисть/стопа при симметрии: партнёр решается отдельно к зеркалу курсора.
        state.partnerIK = nil
        if _GLL.States.bzSymmetry and state.ik and state.ik.idx == 3 and state.plane then
            local sub = {
                boneName = partnerName(state.boneName),
                mode = 'Move',
                ownerUuid = state.ownerUuid,
                startVisual = state.startVisual,
                noMirror = true,
            }
            ikBegin(sub)
            if sub.ik then state.partnerIK = sub end
        end
        rootCompensationBegin(state)
        armSpineBegin(state)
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

    local function applyEdit(data)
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
        if not beginMode(state, data.Mode) then return end
        local current = GetJointTransform(state.jointUuid)
        if not current then return end

        if state.mode == 'Move' then
            -- Бедро/плечо: ограничиваем перенос, чтобы стопа/кисть оставалась на месте.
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
                if state.partnerIK and state.plane then
                    local mirrored = mirrorPoint(current.Translate, state.plane.c, state.plane.n)
                    ikFrame(state.partnerIK, { Translate = mirrored, RotationQuat = current.RotationQuat })
                end
                armSpineFollow(state, current)
            end

        elseif state.mode == 'Rotate' then
            if state.rootComp then
                local localDelta = nq(Ext.Math.QuatMul(
                    quatInverse(state.startVisual.RotationQuat),
                    nq(copy4(current.RotationQuat))
                ))
                writeRootPose(state, qmul(state.startRotation, gizmoQuatToPose(localDelta)), current)
                armSpineFollow(state, state.startVisual)
                return
            end
            if state.ik then
                -- Лопатка сама поворачивается обычным путём, руку считает IK.
                if state.ik.idx == 0 then
                    writeOwnRotation(state, current)
                end
                ikFrame(state, current)
                return
            end
            writeOwnRotation(state, current)
            armSpineFollow(state, current)
        end
    end

    local function finishEdit(data)
        local state = edit.active
        if not state or not data or data.Manipulator ~= _GLL.boneGizmo then return end
        if state.finger then
            local cur = GetJointTransform(state.jointUuid)
            if cur then applyFingerEdit(state, cur) end
            if state.moved then
                for _, b in ipairs(state.bones) do
                    fingerLastCurl[b] = state.curl
                    fingerLastSpread[b] = state.spread
                end
            end
            UnderEditing[state.key] = nil
            ResetFingerHandle(state.key)
            HistorySnapshot(state.ownerUuid, state.vars)
            SetVarValuesToSliders()
            edit.active = nil
            Ext.OnNextTick(function()
                if BoneGizmo and BoneGizmo.dummy then UpdateJoints(BoneGizmo.dummy) end
            end)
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
                SetValueToVarAndTableIt(state.boneName .. '_Rot', { 0, 0, 0, 1 }, 'gizmo')
            end
        else
            applyEdit(data)
        end
        UnderEditing[state.boneName] = nil

        local Vars, seen = {}, {}
        for _, v in ipairs({ state.varName, table.unpack(state.chainVars or {}) }) do
            if v and not seen[v] then
                seen[v] = true
                table.insert(Vars, v)
            end
        end
        local originalVars = { table.unpack(Vars) }
        for _, varName in ipairs(originalVars) do
            local pv = partnerVar(varName)
            if pv and not seen[pv] then
                seen[pv] = true
                table.insert(Vars, pv)
            end
        end
        HistorySnapshot(state.ownerUuid, Vars)
        SetVarValuesToSliders()

        edit.active = nil
        SetVarValuesToSliders()
        Ext.OnNextTick(function()
            if BoneGizmo and BoneGizmo.dummy then UpdateJoints(BoneGizmo.dummy) end
        end)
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
    end)
end
