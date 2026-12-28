# The directed graph of legal thief moves. An arrow always goes one time unit forward.
#
# strict = false: the thief walks along grid edges.
#     Node (2x, 2y, 2t) = he stands at the grid point (x, y) at time t.
#     He may stand on the edge of a covered area without being seen.
# strict = true: the thief walks between centres of squares, through free cubes only.
#     Node (2i+1, 2j+1, 2t) = he stands in the middle of the square Q(i,j) at time t.
#     He never touches a covered area.
const Arrows = Dict{Cell,Vector{Cell}}

function thief_graph(F, p::Int; strict = false)
    edges, squares, cubes = Set(F[2]), Set(F[3]), Set(F[4])
    nodes = strict ? [q for q in F[3] if iseven(q[3])] : F[1]     # squares or points
    G = Arrows()
    for (x, y, z) in nodes
        later = mod(z + 2, 2p)
        out = Cell[]
        # wait: the cell above the node is in F
        can_wait = (x, y, z + 1) in (strict ? cubes : edges)
        can_wait && push!(out, (x, y, later))
        for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (0, -1))
            # move: the upright square above the grid edge is in F,
            # or (strict) the cubes above both squares are in F
            ok = strict ? can_wait && (x + 2dx, y + 2dy, z + 1) in cubes :
                          (x + dx, y + dy, z + 1) in squares
            ok && push!(out, (x + 2dx, y + 2dy, later))
        end
        G[(x, y, z)] = out
    end
    return G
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

# A closed thief path as a list of nodes, or nothing if the thief is always caught.
# Follow arrows (waiting whenever possible) until some node repeats.
function thief_path(F, p::Int; strict = false)
    G = prune(thief_graph(F, p; strict))
    isempty(G) && return nothing
    v = minimum(w for w in keys(G) if w[3] == 0)
    path, visited = Cell[], Dict{Cell,Int}()
    while !haskey(visited, v)
        push!(path, v)
        visited[v] = length(path)
        v = first(G[v])                 # waiting is always listed first
    end
    cycle = path[visited[v]:end]
    start = findfirst(w -> w[3] == 0, cycle)         # begin at time 0
    cycle = circshift(cycle, 1 - start)
    return push!(cycle, cycle[1])
end

# Positions (x, y) of the thief at times 0, 1, 2, ...
thief_positions(path) = [(v[1] / 2, v[2] / 2) for v in path]

# The path as a 1-cycle in F: a move is replaced by its horizontal edge
# (at the earlier time) followed by an upright edge.
# A strict path is first shifted from the centres of the squares to their corners.
# This does not change its class: the corner stays on free cubes all the time.
function path_to_cycle(path)
    corners = [(v[1] - v[1] % 2, v[2] - v[2] % 2, v[3]) for v in path]
    z = Chain()
    for (v, w) in zip(corners[1:end-1], corners[2:end])
        step = (w[1] - v[1]) ÷ 2 + (w[2] - v[2]) ÷ 2         # 0, +1 or -1
        if step != 0
            e = ((v[1] + w[1]) ÷ 2, (v[2] + w[2]) ÷ 2, v[3])
            add!(z, ((e, step),), 1)
        end
        add!(z, (((w[1], w[2], v[3] + 1), 1),), 1)
    end
    return z
end