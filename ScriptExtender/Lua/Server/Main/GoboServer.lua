_GLL.GoboLightMap = {}
_GLL.GoboRotations = {}

local GOBO_AXIS_INDEX = { x = 1, y = 2, z = 3 }


Ch.CreateGobo:SetRequestHandler(function (Data)
    if not _GLL.selectedUuid then return end
    if _GLL.GoboLightMap[_GLL.selectedUuid] then return _GLL.GoboLightMap[_GLL.selectedUuid] end
    if not Data.goboGuid then return end

    local x, y, z = Osi.GetPosition(_GLL.selectedUuid)
    local rx, ry, rz = Osi.GetRotation(_GLL.selectedUuid)
    local uuid = tostring(Data.goboGuid)

    local goboUuid = Osi.CreateAt(uuid, x, y, z, 0, 0,'')
    Osi.ToTransform(goboUuid, x, y, z, rx, ry, rz)

    _GLL.GoboLightMap[_GLL.selectedUuid] = goboUuid
    _GLL.GoboDistances = _GLL.GoboDistances or {}
    _GLL.GoboDistances[goboUuid] = Data.distance or 0.1
    if Data.rotation then
        _GLL.GoboRotations = _GLL.GoboRotations or {}
        _GLL.GoboRotations[_GLL.selectedUuid] = {Data.rotation[1] or 0, Data.rotation[2] or 0, Data.rotation[3] or 0}
    end

    UpdateGoboPosition()

    return goboUuid
end)



Ch.DeleteGobo:SetHandler(function (Data)
    local goboToDelete

    if Data == 'All' then
        local GOV = Ext.Entity.GetAllEntitiesWithComponent('GameObjectVisual')

        for _, entity in ipairs(GOV) do
            for guid, _ in pairs(GoboUuidNameMap) do
                if entity.GameObjectVisual.RootTemplateId == guid then
                    local uuid = entity.Uuid.EntityUuid
                    Osi.RequestDelete(uuid)
                end
            end
        end
        _GLL.GoboLightMap = {}
        _GLL.GoboDistances = {}
    else
        if not _GLL.GoboLightMap[_GLL.selectedUuid] then return end

        for light, gobo in pairs(_GLL.GoboLightMap) do
            if light == _GLL.selectedUuid then
                goboToDelete = gobo
            end
        end

        _GLL.GoboLightMap[_GLL.selectedUuid] = nil
        if _GLL.GoboDistances then _GLL.GoboDistances[goboToDelete] = nil end
        Osi.RequestDelete(goboToDelete)
    end
end)



Ch.GoboTranslate:SetHandler(function (Data)
    if not _GLL.selectedUuid then return end
    if not _GLL.GoboLightMap[_GLL.selectedUuid] then return end

    local goboUuid = _GLL.GoboLightMap[_GLL.selectedUuid]
    if not goboUuid then return end

    local offset = Data.offset
    local step = Data.step
    local distance = offset / step

    _GLL.GoboDistances = _GLL.GoboDistances or {}
    _GLL.GoboDistances[goboUuid] = distance

    UpdateGoboPosition()
end)



Ch.GoboRotation:SetHandler(function (Data)
    if not _GLL.selectedUuid then return end
    if not _GLL.GoboLightMap[_GLL.selectedUuid] then return end

    local axis = Data.axis
    local lightUuid = _GLL.selectedUuid

    _GLL.GoboRotations = _GLL.GoboRotations or {}
    _GLL.GoboRotations[lightUuid] = _GLL.GoboRotations[lightUuid] or {0, 0, 0}

    if GOBO_AXIS_INDEX[axis] then
        _GLL.GoboRotations[lightUuid][GOBO_AXIS_INDEX[axis]] = Data.offset / Data.step
    else
        _GLL.GoboRotations[lightUuid] = {0, 0, 0}
    end

    UpdateGoboPosition()
end)


local AXIS_X = {1, 0, 0}
local AXIS_Y = {0, 1, 0}
local AXIS_Z = {0, 0, 1}



local function EulerToMat(rx, ry, rz)
    local M = Ext.Math.Mul(Ext.Math.BuildRotation3(AXIS_Y, math.rad(ry)), Ext.Math.BuildRotation3(AXIS_X, math.rad(rx)))
    return Ext.Math.Mul(M, Ext.Math.BuildRotation3(AXIS_Z, math.rad(rz)))
end



local function MatToEuler(m)
    local c1 = Ext.Math.Mul(m, AXIS_X)
    local c2 = Ext.Math.Mul(m, AXIS_Y)
    local c3 = Ext.Math.Mul(m, AXIS_Z)

    local sx = Ext.Math.Clamp(-c3[2], -1, 1)
    local x = math.asin(sx)
    local y, z

    if math.abs(sx) < 0.99999 then
        y = math.atan(c3[1], c3[3])
        z = math.atan(c1[2], c2[2])
    else
        y = math.atan(-c1[3], c1[1])
        z = 0
    end

    return math.deg(x), math.deg(y), math.deg(z)
end



local function GetGoboRotation(lightUuid, lrx, lry, lrz)
    local rot = _GLL.GoboRotations and _GLL.GoboRotations[lightUuid]
    if not rot or (rot[1] == 0 and rot[2] == 0 and rot[3] == 0) then return lrx, lry, lrz end

    local lightMat  = EulerToMat(lrx, lry, lrz)
    local offsetMat = EulerToMat(rot[1], rot[2], rot[3])

    return MatToEuler(Ext.Math.Mul(lightMat, offsetMat))
end


-- tasty slopppppppppp
-- sloppy toppy

function UpdateGoboPosition(lightUuid)
    local lightUuid = lightUuid or _GLL.selectedUuid
    if not lightUuid then return end

    local goboUuid = _GLL.GoboLightMap[lightUuid]
    if not goboUuid then return end

    _GLL.GoboDistances = _GLL.GoboDistances or {}
    local distance = _GLL.GoboDistances[goboUuid] or 0.1
    local lx, ly, lz = Osi.GetPosition(lightUuid)
    local lrx, lry, lrz = Osi.GetRotation(lightUuid)
    local angleX = math.rad(lrx)
    local angleY = math.rad(lry)
    local dirX = math.sin(angleY) * math.cos(angleX)
    local dirY = -math.sin(angleX)
    local dirZ = math.cos(angleY) * math.cos(angleX)
    local length = math.sqrt(dirX * dirX + dirY * dirY + dirZ * dirZ)

    if length > 0 then
        dirX = dirX / length
        dirY = dirY / length
        dirZ = dirZ / length
    else
        return
    end

    local gx = lx + dirX * distance
    local gy = ly + dirY * distance
    local gz = lz + dirZ * distance
    local grx, gry, grz = GetGoboRotation(lightUuid, lrx, lry, lrz)

    Osi.ToTransform(goboUuid, gx, gy, gz, grx, gry, grz)
end