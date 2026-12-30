using Random

# All rails (A, u, L) of length 1 to Lmax that stay at least 1 unit from the walls
function all_rails(a::Int, b::Int, Lmax::Int)
    horizontal = [((x, y), (1, 0), L) for L in 1:Lmax for x in 1:a-1-L for y in 1:b-1]
    vertical = [((x, y), (0, 1), L) for L in 1:Lmax for x in 1:a-1 for y in 1:b-1-L]
    return [horizontal; vertical]
end

# Does a sensor on this rail cover the square Q(i,j) at some time?
# The rail widened by 1 consists of the squares A-1, ..., A+L*u in each direction.
function rail_covers(rail, (i, j))
    (x, y), u, L = rail
    return x - 1 <= i <= x + L * u[1] && y - 1 <= j <= y + L * u[2]
end

# A sensor on one of the given rails, with a random starting point and direction
function random_sensor(rng, rails)
    A, u, L = rand(rng, rails)
    return Sensor(A, u, L; s = rand(rng, 0:L), d = rand(rng, (-1, 1)))
end

# Are two sensors ever at the same point? They can also meet halfway between two
# integer times, when they swap places on the same line.
function sensors_meet(S1::Sensor, S2::Sensor)
    T = 2 * lcm(max(S1.L, 1), max(S2.L, 1))
    for t in 0:T-1
        now1, now2 = position(S1, t), position(S2, t)
        now1 == now2 && return true
        now1 == position(S2, t + 1) && now2 == position(S1, t + 1) && return true
    end
    return false
end

# Try to add a sensor on one of the rails that never meets the others.
function add_sensor!(rng, sensors, rails; tries = 200)
    isempty(rails) && return false
    for _ in 1:tries
        S = random_sensor(rng, rails)
        if !any(sensors_meet(S, T) for T in sensors)
            push!(sensors, S)
            return true
        end
    end
    return false
end

# A random room. `size` and `n` are ranges: side lengths and number of sensors.
function random_room(rng; size = 4:8, n = 2:7, Lmax = 5, restarts = 1000)
    for _ in 1:restarts
        a, b = rand(rng, size), rand(rng, size)
        rails = all_rails(a, b, Lmax)
        sensors = Sensor[]
        if all(add_sensor!(rng, sensors, rails) for _ in 1:rand(rng, n))
            return Room(a, b, sensors)
        end
    end
    error("could not place the sensors: use fewer sensors or a larger room")
end

# A random room in which every square is covered at some time.
# Sensors are added through uncovered squares until none are left;
# `extra` more sensors can be added anywhere.
function random_covered_room(rng; size = 4:8, Lmax = 5, extra = 0, restarts = 1000)
    for _ in 1:restarts
        a, b = rand(rng, size), rand(rng, size)
        rails = all_rails(a, b, Lmax)
        sensors = Sensor[]
        missing_squares = [(i, j) for i in 0:a-1 for j in 0:b-1]
        ok = true
        while ok && !isempty(missing_squares)
            q = rand(rng, missing_squares)
            ok = add_sensor!(rng, sensors, [r for r in rails if rail_covers(r, q)])
            if ok
                S = sensors[end]
                filter!(s -> !rail_covers((S.A, S.u, S.L), s), missing_squares)
            end
        end
        ok = ok && all(add_sensor!(rng, sensors, rails) for _ in 1:extra)
        ok && return Room(a, b, sensors)
    end
    error("could not place the sensors: use a larger room or fewer extra sensors")
end