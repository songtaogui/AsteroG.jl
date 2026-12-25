"""
    statistical_aesthetics()

Return AoG's aesthetic dictionary for two-argument sample recipes. Position one is
the category axis and position two the response axis; `orientation` selects x/y.
Color maps to the color aesthetic, and dodge follows the category-axis direction.

Use this in an `AlgebraOfGraphics.aesthetic_mapping` method for a custom statistical
body, paired with `statistical_mandatory_attributes()`. It declares visual roles;
it does not define comparison families, validate observations, or perform inference.
"""
function statistical_aesthetics()
    return recipe_aesthetics(_sample_contract(Makie.Poly))
end

function _sample_contract(legend)
    return RecipeContract(
        inputs=(InputRole(:groups; kind=:coordinate), InputRole(:values)),
        aesthetics=Dict(1 => :orientation => (; vertical=:x, horizontal=:y),
            2 => :orientation => (; vertical=:y, horizontal=:x),
            :color => :color, :id => :group, :statistical_groups => :group,
            :dodge => :orientation => (; vertical=:dodge_x, horizontal=:dodge_y)),
        defaults=(; orientation=:vertical), partition=:panel, legend=legend,
        updates=(:style, :values, :length),
        notes="Independent sample statistics are explicit. Panel merging does not define the comparison family; compare/within do.")
end

"""
    statistical_mandatory_attributes()

Return an AoG dictionary setting `orientation=:vertical`, the default required by
`statistical_aesthetics()`. Use it when defining `AlgebraOfGraphics.mandatory_attributes`
for a compatible sample recipe so its positional mappings have a defined orientation.

This is an adapter default, not a statistical configuration. Comparison roles still
come from `compare`/`within`; method selection follows `compute_stats` unless a
precomputed `result` is supplied. Map subject identity with `id=:subject` for a
paired analysis; `paired=true` remains an explicit statistical setting.
"""
statistical_mandatory_attributes() = AlgebraOfGraphics.dictionary([:orientation => :vertical])

const SampleRecipes = Union{SBoxPlot,SViolin,SBeeSwarm,SBarPlot,SBarSwarm,SErrorBar,SRainClouds,SRidge}

function AlgebraOfGraphics.to_entry(recipe::Type{<:SampleRecipes}, layer::AlgebraOfGraphics.ProcessedLayer,
        categorical::AlgebraOfGraphics.Dictionary, continuous::AlgebraOfGraphics.Dictionary)
    entry = invoke(AlgebraOfGraphics.to_entry,
        Tuple{Any,AlgebraOfGraphics.ProcessedLayer,AlgebraOfGraphics.Dictionary,AlgebraOfGraphics.Dictionary},
        recipe, layer, categorical, continuous)
    named = copy(entry.named)
    AlgebraOfGraphics.set!(named, :statistical_aog, true)
    AlgebraOfGraphics.set!(named, :statistical_groups, _statistical_keys(layer.positional[1]))
    dodge = get(layer.primary, :dodge, get(layer.named, :dodge, nothing))
    dodge === nothing || AlgebraOfGraphics.set!(named, :statistical_dodge, _statistical_keys(dodge))
    _entry_result!(named, layer, categorical, continuous)
    return AlgebraOfGraphics.Entry(recipe, entry.positional, named)
end

function AlgebraOfGraphics.to_entry(recipe::Type{<:Union{UnivariateRecipes,QuantileRecipes}}, layer::AlgebraOfGraphics.ProcessedLayer,
        categorical::AlgebraOfGraphics.Dictionary, continuous::AlgebraOfGraphics.Dictionary)
    entry = invoke(AlgebraOfGraphics.to_entry,
        Tuple{Any,AlgebraOfGraphics.ProcessedLayer,AlgebraOfGraphics.Dictionary,AlgebraOfGraphics.Dictionary},
        recipe, layer, categorical, continuous)
    named = _entry_result!(copy(entry.named), layer, categorical, continuous; univariate=true)
    return AlgebraOfGraphics.Entry(recipe, entry.positional, named)
