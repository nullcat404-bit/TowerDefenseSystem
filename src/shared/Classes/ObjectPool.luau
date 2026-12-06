--!strict
-- // Class Definition
local ObjectPool = {}
ObjectPool.__index = ObjectPool

-- // Constants
local HIDDEN_CFRAME = CFrame.new(0, 10000, 0)

-- // Constructor
function ObjectPool.new(template: Instance, initialSize: number, parent: Instance?)
    assert(typeof(template) == "Instance", "ObjectPool requires a valid template Instance")

    local self = setmetatable({
        _template = template,
        _pool = {} :: {Instance},
        _parent = parent,
    }, ObjectPool)

    for _ = 1, initialSize do
        local clone = self._template:Clone()
        if clone:IsA("BasePart") then
            clone.Anchored = true
            clone.CFrame = HIDDEN_CFRAME
        elseif clone:IsA("Model") then
            clone:PivotTo(HIDDEN_CFRAME)
        end
        clone.Parent = self._parent
        table.insert(self._pool, clone)
    end

    return self
end

export type ObjectPool = typeof(ObjectPool.new(Instance.new("Part"), 0))

-- // Methods
function ObjectPool.Get(self: ObjectPool): Instance
    local pooled = table.remove(self._pool)
    if pooled then
        return pooled
    end
    local clone = self._template:Clone()
    clone.Parent = self._parent
    return clone
end

function ObjectPool.Return(self: ObjectPool, instance: Instance)
    if instance:IsA("BasePart") then
        instance.Anchored = true
        instance.CFrame = HIDDEN_CFRAME
        instance.AssemblyLinearVelocity = Vector3.zero
    elseif instance:IsA("Model") then
        instance:PivotTo(HIDDEN_CFRAME)
    end
    table.insert(self._pool, instance)
end

function ObjectPool.Destroy(self: ObjectPool)
    for _, instance in ipairs(self._pool) do
        instance:Destroy()
    end
    table.clear(self._pool)
end

return ObjectPool
