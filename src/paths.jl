# All essentially different thief paths.
#
# There are usually very many closed thief paths, but most differ only by small detours.
# We call two paths different if their classes in H₁(F; ℤ) are different, and keep
# the path with the fewest steps from each class.

# A number for every edge, such that two cycles in the same class get the same sum.
# (Random numbers on the generators, extended with the relations. Different classes get
# different sums, except with negligible probability.)
function class_weights(H::H1)
    weight = Dict{Cell,UInt64}(e => 0 for e in H.tree)
    rng = Xoshiro(1)
    for e in H.free_edges
        weight[e] = rand(rng, UInt64)
    end
    for e in sort!(collect(keys(H.relation)); by = e -> -H.order[e])     # last relation first
        weight[e] = sum((k % UInt64) * weight[f] for (f, k) in H.relation[e]; init = UInt64(0))
    end
    return weight
end

struct Step                  # one arrow of the graph
    to::Int                  # number of the square
    steps::Int
    weight::UInt64
end
struct State                 # a class of ways to get from the start to some square
    steps::Int
    weight::UInt64
    from::Int                # the square before, and the position in its list of states
    index::Int
end

# Up to `most` different closed paths that take one period, those with the fewest steps first.
# If fewer than `most` are returned, these are all the classes that contain such a path.
function evasion_paths(F, p::Int, a::Int, b::Int, H::H1; speed = 1, most = 8)
    G = prune(thief_graph(F, p; speed))
    isempty(G) && return ThiefPath[]
    S = FreeSpace(F, p, true)
    weight = class_weights(H)
    number(v) = (v[1] - 1) ÷ 2 + a * ((v[2] - 1) ÷ 2) + 1
    square(k, t) = (2 * ((k - 1) % a) + 1, 2 * ((k - 1) ÷ a) + 1, 2 * mod(t, p))
    distance(k, l) = abs((k - 1) % a - (l - 1) % a) + abs((k - 1) ÷ a - (l - 1) ÷ a)

    # all arrows with their number of steps and class weight
    arrows = [[Step[] for _ in 1:a*b] for _ in 1:p]
    for (v, out) in G
        places, from = reachable(S, v, speed)
        info = Dict(v => (0, UInt64(0)))
        for w in places[2:end]
            u = from[w]
            n, x = info[u]
            e = ((u[1] + w[1]) ÷ 2 - 1, (u[2] + w[2]) ÷ 2 - 1, v[3])      # shifted to the corner
            info[w] = (n + 1, w[1] + w[2] > u[1] + u[2] ? x + weight[e] : x - weight[e])
        end
        survivors = Set(out)
        for w in places
            one_later(w, p) in survivors || continue
            n, x = info[w]
            up = weight[(w[1] - 1, w[2] - 1, w[3] + 1)]
            push!(arrows[v[3]÷2+1][number(v)], Step(number(w), n, x + up))
        end
    end

    found = Dict{UInt64,Tuple{Int,Vector{Int}}}()      # class => fewest steps, squares visited
    limit = typemax(Int)                               # paths with this many steps don't help
    for start in 1:a*b
        isempty(arrows[1][start]) && continue
        layers = [[State[] for _ in 1:a*b] for _ in 0:p]
        push!(layers[1][start], State(0, 0, 0, 0))
        for t in 1:p
            now, next = layers[t], layers[t+1]
            for v in 1:a*b, (i, s) in enumerate(now[v]), arrow in arrows[t][v]
                steps = s.steps + arrow.steps
                steps + distance(arrow.to, start) >= limit && continue
                new = State(steps, s.weight + arrow.weight, v, i)
                list = next[arrow.to]
                same = findfirst(x -> x.weight == new.weight, list)
                if same === nothing
                    push!(list, new)
                elseif steps < list[same].steps
                    list[same] = new
                end
            end
            # it is enough to keep the best `most` classes at every square: any other one
            # could be exchanged for each of these, which gives `most` better paths
            for list in next
                if length(list) > most
                    sort!(list; by = x -> x.steps)
                    resize!(list, most)
                end
            end
        end
        for s in layers[p+1][start]
            haskey(found, s.weight) && found[s.weight][1] <= s.steps && continue
            squares, state = [start], s
            for t in p:-1:1
                pushfirst!(squares, state.from)
                state = layers[t][state.from][state.index]
            end
            found[s.weight] = (s.steps, squares)
        end
        if length(found) >= most
            best = sort!(collect(found); by = x -> (x[2][1], x[2][2]))[1:most]
            found = Dict(best)
            limit = best[end][2][1]
        end
    end
    order = sort!(collect(values(found)))
    return [with_routes(F, p, [square(k, t - 1) for (t, k) in enumerate(squares)]; speed)
            for (steps, squares) in order]
end