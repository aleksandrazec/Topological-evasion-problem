# All planar slices X × {t} for t = 0, 1, ..., p-1.
# slices(room)[t+1] is the table of covered squares at time t (true = covered, false = free).
# Slice p is the same as slice 0, so it is not stored.
slices(room::Room) = [covered(room, t) for t in 0:period(room)-1]

# Print one slice the way it looks in the figures: x to the right, y down.
function show_slice(M)
    for j in axes(M, 2)
        println(join((M[i, j] ? "#" : "." for i in axes(M, 1)), " "))
    end
end
