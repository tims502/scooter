local function generateCity()
-- SCOOTERSIMULATOR | Large open-city generator
-- The map is generated procedurally for a Saint-Omer inspired French city.

local Workspace = game:GetService("Workspace")

local CONFIG = {
	MapX = 20000,
	MapZ = 14000,
	RoadHeight = 0,
	BuildingLimit = 520,
}

local function destroyOldMap()
	for _, name in ipairs({ "CityMap", "Baseplate", "ScooterCitySpawn", "SpawnLocation" }) do
		local old = Workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
end

destroyOldMap()

local city = Instance.new("Folder")
city.Name = "CityMap"
city.Parent = Workspace

local function folder(name)
	local value = Instance.new("Folder")
	value.Name = name
	value.Parent = city
	return value
end

local Terrain = folder("Terrain")
local Roads = folder("Roads")
local Pavements = folder("Pavements")
local Markings = folder("RoadMarkings")
local Buildings = folder("Buildings")
local Commercial = folder("CommercialDistrict")
local Skyline = folder("WaterfrontSkyline")
local Water = folder("Water")
local Residential = folder("ResidentialDistrict")
local Historic = folder("HistoricCenter")
local Industrial = folder("IndustrialDistrict")
local Parks = folder("Parks")
local Canal = folder("Canal")
local Transport = folder("Station")
local Highway = folder("Highway")
local Props = folder("StreetFurniture")

local rng = Random.new(62500)

local COLORS = {
	grass = Color3.fromRGB(91, 126, 76),
	grassDark = Color3.fromRGB(62, 96, 61),
	sand = Color3.fromRGB(216, 194, 145),
	asphalt = Color3.fromRGB(47, 49, 52),
	pavement = Color3.fromRGB(178, 174, 164),
	pavementDark = Color3.fromRGB(125, 125, 119),
	brick = Color3.fromRGB(151, 87, 68),
	yellowBrick = Color3.fromRGB(188, 158, 112),
	cream = Color3.fromRGB(211, 198, 169),
	grey = Color3.fromRGB(151, 147, 136),
	glass = Color3.fromRGB(79, 135, 155),
	roof = Color3.fromRGB(67, 68, 72),
	white = Color3.fromRGB(238, 235, 220),
	water = Color3.fromRGB(48, 112, 143),
	green = Color3.fromRGB(65, 112, 66),
	wood = Color3.fromRGB(112, 78, 48),
	metal = Color3.fromRGB(58, 62, 66),
	red = Color3.fromRGB(145, 72, 64),
}

local function part(parent, name, size, cframe, color, material)
	local value = Instance.new("Part")
	value.Name = name
	value.Size = size
	value.CFrame = cframe
	value.Anchored = true
	value.Color = color
	value.Material = material or Enum.Material.SmoothPlastic
	value.TopSurface = Enum.SurfaceType.Smooth
	value.BottomSurface = Enum.SurfaceType.Smooth
	value.CastShadow = true
	value.Parent = parent
	return value
end

local function block(parent, name, size, position, color, material)
	return part(parent, name, size, CFrame.new(position), color, material)
end

local function segment(parent, name, a, b, width, y, color, material, thickness)
	local startPoint = Vector3.new(a.X, y ~= nil and y or a.Y, a.Z)
	local endPoint = Vector3.new(b.X, y ~= nil and y or b.Y, b.Z)
	local delta = endPoint - startPoint
	local length = delta.Magnitude
	if length <= 0 then
		return nil
	end

	local direction = delta.Unit
	local maxSegmentLength = 1024
	local firstPart
	local travelled = 0

	while travelled < length do
		local segmentLength = math.min(maxSegmentLength, length-travelled)
		local segmentStart = startPoint + direction*travelled
		local segmentEnd = segmentStart + direction*segmentLength
		local middle = (segmentStart + segmentEnd)/2
		local roadPart = part(
			parent,
			name,
			Vector3.new(width, thickness or 0.6, segmentLength),
			CFrame.lookAt(middle, segmentEnd),
			color or COLORS.asphalt,
			material or Enum.Material.Asphalt
		)
		firstPart = firstPart or roadPart
		travelled += segmentLength
	end

	return firstPart
end

local function roadPath(parent, name, points, width, y)
	for index = 1, #points - 1 do
		segment(parent, name, points[index], points[index + 1], width, y)
	end
end

local function centerDashes(name, points, spacing)
	for index = 1, #points - 1 do
		local a = points[index]
		local b = points[index + 1]
		local delta = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local length = delta.Magnitude
		if length > 0 then
			local direction = delta.Unit
			local travelled = spacing
			while travelled < length do
				local position = a + direction * travelled
				local dash = block(
					Markings,
					name,
					Vector3.new(1.2, 0.16, 7),
					Vector3.new(position.X, 0.72, position.Z),
					COLORS.white,
					Enum.Material.SmoothPlastic
				)
				dash.CFrame = CFrame.lookAt(dash.Position, position + direction)
				travelled += spacing
			end
		end
	end
