--!strict
-- The icons of Brick Breaker Race, Lane Dodger, Fruit Slicer, Spot the Difference
-- and Go Fish, drawn with Screens/Icons' own shapes.
return function(drawings: any, box: any, dot: any, ring: any, letter: any)
	function drawings.BrickBreaker(root)
		box(root, 50, 50, 96, 96, "well", 0.14)
		for row, token in { "opp", "accent", "good" } do
			for col = 0, 3 do
				box(root, 17 + col * 22, 4 + row * 14, 19, 10, token, 0.2)
			end
		end
		dot(root, 57, 63, 13, "text")
		box(root, 46, 84, 42, 9, "you", 0.5)
	end

	function drawings.LaneDodger(root)
		box(root, 50, 50, 96, 96, "well", 0.14)
		for _, x in { 34, 66 } do
			for _, y in { 20, 50, 80 } do
				box(root, x, y, 4, 17, "line", 0.5)
			end
		end
		box(root, 19, 27, 25, 13, "ink", 0.25)
		box(root, 81, 47, 25, 13, "ink", 0.25)
		box(root, 50, 73, 22, 34, "you", 0.3)
		box(root, 50, 66, 15, 8, "card", 0.2)
	end

	function drawings.BumbleDash(root)
		box(root, 50, 50, 96, 96, "well", 0.14)
		box(root, 76, 18, 22, 32, "accent", 0.2)
		box(root, 76, 84, 22, 28, "opp", 0.2)
		dot(root, 34, 52, 34, "accent")
		box(root, 30, 34, 22, 14, "card", 0.5)
		dot(root, 41, 48, 8, "text")
	end

	function drawings.Ludo(root)
		box(root, 50, 50, 96, 96, "card", 0.14)
		box(root, 24, 76, 36, 36, "you", 0.2)
		box(root, 76, 24, 36, 36, "opp", 0.2)
		box(root, 24, 24, 36, 36, "accent", 0.2)
		box(root, 76, 76, 36, 36, "good", 0.2)
		dot(root, 50, 50, 24, "text")
	end

	function drawings.FruitSlicer(root)
		dot(root, 33, 44, 46, "near")
		dot(root, 33, 44, 30, "accent")
		dot(root, 70, 70, 42, "good")
		box(root, 74, 46, 16, 8, "good", 0.5, -30)
		dot(root, 76, 22, 24, "ink")
		box(root, 76, 22, 14, 4, "onInk", 0.3, 45)
		box(root, 76, 22, 14, 4, "onInk", 0.3, -45)
		box(root, 48, 54, 104, 6, "text", 0.5, -38)
	end

	function drawings.SpotDifference(root)
		for _, y in { 25, 75 } do
			box(root, 50, y, 92, 44, "youSoft", 0.14)
			box(root, 30, y + 8, 22, 20, "good", 0.2)
			dot(root, 30, y - 8, 20, "good")
		end
		dot(root, 72, 16, 17, "accent")
		ring(root, 72, 66, 26, "opp", 4)
	end

	function drawings.GoFish(root, s)
		box(root, 34, 48, 42, 62, "brand", 0.14, -14)
		box(root, 62, 52, 46, 68, "youSoft", 0.14, 8)
		letter(root, 62, 45, 30, "youSoft", "text", "A", s)
		dot(root, 58, 70, 17, "you")
		box(root, 70, 70, 11, 11, "you", 0.15, 45)
		dot(root, 54, 68, 4, "youSoft")
	end
end
