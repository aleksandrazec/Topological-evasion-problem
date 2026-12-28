# A sensor on a rail: endpoint A, unit direction u, length L, starting phase θ0
struct Sensor
    A::Tuple{Int,Int}
    u::Tuple{Int,Int}
    L::Int
    θ0::Int
end

# s = distance from A, d = +1 (moving away from A) or -1 (moving back)
Sensor(A, u, L; s, d) = Sensor(A, u, L, mod(d == 1 ? s : 2L - s, max(2L, 1)))

struct Room
    a::Int
    b::Int
    sensors::Vector{Sensor}
end

period(room::Room) = 2 * lcm([max(S.L, 1) for S in room.sensors])

function position(S::Sensor, t::Int)
    θ = mod(S.θ0 + t, max(2S.L, 1)) 
    s = min(θ, 2S.L - θ)
    return S.A .+ s .* S.u
end

# covered[i+1, j+1] is true if the square Q(i,j) is covered at time t
function covered(room::Room, t::Int)
    M = falses(room.a, room.b)
    for S in room.sensors
        x, y = position(S, t)
        M[max(x, 1):min(x + 1, room.a), max(y, 1):min(y + 1, room.b)] .= true      # squares x-1,x and y-1,y (Julia counts from 1)
    end
    return M
end
