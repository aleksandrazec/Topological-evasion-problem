# The cubical complex X × [0, p] with the ends glued together (X × {p} = X × {0}).
#
# A cell is a triple (x, y, z) with 0 ≤ x ≤ 2a, 0 ≤ y ≤ 2b, 0 ≤ z ≤ 2p-1:
#   even coordinate 2k   -> the point k in that direction
#   odd coordinate 2k+1  -> the interval [k, k+1] in that direction
# z even: the cell lies in slice z/2.   z odd: the cell connects two slices.
const Cell = NTuple{3,Int}

# Dimension of a cell = number of intervals (odd coordinates)
celldim(c::Cell) = count(isodd, c)

# The cube Q(i,j) × [t, t+1]
cube(i, j, t) = (2i + 1, 2j + 1, 2t + 1)

# All cells of X × [0, p], sorted by dimension:
# K[1] = vertices, K[2] = edges, K[3] = squares, K[4] = cubes
function build_complex(room::Room)
    p = period(room)
    K = [Cell[] for _ in 0:3]
    for z in 0:2p-1, y in 0:2room.b, x in 0:2room.a
        c = (x, y, z)
        push!(K[celldim(c)+1], c)
    end
    return K
end

# Boundary of a cell: a list of pairs (face, sign).
# Each interval contributes its end (+) and its start (-);
# the signs alternate from one interval direction to the next.
function boundary(c::Cell, p::Int)
    faces = Tuple{Cell,Int}[]
    sign = 1
    for k in 1:3
        if isodd(c[k])
            for (step, s) in ((1, sign), (-1, -sign))
                f = Base.setindex(c, c[k] + step, k)
                f = (f[1], f[2], mod(f[3], 2p))      # glue slice p to slice 0
                push!(faces, (f, s))
            end
            sign = -sign
        end
    end
    return faces
end

# Euler characteristic of a complex stored by dimension
euler(K) = sum((-1)^(d - 1) * length(K[d]) for d in eachindex(K))
