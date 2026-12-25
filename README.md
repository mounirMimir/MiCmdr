# MiCmdr

A strictly typed command console for Roblox, rewritten from [Cmdr](https://github.com/evaera/Cmdr).

- **Typed argument handles.** Each argument is a typed value; `context:Get(handle)` returns exactly its type — no `any`, no builder chains.
- **Typed argument types.** `TypeDefinition<Transformed, Parsed>` carries both the intermediate and the final value type.
- **Typed guards.** Guards receive the argument's parsed value instead of an argument index.
- **Your server code stays on the server.** Shared modules hold definitions; modules in ServerScriptService attach the handlers with `Command.OnServer`. Only the built-in handlers ship inside the package, where clients can read them but not run them.
- **Pluggable transport.** The default runs on MiRemoteFn, and you can swap in ByteNet, Zap, or anything else that implements `Transport`.
- **Vide 0.4 console.**

## Install

```sh
pesde add mimir/micmdr --alias MiCmdr
pesde install
```

Dependencies: `molyidev/signal`, `mimir/micleaner`, `mimir/mienum`, `mimir/miremotefn`, `centau/vide@0.4`.

## Quick start

pesde installs into `roblox_packages`. These examples assume your Rojo project syncs that folder to `ReplicatedStorage.Packages`.

```lua
-- Server
local MiCmdr = require(ReplicatedStorage.Packages.MiCmdr)
local Server = MiCmdr.Server.Start()

Server.Registry:RegisterHooksIn(ReplicatedStorage.Hooks)
Server.Registry:RegisterDefaultCommands() -- or { MiCmdr.Groups.DEFAULT_ADMIN, ... } or a filter
Server.Registry:RegisterCommandsIn(ReplicatedStorage.Commands)
Server.Registry:RegisterServerHandlersIn(ServerScriptService.CommandHandlers)
```

```lua
-- Client
local Client = MiCmdr.Client.Start({ ActivationKeys = { Enum.KeyCode.F2 } })
```

The client picks up the default commands and every module registered with `RegisterHooksIn`, `RegisterTypesIn` and `RegisterCommandsIn` on its own, as long as those modules are in ReplicatedStorage. Anything you register directly, such as with `RegisterCommand` or `RegisterHook`, only exists on the side that registered it.

> As in Cmdr, commands are blocked outside Studio until you register a `BeforeRun` hook. Only the client-side utility commands work without one; saved variables (`var`, `var=`) need the server, so they need a hook.

> Hooks run before the final validation, which can make web requests. An argument has already passed its type's `Validate` by then, but not its `ValidateOnce`. If a hook reads an argument that fails it, the command stops with the validation message.

## Commands

A command module (in ReplicatedStorage) declares typed argument handles and returns them together with the command:

```lua
local Argument = MiCmdr.Argument

local Players = Argument.new(MiCmdr.Types.Players, { Name = "Players", Description = "The players to kick." })
local Reason = Argument.Default(MiCmdr.Types.String, "No reason", { Name = "Reason" })

return table.freeze({
	Players = Players,
	Reason = Reason,
	Command = MiCmdr.Command.new({
		Name = "kick",
		Aliases = { "boot" },
		Description = "Kicks a player or set of players.",
		Group = MiCmdr.Groups.DEFAULT_ADMIN,
		Arguments = { Players, Reason },
	}),
})
```

Its server half is a separate module (in ServerScriptService):

```lua
local Kick = require(ReplicatedStorage.Commands.Kick)

return MiCmdr.Command.OnServer(Kick.Command, function(context)
	local players = context:Get(Kick.Players) -- { Player }
	local reason = context:Get(Kick.Reason)   -- string
	for _, player in players do
		player:Kick(reason)
	end
	return `Kicked {#players} players.`
end)
```

| Handle | `context:Get` returns |
| --- | --- |
| `Argument.new(type, options)` | `T` (required) |
| `Argument.Optional(type, options)` | `T?` |
| `Argument.Default(type, default, options)` | `T`, `default` when omitted |
| `Argument.Dynamic(name, resolver)` | `unknown`, type resolved from earlier arguments while parsing |

`Command.new` spec fields: `Name`, `Aliases`, `Description`, `Group`, `AutoExec`, `Arguments`, `Guards`, `Client` (runs on the client; return a string to finish there, or `nil` to continue on the server) and `Data` (client-side data, read with `context:GetData()`). Required arguments must come before optional ones, which is checked when the command is created.

A module may also return the command directly instead of a table with a `Command` field.

## Types

```lua
local Type = MiCmdr.Type

local Rank = Type.Enum("rank", { "Member", "Mod", "Admin" })   -- TypeDefinition<{string}, string>

-- Annotate the callbacks: the type checker reads both value types from them.
local Money = Type.Define("money", {                           -- TypeDefinition<number?, number>
	Transform = function(text: string): number?
		return tonumber(text)
	end,
	Validate = function(value: number?): (boolean, string?)
		return value ~= nil and value >= 0, "Must be zero or more."
	end,
	Parse = function(value: number?): number
		return value :: number
	end,
})

local Moneys = Type.Listable("moneys", Money)                -- comma-separated lists
Type.WithPrefix(MiCmdr.Types.Players, "!", MyFriendsType)     -- `!` now resolves through MyFriendsType
local Target = Type.Union("target", MiCmdr.Types.Player, "@", MiCmdr.Types.PositionVector3) -- Player | Vector3
```

`Type.Sequence` builds component types (vectors, colors), and `Type.NamedEnum` matches arbitrary items by name. Every built-in type is listed under `MiCmdr.Types`.

## Guards

```lua
Argument.new(MiCmdr.Types.String, {
	Name = "Reason",
	Guards = { MiCmdr.Guards.NonEmptyString, MiCmdr.Guards.MaxStringLength(200) },
})

Command.new({ ..., Guards = { MiCmdr.Guards.ExecutorHasCharacter } })
```

Built-in guards: `NonEmptyString`, `MaxStringLength(n)`, `MaxArrayLength(n)`, `NotEquals(value)`, `TargetHasCharacter`, `IsDataStoreAvailable`, and the command guard `ExecutorHasCharacter`.

## Hooks

A hooks module returns `(registry) -> ()` and runs on both realms:

```lua
return function(registry: MiCmdr.Registry)
	registry:RegisterHook(MiCmdr.Enums.HookType.BeforeRun, function(context)
		if not isAdmin(context.Executor) then
			return "No permission."
		end
		return nil
	end)

	-- Replaces Cmdr's BeforeCommandRegister hook: return false to hide a command on this client.
	registry:RegisterVisibilityHook(function(context)
		return isAdmin(context.Executor)
	end)
end
```

## Transport

```lua
local MyTransport: MiCmdr.Transport = {
	CreateServer = function(): MiCmdr.ServerTransport ... end, -- SetInvokeHandler, FireClient, FireAllClients, Destroy
	CreateClient = function(): MiCmdr.ClientTransport ... end, -- InvokeServer, SetEventHandler, Destroy
}

MiCmdr.Server.Start({ Transport = MyTransport })
MiCmdr.Client.Start({ Transport = MyTransport })
```

Leave `Transport` out to use the default. `src/Transport.luau` is a complete reference implementation.

## Client settings

You can pass these to `Client.Start`, or change them later with the setters: `Enabled`, `ActivationKeys`, `ActivationUnlocksMouse`, `MashToEnable`, `HideOnLostFocus`, `PlaceName`.

The client also has `Show`, `Hide`, `Toggle`, `IsVisible`, `HandleEvent(name, fn)`, and the `Toggled` signal (molyidev/signal).

## Layout

```
src/
├─ init.luau             public API + exported types
├─ Server.luau           Server.Start / Server.Get
├─ Client/               Client.Start, event handlers, Vide console
│  └─ Interface/         State, Console (logic), TrackLayout, Components (Window, AutoComplete)
├─ Core/                 Registry, Dispatcher, CommandContext, ArgumentContext,
│  │                     Command, Argument, Type, Alias, Manifest, Runtime, ActiveRuntime
│  └─ Util/              Text, Tokenizer, Fuzzy, CommandString, DataStore, Mutex, ...
├─ Typedef/              Core, Client, Transport
├─ Types/                built-in argument types
├─ Guards.luau           built-in guards
├─ Commands/             built-in command definitions (shared)
├─ ServerHandlers/       built-in server halves
├─ Transport.luau        default transport (MiRemoteFn + RemoteEvent)
├─ Constants/            Names, Syntax, Patterns, Limits, Messages, Responses, Theme, Groups, Defaults
└─ Enums.luau            HookType, ArgumentKind, Realm (MiEnum)
```

## Coming from Cmdr

| Cmdr | MiCmdr |
| --- | --- |
| `require(Cmdr)` auto-initializes | `MiCmdr.Server.Start()` / `MiCmdr.Client.Start()` |
| Definition table + `kickServer` module by name | Handles + `Command.new` module, and a `Command.OnServer` module registered with `RegisterServerHandlersIn` |
| `Args = { { Type = "players", ... } }` | `Argument.new(MiCmdr.Types.Players, { ... })` |
| `Run = function(context, players, reason)` | `function(context)` + `context:Get(Players)` |
| `Type = "player @ positionVector3"` | `MiCmdr.Types.PlayerOrPosition` / `Type.Union(...)` |
| `Prefixes = "% teamPlayers"` | `Type.WithPrefix(type, "%", MiCmdr.Types.TeamPlayers)` |
| `Guards = { NonEmptyString(1) }` | `Guards = { MiCmdr.Guards.NonEmptyString }` on the argument |
| `RegisterHook("BeforeRun", fn)` | `RegisterHook(MiCmdr.Enums.HookType.BeforeRun, fn)` |
| `BeforeCommandRegister` hook | `RegisterVisibilityHook` (return `false` to hide) |
| `registry:RegisterType(name, def)` | `registry:RegisterType(Type.Define(name, spec))` |
| `Cmdr.Util.MakeListableType` / `MakeEnumType` / `MakeSequenceType` | `Type.Listable` / `Type.Enum` / `Type.Sequence` |
| Custom `StarterGui.Cmdr` GUI | No option for this yet; it takes your own copy of the source, with `Constants/Theme.luau` or the Vide components changed |

Saved `var` values go to a data store named `MiCmdr`. The keys look the same as Cmdr's, so to keep values saved with Cmdr, use its data store name:

```lua
MiCmdr.Server.Start({ DataStore = { Name = "_package/eryn.io/Cmdr" } })
```

`DataStore` also takes `KeyPrefix` (default `var_`) and `GlobalNamespace` (default `global`).

Unlike in Cmdr, the `to` alias accepts `@x,y,z` positions.
