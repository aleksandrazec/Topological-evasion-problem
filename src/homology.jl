# H₁(F; ℤ) = ker ∂₁ / im ∂₂, with explicit generators.
#
# A 1-chain is a dictionary: edge => integer coefficient (zeros are not stored).
const Chain = Dict{Cell,Int}

# z += m * w
function add!(z::Chain, w, m::Int)
    for (c, k) in w
        new = get(z, c, 0) + m * k
        new == 0 ? delete!(z, c) : (z[c] = new)
    end
    return z
end

# The matrix of ∂ₖ: rows = (k-1)-cells, columns = k-cells
function boundary_matrix(K, k::Int, p::Int)
    row = Dict(c => i for (i, c) in enumerate(K[k]))
    D = zeros(Int, length(K[k]), length(K[k+1]))
    for (j, c) in enumerate(K[k+1]), (f, s) in boundary(c, p)
        D[row[f], j] += s
    end
    return D
end

struct H1
    p::Int
    components::Int                 # number of connected components
    generators::Vector{Chain}       # one 1-cycle per generator
    free_edges::Vector{Cell}        # the non-tree edge that belongs to each generator
    tree::Set{Cell}                 # edges of the spanning forest
    relation::Dict{Cell,Chain}      # relation[e]: e written in terms of other edges
    order::Dict{Cell,Int}           # order in which the relations were found
end

# Start and end vertex of an edge
function endpoints(e::Cell, p::Int)
    (b, _), (a, _) = boundary(e, p)
    return a, b
end

# Spanning forest of the graph (vertices, edges), by breadth-first search.
# parent[v] = (u, e, s): the tree reaches v from u along edge e, in direction s = ±1
function spanning_forest(K, p::Int)
    nbrs = Dict(v => Tuple{Cell,Cell,Int}[] for v in K[1])
    for e in K[2]
        a, b = endpoints(e, p)
        push!(nbrs[a], (b, e, 1))
        push!(nbrs[b], (a, e, -1))
    end
    parent = Dict{Cell,Tuple{Cell,Cell,Int}}()
    seen = Set{Cell}()
    components = 0
    for root in K[1]
        root in seen && continue
        components += 1
        push!(seen, root)
        queue = [root]
        while !isempty(queue)
            u = popfirst!(queue)
            for (v, e, s) in nbrs[u]
                v in seen && continue
                push!(seen, v)
                parent[v] = (u, e, s)
                push!(queue, v)
            end
        end
    end
    return parent, components
end

# The path in the tree from the root to v, as a chain
function tree_path(parent, v::Cell)
    z = Chain()
    while haskey(parent, v)
        u, e, s = parent[v]
        z[e] = s
        v = u
    end
    return z
end

# Replace edges by their relations until only generator edges are left
function reduce_chain!(z::Chain, relation, order)
    while true
        first = nothing
        for e in keys(z)
            if haskey(order, e) && (first === nothing || order[e] < order[first])
                first = e
            end
        end
        first === nothing && return z
        m = z[first]
        delete!(z, first)
        add!(z, relation[first], m)
    end
end

function first_homology(K, p::Int)
    # 1. ker ∂₁: each edge outside the spanning forest closes exactly one loop,
    #    and these loops form a basis of ker ∂₁
    parent, components = spanning_forest(K, p)
    tree = Set(e for (u, e, s) in values(parent))

    # 2. im ∂₂: the boundary of each square is a relation between these loops.
    #    Use it to write one loop in terms of the others.
    relation = Dict{Cell,Chain}()
    order = Dict{Cell,Int}()
    for q in K[3]
        z = Chain()
        for (e, s) in boundary(q, p)
            e in tree || add!(z, ((e, s),), 1)
        end
        reduce_chain!(z, relation, order)
        isempty(z) && continue                 # nothing new
        units = [e for (e, k) in z if abs(k) == 1]
        isempty(units) && error("a relation has no coefficient ±1: Smith normal form is needed")
        e = minimum(units)
        k = z[e]
        delete!(z, e)
        relation[e] = Chain(f => -k * m for (f, m) in z)
        order[e] = length(order) + 1
    end

    # 3. The loops that were not eliminated generate H₁ freely
    free_edges = [e for e in K[2] if !(e in tree) && !haskey(relation, e)]
    generators = map(free_edges) do e
        a, b = endpoints(e, p)
        z = Chain(e => 1)
        add!(z, tree_path(parent, a), 1)
        add!(z, tree_path(parent, b), -1)
    end
    return H1(p, components, generators, free_edges, tree, relation, order)
end

# Rank of H₁
betti1(H::H1) = length(H.generators)

# ∂₁ of a 1-chain; it is empty exactly when z is a cycle
function boundary_of_chain(z::Chain, p::Int)
    d = Chain()
    for (e, k) in z
        add!(d, boundary(e, p), k)
    end
    return d
end

# Class of a cycle z in H₁: its coefficients n₁, ..., nₘ in the basis of generators
function homology_class(H::H1, z::Chain)
    isempty(boundary_of_chain(z, H.p)) || error("z is not a cycle")
    w = Chain(e => k for (e, k) in z if !(e in H.tree))
    reduce_chain!(w, H.relation, H.order)
    return [get(w, e, 0) for e in H.free_edges]
end

# τ(z): how many periods the cycle z advances in time.
# Count the crossings from slice 0 to slice 1 (upright edges with third coordinate 1).
tau(z::Chain) = sum(k for (e, k) in z if e[3] == 1; init = 0)