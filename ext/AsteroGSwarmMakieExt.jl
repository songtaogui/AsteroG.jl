module AsteroGSwarmMakieExt
using AsteroG
import SwarmMakie
import Makie

function AsteroG.draw_swarm_body!(plot::Union{AsteroG.SBeeSwarm,AsteroG.SBarSwarm})
    Makie.map!(plot, [:orientation], :swarm_direction) do orientation
        orientation == :vertical ? :y : :x
    end
    SwarmMakie.beeswarm!(plot, plot.sample_positions, plot.sample_values;
        direction=plot.swarm_direction, color=plot isa AsteroG.SBarSwarm ? plot.clean_swarm_color : plot.clean_color, markersize=plot.clean_markersize,
        algorithm=plot.algorithm, side=plot.side, width=plot.sample_width, gap=0, visible=plot.visible)
    return plot
end
end
