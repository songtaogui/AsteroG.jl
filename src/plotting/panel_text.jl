Makie.@recipe_internal PanelText (position,) begin
    text = ""
    space = :relative
    align = (:left, :top)
    fontsize = 16
    color = :black
    visible = true
    inspectable = false
end

Makie.convert_arguments(::Type{<:PanelText}, position) = (Point2d(position),)
Makie.data_limits(::PanelText) = Makie.Rect3d()
Makie.boundingbox(::PanelText, ::Symbol=:data) = Makie.Rect3d()

function Makie.plot!(plot::PanelText)
    Makie.text!(plot, plot.position; text=plot.text, space=plot.space,
        align=plot.align, fontsize=plot.fontsize, color=plot.color,
        visible=plot.visible, inspectable=plot.inspectable)
    return plot
end

function _panel_text!(plot, position; kwargs...)
    annotation = paneltext!(plot, position; kwargs...)
    return only(annotation.plots)
end
