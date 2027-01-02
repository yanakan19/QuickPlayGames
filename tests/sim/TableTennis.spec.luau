--!nocheck
-- Table Tennis in the real app against the computer, played with real taps, and
-- between two people on a slow connection.
local RUNS = {
	{ "small", Vector2.new(320, 568), "light" },
	{ "phone", Vector2.new(390, 844), "dark" },
	{ "pc", Vector2.new(1280, 800), "light" },
}

local function seenHowTo(c)
	c:run(function()
		local Store = c:require(c.ctx.playerScripts.Client.Core.Store)
		local settings = table.clone(Store.get("settings"))
		settings.howToSeen = setmetatable({}, {
			__index = function()
				return true
			end,
		})
		Store.set("settings", settings)
	end)
end

return function(t)
	for _, run in RUNS do
		t.test(`against the CPU on {run[1]}`, function()
			local world = t.World.new()
			local server = world:startServer()
			local c = server:join({ UserId = 1, Name = "Robin", viewport = run[2] })
			world:advance(3)
			seenHowTo(c)
			c:run(c:require(c.ctx.playerScripts.Client.Ui.Theme).set, run[3])
			local card = c:find({ Name = "TableTennis", ClassName = "TextButton" })
			-- the card is far down the page and along its row
			local scroll = card.Parent
			while scroll do
				if scroll:IsA("ScrollingFrame") then
					local at = card.AbsolutePosition - scroll.AbsolutePosition
					local past = at + card.AbsoluteSize - scroll.AbsoluteSize
					scroll.CanvasPosition += Vector2.new(math.max(0, past.X + 8), math.max(0, past.Y + 80))
					world:advance(0.2)
				end
				scroll = scroll.Parent
			end
			c:tap(card)
			world:advance(0.8)
			c:tap(c:find({ Text = "Easy", ClassName = "TextButton" }))
			world:advance(0.3)
			c:tap(c:find({ Name = "PlayCpu" }))
			world:advance(4.5)
			local view = c:find({ Name = "TableTennis", ClassName = "TextButton" })
			t.ok(view, c:tree())
			c:shot("tennis_" .. run[1])
			local ring, dot = view.Ring, view.Ball
			local hits, shot = 0, false
			for _ = 1, 4000 do
				if c:find({ Name = "Result" }) then
					break
				end
				-- tap the ring as it closes on the spot; serve when asked
				if ring.Visible and ring.AbsoluteSize.X < view.Spot.AbsoluteSize.X * 1.12 then
					local spot = view.Spot.AbsolutePosition + view.Spot.AbsoluteSize / 2
					c:drag({ spot, spot }, 0.01)
					hits += 1
					world:advance(0.25)
					if hits == 2 and not shot then
						shot = true
						c:shot("tennis_rally_" .. run[1])
					end
				elseif view.Banner.Text:find("Your serve") then
					c:drag({
						view.AbsolutePosition + view.AbsoluteSize * Vector2.new(0.5, 0.8),
						view.AbsolutePosition + view.AbsoluteSize * Vector2.new(0.5, 0.8),
					}, 0.01)
					world:advance(0.2)
				end
				world:advance(1 / 20)
			end
			t.ok(hits > 3, "no returns: " .. hits)
			t.ok(dot, "ball")
			world:advance(3)
			t.ok(c:find({ Name = "Result" }), "the match did not end")
			c:shot("tennis_result_" .. run[1])
		end)
	end

	t.test("two people rally over a slow connection", function()
		-- a quarter of a second each way: half a second there and back
		local world = t.World.new({ latency = 0.25 })
		local server = world:startServer()
		local clients = {
			server:join({ UserId = 1, Name = "Robin", viewport = Vector2.new(390, 844) }),
			server:join({ UserId = 2, Name = "Sam", viewport = Vector2.new(390, 844) }),
		}
		world:advance(4)
		local remotes, points = {}, 0
		for i, c in clients do
			seenHowTo(c)
			c:run(function()
				remotes[i] = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
				remotes[i].Push.OnClientEvent:Connect(function(kind, payload)
					if kind == "update" and i == 1 then
						for _, event in payload.events do
							points += if event.kind == "point" then 1 else 0
						end
					end
				end)
			end)
		end
		local function call(i, op, payload)
			local reply
			clients[i]:run(function()
				reply = remotes[i].Call:InvokeServer(op, payload)
			end)
			world:advance(1)
			t.ok(reply and reply.ok, op)
			return reply.data
		end
		local room = call(1, "RoomCreate", { gameId = "TableTennis" })
		call(2, "RoomJoin", { code = room.code })
		world:advance(4)
		local busy, hits = { 0, 0 }, 0
		for _ = 1, 600 do
			for i, c in clients do
				local view = c:find({ Name = "TableTennis", ClassName = "TextButton" })
				if view and busy[i] <= world:now() then
					local ring, spot = view:FindFirstChild("Ring"), view:FindFirstChild("Spot")
					if ring.Visible and ring.AbsoluteSize.X < spot.AbsoluteSize.X * 1.1 then
						local at = spot.AbsolutePosition + spot.AbsoluteSize / 2
						c:drag({ at, at }, 0.01)
						busy[i] = world:now() + 0.7
						hits += 1
					end
				end
			end
			world:advance(1 / 20)
			if hits >= 8 then
				break
			end
		end
		world:advance(1)
		-- every return was taken by the server, so the rally went on
		t.ok(hits >= 8, "returns: " .. hits)
		t.eq(points, 0, "points lost to the delay")
	end)
end
