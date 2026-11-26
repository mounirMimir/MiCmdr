--!strict
-- The client entry point.
--   local Client = MiCmdr.Client.Start({ ActivationKeys = { Enum.KeyCode.F2 } })
--   Client:SetPlaceName("Lobby")

----- Services -----
const RunService = game:GetService("RunService")

----- Typedef -----
const Core = require("./Typedef/Core")
const ClientTypes = require("./Typedef/Client")

type LineOptions = Core.LineOptions
type CmdrClient = ClientTypes.CmdrClient
type ClientOptions = ClientTypes.ClientOptions
type ClientSettings = ClientTypes.ClientSettings
type Console = ClientTypes.Console

----- Dependencies -----
const Signal = require("../roblox_packages/Signal")
const RuntimeClass = require("./Core/Runtime")
const ActiveRuntime = require("./Core/ActiveRuntime")
const Manifest = require("./Core/Manifest")
const RemoteTransport = require("./Transport/Remote")
const BuiltInTypes = require("./Types")
const DefaultCommands = require("./Commands")
const Limits = require("./Constants/Limits")
const Defaults = require("./Constants/Defaults")
const Messages = require("./Constants/Messages")
const Names = require("./Constants/Names")
const ConsoleClass = require("@self/Interface/Console")
const CreateEventHandlers = require("@self/EventHandlers")

type RuntimeInternal = RuntimeClass.RuntimeInternal

type PrivateAttributes = {
	_Runtime: RuntimeInternal,
	_Console: Console,
	_Settings: ClientSettings,
}

type CmdrClientInternal = CmdrClient & PrivateAttributes

----- Constants -----
const REALM = "MiCmdr.Client"
const ERROR_LEVEL = Limits.CALLER_ERROR_LEVEL

----- State -----
local started: CmdrClient? = nil

----- Functions -----
const function Fail(message: string): never
	error(`{Names.LOG_PREFIX} {message}`, ERROR_LEVEL)
end

const function CreateSettings(options: ClientOptions?): ClientSettings
	const given: ClientOptions = options or {}

	return {
		Enabled = if given.Enabled ~= nil then given.Enabled else Defaults.ENABLED,
		ActivationKeys = table.clone(given.ActivationKeys or Defaults.ACTIVATION_KEYS),
		ActivationUnlocksMouse = if given.ActivationUnlocksMouse ~= nil
			then given.ActivationUnlocksMouse
			else Defaults.ACTIVATION_UNLOCKS_MOUSE,
		MashToEnable = if given.MashToEnable ~= nil then given.MashToEnable else Defaults.MASH_TO_ENABLE,
		HideOnLostFocus = if given.HideOnLostFocus ~= nil then given.HideOnLostFocus else Defaults.HIDE_ON_LOST_FOCUS,
		PlaceName = given.PlaceName or Defaults.PLACE_NAME,
	}
end

const function ObserveManifest(runtime: RuntimeInternal)
	const registry = runtime.Registry

	Manifest.Observe({
		OnHookModule = function(module: ModuleScript)
			registry:RegisterHookModule(module)
		end,
		OnTypeModule = function(module: ModuleScript)
			registry:RegisterTypeModule(module)
		end,
		OnDefaultCommand = function(name: string)
			const command = DefaultCommands.ByName[name]
			if command == nil then
				warn(`{Names.LOG_PREFIX} {Messages.Errors.UNKNOWN_DEFAULT_COMMAND(name)}`)
				return
			end
			registry:RegisterCommand(command, true)
		end,
		OnCommandModule = function(module: ModuleScript)
			registry:RegisterCommandModule(module)
		end,
	})
end

