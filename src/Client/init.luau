--!strict
-- The client entry point.
--   local Client = MiCmdr.Client.Start({ ActivationKeys = { Enum.KeyCode.F2 } })
--   Client:SetPlaceName("Lobby")

----- Services -----
const RunService = game:GetService "RunService"

----- Packages -----
const Signal = require("../roblox_packages/Signal")

----- Shared -----
const RuntimeClass = require("./Core/Runtime")
const ActiveRuntime = require("./Core/ActiveRuntime")
const Manifest = require("./Core/Manifest")
const Log = require("./Core/Util/Log")
const RemoteTransport = require("./Transport")
const BuiltInTypes = require("./Types")
const DefaultCommands = require("./Commands")
const Defaults = require("./Constants/Defaults")
const Messages = require("./Constants/Messages")
const ConsoleClass = require("@self/Interface/Console")
const CreateEventHandlers = require("@self/EventHandlers")

----- Types -----
const Core = require("./Typedef/Core")
const ClientTypes = require("./Typedef/Client")

type Runtime = Core.Runtime
type LineOptions = Core.LineOptions
type EventHandler = Core.EventHandler
type CmdrClient = ClientTypes.CmdrClient
type ClientOptions = ClientTypes.ClientOptions
type ClientSettings = ClientTypes.ClientSettings
type Console = ClientTypes.Console

----- CONFIG -----
const REALM = "MiCmdr.Client"

----- variables -----
local started: CmdrClient? = nil

----- Fn Refs -----
const Fail = Log.Fail

----- Helpers -----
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

const function ObserveManifest(runtime: Runtime)
	const registry = runtime.Registry

	Manifest.Observe {
		OnHookModule = function(module: ModuleScript)
			registry:RegisterHookModule(module)
		end,
		OnTypeModule = function(module: ModuleScript)
			registry:RegisterTypeModule(module)
		end,
		OnDefaultCommand = function(name: string)
			const command = DefaultCommands.ByName[name]
			if command == nil then
				Log.Warn(Messages.Errors.UNKNOWN_DEFAULT_COMMAND(name))
				return
			end
			registry:RegisterCommand(command, true)
		end,
		OnCommandModule = function(module: ModuleScript)
			registry:RegisterCommandModule(module)
		end,
	}
end

----- Methods -----
const function SetEnabled(self: CmdrClient, enabled: boolean)
	self._Settings.Enabled = enabled
	if not enabled then
		self._Console:Hide()
	end
end

const function SetActivationKeys(self: CmdrClient, keys: { Enum.KeyCode })
	self._Settings.ActivationKeys = table.clone(keys)
	self._Console:BindActivationKeys()
end

const function SetActivationUnlocksMouse(self: CmdrClient, enabled: boolean)
	self._Settings.ActivationUnlocksMouse = enabled
	self._Console:UpdateMouseUnlock()
end

const function SetMashToEnable(self: CmdrClient, enabled: boolean)
	self._Settings.MashToEnable = enabled
end

const function SetHideOnLostFocus(self: CmdrClient, enabled: boolean)
	self._Settings.HideOnLostFocus = enabled
end

const function SetPlaceName(self: CmdrClient, name: string)
	self._Settings.PlaceName = name
	self._Console:UpdatePrompt()
end

const function Show(self: CmdrClient)
	self._Console:Show()
end

const function Hide(self: CmdrClient)
	self._Console:Hide()
end

const function Toggle(self: CmdrClient)
	self._Console:Toggle()
end

const function IsVisible(self: CmdrClient): boolean
	return self._Console:IsVisible()
end

const function HandleEvent(self: CmdrClient, event: string, handler: EventHandler)
	self.Runtime._EventHandlers[event] = handler
end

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
	runtime._ClientTransport = transport

	const settings = CreateSettings(options)
	const toggled: Signal.Signal<boolean> = Signal.new()
	const console = ConsoleClass.new(runtime, settings, toggled)
	runtime._Interface = console

	const handlers = CreateEventHandlers {
		AddLine = function(text: string, lineOptions: LineOptions?)
			console:AddLine(text, lineOptions)
		end,
		RunBeforeCommandRegisterHooks = function()
			runtime.Dispatcher:RunBeforeCommandRegisterHooks()
		end,
	}
	for event, handler in handlers do
		runtime._EventHandlers[event] = handler
	end

	transport:SetEventHandler(function(event: string, ...: any)
		const handler = runtime:GetEventHandler(event)
		if handler then
			handler(...)
		end
	end)

	runtime.Registry:RegisterTypes(BuiltInTypes.All)
	task.spawn(ObserveManifest, runtime)

	const self: CmdrClient = {
		Runtime = runtime,
		Registry = runtime.Registry,
		Dispatcher = runtime.Dispatcher,
		Toggled = toggled,

		_Console = console,
		_Settings = settings,

		SetEnabled = SetEnabled,
		SetActivationKeys = SetActivationKeys,
		SetActivationUnlocksMouse = SetActivationUnlocksMouse,
		SetMashToEnable = SetMashToEnable,
		SetHideOnLostFocus = SetHideOnLostFocus,
		SetPlaceName = SetPlaceName,
		Show = Show,
		Hide = Hide,
		Toggle = Toggle,
		IsVisible = IsVisible,
		HandleEvent = HandleEvent,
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
