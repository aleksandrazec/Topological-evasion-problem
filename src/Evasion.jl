module Evasion
export Sensor, Room, period, position, covered, slices, show_slice, figure2,
       Cell, celldim, cube, build_complex, boundary, euler,
       split_cubes, closure, free_and_covered, blocked_corridor, single_sensor,
       Chain, boundary_matrix, first_homology, betti1, homology_class, tau,
       thief_graph, prune, thief_path, thief_positions, path_to_cycle
import Base: position
include("room.jl")
include("slices.jl")
include("complex.jl")
include("free_covered.jl")
include("homology.jl")
include("graph.jl")
include("examples.jl")
end
