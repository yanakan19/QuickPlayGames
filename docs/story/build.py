# Builds EP01-video-prompts.md, so every locked text is copied word for word.
import json
STYLE = "Clean 3D toy-block avatar game render, chunky characters made of smooth rounded plastic blocks with flat 2D drawn cartoon faces, simple low-detail props with crisp edges, saturated solid colours, soft even studio-like lighting with gentle contact shadows, large simple environments, sharp focus everywhere, playful game-cutscene look."
ANIM = "Snappy game-avatar animation: rigid block bodies, big simple poses, arms swing from the shoulder as single chunky pieces with only a small elbow bend, block hands without fingers, knees lift high when running, whole body bobs up and down, quick pop into each pose followed by a short hold with a tiny breathing bounce, head turns as one solid block, the flat drawn face switches instantly from one expression to the next like a sticker being swapped, hair and clothes stay stiff."
LOOK = {
"CHAR_Milo": "blocky toy avatar, light beige rounded-block head, copper-ginger hair sculpted in one big wave swept to his left, flat drawn face, signature colour mint green with cream panels, round cream chest badge showing a simple green leaf. He wears a puffy mint cloud-village vest with cream cuffs.",
"CHAR_Tubbs": "blocky toy avatar, warm brown rounded-block head, tall round puff of curly black hair with a thin white headband, flat drawn face, signature colour sunny yellow with white panels, round white chest badge showing a simple yellow doughnut. He wears a puffy yellow cloud-village vest with white cuffs.",
"CHAR_Grant": "blocky toy avatar with extra wide shoulders, one third taller than the others, tan rounded-block head, pale blond flat-top hair with shaved sides, flat drawn face, signature colour deep purple with charcoal, large square grey shoulder plates, chest badge showing a white cracked stone. He wears a puffy purple cloud-village vest with a charcoal belt.",
"CHAR_Wren": "blocky toy avatar, light brown rounded-block head, silver-white hair in two long thick braids to the waist, flat drawn face with small eyelashes, signature colour coral with cream, short gold cape, small gold beret. She wears a puffy coral cloud-village dress with cream trim.",
"CHAR_Pip": "blocky toy avatar one third smaller than the others, peach rounded-block head, short sky-blue hair with one round tuft, flat drawn face, signature colour sky blue with white, round white chest badge showing a simple blue kite.",
"CHAR_Crowd": "12 townspeople in puffy cloud-village vests, each one solid bright colour.",
}
PLACE = {
"LOC_CloudSquare": "A round village square on a big flat white cloud under a deep blue sky, with a low white cloud wall round the edge, three small round houses with pale wooden roofs, strings of small glowing gold lanterns, and an open middle area with a flat stone circle.",
"LOC_TinyCloud": "A very small lumpy white cloud floating alone in a deep blue sky, barely wide enough for one table and two people, joined to the far village by a short wooden plank bridge, with one glowing gold lantern on a thin post.",
}
PROP = {
"PROP_CloudCannon": "A chunky toy cannon with a short wide sky-blue barrel, two round wooden wheels, a big red push button on top and a puff of white cloud at the mouth.",
"PROP_GoldenBall": "A small smooth shiny gold ball, the size of an avatar's mitten hand, with a soft warm glow.",
"PROP_CupTable": "A long narrow green table with four short pale wooden legs and six plain red cups in a triangle at one end.",
}
M = {
"M01": "stands with arms slightly out, doing a tiny up-and-down breathing bounce",
"M02": "one straight arm swings up to shoulder height and holds, the other stays bent at the hip",
"M04": "both arms open low and wide and the head tips to one side",
"M06": "one arm pushes forward with a quick pop and the body leans back slightly, then holds",
"M07": "the whole body turns 180 degrees in under half a second and holds",
"M08": "the whole head block tips forward and back twice",
"M11": "both hands lift the item up beside the face with a small hop",
"M12": "holds a box upside down and shakes it until one tiny thing falls out",
"M13": "passes an item sideways without looking",
"M14": "steps forward from behind the crowd with shoulders raised and fists low",
"M16": "pushes the person into a container far too small, one arm still sticking out, then slaps a big button",
"M17": "runs at the camera with both arms raised, getting bigger every step",
"M20": "both arms spread wide and stay there",
"M21": "slow steps with arms half raised",
"M22": "both block hands snap up to the face",
"M23": "arms lift straight up and both hands press on the head",
"M24": "knees high, arms pumping, the body leaves the ground every step",
"M28": "stands braced with legs wide while the floor tips and things slide past from one side to the other",
"M30": "shoots up out of frame with arms and legs spread, spinning slowly and getting smaller",
}
F = {
"F1": "two upside-down V eyes and a small U smile",
"F2": "upside-down V eyes and a large open D-shaped mouth, held still",
"F4": "large white oval eyes under slanted thick brows, a wavy bared-teeth mouth and a red vein mark on the forehead",
"F5": "large white oval eyes and a tall open oval mouth with red inside, held still",
"F6": "white oval eyes and a short straight mouth",
"F7": "solid black eyes, slanted brows and a straight mouth",
"F8": "round eyes and a small squiggly mouth",
"F9": "droopy black eyes, an upside-down U mouth and one blue tear",
"F10": "big shiny black eyes, one blue tear and a U smile",
"F11": "closed curved eyes and a soft smile",
}
def shot(secs, camera, action, moves, faces, fx="none"):
    return (secs, camera, action,
        "; ".join(f"{who}: {M[m]}" for who, m in moves),
        "; ".join(f"{who}: {F[f]}, shown from the start of the shot" for who, f in faces), fx)

