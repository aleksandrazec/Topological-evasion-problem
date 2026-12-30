module Evasion
export Sensor, Room, period, position, covered, slices, show_slice, figure2,
       Cell, celldim, cube, build_complex, boundary, euler,
       split_cubes, closure, free_and_covered, blocked_corridor, single_sensor, fast_thief_room,
       Chain, boundary_matrix, first_homology, betti1, homology_class, tau,
       thief_graph, prune, thief_path, thief_positions, thief_position, path_to_cycle,
       ever_covered, blind_zones, planar_complex, framed_complex, count_blind_zones, fully_covered,
       all_rails, rail_covers, sensors_meet, random_room, random_covered_room,
       room_with, rails_with, is_stationary, touches_wall, evasion_paths, possible_places, encode_room, write_rooms, write_sizes
import Base: position
include("room.jl")
include("slices.jl")
include("complex.jl")
include("free_covered.jl")
include("homology.jl")
include("graph.jl")
include("coverage.jl")
include("generator.jl")
include("paths.jl")
include("export.jl")
include("examples.jl")
end