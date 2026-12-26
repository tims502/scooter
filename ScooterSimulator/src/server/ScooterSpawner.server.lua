
local Workspace = game:GetService("Workspace")

-- Supprimer l'ancien modèle
local old = Workspace:FindFirstChild("Scooter_Debut")
if old then
	old:Destroy()
end

local scooter = Instance.new("Model")
scooter.Name = "Dualtron_Thunder_3"

local black = Color3.fromRGB(25, 25, 28)
local rubber = Color3.fromRGB(12, 12, 14)
local metal = Color3.fromRGB(145, 145, 150)
local red = Color3.fromRGB(220, 25, 30)

local function part(name, size, pos, color, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = pos
	p.Color = color
	p.Material = Enum.Material.Metal
	p.Anchored = true
	p.CanCollide = true
	if shape then p.Shape = shape end
	p.Parent = scooter
	return p
end

-- Grand plateau
part("Deck", Vector3.new(2.2, 0.45, 7), Vector3.new(0, 1.5, 0), black)

-- Dessus antidérapant
part("Grip", Vector3.new(2, 0.08, 6.5), Vector3.new(0, 1.77, 0), rubber)

-- Roues
for _, z in ipairs({-3.5, 3.5}) do
	local wheel = part(
		"Roue",
		Vector3.new(2.2, 2.2, 1),
		Vector3.new(0, 1.5, z),
		rubber,
		Enum.PartType.Cylinder
	)
	wheel.Orientation = Vector3.new(0, 0, 90)
end

-- Colonne de direction
part("Colonne", Vector3.new(0.35, 4.5, 0.35),
	Vector3.new(0, 4, -3.1), metal)

-- Guidon
part("Guidon", Vector3.new(4, 0.25, 0.3),
	Vector3.new(0, 6.2, -3.1), black)

-- Poignées
part("PoigneeGauche", Vector3.new(0.8, 0.35, 0.4),
	Vector3.new(-2.2, 6.2, -3.1), rubber)

part("PoigneeDroite", Vector3.new(0.8, 0.35, 0.4),
	Vector3.new(2.2, 6.2, -3.1), rubber)

-- Écran
part("Ecran", Vector3.new(1.1, 0.5, 0.3),
	Vector3.new(0, 6.6, -2.9), black)

-- Suspensions rouges stylisées
part("SuspensionAvant", Vector3.new(0.3, 1.5, 0.3),
	Vector3.new(0, 2.5, -3.5), red)

part("SuspensionArriere", Vector3.new(0.3, 1.5, 0.3),
	Vector3.new(0, 2.5, 3.5), red)

scooter.Parent = Workspace
