--!strict
-- // Class Definition
local ObjectPool = {}
ObjectPool.__index = ObjectPool

-- // Types
type self = {
    _template: Instance,
    _pool: {Instance},
    _parent: Instance?,
}
export type ObjectPool = typeof(setmetatable({} :: self, ObjectPool))

-- // Constructor
function ObjectPool.new(template: Instance, initialSize: number, parent: Instance?): ObjectPool
    assert(typeof(template) == "Instance", "ObjectPool requires a valid template Instance")
    
    local self = setmetatable({} :: any, ObjectPool)
    self._template = template
    self._pool = {}
    self._parent = parent

    for _ = 1, initialSize do
        local clone = self._template:Clone()
        if clone:IsA("BasePart") then
            clone.Anchored = true
            clone.CFrame = CFrame.new(0, 10000, 0)
        elseif clone:IsA("Model") then
            clone:PivotTo(CFrame.new(0, 10000, 0))
        end
        clone.Parent = self._parent
        table.insert(self._pool, clone)
    end

    return self
end

-- // Methods
function ObjectPool.Get(self: ObjectPool): Instance
    local instance = table.remove(self._pool)
    if not instance then
        instance = self._template:Clone()
        instance.Parent = self._parent
    end
    return instance
end

function ObjectPool.Return(self: ObjectPool, instance: Instance)
    if instance:IsA("BasePart") then
        instance.Anchored = true
        instance.CFrame = CFrame.new(0, 10000, 0)
        instance.AssemblyLinearVelocity = Vector3.zero
    elseif instance:IsA("Model") then
        instance:PivotTo(CFrame.new(0, 10000, 0))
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