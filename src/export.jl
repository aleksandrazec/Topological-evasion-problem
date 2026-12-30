# Prepare rooms for the web page. To keep the page small, everything is written as short text.
#
# One room is a list [period, sensors, result for speed 1, speed 2, ...].
#   sensors: 5 characters each: x, y of the rail's end, direction (0 = right, 1 = down), L, phase
#   result:  "E" + his different paths, separated by commas, if the thief can escape, or
#            "C" + the places where he could still be in each time unit, if he is always caught.
#            A result equal to the one for the speed before is written as "=".
#   path:    starting square, then for each time unit his steps (r, l, u, d) and a dot;
#            a number n means that he waits for n time units. Example: "214ll.3rr."
const DIGITS = [collect("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"); 'Ā':'ŏ']
digit(k::Int) = DIGITS[k+1]

# Square (i, j) of an a × b room as one character (rooms up to 144 squares)
square_digit(v::Cell, a::Int) = digit((v[1] - 1) ÷ 2 + a * ((v[2] - 1) ÷ 2))

const LETTERS = Dict((2, 0) => 'r', (-2, 0) => 'l', (0, 2) => 'd', (0, -2) => 'u')

function encode_path(path::ThiefPath, a::Int)
    text = string(square_digit(path.nodes[1], a))
    waits = 0
    for r in path.routes
        if length(r) == 1
            waits += 1
        else
            waits > 0 && (text *= string(waits))
            waits = 0
            text *= join(LETTERS[(w[1] - v[1], w[2] - v[2])] for (v, w) in zip(r[1:end-1], r[2:end])) * "."
        end
    end
    return waits > 0 ? text * string(waits) : text
end

# Where could the thief be, if he may start anywhere? possible[t+1] lists the places he can
# still occupy during the time unit from t to t+1. The last list is empty: he is caught.
# Only call this if there is no thief path; otherwise it would never stop.
function possible_places(F, p::Int; speed = 1)
    G = thief_graph(F, p; speed)
    now = Set(v for v in keys(G) if v[3] == 0)
    possible = Vector{Cell}[]
    while true
        now = Set(w for v in now for w in G[v])
        push!(possible, sort!(collect(now)))
        isempty(now) && return possible
    end
end

function encode_result(F, p::Int, room::Room, H::H1, speed::Int, most::Int)
    a, b = room.a, room.b
    paths = evasion_paths(F, p, a, b, H; speed, most)
    if isempty(paths)
        path = thief_path(F, p; speed)            # perhaps there is one that takes several periods
        path === nothing || (paths = [path])
    end
    isempty(paths) || return "E" * join((encode_path(q, a) for q in paths), ",")
    return "C" * join((join(square_digit(v, a) for v in w) for w in possible_places(F, p; speed)), ",")
end

function encode_room(room::Room; speeds = 1:3, most = 15)
    p = period(room)
    F, C = free_and_covered(room)
    H = first_homology(F, p)
    sensors = join(join(digit.((S.A..., S.u[2], S.L, S.θ0))) for S in room.sensors)
    results = [encode_result(F, p, room, H, v, most) for v in speeds]
    short = [i > 1 && results[i] == results[i-1] ? "=" : results[i] for i in eachindex(results)]
    return "[" * join([string(p); "\"" .* [sensors; short] .* "\""], ",") * "]"
end

# Write the rooms of one size to data/<size>.js.  rooms: key => list of encoded rooms
function write_rooms(dir, size::String, rooms)
    lines = ("\"$k\":[" * join(rooms[k], ",") * "]" for k in sort!(collect(keys(rooms))))
    write(joinpath(dir, size * ".js"), "addRooms({\n" * join(lines, ",\n") * "\n});\n")
end

# Write data/sizes.js, the list of all sizes that have a file, smallest room first
function write_sizes(dir)
    sizes = [chop(f; tail = 3) for f in readdir(dir) if occursin(r"^\d+x\d+\.js$", f)]
    sort!(sizes; by = s -> (prod(parse.(Int, split(s, "x"))), s))
    write(joinpath(dir, "sizes.js"), "const SIZES = [" * join(("\"$s\"" for s in sizes), ", ") * "];\n")
end