end

-- Tile the ground so no Part exceeds Roblox's size limits.
local coastline = {
	{z=-7000,x=-8000},
	{z=-5500,x=-9100},
	{z=-3500,x=-9000},
	{z=-1800,x=-8400},
	{z=-500,x=-9300},
	{z=1200,x=-9000},
	{z=2800,x=-8300},
	{z=4500,x=-8800},
	{z=7000,x=-8000},
}

local function coastlineX(z)
	if z<=coastline[1].z then
		return coastline[1].x
	end

	for index=1,#coastline-1 do
		local a=coastline[index]
		local b=coastline[index+1]
		if z<=b.z then
			local alpha=(z-a.z)/(b.z-a.z)
			return a.x+(b.x-a.x)*alpha
		end
	end

	return coastline[#coastline].x
end

local terrainTileSize = 800
local terrainMinX, terrainMaxX = -CONFIG.MapX/2, CONFIG.MapX/2
local terrainMinZ, terrainMaxZ = -CONFIG.MapZ/2, CONFIG.MapZ/2
local tileIndex = 0

local tileX = terrainMinX
while tileX < terrainMaxX do
	local tileWidth = math.min(terrainTileSize, terrainMaxX-tileX)
	local tileZ = terrainMinZ
	while tileZ < terrainMaxZ do
		local tileDepth = math.min(terrainTileSize, terrainMaxZ-tileZ)
		tileIndex += 1
		local centerX=tileX+tileWidth/2
		local centerZ=tileZ+tileDepth/2
		if centerX<coastlineX(centerZ) then
			local sea=block(
				Water,
				"SeaTile_"..tileIndex,
				Vector3.new(tileWidth,2,tileDepth),
				Vector3.new(centerX,-1,centerZ),
				COLORS.water,
				Enum.Material.Water
			)
			sea.CanCollide=false
			sea.Transparency=0.12
		else
			local beach=math.abs(centerZ)<2500 and centerX-coastlineX(centerZ)<1200
			block(
				Terrain,
				beach and "BeachTile_"..tileIndex or "GroundTile_"..tileIndex,
				Vector3.new(tileWidth,16,tileDepth),
				Vector3.new(centerX,-8,centerZ),
				beach and COLORS.sand or COLORS.grass,
				beach and Enum.Material.Sand or Enum.Material.Grass
			)
		end
		tileZ += tileDepth
	end
	tileX += tileWidth
end

-- CENTRAL SPAWN
local spawn = Instance.new("SpawnLocation")
spawn.Name = "ScooterCitySpawn"
spawn.Size = Vector3.new(12, 1, 12)
spawn.Position = Vector3.new(0, 1.2, 0)
spawn.Anchored = true
spawn.Transparency = 1
spawn.CanCollide = false
spawn.Neutral = true
spawn.Duration = 0
spawn.Parent = Workspace

-- Curved district routes replace the old regular grid.
local roadNetwork = {}

local function sidewalkPath(name, points, roadWidth)
	for index=1,#points-1 do
		local a=points[index]
		local b=points[index+1]
		local direction=(Vector3.new(b.X,0,b.Z)-Vector3.new(a.X,0,a.Z)).Unit
		local normal=Vector3.new(-direction.Z,0,direction.X)
		for _,side in ipairs({-1,1}) do
			local offset=normal*side*(roadWidth/2+5)
			segment(Pavements,name,a+offset,b+offset,8,0.15,COLORS.pavement,Enum.Material.Concrete)
		end
	end
end

local function addRoad(name, points, width, style)
	style=style or {}
	table.insert(roadNetwork,{name=name,points=points,width=width})
	roadPath(Roads,name,points,width,0)
	if style.sidewalks then
		sidewalkPath(name.."_Sidewalk",points,width)
	end
	if style.markings then
		centerDashes(name.."_CenterLine",points,style.markings)
	end
end

local outerRing={
	Vector3.new(-7400,0,-3800),Vector3.new(-6600,0,-4700),Vector3.new(-4200,0,-5200),
	Vector3.new(-1200,0,-5400),Vector3.new(2200,0,-5200),Vector3.new(5200,0,-4400),
	Vector3.new(7200,0,-3000),Vector3.new(7900,0,-500),Vector3.new(7600,0,1800),
	Vector3.new(6300,0,3700),Vector3.new(3800,0,4700),Vector3.new(0,0,5000),
	Vector3.new(-3200,0,4600),Vector3.new(-5900,0,3300),Vector3.new(-7400,0,1000),
	Vector3.new(-7800,0,-1500),Vector3.new(-7400,0,-3800),
}
addRoad("BoulevardPeripherique",outerRing,42,{markings=72})

local centerLoop={
	Vector3.new(-1900,0,-900),Vector3.new(-1700,0,-1450),Vector3.new(-1000,0,-1850),
	Vector3.new(-100,0,-1900),Vector3.new(850,0,-1550),Vector3.new(1500,0,-850),
	Vector3.new(1750,0,100),Vector3.new(1450,0,1000),Vector3.new(700,0,1550),
	Vector3.new(-300,0,1750),Vector3.new(-1250,0,1400),Vector3.new(-1800,0,700),
	Vector3.new(-2000,0,-100),Vector3.new(-1900,0,-900),
}
addRoad("BoulevardDuCentre",centerLoop,34,{sidewalks=true,markings=55})

local boulevards={
	{"AvenueDeLaGare",{Vector3.new(-1700,0,-1450),Vector3.new(-2800,0,-2100),Vector3.new(-4100,0,-3100),Vector3.new(-5400,0,-3900),Vector3.new(-7400,0,-3800)}},
	{"AvenueDuNord",{Vector3.new(-100,0,-1900),Vector3.new(-250,0,-3000),Vector3.new(-700,0,-4100),Vector3.new(-1200,0,-5400)}},
	{"RouteDesMarais",{Vector3.new(850,0,-1550),Vector3.new(2100,0,-2250),Vector3.new(3600,0,-2900),Vector3.new(4700,0,-3650),Vector3.new(5200,0,-4400)}},
	{"BoulevardOuest",{Vector3.new(-2000,0,-100),Vector3.new(-3200,0,0),Vector3.new(-4400,0,450),Vector3.new(-5700,0,850),Vector3.new(-7400,0,1000)}},
	{"BoulevardEst",{Vector3.new(1750,0,100),Vector3.new(3100,0,250),Vector3.new(4550,0,650),Vector3.new(5900,0,1300),Vector3.new(7600,0,1800)}},
	{"AvenueDuSudOuest",{Vector3.new(-1800,0,700),Vector3.new(-2800,0,1750),Vector3.new(-3900,0,2600),Vector3.new(-5000,0,3050),Vector3.new(-5900,0,3300)}},
	{"AvenueDuSud",{Vector3.new(700,0,1550),Vector3.new(800,0,2700),Vector3.new(600,0,3800),Vector3.new(0,0,5000)}},
	{"AvenueDuSudEst",{Vector3.new(1450,0,1000),Vector3.new(2600,0,1900),Vector3.new(3900,0,3000),Vector3.new(5100,0,3500),Vector3.new(6300,0,3700)}},
}

for _,route in ipairs(boulevards) do
	addRoad(route[1],route[2],32,{sidewalks=true,markings=70})
end

local historicStreets={
	{"RueDesTanneurs",{Vector3.new(-1900,0,-900),Vector3.new(-1450,0,-600),Vector3.new(-900,0,-700),Vector3.new(-350,0,-450),Vector3.new(250,0,-650),Vector3.new(850,0,-1550)}},
	{"RueDuMarche",{Vector3.new(-2000,0,-100),Vector3.new(-1350,0,150),Vector3.new(-700,0,-50),Vector3.new(-100,0,250),Vector3.new(550,0,80),Vector3.new(1750,0,100)}},
	{"RueDesRemparts",{Vector3.new(-1800,0,700),Vector3.new(-1150,0,950),Vector3.new(-500,0,700),Vector3.new(150,0,1050),Vector3.new(800,0,800),Vector3.new(1450,0,1000)}},
	{"RueDeLaCathedrale",{Vector3.new(-1700,0,-1450),Vector3.new(-900,0,-1050),Vector3.new(-300,0,-900),Vector3.new(300,0,-1050),Vector3.new(850,0,-1550)}},
	{"RueDesEcoles",{Vector3.new(-1250,0,1400),Vector3.new(-850,0,850),Vector3.new(-700,0,100),Vector3.new(-900,0,-700),Vector3.new(-100,0,-1900)}},
	{"RueDuCanal",{Vector3.new(-2000,0,-100),Vector3.new(-1200,0,-350),Vector3.new(-550,0,-250),Vector3.new(100,0,50),Vector3.new(800,0,-100),Vector3.new(1750,0,100)}},
}

for _,street in ipairs(historicStreets) do
	addRoad(street[1],street[2],20,{sidewalks=true})
end

local neighborhoodLoops={
	{"QuartierOuest",{Vector3.new(-5700,0,850),Vector3.new(-5200,0,50),Vector3.new(-4450,0,-450),Vector3.new(-3650,0,-250),Vector3.new(-3350,0,450),Vector3.new(-3900,0,1150),Vector3.new(-4850,0,1450),Vector3.new(-5700,0,850)}},
	{"QuartierNordOuest",{Vector3.new(-5400,0,-3900),Vector3.new(-4800,0,-4350),Vector3.new(-3950,0,-4250),Vector3.new(-3400,0,-3600),Vector3.new(-3750,0,-2950),Vector3.new(-4550,0,-2800),Vector3.new(-5400,0,-3200),Vector3.new(-5400,0,-3900)}},
	{"QuartierEst",{Vector3.new(5900,0,1300),Vector3.new(5500,0,450),Vector3.new(5900,0,-350),Vector3.new(6650,0,-650),Vector3.new(7200,0,-100),Vector3.new(7000,0,700),Vector3.new(6500,0,1250),Vector3.new(5900,0,1300)}},
	{"QuartierSud",{Vector3.new(-3200,0,4600),Vector3.new(-2700,0,3750),Vector3.new(-1800,0,3450),Vector3.new(-900,0,3700),Vector3.new(-650,0,4400),Vector3.new(-1200,0,5000),Vector3.new(-3200,0,4600)}},
	{"QuartierDuCanal",{Vector3.new(2100,0,-2250),Vector3.new(3300,0,-1750),Vector3.new(4150,0,-1850),Vector3.new(4650,0,-2450),Vector3.new(4200,0,-3000),Vector3.new(3500,0,-3150),Vector3.new(2800,0,-2850),Vector3.new(2100,0,-2250)}},
}

for _,loop in ipairs(neighborhoodLoops) do
	addRoad(loop[1],loop[2],22,{sidewalks=true})
end

addRoad("RueCommercante",{
	Vector3.new(-5700,0,850),Vector3.new(-6100,0,1250),Vector3.new(-5900,0,1850),
	Vector3.new(-5100,0,2150),Vector3.new(-4300,0,1950),Vector3.new(-3900,0,1150),
},26,{sidewalks=true,markings=90})

addRoad("CornicheDesDunes",{
	Vector3.new(-7800,0,-1500),Vector3.new(-8150,0,-900),Vector3.new(-8350,0,-200),
	Vector3.new(-8500,0,600),Vector3.new(-8200,0,1250),Vector3.new(-7700,0,1750),
	Vector3.new(-7400,0,1000),
},20,{sidewalks=true})

addRoad("BoucleIndustrielle",{
	Vector3.new(3900,0,3000),Vector3.new(4200,0,2350),Vector3.new(5100,0,2050),
	Vector3.new(6000,0,2300),Vector3.new(6500,0,3000),Vector3.new(6300,0,3700),
},28)

-- Varied hill clusters create a backdrop without blocking streets.
local hillClusters={
	{-4500,-6200,1900,650},{-1800,-6200,1700,900},{1200,-6200,1800,720},
	{4300,-6200,2000,850},{7200,-6200,1500,620},
	{-4200,6200,1700,650},{-900,6200,1900,900},{2600,6200,1700,720},
	{5800,6200,1800,820},{8500,-4200,1300,650},{9100,-1300,1400,780},
	{9000,1800,1500,900},{8500,4300,1400,700},
}

for index,cluster in ipairs(hillClusters) do
	local x,z,width,height=cluster[1],cluster[2],cluster[3],cluster[4]
	local color=index%2==0 and COLORS.grassDark or COLORS.grass
	local mainHill=block(Terrain,"HillMass",Vector3.new(width,height,width*0.78),Vector3.new(x,height*0.3,z),color,Enum.Material.Grass)
	mainHill.Shape=Enum.PartType.Ball

	for _,offset in ipairs({-0.34,0.34}) do
		local flank=block(
			Terrain,
			"HillFlank",
			Vector3.new(width*0.58,height*0.72,width*0.54),
			Vector3.new(x+width*offset,height*0.22,z+width*0.08),
			color,
			Enum.Material.Grass
		)
		flank.Shape=Enum.PartType.Ball
	end
end

block(Parks,"CentralSquareGrass",Vector3.new(180,1,180),Vector3.new(-300,0.5,300),COLORS.green,Enum.Material.Grass)
block(Pavements,"CentralSquarePaving",Vector3.new(80,0.5,80),Vector3.new(-300,0.55,300),COLORS.pavement,Enum.Material.Concrete)

-- Canal inspired by French urban waterways
local canalPoints = {
	Vector3.new(-9800,0,-900),
	Vector3.new(-9000,0,-720),
	Vector3.new(-8000,0,-650),
	Vector3.new(-6200,0,-450),
	Vector3.new(-5200,0,-350),
	Vector3.new(-4200,0,-500),
	Vector3.new(-3200,0,-300),
	Vector3.new(-2200,0,-180),
	Vector3.new(-1200,0,-300),
	Vector3.new(-100,0,-150),
	Vector3.new(1500,0,-230),
	Vector3.new(3000,0,-100),
	Vector3.new(4400,0,-250),
	Vector3.new(6200,0,-150),
}

table.insert(roadNetwork,{name="CanalWaterway",points=canalPoints,width=150})

for index = 1, #canalPoints-1 do
	local a = canalPoints[index]
	local b = canalPoints[index+1]
	segment(Canal, "CanalWater", a, b, 150, -2.5, COLORS.water, Enum.Material.Water)

	for _, side in ipairs({-1,1}) do
		local delta = (b-a).Unit
		local sideVector = Vector3.new(-delta.Z,0,delta.X)*side*88
		segment(Pavements, "CanalQuay", a+sideVector, b+sideVector, 18, 0.2, COLORS.pavement, Enum.Material.Concrete)
	end
end

for index,z in ipairs({-1200,500,1800}) do
	local pierX=coastlineX(z)+300
	local deck=block(
		Props,
		"BeachPierDeck_"..index,
		Vector3.new(1100,1.2,18),
		Vector3.new(pierX,0.6,z),
		COLORS.wood,
		Enum.Material.WoodPlanks
	)
	deck.TopSurface=Enum.SurfaceType.Smooth

	for supportX=pierX-500,pierX+500,200 do
		block(Props,"PierSupport",Vector3.new(4,4,4),Vector3.new(supportX,-1.5,z),COLORS.wood,Enum.Material.Wood)
	end

	block(Props,"PierEndRail",Vector3.new(2,5,20),Vector3.new(pierX-540,2.5,z),COLORS.wood,Enum.Material.Wood)
end

-- Major highway
local highwayZ = 4200
for _, direction in ipairs({-1,1}) do
	local highwayPoints={
		Vector3.new(-8400,5,highwayZ-direction*20),
		Vector3.new(-3500,5,highwayZ-direction*20),
		Vector3.new(0,5,highwayZ-direction*20),
		Vector3.new(3500,5,highwayZ-direction*20),
		Vector3.new(8400,5,highwayZ-direction*20),
	}
	table.insert(roadNetwork,{name="Highway",points=highwayPoints,width=32})
	roadPath(Highway, direction == -1 and "HighwayWestbound" or "HighwayEastbound", highwayPoints, 32)
end

segment(Highway, "HighwayMedian", Vector3.new(-8400,0,highwayZ), Vector3.new(8400,0,highwayZ), 6, 5, COLORS.grassDark, Enum.Material.Grass, 0.6)

for _, side in ipairs({-1,1}) do
	segment(Highway, "HighwayShoulder", Vector3.new(-8400,0,highwayZ+side*42), Vector3.new(8400,0,highwayZ+side*42), 8, 5, COLORS.pavementDark, Enum.Material.Concrete, 1.2)
	segment(Markings, "HighwayEdgeLine", Vector3.new(-8400,0,highwayZ+side*36), Vector3.new(8400,0,highwayZ+side*36), 1, 5.45, COLORS.white, Enum.Material.SmoothPlastic, 0.22)
end

local highwayExits = {
	{x=-5000,targetX=-5900,targetZ=3300},
	{x=-1800,targetX=-3200,targetZ=4600},
	{x=1800,targetX=3800,targetZ=4700},
	{x=5000,targetX=6300,targetZ=3700},
}
for index,exit in ipairs(highwayExits) do
	local x=exit.x
	local exitPoints={
		Vector3.new(x,5,highwayZ-20),
		Vector3.new(x,4,highwayZ-65),
		Vector3.new((x+exit.targetX)/2,2,4200),
		Vector3.new(exit.targetX,0,exit.targetZ),
	}
	table.insert(roadNetwork,{name="HighwayRamp_"..index,points=exitPoints,width=22})
	roadPath(Highway,"HighwayRamp_"..index,exitPoints,22)

	block(Highway, "ExitSign_"..index, Vector3.new(42,16,2), Vector3.new(x,19,highwayZ-55), Color3.fromRGB(38,100,67), Enum.Material.SmoothPlastic)
end

-- The elevated highway crosses the city grid on visible piers.
for supportX=-7600,8000,800 do
	block(
		Highway,
		"HighwayPier",
		Vector3.new(5,4.7,5),
		Vector3.new(supportX,2.35,highwayZ),
		COLORS.pavementDark,
		Enum.Material.Concrete
	)
end

-- Railway station
roadPath(Transport, "RailwayTrack", {
	Vector3.new(-6500,0,-4000),
	Vector3.new(-5000,0,-3800),
	Vector3.new(-3500,0,-3600),
	Vector3.new(-2000,0,-3400),
	Vector3.new(-500,0,-3200),
}, 18, 1)

block(Transport, "StationMainBuilding", Vector3.new(280,52,110), Vector3.new(-2000,26,-2800), COLORS.cream, Enum.Material.Brick)
block(Transport, "StationRoof", Vector3.new(300,7,130), Vector3.new(-2000,55,-2800), COLORS.roof, Enum.Material.Slate)
block(Transport, "StationPlatform", Vector3.new(320,4,38), Vector3.new(-2000,2,-2860), COLORS.pavement, Enum.Material.Concrete)

-- Building generator
local buildingCount = 0

local function createBuilding(parent, x, z, style)
	if buildingCount >= CONFIG.BuildingLimit then
		return
	end
	buildingCount += 1

	local isTower=style=="Tower"
	local width = isTower and rng:NextInteger(145,205) or rng:NextInteger(80,150)
	local depth = isTower and rng:NextInteger(120,170) or rng:NextInteger(70,120)
	local floors = isTower and rng:NextInteger(13,19) or rng:NextInteger(3,8)
	local height = floors*14
	local wallOptions = {COLORS.brick,COLORS.yellowBrick,COLORS.cream,COLORS.grey}
	local wallColor = isTower and Color3.fromRGB(92,153,174) or wallOptions[rng:NextInteger(1,#wallOptions)]
	local wallMaterial = isTower and Enum.Material.Glass or Enum.Material.Brick

	local model = Instance.new("Model")
	model.Name = "Building_"..buildingCount
	model.Parent = parent

	block(model, "Facade", Vector3.new(width,height,depth), Vector3.new(x,height/2,z), wallColor, wallMaterial)
	block(model, "GroundFloor", Vector3.new(width+3,5,depth+3), Vector3.new(x,2.5,z), COLORS.pavementDark, Enum.Material.Brick)
	block(model, "Roof", Vector3.new(width+8,5,depth+8), Vector3.new(x,height+2.5,z), COLORS.roof, Enum.Material.Slate)
	block(model, "Cornice", Vector3.new(width+5,2.5,depth+5), Vector3.new(x,height-3,z), COLORS.cream, Enum.Material.Concrete)

	local windowCount = math.max(3,math.floor(width/22))
	for floor = 1, floors do
		for column = 1, windowCount do
			local wx = x-width/2+column*width/(windowCount+1)
			local wy = 8+(floor-1)*14
			block(model, "Window", Vector3.new(7,8,0.9), Vector3.new(wx,wy,z-depth/2-0.5), COLORS.glass, Enum.Material.Glass)
			block(model, "WindowFrame", Vector3.new(8,0.8,1), Vector3.new(wx,wy-4.5,z-depth/2-0.8), COLORS.white, Enum.Material.SmoothPlastic)
		end
	end

	if style == "Historic" then
		for floor = 2, floors do
			local wy = 8+(floor-1)*14
			block(model, "Balcony", Vector3.new(width*0.28,1.2,6), Vector3.new(x,wy,z-depth/2-3), COLORS.pavement, Enum.Material.Concrete)
		end
	elseif style == "Shop" then
		block(model, "ShopWindow", Vector3.new(width*0.72,10,1.1), Vector3.new(x,6,z-depth/2-1), COLORS.glass, Enum.Material.Glass)
		block(model, "ShopSign", Vector3.new(width*0.68,5,1.8), Vector3.new(x,14,z-depth/2-1.5), Color3.fromRGB(43,72,92), Enum.Material.SmoothPlastic)
		block(model, "ShopDoor", Vector3.new(10,12,1.2), Vector3.new(x+width*0.28,6,z-depth/2-1.5), Color3.fromRGB(72,82,84), Enum.Material.Glass)
	elseif isTower then
		block(model,"TowerCrown",Vector3.new(width*0.74,5,depth*0.74),Vector3.new(x,height+6,z),COLORS.roof,Enum.Material.Metal)
		block(model,"TowerEntrance",Vector3.new(width*0.48,13,1.2),Vector3.new(x,7,z-depth/2-1),COLORS.glass,Enum.Material.Glass)
	end

	local yaw=rng:NextNumber(-math.rad(22),math.rad(22))
	local aroundLot=CFrame.new(x,0,z)*CFrame.Angles(0,yaw,0)*CFrame.new(-x,0,-z)
	model:PivotTo(aroundLot*model:GetPivot())
end

-- Every building is placed inside a block, never on a road or sidewalk.
local function createHouse(x,z,name)
	local house = Instance.new("Model")
	house.Name = name
	house.Parent = Residential

	local wallColor = rng:NextNumber() > 0.5 and COLORS.cream or COLORS.yellowBrick
	block(house,"HouseWall",Vector3.new(130,32,95),Vector3.new(x,16,z),wallColor,Enum.Material.Brick)
	block(house,"HouseRoof",Vector3.new(145,6,108),Vector3.new(x,35,z),COLORS.roof,Enum.Material.Slate)
	block(house,"HouseDoor",Vector3.new(12,15,1),Vector3.new(x,7.5,z-48.5),COLORS.wood,Enum.Material.Wood)

	for wx=-36,36,36 do
		block(house,"HouseWindow",Vector3.new(9,10,1),Vector3.new(x+wx,17,z-48.5),COLORS.glass,Enum.Material.Glass)
	end

	local yaw=rng:NextNumber(-math.rad(18),math.rad(18))
	local aroundLot=CFrame.new(x,0,z)*CFrame.Angles(0,yaw,0)*CFrame.new(-x,0,-z)
	house:PivotTo(aroundLot*house:GetPivot())
end

local parkLocations = {
	{0,3000,500,420},
	{-2800,3200,520,420},
	{3200,3700,500,400},
	{-5500,-1800,500,400},
	{5000,-1000,480,380},
}

local function distanceToSegmentXZ(x,z,a,b)
	local dx=b.X-a.X
	local dz=b.Z-a.Z
	local lengthSquared=dx*dx+dz*dz
	if lengthSquared==0 then
		return (Vector3.new(x,0,z)-Vector3.new(a.X,0,a.Z)).Magnitude
	end

	local projection=math.clamp(((x-a.X)*dx+(z-a.Z)*dz)/lengthSquared,0,1)
	local nearestX=a.X+dx*projection
	local nearestZ=a.Z+dz*projection
	return (Vector3.new(x,0,z)-Vector3.new(nearestX,0,nearestZ)).Magnitude
end

local function isClearOfRoads(x,z,clearance)
	for _,route in ipairs(roadNetwork) do
		local minimumDistance=route.width/2+clearance
		for index=1,#route.points-1 do
			if distanceToSegmentXZ(x,z,route.points[index],route.points[index+1])<minimumDistance then
				return false
			end
		end
	end

	for _,park in ipairs(parkLocations) do
		if math.abs(x-park[1])<park[3]/2+clearance and math.abs(z-park[2])<park[4]/2+clearance then
			return false
		end
	end
	return true
end

local placedLots={}

local function canPlaceLot(x,z,roadClearance,lotSpacing)
	if not isClearOfRoads(x,z,roadClearance) then
		return false
	end

	for _,lot in ipairs(placedLots) do
		if (Vector3.new(x,0,z)-Vector3.new(lot.x,0,lot.z)).Magnitude<lotSpacing then
			return false
		end
	end

	table.insert(placedLots,{x=x,z=z})
	return true
end

local function populateZone(zone)
	local jitter=math.floor(zone.spacing*0.35)
	for x=zone.minX,zone.maxX,zone.spacing do
		for z=zone.minZ,zone.maxZ,zone.spacing do
			if rng:NextNumber()<zone.density then
				local lotX=x+rng:NextInteger(-jitter,jitter)
				local lotZ=z+rng:NextInteger(-jitter,jitter)
				if canPlaceLot(lotX,lotZ,zone.clearance,zone.lotSpacing) then
					if zone.kind=="House" then
						createHouse(lotX,lotZ,zone.name)
					else
						createBuilding(zone.parent,lotX,lotZ,zone.kind)
					end
				end
			end
		end
	end
end

populateZone({
	name="HistoricHouse",parent=Historic,kind="Historic",
	minX=-1850,maxX=1850,minZ=-1700,maxZ=1650,
	spacing=245,density=0.88,clearance=105,lotSpacing=185,
})

populateZone({
	name="HistoricShop",parent=Historic,kind="Shop",
	minX=-1500,maxX=1500,minZ=-1250,maxZ=1250,
	spacing=360,density=0.38,clearance=105,lotSpacing=190,
})

populateZone({
	name="WestResidential",parent=Residential,kind="House",
	minX=-6500,maxX=-3300,minZ=-1500,maxZ=2400,
	spacing=340,density=0.82,clearance=95,lotSpacing=205,
})

populateZone({
	name="EastResidential",parent=Residential,kind="House",
	minX=3600,maxX=7000,minZ=-1900,maxZ=1500,
	spacing=360,density=0.78,clearance=95,lotSpacing=210,
})

populateZone({
	name="NorthResidential",parent=Residential,kind="House",
	minX=-3200,maxX=3000,minZ=-4700,maxZ=-2600,
	spacing=370,density=0.78,clearance=100,lotSpacing=215,
})

populateZone({
	name="SouthResidential",parent=Residential,kind="House",
	minX=-3000,maxX=3000,minZ=2500,maxZ=4200,
	spacing=360,density=0.78,clearance=100,lotSpacing=215,
})

populateZone({
	name="CommercialBlock",parent=Commercial,kind="Shop",
	minX=-6500,maxX=-4000,minZ=1000,maxZ=2500,
	spacing=280,density=0.82,clearance=125,lotSpacing=225,
})

local towerCount=0
for attempt=1,180 do
	if towerCount>=12 then
		break
	end

	local x=rng:NextInteger(-2500,2500)
	local z=rng:NextInteger(-2600,2200)
	if canPlaceLot(x,z,205,340) then
		createBuilding(Skyline,x,z,"Tower")
		towerCount+=1
	end
end

for x=4300,6500,520 do
	for z=2200,3500,500 do
		local lotX=x+rng:NextInteger(-120,120)
		local lotZ=z+rng:NextInteger(-120,120)
		if canPlaceLot(lotX,lotZ,220,380) then
			local warehouse=Instance.new("Model")
			warehouse.Name="Warehouse"
			warehouse.Parent=Industrial
			block(warehouse,"WarehouseShell",Vector3.new(260,42,180),Vector3.new(lotX,21,lotZ),COLORS.grey,Enum.Material.Metal)
			block(warehouse,"WarehouseRoof",Vector3.new(270,5,190),Vector3.new(lotX,44,lotZ),COLORS.roof,Enum.Material.Slate)
			block(warehouse,"WarehouseDoor",Vector3.new(70,26,2),Vector3.new(lotX,13,lotZ-91),Color3.fromRGB(74,78,80),Enum.Material.Metal)
		end
	end
end

for index,location in ipairs(parkLocations) do
	local x,z,width,depth=location[1],location[2],location[3],location[4]
	block(Parks,"PublicGarden_"..index,Vector3.new(width,2,depth),Vector3.new(x,1,z),COLORS.grassDark,Enum.Material.Grass)
	block(Parks,"GardenPond_"..index,Vector3.new(width*0.28,2,depth*0.18),Vector3.new(x,2,z),COLORS.water,Enum.Material.Water)
	roadPath(Parks,"GardenPath_"..index,{
		Vector3.new(x-width*0.4,0,z),
		Vector3.new(x-width*0.15,0,z-depth*0.3),
		Vector3.new(x+width*0.25,0,z-depth*0.18),
		Vector3.new(x+width*0.4,0,z+depth*0.25),
	},12,1)
end

-- Street furniture
local function createLamp(x,z)
	local lamp = Instance.new("Model")
	lamp.Name="StreetLamp"
	lamp.Parent=Props
	block(lamp,"LampPost",Vector3.new(1.2,20,1.2),Vector3.new(x,10,z),COLORS.metal,Enum.Material.Metal)
	block(lamp,"LampArm",Vector3.new(5.5,0.8,0.8),Vector3.new(x+2.5,19.5,z),COLORS.metal,Enum.Material.Metal)
	block(lamp,"LampHead",Vector3.new(3.2,1.4,2.2),Vector3.new(x+5,19,z),COLORS.white,Enum.Material.Neon)
end

local function createLampNearRoad(x,z)
	local nearest
	local nearestDistance=math.huge

	for _,route in ipairs(roadNetwork) do
		if route.width<40 and route.name~="Highway" and not string.find(route.name,"HighwayRamp_",1,true) then
			for index=1,#route.points-1 do
				local a=route.points[index]
				local b=route.points[index+1]
				local dx=b.X-a.X
				local dz=b.Z-a.Z
				local lengthSquared=dx*dx+dz*dz
				if lengthSquared>0 then
					local projection=math.clamp(((x-a.X)*dx+(z-a.Z)*dz)/lengthSquared,0,1)
					local roadX=a.X+dx*projection
					local roadZ=a.Z+dz*projection
					local distance=(Vector3.new(x,0,z)-Vector3.new(roadX,0,roadZ)).Magnitude
					if distance<nearestDistance then
						nearestDistance=distance
						nearest={
							x=roadX,
							z=roadZ,
							direction=Vector3.new(dx,0,dz).Unit,
							width=route.width,
						}
					end
				end
			end
		end
	end

	if not nearest or nearestDistance>450 then
		return
	end

	local normal=Vector3.new(-nearest.direction.Z,0,nearest.direction.X)
	local offset=nearest.width/2+12
	for _,side in ipairs({-1,1}) do
		local lampPosition=Vector3.new(nearest.x,0,nearest.z)+normal*side*offset
		if isClearOfRoads(lampPosition.X,lampPosition.Z,3) then
			createLamp(lampPosition.X,lampPosition.Z)
			return
		end
	end
end

for _,location in ipairs({
	{-1850,-650},{-1350,-100},{-700,700},{-100,1050},{650,800},
	{1300,350},{1050,-900},{250,-1250},{-950,-1200},{-1500,450},
	{-4700,1100},{-4100,-500},{4200,-2100},{5900,600},
}) do
	createLampNearRoad(location[1],location[2])
end

local function createTree(x,z)
	local height=rng:NextInteger(18,28)
	block(Parks,"TreeTrunk",Vector3.new(3.5,height*0.45,3.5),Vector3.new(x,height*0.225,z),COLORS.wood,Enum.Material.Wood)
	local crown=Instance.new("Part")
	crown.Name="TreeCrown"
	crown.Shape=Enum.PartType.Ball
	crown.Size=Vector3.new(height,height,height)
	crown.Position=Vector3.new(x,height*0.72,z)
	crown.Anchored=true
	crown.Color=Color3.fromRGB(rng:NextInteger(45,75),rng:NextInteger(105,145),rng:NextInteger(55,75))
	crown.Material=Enum.Material.Grass
	crown.Parent=Parks
end

for _, location in ipairs(parkLocations) do
	local x,z=location[1],location[2]
	for _, offset in ipairs({-170,170}) do
		createTree(x+offset,z-130)
		createTree(x+offset,z+130)
	end
end

print("ScooterSimulator: mega-city generated")
print("Map size:",CONFIG.MapX,"x",CONFIG.MapZ)
print("Buildings:",buildingCount)
end

return generateCity
