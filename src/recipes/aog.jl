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
            :color => :color, :dodge => :orientation => (; vertical=:dodge_x, horizontal=:dodge_y)),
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
come from `compare`/`within`, and methods default to `:tamhane` unless `test` or `result` is supplied.
"""
statistical_mandatory_attributes() = AlgebraOfGraphics.dictionary([:orientation => :vertical])

const SampleRecipes = Union{SBoxPlot,SViolin,SBeeSwarm,SBarPlot,SBarSwarm,SErrorBar,SRainClouds}
Makie.types_for_plot_arguments(::Type{<:SampleRecipes}, ::Makie.ConversionTrait) = Tuple{AbstractVector,AbstractVector}
function AlgebraOfGraphics._get(recipe::Type{<:Union{SampleRecipes,CellRecipes,SBubble,BubbleGlyphs}}, overrides, attributes, key, fallback)
    key === :alpha && return get(overrides, :opacity, get(attributes, :opacity, 1.0))
    return invoke(AlgebraOfGraphics._get, Tuple{Any,Any,Any,Any,Any}, recipe, overrides, attributes, key, fallback)
end
AoGRecipeUtil.recipe_contract(::Type{<:SampleRecipes}) = _sample_contract(Makie.Poly)
AoGRecipeUtil.recipe_contract(::Type{<:Union{SBeeSwarm,SErrorBar}}) = _sample_contract(Makie.Scatter)
AlgebraOfGraphics.aesthetic_mapping(::Type{<:SampleRecipes}, ::AlgebraOfGraphics.Normal, ::AlgebraOfGraphics.Normal) = statistical_aesthetics()
AlgebraOfGraphics.mandatory_attributes(::Type{<:SampleRecipes}) = statistical_mandatory_attributes()
AlgebraOfGraphics.mergeable(recipe::Type{<:SampleRecipes}, primary) = recipe_mergeable(recipe)
AlgebraOfGraphics.legend_elements(::Type{<:Union{SBoxPlot,SViolin,SBarPlot,SBarSwarm,SRainClouds}}, attributes, scales::AlgebraOfGraphics.MixedArguments) = AlgebraOfGraphics.legend_elements(Makie.Poly, attributes, scales)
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
