# Which squares are covered at least once during the period?
# ever_covered(room)[i+1, j+1] is true if some sensor sees the square Q(i,j) at some time.
ever_covered(room::Room) = reduce(.|, slices(room))

# The blind zones: squares that are never covered, grouped into connected zones
# (squares belong together if they share an edge). Each zone is a list of squares (i, j).
function blind_zones(room::Room)
    U = ever_covered(room)
    seen = copy(U)                       # covered squares don't have to be visited
    zones = Vector{Tuple{Int,Int}}[]
    for start in CartesianIndices(U)
        seen[start] && continue
        seen[start] = true
        zone = [Tuple(start) .- 1]
        for (i, j) in zone               # the list grows while we go through it
            for (di, dj) in ((1, 0), (-1, 0), (0, 1), (0, -1))
                k, l = i + di, j + dj
                if 0 <= k < room.a && 0 <= l < room.b && !seen[k+1, l+1]
                    seen[k+1, l+1] = true
                    push!(zone, (k, l))
                end
            end
        end
        push!(zones, zone)
    end
    return zones
end

# The 2-dimensional complex made of the given squares (i, j) with their edges and vertices.
# It is stored like the other complexes, inside slice 0 (third coordinate 0).
function planar_complex(squares)
    cells = Set{Cell}()
    for (i, j) in squares, dx in -1:1, dy in -1:1
        push!(cells, (2i + 1 + dx, 2j + 1 + dy, 0))
    end
    K = [Cell[] for _ in 0:3]
    for c in cells
        push!(K[celldim(c)+1], c)
    end
    return sort!.(K)
end

# The framed complex Û: all squares that are ever covered, plus a ring of squares
# around the room. The room is shifted by (1, 1) to make space for the ring.
function framed_complex(room::Room)
    U = ever_covered(room)
    covered_squares = [(i, j) for i in 1:room.a, j in 1:room.b if U[i, j]]
    ring = [(i, j) for i in 0:room.a+1, j in 0:room.b+1
            if i in (0, room.a + 1) || j in (0, room.b + 1)]
    return planar_complex([covered_squares; ring])
end

# Alexander duality: b₁(Û) = number of blind zones
count_blind_zones(room::Room) = betti1(first_homology(framed_complex(room), 1))

# Every point of the room is covered at some time  <=>  b₁(Û) = 0
fully_covered(room::Room) = count_blind_zones(room) == 0