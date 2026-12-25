--!strict
-- Tells clients what the server registered, independently of the transport in use.
-- The server writes ObjectValues (custom modules) and StringValues (default command names)
-- under ReplicatedStorage; the client observes them in a fixed order: hooks, types,
-- default commands, then custom commands.

----- Services -----
const ReplicatedStorage = game:GetService "ReplicatedStorage"
const RunService = game:GetService "RunService"

----- Shared -----
const Limits = require("../Constants/Limits")
const Messages = require("../Constants/Messages")
const Names = require("../Constants/Names")
const Log = require("./Util/Log")

----- Types -----
export type ModuleObserver = (module: ModuleScript) -> ()
export type NameObserver = (name: string) -> ()

export type ManifestObservers = {
	read OnHookModule: ModuleObserver,
	read OnTypeModule: ModuleObserver,
	read OnDefaultCommand: NameObserver,
	read OnCommandModule: ModuleObserver,
}

----- CONFIG -----
const Instances = Names.Instances
const ERROR_LEVEL = Limits.CALLER_ERROR_LEVEL
const FOLDER_ORDER = table.freeze {
	Instances.MANIFEST_HOOKS,
	Instances.MANIFEST_TYPES,
	Instances.MANIFEST_DEFAULT_COMMANDS,
	Instances.MANIFEST_COMMANDS,
}

----- variables -----
local root: Folder? = nil

----- Helpers -----
const function CreateRoot(): Folder
	const created = Instance.new "Folder"
	created.Name = Instances.MANIFEST

	for _, folderName in FOLDER_ORDER do
		const folder = Instance.new "Folder"
		folder.Name = folderName
		folder.Parent = created
	end

	created.Parent = ReplicatedStorage
	root = created
	return created
end

const function GetServerFolder(name: string): Folder
	if not RunService:IsServer() then
		Log.Fail(Messages.Errors.SERVER_ONLY "Manifest publishing", ERROR_LEVEL)
	end

	const manifest = root or CreateRoot()
	const folder = manifest:FindFirstChild(name)
	assert(folder and folder:IsA "Folder", Log.Expected("Folder", folder))
	return folder
end

const function ResolveModule(value: ObjectValue, callback: ModuleObserver)
	const function TryResolve(): boolean
		const target = value.Value
		if target and target:IsA "ModuleScript" then
			callback(target)
			return true
		end
		return false
	end

	if TryResolve() then
		return
	end

	-- The ObjectValue can replicate before the module it points to.
	local connection: RBXScriptConnection? = nil
	connection = value:GetPropertyChangedSignal("Value"):Connect(function()
		if TryResolve() and connection then
			connection:Disconnect()
		end
	end)
end

const function ObserveModules(folder: Instance, callback: ModuleObserver)
	const function Handle(child: Instance)
		if child:IsA "ObjectValue" then
			ResolveModule(child, callback)
		end
	end

	for _, child in folder:GetChildren() do
		Handle(child)
	end
	folder.ChildAdded:Connect(Handle)
end

const function ObserveNames(folder: Instance, callback: NameObserver)
	const function Handle(child: Instance)
		if child:IsA "StringValue" then
			callback(child.Value)
		end
	end

	for _, child in folder:GetChildren() do
		Handle(child)
	end
	folder.ChildAdded:Connect(Handle)
end

----- Manifest -----
const Manifest = {}

--[[
	Server only. Creates the manifest so clients waiting on it never hang, even when
	nothing custom is registered.
]]
function Manifest.Create()
	GetServerFolder(Instances.MANIFEST_COMMANDS)
end

function Manifest.PublishModule(folderName: string, module: ModuleScript)
	if not module:IsDescendantOf(ReplicatedStorage) then
		Log.Warn(Messages.Errors.MODULE_NOT_REPLICATED(module:GetFullName()))
		return
	end

	const folder = GetServerFolder(folderName)
	for _, child in folder:GetChildren() do
		if child:IsA "ObjectValue" and child.Value == module then
			return
		end
	end

	const value = Instance.new "ObjectValue"
	value.Name = module.Name
	value.Value = module
	value.Parent = folder
end

function Manifest.PublishDefaultCommand(commandName: string)
	const folder = GetServerFolder(Instances.MANIFEST_DEFAULT_COMMANDS)
	if folder:FindFirstChild(commandName) then
		return
	end

	const value = Instance.new "StringValue"
	value.Name = commandName
	value.Value = commandName
	value.Parent = folder
end

--[[
	Client only. Replays everything already published, then keeps listening.
]]
function Manifest.Observe(observers: ManifestObservers)
	const manifest = ReplicatedStorage:WaitForChild(Instances.MANIFEST)

	ObserveModules(manifest:WaitForChild(Instances.MANIFEST_HOOKS), observers.OnHookModule)
	ObserveModules(manifest:WaitForChild(Instances.MANIFEST_TYPES), observers.OnTypeModule)
	ObserveNames(manifest:WaitForChild(Instances.MANIFEST_DEFAULT_COMMANDS), observers.OnDefaultCommand)
	ObserveModules(manifest:WaitForChild(Instances.MANIFEST_COMMANDS), observers.OnCommandModule)
end

----- Return -----
return table.freeze(Manifest)
