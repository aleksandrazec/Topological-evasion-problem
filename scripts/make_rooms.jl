# Solve many random rooms and write them to web/data, one file per room size.
# Usage:  julia -t auto scripts/make_rooms.jl              all sizes (takes several minutes)
#         julia -t auto scripts/make_rooms.jl 8x8 12x12    only these sizes
# (-t auto uses all processor cores)
include("../src/Evasion.jl")
using .Evasion, Random

const SIZES = [(4, 4), (6, 4), (6, 6), (8, 6), (8, 8), (10, 8), (10, 10), (12, 10), (12, 12)]
const SENSORS = 1:20
const VARIANTS = 4           # different rooms for the same settings
const PERIODS = [4, 6, 8, 10, 12, 16, 18, 20, 24, 28, 30, 36, 40, 42, 48, 56, 60]

# The key describes the settings; the page builds the same key from its controls
key(a, b, n, covered, overlap, stationary, walls) =
    "$(a)x$(b),$(n)," * join(Int.((covered, overlap, stationary, walls)))

# Up to VARIANTS rooms for one combination of settings, with different periods if possible
function make_variants(a, b, n, covered, overlap, stationary, walls)
    name = key(a, b, n, covered, overlap, stationary, walls)
    rng = Xoshiro(sum(Int(c) * 31^i for (i, c) in enumerate(name)))      # reproducible
    # the page opens with the room from Figure 2 of the assignment
    list = name == "8x8,6,1000" ? [encode_room(figure2())] : String[]
    for p in [shuffle(rng, PERIODS); shuffle(rng, PERIODS)]
        length(list) == VARIANTS && break
        room = room_with(rng, a, b, n, p; covered, overlap, stationary, walls)
        room === nothing && continue
        code = encode_room(room)
        code in list || push!(list, code)
    end
    return name => list
end

function make_rooms(a, b)
    yesno = (false, true)
    settings = vec(collect(Iterators.product(SENSORS, yesno, yesno, yesno, yesno)))
    shuffle!(Xoshiro(1), settings)
    results = Vector{Pair{String,Vector{String}}}(undef, length(settings))
    Threads.@threads :dynamic for i in eachindex(settings)
        results[i] = make_variants(a, b, settings[i]...)
    end
    return Dict(r for r in results if !isempty(r[2]))
end

dir = mkpath(joinpath(@__DIR__, "..", "web", "data"))
sizes = isempty(ARGS) ? SIZES : [Tuple(parse.(Int, split(s, "x"))) for s in ARGS]
for (a, b) in sizes
    rooms = make_rooms(a, b)
    write_rooms(dir, "$(a)x$(b)", rooms)
    println("$(a)x$(b): ", sum(length, values(rooms); init = 0), " rooms")
end
write_sizes(dir)