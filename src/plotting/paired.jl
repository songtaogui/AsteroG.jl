function _paired_segments(context, ids, enabled, positions)
    enabled isa Bool || throw(ArgumentError("connect_pairs must be Bool."))
    enabled || return Point2f[]
    ids === nothing && throw(ArgumentError("connect_pairs requires explicit subject IDs, including when reusing a result."))
    families = context.stats isa ConditionalResult ? context.stats.families : [context.stats]
    all(family -> family.plan.paired, families) || throw(ArgumentError("Pair connections require paired inference, not independent pairwise comparisons."))
    length(ids) == length(positions) == length(context.observation_keys) || throw(ArgumentError("Pair identities and displayed points must align."))
    lookup = Dict{Any,Int}()
    for (index, key) in enumerate(zip(context.observation_keys, ids))
        haskey(lookup, key) && throw(ArgumentError("Duplicate subject identity within a plotted group."))
        lookup[key] = index
    end
    segments = Point2f[]
    for family in families, (first_group, second_group) in family.plan.pairs
        first_key, second_key = family.groups[first_group], family.groups[second_group]
        for (index, key) in enumerate(context.observation_keys)
            isequal(key, first_key) || continue
            other = get(lookup, (second_key, ids[index]), nothing)
            other === nothing || append!(segments, [Point2f(positions[index]), Point2f(positions[other])])
        end
    end
    return segments
end

function _draw_pair_connections!(plot, swarm)
    Makie.map!(plot, [plot.stat_context, plot.id, plot.sample_keep, plot.connect_pairs, swarm.beeswarm], :pair_segments) do context, ids, keep, enabled, positions
        clean_ids = ids === nothing ? nothing : _nonmissing_rows(ids, keep)
        _paired_segments(context, clean_ids, enabled, positions)
    end
    Makie.linesegments!(plot, plot.pair_segments; space=swarm.output_space,
        color=plot.pair_color, linewidth=plot.pair_linewidth, visible=plot.visible,
        inspectable=false, depth_shift=0.01)
    return plot
end
