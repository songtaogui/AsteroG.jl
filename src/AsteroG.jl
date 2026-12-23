# src/AsteroG.jl

"""
    AsteroG

Statistical Makie/AoG recipes, drawing components and multi-panel templates.
Statistical recipes add inference and annotations on top of AoGRecipeUtil.
"""
module AsteroG

# --- 1. External Dependencies ---
using AlgebraOfGraphics
using AlgebraOfGraphics: Layer, mapping, visual, data
using DataFrames
import CategoricalArrays
using Statistics
using StatsAPI
using HypothesisTests
using HypothesisTestsExtra
using GeometryBasics
using Makie
using Makie: Text, Lines

using AoGRecipeUtil
include("theme.jl")
include("cell_table.jl")
include("components/split_tile.jl")
include("compositions/layers.jl")
include("templates/criteria.jl")

# --- 2. Internal File Includes ---
# Define core data structures and enums
include("types.jl")
# Helper functions for formatting and column handling
include("utils.jl")
# Statistical engine wrappers and dispatchers
include("inference/dispatch.jl")
# Coordinate calculation and geometric mapping
include("geometry.jl")
# AOG integration and operator overloading (*)
include("integration.jl")
# Industry-standard configuration presets
include("presets.jl")
include("statistics.jl")
include("statistical_results.jl")
include("cell_statistics.jl")
include("conditional_statistics.jl")
include("recipes/context.jl")
include("missing.jl")
include("recipes/marks.jl")
include("recipes/protocol.jl")
include("recipes/sboxplot.jl")
include("recipes/sviolin.jl")
include("recipes/summaries.jl")
include("recipes/swarm.jl")
include("recipes/cell_colors.jl")
include("recipes/cells.jl")
include("recipes/sbubble.jl")
include("recipes/aog.jl")
include("compositions/cell_annotations.jl")
include("compositions/statbubble.jl")
include("components/rank_links.jl")
include("templates/rankshift.jl")
include("plot_docstrings.jl")

# --- 3. Public API Exports ---
# Statistical result protocol
export StatisticalResults, statistical_results, StatisticalRecipeSpec, statistical_spec
export AbstractStatResult, PairwiseResult, ConditionalResult
export compute_stats
export CellResult, CellCLDResult, compute_cell_stats
# Statistical recipe protocol
export statistical_attributes, statistical_recipe_attributes, prepare_statistics!, draw_statmarks!
export sample_body_attributes, sample_body_options
export SampleContext, sample_context, GroupAnchors, sample_anchors, MarkGeometry, layout_statmarks
# Concrete statistical recipes
export SBoxPlot, sboxplot, sboxplot!
export SViolin, sviolin, sviolin!
export SBeeSwarm, sbeeswarm, sbeeswarm!
export SBarSwarm, sbarswarm, sbarswarm!
export SRainClouds, srainclouds, srainclouds!
export SErrorBar, serrorbar, serrorbar!
export SHeatmap, sheatmap, sheatmap!, SProportion, sproportion, sproportion!, SSankey, ssankey, ssankey!
export SBubble, sbubble, sbubble!, statbubble, count_bubbles
export SBarPlot, sbarplot, sbarplot!
export RankLinks, ranklinks, ranklinks!, RankShiftData, prepare_rankshift, srankshift, srankshift!
# Cell and composition utilities
export CellTable, cell_table, cell_columns, CellAnchors, cell_labels
export CellContext, cell_context, cell_attributes, prepare_cells!, draw_cellmarks!
export contingency_layers, contingency, cell_annotations
export SplitTile, splittile, splittile!
export splitcells
# Templates and advanced inference
export PanelResult, prepare_criteria, criteria_panel
export statistical_aesthetics, statistical_mandatory_attributes
export sample_body_attributes, sample_body_options
export TestInfo, list_tests, test_info, register_test!, unregister_test!, update_test!
export get_posthoc_tests, get_test_categories, has_test, validate_testinfo, validate_registry!
export dispatch_test, get_stats, test_onesample, test_twosample
export test_multisample_overall, test_multisample_pairwise
export test_contingency_overall, test_contingency_row, test_contingency_cell
# Low-level statistical marks and diagnostics
export StatResult, GeometryData, SigMarkSpec, SigDisplayType, Bracket, CLD, AnnotationOnly, Cell
export Presets, p_to_stars, format_pvalue
export theme_asterog
export mapclean

end # module AsteroG
