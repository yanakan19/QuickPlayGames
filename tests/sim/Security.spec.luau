--!nocheck
-- SAFE-009: every request a client can make, sent wrongly. None may break its
-- handler (that answers "Something went wrong"), alone, in a room or in a lobby.
return function(t)
	local OPS = string.split(
		"Bootstrap CpuResult PracticeResult Playing Profile Settings Favourite Claim SetFlairs Daily DailyStart DailyQuit "
			.. "DailyBoard RoomInvite InviteReply Leaderboard Summaries LobbyCreate LobbySet LobbyReady LobbySurprise "
			.. "LobbyPause LobbyEnd LobbyChoose LobbyKick LobbyForfeit LobbySkip QueueJoin QueueLeave RoomCreate "
			.. "RoomLeave RoomGame Rematch React ShopUse ShopRefresh UndoReset RoomJoin",
		" "
	)
	local FIELDS = string.split(
		"step accept emoji friends gameId gameIds id item leave level matchId on outcome period picks play order length "
			.. "untimed rounds score seconds value userId userIds code board scope rev flairs",
		" "
	)
	local NAN = 0 / 0
	local WILD = {
		false,
		true,
		0,
		-1,
		1,
		2,
		7,
		1.5,
		2 ^ 53,
		-2 ^ 53,
		math.huge,
		NAN,
		"",
		"x",
		"TicTacToe",
		"start",
		"quit",
		"FruitSlicer",
		"win",
		"easy",
		"all",
		"week",
		"friends",
		"mix",
		"one",
		"light",
		"ABCDE",
		string.rep("q", 200),
		{},
		{ 1 },
		{ "TicTacToe" },
		{ "TicTacToe", "Chess" },
		{ { 1 } },
		{ a = NAN },
	}

	local function hammer(world, c, random)
		for _, op in OPS do
			for round = 1, 12 do
				local payload = {}
				for _ = 1, random:NextInteger(0, 5) do
					payload[FIELDS[random:NextInteger(1, #FIELDS)]] = WILD[random:NextInteger(1, #WILD)]
				end
				if round == 1 then
					payload = nil
				elseif round == 2 then
					payload = "not a table"
				end
				local reply
				c:run(function()
					local remotes = game:GetService("ReplicatedStorage").Remotes
					reply = remotes.Call:InvokeServer(op, payload)
				end)
				world:advance(0.4)
				t.ok(reply, `{op} gave no answer`)
				if not reply.ok then
					t.ok(reply.err ~= "Something went wrong. Try again.", `{op} broke on try {round}`)
				end
			end
		end
	end

	t.test("no request breaks its handler, whatever is in it", function()
		local world = t.World.new()
		local server = world:startServer()
		local one = server:join({ UserId = 1, Name = "Robin" })
		local two = server:join({ UserId = 2, Name = "Sam" })
		world:advance(4)
		local random = Random.new(5)
		hammer(world, one, random)
		for _, make in { "RoomCreate", "LobbyCreate" } do
			local reply
			one:run(function()
				local remotes = game:GetService("ReplicatedStorage").Remotes
				remotes.Call:InvokeServer("QueueLeave")
				reply = remotes.Call:InvokeServer(make, { gameId = "TicTacToe" })
			end)
			world:advance(2)
			two:run(function()
				local remotes = game:GetService("ReplicatedStorage").Remotes
				remotes.Call:InvokeServer("RoomJoin", { code = reply.data and reply.data.code })
			end)
			world:advance(2)
			hammer(world, one, random)
			hammer(world, two, random)
		end
	end)

	t.test("asking the Shop to look again is slowed down", function()
		local world = t.World.new()
		local server = world:startServer()
		local c = server:join({ UserId = 1, Name = "Robin" })
		world:advance(4)
		local refused = 0
		c:run(function()
			local remotes = game:GetService("ReplicatedStorage").Remotes
			for _ = 1, 20 do
				local reply = remotes.Call:InvokeServer("ShopRefresh")
				if not reply.ok then
					refused += 1
				end
			end
		end)
		world:advance(1)
		t.ok(refused >= 10, `only {refused} refused`)
	end)
end
