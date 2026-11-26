--!strict
----- Services -----
const HttpService = game:GetService("HttpService")

----- Dependencies -----
const Command = require("../../Core/Command")
const Fetch = require("../../Commands/Debug/Fetch")
const Responses = require("../../Constants/Responses")

----- Handler -----
return Command.OnServer(Fetch.Command, function(context)
	const success, response = pcall(HttpService.GetAsync, HttpService, context:Get(Fetch.Url))
	return if success then response else Responses.Debug.FETCH_FAILED(tostring(response))
end)
