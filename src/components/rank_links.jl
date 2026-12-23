"""
    ranklinks(left_slots, right_slots; kwargs...)

Connect corresponding IDs between two ranked lists without performing inference.

# Arguments
`left_slots` and `right_slots` are nonempty equally sized vectors. Each contains
unique finite positive display positions, in the same ID order on both sides.

# Keyword Arguments
- `change=nothing`: One actual rank difference per ID. Positive means improvement (smaller rank). Defaults to left minus right display slots; supply average-rank changes when ties are present.
- `color=automatic`: Classify by change, or supply a fixed color / one color per ID.
- `increase_color=:seagreen`, `decrease_color=:indianred`, `unchanged_color=:gray55`: Classification colors.
- `linewidth=1.5`, `alpha=0.8`: Native line width and opacity. This nonstatistical component uses native visual alpha.
- `visible=true`: Link visibility.
The body uses `Makie.linesegments`; only the listed style controls are exposed.
Endpoints lie at x=0 and x=1. Use a reversed rank y axis if rank one belongs on top.

# Returns
Makie's figure/axis/plot result. `ranklinks!(axis, ...)` adds to an existing axis;
`srankshift` combines this component with statistical distribution panels.

# Example
```julia
using AsteroG, CairoMakie
figure, axis, plot = ranklinks([1, 2, 3], [3, 1, 2]; axis=(yreversed=true,))
```
"""
Makie.@recipe RankLinks (left_slots, right_slots) begin
    change = nothing
    color = Makie.automatic
    increase_color = :seagreen
    decrease_color = :indianred
    unchanged_color = :gray55
    linewidth = 1.5
    alpha = 0.8
    visible = true
end

Makie.convert_arguments(::Type{<:RankLinks}, left::AbstractVector, right::AbstractVector) = (left, right)

function Makie.plot!(plot::RankLinks)
    Makie.map!(plot, [:left_slots, :right_slots, :change, :color, :increase_color, :decrease_color, :unchanged_color],
        [:link_points, :link_colors]) do left, right, change, color, increase, decrease, unchanged
        length(left) == length(right) && !isempty(left) || throw(ArgumentError("Rank links need equally sized nonempty slot vectors."))
        all(values -> all(value -> value isa Real && isfinite(value) && value > 0, values) && length(unique(values)) == length(values), (left, right)) ||
            throw(ArgumentError("Each rank-link endpoint needs a finite positive, unique display slot."))
        differences = change === nothing ? left .- right : change
        length(differences) == length(left) && all(isfinite, differences) || throw(ArgumentError("change needs one finite value per ID."))
        colors = color === Makie.automatic ? [value > 0 ? increase : value < 0 ? decrease : unchanged for value in differences] :
            color isa AbstractVector ? color : fill(color, length(left))
        length(colors) == length(left) || throw(ArgumentError("Supply one link color per ID."))
        points = reduce(vcat, [[Point2f(0, start), Point2f(1, stop)] for (start, stop) in zip(left, right)])
        (points, repeat(colors; inner=2))
    end
    Makie.linesegments!(plot, plot.link_points; color=plot.link_colors, linewidth=plot.linewidth, alpha=plot.alpha, visible=plot.visible)
    return plot
end
