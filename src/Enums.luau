--!strict
----- Shared -----
const Names = require("./Constants/Names")

----- Packages -----
const MiEnum = require("../roblox_packages/MiEnum").NewScope(Names.ENUM_SCOPE).CreateEnum

----- Definitions -----
const HookType = MiEnum "HookType" {
	BeforeRun = 1,
	AfterRun = 2,
}

const ArgumentKind = MiEnum "ArgumentKind" {
	Required = 1,
	Optional = 2,
	Defaulted = 3,
}

const Realm = MiEnum "Realm" {
	Server = 1,
	Client = 2,
}

----- Type Definitions -----
export type HookType = typeof(HookType.AfterRun)
export type ArgumentKind = typeof(ArgumentKind.Required)
export type Realm = typeof(Realm.Server)

return table.freeze {
	HookType = HookType,
	ArgumentKind = ArgumentKind,
	Realm = Realm,
}