----- Class -----
const PublicMethods: ClientTypes.CmdrClientPublicMethods<CmdrClientInternal> = {
	SetEnabled = function(self, enabled)
		self._Settings.Enabled = enabled
		if not enabled then
			self._Console:Hide()
		end
	end,

	SetActivationKeys = function(self, keys)
		self._Settings.ActivationKeys = table.clone(keys)
		self._Console:BindActivationKeys()
	end,

	SetActivationUnlocksMouse = function(self, enabled)
		self._Settings.ActivationUnlocksMouse = enabled
		self._Console:UpdateMouseUnlock()
	end,

	SetMashToEnable = function(self, enabled)
		self._Settings.MashToEnable = enabled
	end,

	SetHideOnLostFocus = function(self, enabled)
		self._Settings.HideOnLostFocus = enabled
	end,

	SetPlaceName = function(self, name)
		self._Settings.PlaceName = name
		self._Console:UpdatePrompt()
	end,

	Show = function(self)
		self._Console:Show()
	end,

	Hide = function(self)
		self._Console:Hide()
	end,

	Toggle = function(self)
		self._Console:Toggle()
	end,

	IsVisible = function(self)
		return self._Console:IsVisible()
	end,

	HandleEvent = function(self, event, handler)
		self._Runtime:__SetEventHandler(event, handler)
	end,
}

----- Client -----
const Client = {}

--[[
	Starts MiCmdr on the client: builds the console, connects the transport and registers
	everything the server published. Call once from a LocalScript.
]]
function Client.Start(options: ClientOptions?): CmdrClient
	if not RunService:IsClient() then
		Fail(Messages.Errors.CLIENT_ONLY(`{REALM}.Start`))
	end

	if started then
		Fail(Messages.Errors.ALREADY_STARTED(REALM))
	end

	const runtime = RuntimeClass.new()
	ActiveRuntime.Set(runtime)

	const transport = (if options and options.Transport then options.Transport else RemoteTransport).CreateClient()
	runtime:__SetClientTransport(transport)

	const settings = CreateSettings(options)
	const toggled: Signal.Signal<boolean> = Signal.new()
	const console = ConsoleClass.new(runtime, settings, toggled)
	runtime:__SetInterface(console)

	const handlers = CreateEventHandlers({
		AddLine = function(text: string, lineOptions: LineOptions?)
			console:AddLine(text, lineOptions)
		end,
		RunBeforeCommandRegisterHooks = function()
			runtime.Dispatcher:RunBeforeCommandRegisterHooks()
		end,
	})
	for event, handler in handlers do
		runtime:__SetEventHandler(event, handler)
	end

	transport:SetEventHandler(function(event: string, ...: any)
		const handler = runtime:GetEventHandler(event)
		if handler then
			handler(...)
		end
	end)

	runtime.Registry:RegisterTypes(BuiltInTypes.All)
	task.spawn(ObserveManifest, runtime)

	const self: CmdrClientInternal = {
		Runtime = runtime,
		Registry = runtime.Registry,
		Dispatcher = runtime.Dispatcher,
		Toggled = toggled,

		_Runtime = runtime,
		_Console = console,
		_Settings = settings,

		SetEnabled = PublicMethods.SetEnabled,
		SetActivationKeys = PublicMethods.SetActivationKeys,
		SetActivationUnlocksMouse = PublicMethods.SetActivationUnlocksMouse,
		SetMashToEnable = PublicMethods.SetMashToEnable,
		SetHideOnLostFocus = PublicMethods.SetHideOnLostFocus,
		SetPlaceName = PublicMethods.SetPlaceName,
		Show = PublicMethods.Show,
		Hide = PublicMethods.Hide,
		Toggle = PublicMethods.Toggle,
		IsVisible = PublicMethods.IsVisible,
		HandleEvent = PublicMethods.HandleEvent,
	}
	started = self

	return self
end

--[[
	Returns the started client. Errors if `Start` has not been called.
]]
function Client.Get(): CmdrClient
	const client = started
	if client == nil then
		return Fail(Messages.Errors.NOT_STARTED(REALM))
	end
	return client
end

----- Return -----
return table.freeze(Client)
