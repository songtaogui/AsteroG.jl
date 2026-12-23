"""Select readable black/white text, RGB inverse, or an explicit color over a fill."""
function _contrast_color(fill, mode, background)
    mode in (:auto, :inverse) || return Makie.to_color(mode)
    foreground = Makie.to_color(fill)
    backdrop = Makie.to_color(background)
    opacity = Makie.Colors.alpha(foreground)
    channels = map((Makie.Colors.red, Makie.Colors.green, Makie.Colors.blue)) do channel
        opacity * channel(foreground) + (1 - opacity) * channel(backdrop)
    end
    mode == :inverse && return Makie.RGBAf((1 .- channels)..., 1)
    linear(channel) = channel <= 0.04045 ? channel / 12.92 : ((channel + 0.055) / 1.055)^2.4
    luminance = sum(linear.(channels) .* (0.2126, 0.7152, 0.0722))
    return Makie.to_color((luminance + 0.05) / 0.05 >= 1.05 / (luminance + 0.05) ? :black : :white)
end

function _cell_text_colors(fills, mode, background, count)
    if mode isa AbstractVector
        length(mode) == count || throw(ArgumentError("Supply one mark_color per visible cell anchor."))
        return Makie.to_color.(mode)
    end
    colors = fills isa AbstractArray ? vec(fills) : fill(fills, count)
    length(colors) == count || throw(ArgumentError("Cell fill colors must align with cell anchors."))
    return [_contrast_color(color, mode, background) for color in colors]
end

function _polygon_cellcolors!(plot, source)
    Makie.map!(plot, [source, :colormap, :colorrange, :opacity], :cell_fill_colors) do values, colormap, colorrange, alpha
        colors = if values isa AbstractArray{<:Real}
            limits = colorrange === Makie.automatic ? extrema(values) : colorrange
            lower, upper = Float64.(limits)
            lower == upper && (lower -= 0.5; upper += 0.5)
            Makie.numbers_to_colors(values, Makie.to_colormap(colormap), identity,
                Makie.Vec2f(lower, upper), Makie.automatic, Makie.automatic, Makie.RGBAf(0, 0, 0, 0), true)
        else
            Makie.to_color(values)
        end
        Makie.add_alpha.(colors, alpha)
    end
end
