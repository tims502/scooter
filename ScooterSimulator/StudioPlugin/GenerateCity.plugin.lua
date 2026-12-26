local toolbar = plugin:CreateToolbar("ScooterSimulator")
local generateButton = toolbar:CreateButton(
	"GenerateCity",
	"Generer ou reconstruire la ville dans Workspace",
	""
)

generateButton.Click:Connect(function()
	local serverScripts = game:GetService("ServerScriptService"):FindFirstChild("Server")
	local generatorModule = serverScripts and serverScripts:FindFirstChild("CityMapGenerator")
	if not generatorModule or not generatorModule:IsA("ModuleScript") then
		warn("[ScooterSimulator] Module CityMapGenerator introuvable. Connecte Rojo et verifie ServerScriptService.Server.")
		return
	end

	local requireSucceeded, generatorOrError = pcall(require, generatorModule)
	if not requireSucceeded then
		warn("[ScooterSimulator] Impossible de charger le generateur : " .. tostring(generatorOrError))
		return
	end

	if type(generatorOrError) ~= "function" then
		warn("[ScooterSimulator] Le module CityMapGenerator doit retourner une fonction.")
		return
	end

	local generationSucceeded, generationError = pcall(generatorOrError)
	if not generationSucceeded then
		warn("[ScooterSimulator] Echec de generation de la carte : " .. tostring(generationError))
		return
	end

	print("[ScooterSimulator] Ville generee dans Workspace. Enregistre le projet pour conserver la carte.")
end)
