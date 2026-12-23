using AsteroG
using CairoMakie
using DataFrames
using PalmerPenguins
using SwarmMakie
using CSV
using Random
using Test
import AlgebraOfGraphics as AoG

function penguin_gallery(output=joinpath(@__DIR__, "output"))
    Random.seed!(2026)
    mkpath(output)
    raw = DataFrame(PalmerPenguins.load())
    penguins = dropmissing(select(raw, :species, :sex, :body_mass_g, :bill_length_mm, :flipper_length_mm))
    penguins.species = string.(penguins.species)
    penguins.sex = string.(penguins.sex)
    species = sort(unique(penguins.species))
    sexes = sort(unique(penguins.sex))
    palette = Dict(zip(species, [:steelblue, :darkorange, :seagreen]))
    colors = [palette[key] for key in penguins.species]
    positions = [findfirst(isequal(key), species) for key in penguins.species]
    test = :tukey
    figures = Dict{String,Any}()
    plots = Dict{String,Any}()
    tables = Dict{String,DataFrame}()
    cell_results = Dict{String,Any}()

    @testset "PalmerPenguins statistical gallery" begin
        @test length(species) == 3
        @test length(sexes) == 2
        @test nrow(penguins) > 300
        figures["01_distributions"] = Figure(size=(1500, 1050))
        recipes = (
            ("boxplot", sboxplot!, "Boxplot / Tukey brackets", :bracket),
            ("violin", sviolin!, "Violin / Tukey CLD", :cld),
            ("beeswarm", sbeeswarm!, "Beeswarm / individual observations", :cld),
            ("rainclouds", srainclouds!, "Rainclouds / distribution and observations", :cld),
            ("barswarm", sbarswarm!, "Bar + swarm + SEM", :cld),
            ("errorbar", serrorbar!, "Mean and SEM / Tukey brackets", :bracket),
        )
        for (index, (name, constructor, title, marks)) in enumerate(recipes)
            axis = Axis(figures["01_distributions"][cld(index, 3), mod1(index, 3)];
                title, xticks=(1:3, species), ylabel="Body mass (g)", xlabel="Species")
            plot = constructor(axis, positions, penguins.body_mass_g; test, color=colors, marks)
            plots[name] = plot
            result = statistical_results(plot; format=:raw)
            @test result isa PairwiseResult
            @test length(result.backend.comparisons) == 3
            table = statistical_results(plot; format=:table)
            table.group1 = [species[Int(key)] for key in table.group1]
            table.group2 = [species[Int(key)] for key in table.group2]
            tables[name] = table
            CSV.write(joinpath(output, "$name.csv"), table)
        end

        figures["02_conditional_aog"] = AoG.draw(
            AoG.data(penguins) *
            AoG.mapping(:species, :body_mass_g, color=:sex, dodge=:sex) *
            AoG.visual(SBoxPlot; test, compare=:dodge, within=:groups, marks=:bracket,
                bracket=(style=:curly, fontsize=16));
            axis=(; title="Sex comparison within each species", ylabel="Body mass (g)"),
            figure=(; size=(1050, 650)))

        figures["03_faceted_aog"] = AoG.draw(
            AoG.data(penguins) *
            AoG.mapping(:species, :bill_length_mm, color=:species, col=:sex) *
            AoG.visual(SViolin; test=:dunn_bonferroni, marks=:cld);
            axis=(; ylabel="Bill length (mm)", title="Species comparisons within sex"),
            figure=(; size=(1200, 600)))
        @test length(figures["03_faceted_aog"].grid) == 2

        figure, axis, plot = sboxplot(penguins.species, penguins.body_mass_g;
            test, orientation=:horizontal, color=colors,
            axis=(; xscale=log10, xlabel="Body mass (g), log scale", title="Horizontal boxplot / log axis",
                yticks=(1:3, unique(penguins.species))), figure=(; size=(950, 600)))
        figures["04_horizontal_log"] = figure
        before = statistical_results(plot; format=:raw)
        plot.mark_color = :firebrick
        @test statistical_results(plot; format=:raw) === before
        plots["horizontal"] = plot

        counts = [count((penguins.species .== group) .& (penguins.sex .== sex)) for group in species, sex in sexes]
        cell_result = compute_cell_stats(counts; rows=species, columns=sexes, test=:asr_bonferroni)
        cld_result = compute_cell_stats(counts; rows=species, columns=sexes, cld=true)
        cell_results["cellwise"] = cell_result
        cell_results["cld"] = cld_result
        figures["05_cells"] = Figure(size=(1500, 520))
        axis = Axis(figures["05_cells"][1, 1], title="Species ? sex: cell-wise test",
            xticks=(1:3, species), yticks=(1:2, sexes))
        plots["heatmap"] = sheatmap!(axis, species, sexes, counts; result=cell_result, show_ns=true, mark_color=:white)
        axis = Axis(figures["05_cells"][1, 2], title="Sex proportions: component-wise CLD",
            xticks=(1:3, species), ylabel="Proportion")
        plots["proportion"] = sproportion!(axis, species, sexes, counts; result=cld_result)
        axis = Axis(figures["05_cells"][1, 3], title="Species to sex: count flows")
        plots["sankey"] = ssankey!(axis, species, sexes, counts; result=cell_result, show_ns=true)
        hidedecorations!(axis)
        hidespines!(axis)
        CSV.write(joinpath(output, "cell_counts.csv"), DataFrame(cell_columns(cell_table(
            repeat(species; outer=2), repeat(sexes; inner=3), vec(counts)))) )
        for (name, figure) in figures
            for extension in ("png", "svg")
                path = joinpath(output, "$name.$extension")
                save(path, figure)
                @test filesize(path) > 0
            end
        end
        @info "Gallery written" output observations=nrow(penguins) excluded=nrow(raw)-nrow(penguins)
    end
    return (; penguins, figures, plots, tables, cell_results)
end

gallery = penguin_gallery()
@test length(gallery.figures) == 5
