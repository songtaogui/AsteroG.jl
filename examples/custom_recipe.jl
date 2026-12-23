module StatisticalRecipeExample

using AsteroG
using Statistics
import AsteroG: Makie
import AlgebraOfGraphics as AoG

"""
    smeansd(groups, values; spread=1, kwargs...)

Example external statistical recipe. Draw means plus/minus `spread` sample
standard deviations; these are descriptive ranges, not confidence intervals.
Tests always use the original observations, never the displayed means.
"""
Makie.@recipe SMeanSD (category, response) begin
    statistical_attributes()...
    color = :steelblue
    spread = 1.0
end

Makie.convert_arguments(::Type{<:SMeanSD}, groups::AbstractVector, values::AbstractVector) = (groups, values)

function Makie.plot!(plot::SMeanSD)
    prepare_statistics!(plot; groups=:category, values=:response)
    Makie.map!(plot, [:stat_context, :stat_anchors, :spread], [:body_centers, :body_means, :body_errors, :body_anchors]) do context, base_anchors, spread
        isfinite(spread) && spread >= 0 || throw(ArgumentError("spread must be finite and nonnegative."))
        centers = base_anchors.centers
        samples = [context.y[isequal.(context.observation_keys, Ref(key))] for key in context.labels]
        means, errors = mean.(samples), spread .* std.(samples)
        limits = (minimum(means .- errors), maximum(means .+ errors))
        anchors = GroupAnchors(context.labels, centers, means .+ errors; value_limits=limits)
        (centers, means, errors, anchors)
    end
    Makie.map!(plot, [:body_centers, :body_means, :orientation], [:body_x, :body_y, :body_direction]) do centers, means, orientation
        orientation == :vertical ? (centers, means, :y) : (means, centers, :x)
    end
    Makie.errorbars!(plot, plot.body_x, plot.body_y, plot.body_errors;
        direction=plot.body_direction, color=plot.color, visible=plot.visible)
    Makie.scatter!(plot, plot.body_x, plot.body_y; color=plot.color, visible=plot.visible)
    draw_statmarks!(plot; anchors=:body_anchors)
    return plot
end

AoG.aesthetic_mapping(::Type{SMeanSD}, ::AoG.Normal, ::AoG.Normal) = statistical_aesthetics()
AoG.mandatory_attributes(::Type{<:SMeanSD}) = statistical_mandatory_attributes()
AoG.mergeable(::Type{<:SMeanSD}, primary) = true

export SMeanSD, smeansd, smeansd!

end
