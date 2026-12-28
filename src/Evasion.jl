module Evasion
export Sensor, Room, period, position, covered, slices, show_slice, figure2
import Base: position
include("room.jl")
include("slices.jl")
include("examples.jl")
end