# Split the cubes of X × [0, p] into free and covered ones.
# A cube Q × [t, t+1] is free if Q is free in both slice t and slice t+1.
function split_cubes(room::Room)
    X = slices(room)
    p = length(X)
    free, cov = Cell[], Cell[]
    for t in 0:p-1
        now, next = X[t+1], X[mod(t + 1, p)+1]      # slice p is slice 0
        for j in 0:room.b-1, i in 0:room.a-1
            seen = now[i+1, j+1] || next[i+1, j+1]
            push!(seen ? cov : free, cube(i, j, t))
        end
    end
    return free, cov
end

# The complex made of the given cubes and all their faces, edges and vertices,
# sorted by dimension like build_complex: K[1] = vertices, ..., K[4] = cubes
function closure(cubes, p::Int)
    cells = Set{Cell}()
    for (x, y, z) in cubes, dx in -1:1, dy in -1:1, dz in -1:1
        push!(cells, (x + dx, y + dy, mod(z + dz, 2p)))
    end
    K = [Cell[] for _ in 0:3]
    for c in cells
        push!(K[celldim(c)+1], c)
    end
    return sort!.(K)
end

# The free complex F and the covered complex C
function free_and_covered(room::Room)
    p = period(room)
    free, cov = split_cubes(room)
    return closure(free, p), closure(cov, p)
end