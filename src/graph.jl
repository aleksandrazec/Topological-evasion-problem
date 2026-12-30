# The directed graph of legal thief moves. An arrow always goes one time unit forward.
#
# strict = false: the thief walks along grid edges.
#     Node (2x, 2y, 2t) = he stands at the grid point (x, y) at time t.
#     He may stand on the edge of a covered area without being seen.
# strict = true (default): the thief walks between centres of squares, through free cubes only.
#     Node (2i+1, 2j+1, 2t) = he stands in the middle of the square Q(i,j) at time t.
#     He never touches a covered area.
#
# speed = 1, 2, 3, ...: how many steps the thief can make in one time unit
#     (the sensors make one). All steps stay in the free part of the same time layer.
const Arrows = Dict{Cell,Vector{Cell}}

# What the thief needs to know about F
struct FreeSpace
    edges::Set{Cell}
    squares::Set{Cell}
    cubes::Set{Cell}
    p::Int
    strict::Bool
end
FreeSpace(F, p::Int, strict::Bool) = FreeSpace(Set(F[2]), Set(F[3]), Set(F[4]), p, strict)

# Can the thief stay at node v until the next time?
function can_wait(S::FreeSpace, v::Cell)
    above = (v[1], v[2], v[3] + 1)
    return above in (S.strict ? S.cubes : S.edges)
end

# Can he step from v in direction (dx, dy) during this time unit?
function can_step(S::FreeSpace, v::Cell, dx, dy)
    x, y, z = v
    S.strict && return (x, y, z + 1) in S.cubes && (x + 2dx, y + 2dy, z + 1) in S.cubes
    return (x + dx, y + dy, z + 1) in S.squares
end

# All places he can reach from v with at most `speed` steps, nearest first,
# all written at the time of v. from[w] = the place just before w on a shortest route.
function reachable(S::FreeSpace, v::Cell, speed::Int)
    from = Dict{Cell,Cell}()
    can_wait(S, v) || return Cell[], from
    places, distance = [v], Dict(v => 0)
    for u in places                          # the list grows while we go through it
        distance[u] == speed && break
        for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (0, -1))
            w = (u[1] + 2dx, u[2] + 2dy, u[3])
            if !haskey(distance, w) && can_step(S, u, dx, dy)
                distance[w] = distance[u] + 1
                from[w] = u
                push!(places, w)
            end
        end
    end
    return places, from
end

one_later(v::Cell, p::Int) = (v[1], v[2], mod(v[3] + 2, 2p))

function thief_graph(F, p::Int; strict = true, speed = 1)
    S = FreeSpace(F, p, strict)
    nodes = strict ? [q for q in F[3] if iseven(q[3])] : F[1]     # squares or points
    return Arrows(v => [one_later(w, p) for w in reachable(S, v, speed)[1]] for v in nodes)
end

# Remove nodes without outgoing arrows until none are left.
# The survivors are the places and times from which the thief can evade forever.
function prune(G::Arrows)
    before = Dict(v => Cell[] for v in keys(G))      # before[w] = nodes with an arrow to w
    for (v, out) in G, w in out
        push!(before[w], v)
    end
    n_out = Dict(v => length(out) for (v, out) in G)
    dead = [v for (v, n) in n_out if n == 0]
    removed = Set(dead)
    while !isempty(dead)
        w = pop!(dead)
        for v in before[w]
            n_out[v] -= 1
            if n_out[v] == 0
                push!(removed, v)
                push!(dead, v)
            end
        end
    end
    return Arrows(v => [w for w in out if !(w in removed)]
                  for (v, out) in G if !(v in removed))
end

# A closed thief path.
struct ThiefPath
    nodes::Vector{Cell}             # where he is at times 0, 1, 2, ...
    routes::Vector{Vector{Cell}}    # routes[i]: all places he visits from time i-1 to time i
end

# Follow arrows from v (waiting whenever possible) until some node repeats.
# G must be pruned. Returns the closed part as a list of nodes, starting at time 0.
function follow_arrows(G::Arrows, v::Cell)
    path, visited = Cell[], Dict{Cell,Int}()
    while !haskey(visited, v)
        push!(path, v)
        visited[v] = length(path)
        v = first(G[v])                 # the nearest place is always listed first
    end
    cycle = path[visited[v]:end]
    start = findfirst(w -> w[3] == 0, cycle)
    cycle = circshift(cycle, 1 - start)
    return push!(cycle, cycle[1])
end

# Add the routes between the nodes
function with_routes(F, p::Int, nodes; strict = true, speed = 1)
    S = FreeSpace(F, p, strict)
    return ThiefPath(nodes, [route(S, nodes[i], nodes[i+1], speed) for i in 1:length(nodes)-1])
end

# Find a closed thief path, or return nothing if the thief is always caught.
function thief_path(F, p::Int; strict = true, speed = 1)
    G = prune(thief_graph(F, p; strict, speed))
    isempty(G) && return nothing
    v = minimum(w for w in keys(G) if w[3] == 0)
    return with_routes(F, p, follow_arrows(G, v); strict, speed)
end

# A shortest route from v to w (one time unit later): [v, ..., place of w]
function route(S::FreeSpace, v::Cell, w::Cell, speed::Int)
    places, from = reachable(S, v, speed)
    u = (w[1], w[2], v[3])
    r = [u]
    while u != v
        u = from[u]
        pushfirst!(r, u)
    end
    return r
end

place(v::Cell) = (v[1] / 2, v[2] / 2)

# Positions (x, y) of the thief at times 0, 1, 2, ...
thief_positions(path::ThiefPath) = place.(path.nodes)

# Position at any time h between 0 and the end: he walks each route at constant speed
function thief_position(path::ThiefPath, h::Real)
    i = min(floor(Int, h) + 1, length(path.routes))
    r = place.(path.routes[i])
    s = (h - (i - 1)) * (length(r) - 1)              # steps made since time i-1
    k = min(floor(Int, s), length(r) - 1)
    k == length(r) - 1 && return r[end]
    return r[k+1] .+ (s - k) .* (r[k+2] .- r[k+1])
end

# The path as a 1-cycle in F: in each time unit first the horizontal edges of the route
# (at the earlier time), then one upright edge.
# A strict path is first shifted from the centres of the squares to their corners.
# This does not change its class: the corner stays on free cubes all the time.
function path_to_cycle(path::ThiefPath)
    corner(v) = (v[1] - v[1] % 2, v[2] - v[2] % 2, v[3])
    z = Chain()
    for r in path.routes
        c = corner.(r)
        for (v, w) in zip(c[1:end-1], c[2:end])
            e = ((v[1] + w[1]) ÷ 2, (v[2] + w[2]) ÷ 2, v[3])
            add!(z, ((e, sign(w[1] - v[1] + w[2] - v[2])),), 1)
        end
        x, y, t = c[end]
        add!(z, (((x, y, t + 1), 1),), 1)
    end
    return z
end