SQ, TC = "LOC_CloudSquare", "LOC_TinyCloud"
SCENES = [
(6, SQ, ["CHAR_Grant","CHAR_Crowd"], ["PROP_CloudCannon","PROP_CupTable"], "Start of the episode. Bright daytime. The cup table stands on the stone circle.", [
 shot(2, "waist-up, eye level, slow push-in", "a townsperson in a red vest stands at the cup table and the white ball bounces off the rim of a cup and falls to the ground", [("townsperson","M01")], [("townsperson","F8")]),
 shot(2, "hard cut to a slightly low waist-up shot, slow drift sideways", "CHAR_Grant stuffs the red-vest townsperson into the mouth of the cannon and hits the red button", [("CHAR_Grant","M16")], [("CHAR_Grant","F4")], "red vein mark, round white steam puffs beside Grant's head"),
 shot(2, "hard cut to a locked wide shot of the square", "a puff of white cloud bursts from the cannon and the red-vest townsperson flies up and out of the top of the frame", [("townsperson","M30")], [("townsperson","F5")], "white puff at the cannon mouth, white radial streaks"),
]),
(9, SQ, ["CHAR_Wren","CHAR_Milo","CHAR_Crowd"], [], "Same square, same daytime, the cannon is out of view.", [
 shot(2, "waist-up, locked", "a townsperson in a blue vest shakes a wooden ball crate upside down and one tiny crumb falls out", [("townsperson","M12")], [("townsperson","F9")]),
 shot(2.5, "close shot, slow push-in", "one townsperson in quick succession holds up a red ball, then a blue ball, then a round brown meatball", [("townsperson","M11")], [("townsperson","F6")], "one small star on each item"),
 shot(2.5, "hard cut to a waist-up shot of CHAR_Wren beside an empty chair at a small dinner table, slow push-in", "CHAR_Wren points outward to send everyone off, then the empty chair is clear in the frame beside her", [("CHAR_Wren","M02")], [("CHAR_Wren","F1")]),
 shot(2, "hard cut to a close waist-up of CHAR_Milo, slow drift sideways", "CHAR_Milo drifts forward as he pictures the empty seat beside CHAR_Wren", [("CHAR_Milo","M21")], [("CHAR_Milo","F11")], "pink hearts rising"),
]),
(7, SQ, ["CHAR_Grant","CHAR_Crowd"], ["PROP_CloudCannon"], "Same square. The cannon is back in the middle of the stone circle.", [
 shot(1.5, "slightly low waist-up, fast push-in", "CHAR_Grant pushes to the front of the crowd", [("CHAR_Grant","M14")], [("CHAR_Grant","F4")], "steam puffs beside his head"),
 shot(1.5, "hard cut to a waist-up shot of a man in a green vest, locked", "the man proudly holds up one white ball", [("man in green","M11")], [("man in green","F2")], "yellow stars"),
 shot(1.5, "hard cut to a locked wide shot", "the man in green shoots out of the cannon into the sky", [("man in green","M30")], [("man in green","F5")], "white cloud puff, radial streaks"),
 shot(1, "hard cut to a waist-up shot of a woman in an orange vest", "the woman proudly holds up two white balls, one in each hand", [("woman in orange","M06")], [("woman in orange","F2")], "yellow stars"),
 shot(1.5, "hard cut to a locked wide shot", "the woman in orange shoots out of the cannon into the sky", [("woman in orange","M30")], [("woman in orange","F5")], "white cloud puff, radial streaks"),
]),
(9, SQ, ["CHAR_Milo","CHAR_Tubbs"], [], "Same square, a quiet corner by one of the round houses.", [
 shot(2, "close waist-up of CHAR_Milo, slow push-in", "CHAR_Milo hides a secret smile behind both hands", [("CHAR_Milo","M22")], [("CHAR_Milo","F11")], "red blush"),
 shot(2, "hard cut to a waist-up two-shot, locked", "CHAR_Tubbs pops into frame from the side right next to CHAR_Milo", [("CHAR_Tubbs","M06")], [("CHAR_Tubbs","F2")]),
 shot(2.5, "hard cut to a high top-down angle, slow drift sideways", "CHAR_Tubbs passes CHAR_Milo a soup bowl with a white ball floating in it", [("CHAR_Tubbs","M13"),("CHAR_Milo","M04")], [("CHAR_Tubbs","F1"),("CHAR_Milo","F6")]),
 shot(2.5, "hard cut to a waist-up two-shot, fast push-in", "CHAR_Tubbs wipes his mouth with a paper treasure map while CHAR_Milo stares at it", [("CHAR_Tubbs","M01"),("CHAR_Milo","M23")], [("CHAR_Tubbs","F1"),("CHAR_Milo","F5")]),
]),
(7, SQ, ["CHAR_Pip","CHAR_Wren","CHAR_Milo"], ["PROP_GoldenBall"], "Same square, the sky turns a little darker and windy. At the edge of the square stands a giant white cup on a stone step.", [
 shot(2.5, "wide shot from behind the cloud wall, slow drift sideways", "CHAR_Pip drifts away into the sky sitting on a small loose puff of cloud", [("CHAR_Pip","M04")], [("CHAR_Pip","F8")]),
 shot(2.5, "hard cut to a waist-up shot of CHAR_Wren at the edge, slow push-in", "CHAR_Wren reaches both arms toward the far-off CHAR_Pip", [("CHAR_Wren","M20")], [("CHAR_Wren","F9")], "blue tear drop"),
 shot(2, "hard cut to an over-the-shoulder shot from behind CHAR_Milo", "the glowing golden ball floats in the frame above a giant white cup at the edge of the square, and CHAR_Milo gives a firm nod", [("CHAR_Milo","M08")], [("CHAR_Milo","F7")], "soft gold glow, yellow stars"),
]),
(8, TC, ["CHAR_Milo","CHAR_Tubbs"], ["PROP_CupTable","PROP_GoldenBall"], "Milo and Tubbs have crossed the plank bridge. The golden ball rests in the middle cup on the table.", [
 shot(3, "wide establishing shot, slow push-in", "the tiny cloud wobbles gently with the table on it and both stand beside the table", [("CHAR_Milo","M01"),("CHAR_Tubbs","M01")], [("CHAR_Milo","F8"),("CHAR_Tubbs","F1")]),
 shot(2.5, "hard cut to a waist-up shot of CHAR_Milo, slow push-in", "CHAR_Milo points firmly at the table and then holds both hands away from it", [("CHAR_Milo","M02")], [("CHAR_Milo","F7")]),
 shot(2.5, "hard cut to a close shot of CHAR_Tubbs, locked", "CHAR_Tubbs agrees happily, the table just behind him", [("CHAR_Tubbs","M08")], [("CHAR_Tubbs","F2")]),
]),
(8, TC, ["CHAR_Milo","CHAR_Tubbs"], ["PROP_CupTable","PROP_GoldenBall"], "Straight after the previous scene, same positions, golden ball in the middle cup.", [
 shot(2, "waist-up of CHAR_Tubbs, locked", "CHAR_Tubbs gives a proud thumbs-up pose", [("CHAR_Tubbs","M06")], [("CHAR_Tubbs","F2")]),
 shot(2.5, "hard cut to a waist-up two-shot, very slow push-in", "CHAR_Tubbs leans his side on the table and both hold perfectly still for one second apart from a tiny breathing bounce", [("CHAR_Tubbs","M01")], [("CHAR_Tubbs","F1"),("CHAR_Milo","F5")]),
 shot(3.5, "hard cut to a tilted wide shot", "the tiny cloud tips steeply, the table slides, cups tumble and the golden ball starts rolling toward CHAR_Milo", [("CHAR_Milo","M28"),("CHAR_Tubbs","M28")], [("CHAR_Milo","F5"),("CHAR_Tubbs","F2")], "white puffs, white radial streaks"),
]),
(8, TC, ["CHAR_Milo","CHAR_Tubbs","CHAR_Grant"], ["PROP_GoldenBall","PROP_CupTable"], "The cloud is still tipped. CHAR_Grant has been standing on the far end of the plank bridge behind them.", [
 shot(2, "close waist-up of CHAR_Milo, slow push-in", "the golden ball rolls off the table and lands right in CHAR_Milo's hands, and he lifts it beside his face", [("CHAR_Milo","M11")], [("CHAR_Milo","F10")], "yellow and white stars"),
 shot(2, "hard cut to a waist-up shot of CHAR_Tubbs, fast push-in", "CHAR_Tubbs throws his arms wide in delight and faces the bridge", [("CHAR_Tubbs","M20")], [("CHAR_Tubbs","F2")], "white radial streaks"),
 shot(1.5, "hard cut to a slightly low shot of CHAR_Grant on the bridge, fast push-in", "CHAR_Grant spins round to face the camera and sees the golden ball", [("CHAR_Grant","M07")], [("CHAR_Grant","F4")], "red vein mark"),
 shot(2.5, "hard cut to a backwards tracking shot along the plank bridge", "CHAR_Milo runs toward the camera holding the golden ball while CHAR_Grant charges behind him, getting bigger", [("CHAR_Milo","M24"),("CHAR_Grant","M17")], [("CHAR_Milo","F5"),("CHAR_Grant","F4")], "white radial streaks, white puffs at the feet"),
]),
]
NEG = "no narration, no voiceover, no speech, no talking, no lip sync, no mouth movement as if speaking, no sound effects, no background music, no subtitles, no on-screen text, no watermark, no extra characters, no face or outfit changes, no frozen or still frames, no realistic human motion, no fingers, no nose, no realistic skin, no soft flowing hair, no slow motion"
out = ["# Miss a Cup, Part 1: video prompts\n\nOne block per clip. Attach the listed images, paste the block, and save the clip under its name.\n"]
narr = ["In this village, if you miss a cup, you get fired out of a cannon.",
"And we're running out of balls. Red balls. Blue balls. Somebody's meatball. Find one, and Wren saves you the seat beside her at dinner.",
"But Grant wants that seat. One guy found a ball. Cannon. One lady found two. Cannon.",
"I want that seat too. And I've got Tubbs. He once served a ball as soup. He used our map as a napkin.",
"Then little Pip drifted away. Only the golden ball, sunk in the Wind Cup, brings Pip back.",
"It sits on a table on the world's tiniest cloud. So I said one thing. Don't touch the table.",
"Tubbs gave me a thumbs up. And leaned on the table. Everything tipped. Me. The cloud. The whole village.",
"And the golden ball rolled right into my hands. Then Tubbs yelled, Milo's got the golden ball!"]
for i, (dur, loc, chars, props, cont, shots) in enumerate(SCENES):
    name = f"EP01_SCENE{i+1:02d}"
    attach = chars + [loc] + props
    t, rows = 0.0, []
    for n, (secs, cam, act, body, face, fx) in enumerate(shots):
        assert 1 <= secs <= 3.5, (name, secs)
        rows.append({"shot": n+1, "time": f"{t:.1f}-{t+secs:.1f}s", "camera": cam, "action": act, "body_movement": body, "face": face, "effects": fx})
        t += secs
    assert abs(t - dur) < 1e-9, (name, t, dur)
    doc = {"video_name": name, "attach_images": attach, "aspect_ratio": "9:16", "resolution": "360p", "duration_seconds": dur,
        "reference_use": "Use the attached sheets only as references for identity, place and objects. Never show the sheet layout, grid or plain background in the video.",
        "style": STYLE, "animation": ANIM,
        "characters": [{"asset": c, "locked_look": LOOK[c]} for c in chars],
        "location": {"asset": loc, "locked_location": PLACE[loc]},
        "props": [{"asset": p, "locked_prop": PROP[p]} for p in props],
        "shots": rows,
        "audio": "Completely silent video. No narration, no voice, no dialogue, no sound effects, no music.",
        "continuity": cont, "negative": NEG}
    out.append(f"## {name}\n\nAttach these images: {', '.join(attach)}\nSave this video as: {name}\nNarration over this clip (for reference only): \"{narr[i]}\"\n\n```json\n{json.dumps(doc, indent=2)}\n```\n")
out.append("Generate all the clips and keep their names. Next I will give you the narration script.\n")
open("EP01-video-prompts.md", "w").write("\n".join(out))
print(len(SCENES), "scenes,", sum(s[0] for s in SCENES), "s")
