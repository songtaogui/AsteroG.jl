AlgebraOfGraphics.aesthetic_mapping(::Type{<:SRegression}, ::AlgebraOfGraphics.Normal, ::AlgebraOfGraphics.Normal) =
    AlgebraOfGraphics.dictionary([1 => AlgebraOfGraphics.AesX, 2 => AlgebraOfGraphics.AesY,
        :color => AlgebraOfGraphics.AesColor, :regression_row => AlgebraOfGraphics.AesGroup])
AlgebraOfGraphics.legend_elements(::Type{<:SRegression}, attributes, scales::AlgebraOfGraphics.MixedArguments) =
    AlgebraOfGraphics.legend_elements(Makie.Lines, attributes, scales)

function AlgebraOfGraphics.to_entry(recipe::Type{<:SRegression}, layer::AlgebraOfGraphics.ProcessedLayer,
        categorical::AlgebraOfGraphics.Dictionary, continuous::AlgebraOfGraphics.Dictionary)
    entry = invoke(AlgebraOfGraphics.to_entry,
        Tuple{Any,AlgebraOfGraphics.ProcessedLayer,AlgebraOfGraphics.Dictionary,AlgebraOfGraphics.Dictionary},
        recipe, layer, categorical, continuous)
    named = copy(entry.named)
    models = get(named, :regression_models, get(named, :result, nothing))
    key = _entry_partition(layer, categorical, continuous)
    result = models isa AnalysisCollection ? models[key] : models
    result isa RegressionResult || throw(ArgumentError("Use regmark or supply result for SRegression."))
    predictor = get(named, :regression_predictor, get(named, :predictor, nothing))
    color_column = get(named, :regression_color_column, nothing)
    at = get(named, :at, (;))
    panel_columns = get(named, :regression_panel_columns, (;))
    for (role, column) in pairs(panel_columns)
        value = key[role]
        haskey(at, column) && !isequal(at[column], value) && throw(ArgumentError("at conflicts with the mapped panel."))
        at = merge(at, NamedTuple{(column,)}((value,)))
    end
    if color_column !== nothing
        haskey(layer.primary, :color) || throw(ArgumentError("Regression curves require categorical color groups, not continuous color values."))
        value = layer.primary[:color]
        value = value isa AbstractVector ? only(unique(value)) : value
        value = AlgebraOfGraphics.unwrap(value)
        haskey(at, color_column) && !isequal(at[color_column], value) && throw(ArgumentError("at conflicts with the mapped color group."))
        at = merge(at, NamedTuple{(color_column,)}((value,)))
    end
    positional = entry.positional
    if haskey(named, :regression_row)
        keep = in.(named[:regression_row], Ref(Set(result.rows)))
        any(keep) || throw(ArgumentError("No retained model observations remain in this plotted group."))
        positional = map(column -> column[keep], positional)
        delete!(named, :regression_row)
    end
    annotated = get(named, :regression_annotated, nothing)
    if annotated !== nothing
        AlgebraOfGraphics.set!(named, :show_annotation, get(named, :show_annotation, true) && !(key in annotated))
        push!(annotated, key)
    end
    for role in (:regression_models, :regression_predictor, :regression_color_column,
            :regression_panel_columns, :regression_annotated)
        haskey(named, role) && delete!(named, role)
    end
    AlgebraOfGraphics.set!(named, :result, result)
    AlgebraOfGraphics.set!(named, :predictor, predictor)
    AlgebraOfGraphics.set!(named, :at, at)
    return AlgebraOfGraphics.Entry(recipe, positional, named)
end
