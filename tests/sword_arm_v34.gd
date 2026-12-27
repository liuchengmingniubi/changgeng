extends SceneTree

const Cels = preload("res://hero_attack_frame_data.gd")
const CLIPS := ["sword", "sword_thrust", "sword_rise"]
const REACH_MIN := 6.0
const REACH_MAX := 19.0

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var checked := 0
    for clip in CLIPS:
        for direction in range(4):
            var shoulder: Vector2 = Cels.SWORD_SHOULDER[direction]
            var previous := ""
            for index in Cels.GRIPS[clip][direction].size():
                var grip: Vector2 = Cels.GRIPS[clip][direction][index]
                var elbow: Vector2 = Cels.ELBOWS[clip][direction][index]
                var upper := shoulder.distance_to(elbow)
                var fore := elbow.distance_to(grip)
                var reach := shoulder.distance_to(grip)
                assert(absf(upper - Cels.SWORD_ARM_UPPER) <= 0.75,
                    "Upper-arm length drifted: %s dir %d frame %d = %.2f" % [clip, direction, index, upper])
                assert(absf(fore - Cels.SWORD_ARM_FORE) <= 0.75,
                    "Forearm length drifted: %s dir %d frame %d = %.2f" % [clip, direction, index, fore])
                assert(reach >= REACH_MIN - 0.05 and reach <= REACH_MAX + 0.05,
                    "Grip outside sword-arm reach: %s dir %d frame %d = %.2f" % [clip, direction, index, reach])
                var signature := "%s|%s|%d" % [elbow, grip, Cels.ANGLES[clip][direction][index]]
                assert(signature != previous,
                    "Adjacent sword poses collapsed: %s dir %d frame %d" % [clip, direction, index])
                previous = signature
                checked += 1
    print("PASS %d sword-arm frames: fixed bone lengths, capped reach, distinct adjacent poses" % checked)
    quit()
