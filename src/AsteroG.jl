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
import StatsModels
import Distributions
import Tables
import LinearAlgebra
using HypothesisTests
using HypothesisTestsExtra
using GeometryBasics
using Makie
using Makie: Text, Lines
import SwarmMakie

using AoGRecipeUtil
include("plotting/theme.jl")
include("data/cells.jl")
include("components/split_tile.jl")
include("compositions/layers.jl")
include("templates/criteria.jl")

# --- 2. Internal File Includes ---
include("plotting/formatting.jl")
include("analysis/core.jl")
include("analysis/results.jl")
include("analysis/cells.jl")
include("analysis/conditional.jl")
include("analysis/partition.jl")
include("analysis/regression.jl")
include("analysis/effects.jl")
include("plotting/panel_text.jl")
include("plotting/reporting.jl")
include("analysis/correlation.jl")
include("plotting/context.jl")
include("data/missing.jl")
include("plotting/marks.jl")
include("plotting/protocol.jl")
include("plotting/paired.jl")
include("recipes/univariate.jl")
include("recipes/distributions.jl")
include("recipes/sboxplot.jl")
include("recipes/sviolin.jl")
include("recipes/summaries.jl")
include("recipes/swarm.jl")
include("recipes/ridge.jl")
include("recipes/cell_colors.jl")
include("recipes/cells.jl")
include("recipes/sbubble.jl")
include("recipes/regression.jl")
include("recipes/scatter.jl")
include("integration/aog/contracts.jl")
include("integration/aog/mapping.jl")
include("integration/aog/sigmark.jl")
include("integration/aog/regmark.jl")
include("integration/aog/regression.jl")
include("integration/aog/correlation.jl")
include("compositions/cell_annotations.jl")
include("compositions/statbubble.jl")
include("components/rank_links.jl")
include("templates/rankshift.jl")
include("templates/diagnostics.jl")
include("templates/marginals.jl")
include("recipes/docstrings.jl")

# --- 3. Public API Exports ---
# Statistical result protocol
export StatisticalResults, statistical_results, StatisticalRecipeSpec, statistical_spec
export statistical_table
export statistical_report
export CorrelationResult, compute_correlation, SScatter, sscatter, sscatter!, sscatterstats
export AbstractStatResult, AnalysisResult, AnalysisPlan, ConditionalResult, AnalysisCollection
export TestAdapter, TestInfo
export compute_stats
export SigMark, StatisticalLayer, sigmark, analysis
export RegressionResult, compute_regression, predict_regression, regression_test, compare_models
export regression_effects, regression_contrast, regression_diagnostics
export RegMark, RegressionLayer, regmark
export SRegression, sregression, sregression!, SCoefficient, scoefficient, scoefficient!
export CellResult, CellCLDResult, compute_cell_stats
# Statistical recipe protocol
export statistical_attributes, statistical_recipe_attributes, prepare_statistics!, draw_statmarks!
export sample_body_attributes, sample_body_options
export SampleContext, sample_context, GroupAnchors, sample_anchors, MarkGeometry, layout_statmarks
# Concrete statistical recipes
export SBoxPlot, sboxplot, sboxplot!
export SDensity, sdensity, sdensity!, SHistogram, shistogram, shistogram!
export SECDF, secdf, secdf!, SQQ, sqq, sqq!, regdiagnostics
export SViolin, sviolin, sviolin!
export SBeeSwarm, sbeeswarm, sbeeswarm!
export SBarSwarm, sbarswarm, sbarswarm!
export SRainClouds, srainclouds, srainclouds!
export SRidge, sridge, sridge!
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
export list_tests, test_info, register_test!, unregister_test!
# Low-level statistical marks and diagnostics
export p_to_stars, format_pvalue
export theme_asterog
export mapclean

end # module AsteroG
