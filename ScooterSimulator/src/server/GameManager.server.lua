local Players = game:GetService("Players")

print("================================")
print("       SCOOTER SIMULATOR")
print("       Serveur démarré !")
print("================================")

Players.PlayerAdded:Connect(function(player)
	print(player.Name .. " a rejoint ScooterSimulator !")
end)