end
statistical_spec(::Type{<:SampleRecipes}) = StatisticalRecipeSpec(supports=(:bracket, :cld, :overall))
statistical_spec(::Type{<:UnivariateRecipes}) = StatisticalRecipeSpec(result_type=AnalysisResult, supports=(:overall,))
statistical_spec(::Type{<:Union{CellRecipes,SBubble}}) = StatisticalRecipeSpec(supports=(:cell, :cld))
Makie.types_for_plot_arguments(::Type{<:SampleRecipes}, ::Makie.ConversionTrait) = Tuple{AbstractVector,AbstractVector}
AoGRecipeUtil.recipe_contract(::Type{<:SampleRecipes}) = _sample_contract(Makie.Poly)
AoGRecipeUtil.recipe_contract(::Type{<:Union{SBeeSwarm,SErrorBar}}) = _sample_contract(Makie.Scatter)
AlgebraOfGraphics.aesthetic_mapping(::Type{<:SampleRecipes}, ::AlgebraOfGraphics.Normal, ::AlgebraOfGraphics.Normal) = statistical_aesthetics()
AlgebraOfGraphics.mandatory_attributes(::Type{<:SampleRecipes}) = statistical_mandatory_attributes()
AlgebraOfGraphics.mergeable(recipe::Type{<:SampleRecipes}, primary) = recipe_mergeable(recipe)
AlgebraOfGraphics.legend_elements(::Type{<:Union{SBoxPlot,SViolin,SBarPlot,SBarSwarm,SRainClouds,SRidge}}, attributes, scales::AlgebraOfGraphics.MixedArguments) = AlgebraOfGraphics.legend_elements(Makie.Poly, attributes, scales)
AlgebraOfGraphics.mandatory_attributes(::Type{SRidge}) = AlgebraOfGraphics.dictionary([:orientation => :horizontal])
AlgebraOfGraphics.legend_elements(::Type{<:Union{SBeeSwarm,SErrorBar}}, attributes, scales::AlgebraOfGraphics.MixedArguments) = AlgebraOfGraphics.legend_elements(Makie.Scatter, attributes, scales)

AlgebraOfGraphics.aesthetic_mapping(::Type{SHeatmap}, ::AlgebraOfGraphics.Normal, ::AlgebraOfGraphics.Normal, ::AlgebraOfGraphics.Normal) =
    AlgebraOfGraphics.dictionary([1 => AlgebraOfGraphics.AesX, 2 => AlgebraOfGraphics.AesY, 3 => AlgebraOfGraphics.AesColor])
function AlgebraOfGraphics.to_entry(::Type{SHeatmap}, layer::AlgebraOfGraphics.ProcessedLayer, categorical::AlgebraOfGraphics.Dictionary, continuous::AlgebraOfGraphics.Dictionary)
    entry = AlgebraOfGraphics.to_entry(Makie.Heatmap, layer, categorical, continuous)
    return AlgebraOfGraphics.Entry(SHeatmap, entry.positional, entry.named)
end
function AlgebraOfGraphics.aesthetic_mapping(::Type{SProportion}, ::AlgebraOfGraphics.Normal, ::AlgebraOfGraphics.Normal, ::AlgebraOfGraphics.Normal)
    return AlgebraOfGraphics.Dictionary{Union{Int,Symbol},Any}(AlgebraOfGraphics.dictionary([
        1 => :orientation => AlgebraOfGraphics.dictionary([:vertical => AlgebraOfGraphics.AesX, :horizontal => AlgebraOfGraphics.AesY]),
        2 => AlgebraOfGraphics.AesGroup,
        3 => :orientation => AlgebraOfGraphics.dictionary([:vertical => AlgebraOfGraphics.AesY, :horizontal => AlgebraOfGraphics.AesX]),
        :color => AlgebraOfGraphics.AesColor,
    ]))
end
AlgebraOfGraphics.mandatory_attributes(::Type{<:SProportion}) = statistical_mandatory_attributes()
AlgebraOfGraphics.mergeable(::Type{<:CellRecipes}, primary) = true
AlgebraOfGraphics.legend_elements(::Type{SProportion}, attributes, scales::AlgebraOfGraphics.MixedArguments) = AlgebraOfGraphics.legend_elements(Makie.Poly, attributes, scales)
