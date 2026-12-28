-- The Reversi view through the whole app: taps, the ripple, and the CPU waiting.

local SIZES = { small = Vector2.new(320, 568), phone = Vector2.new(390, 844), pc = Vector2.new(1280, 800) }

-- The home screen scrolls down, and its rows sideways.
local function reveal(world, card)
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
end

return function(t)
	local function open(size, theme, less)
		local world = t.World.new()
		local server = world:startServer()
		local a = server:join({ UserId = 1, Name = "Robin", viewport = SIZES[size] })
		world:advance(3)
		local s = { world = world, a = a }
		a:run(function()
			local scripts = a.ctx.playerScripts.Client
			local Store = a:require(scripts.Core.Store)
			local settings = table.clone(Store.get("settings"))
			settings.howToSeen = setmetatable({}, {
				__index = function()
					return true
				end,
			})
			Store.set("settings", settings)
			a:require(scripts.Ui.Theme).set(theme)
			a:require(scripts.Ui.Motion).less = less == true
		end)
		function s.find(name)
			return a:find({ Name = name, ClassName = "TextButton" })
				or a:find({ Text = name, ClassName = "TextButton" })
		end
		function s.tap(name, settle)
			local found = s.find(name)
			t.ok(found, "no button " .. name)
			reveal(world, found)
			a:tap(found)
			world:advance(settle or 0.5)
		end
		function s.count(name)
			return #a:findAll({ Name = name })
		end
		s.tap("Reversi", 1)
		s.tap("Medium", 0.3)
		s.tap("PlayCpu", 6)
		return s
	end

	t.test("a move flips, the CPU waits for it and then answers", function()
		for _, size in { "small", "phone", "pc" } do
			for _, theme in { "light", "dark" } do
				local s = open(size, theme)
				-- The CPU may have the first move.
				s.world:advance(4)
				t.ok(s.count("Target") > 0, "my squares are marked")
				s.a:shot(`reversi-{size}-{theme}-start`)
				local before = s.count("Disc")
				local target = s.a:find({ Name = "Target" }).Parent
				s.a:tap(target)
				s.world:advance(0.4)
				t.eq(s.count("Disc"), before + 1, "drawn at once, and the CPU not yet")
				s.a:shot(`reversi-{size}-{theme}-flip`)
				s.world:advance(5)
				t.eq(s.count("Disc"), before + 2, "the CPU answered")
				s.a:shot(`reversi-{size}-{theme}-reply`)
			end
		end
	end)

	t.test("less movement still takes turns", function()
		local s = open("phone", "light", true)
		s.world:advance(4)
		local before = s.count("Disc")
		s.a:tap(s.a:find({ Name = "Target" }).Parent)
		s.world:advance(6)
		t.eq(s.count("Disc"), before + 2)
	end)
end
