% The README picture (v004: a curve that settles above 2, so that 'ok' stays unique if the dose range is extended): one panel per status, read as a path. Across from the response to the curve, then down to the
% doses that fit. Run from images/. Doses that fit = every dose whose curve value is within Z SE of the response.
addpath('../toolbox'); rng(1); W = 0.5;
dose = linspace(0, 10, 41); draws = 2.6*(1-exp(-dose)) + 2*exp(-(dose-4).^2/3) + 0.3*randn(50, 41); [y, se] = curveFromReplicates(draws);
y0 = [2 3.5 4.5 6]; r = invertCurve(dose, y, y0, SE=se, MaxWidth=W);
assert(isequal(r.status, ["ok" "multiple" "imprecise" "outside"]), strjoin(r.status));
xf = linspace(0, 10, 10001); yf = interp1(dose, y, xf); bf = 2.77*interp1(dose, se, xf);
head = ["ok" "multiple" "imprecise" "outside"];
sub = ["one dose, with an interval" "two separate doses fit" "one stretch, but too wide" "no dose reaches it"];
ink = [.15 .15 .15]; mute = [.42 .42 .42]; blue = [.165 .47 .84]; org = [.92 .41 .20];
f = figure('Visible','off','Color','w','Units','pixels','Position',[0 0 1150 860],'Theme','light'); t = tiledlayout(f, 2, 2, 'TileSpacing','loose','Padding','loose');
for k = 1:4
    ax = nexttile(t); hold(ax,'on'); v = y0(k);
    in = abs(yf - v) <= bf; e = diff([false in false]); a = xf(find(e==1)); b = xf(find(e==-1)-1);
    if head(k) == "outside", a = []; b = []; end
    for j = 1:numel(a), fill(ax, [a(j) b(j) b(j) a(j)], [0 0 v v], org, 'FaceAlpha', .30, 'EdgeColor', 'none'); end
    fill(ax, [dose fliplr(dose)], [y+2.77*se fliplr(y-2.77*se)], blue, 'FaceAlpha', .25, 'EdgeColor', 'none'); plot(ax, dose, y, 'Color', blue, 'LineWidth', 2.5)
    last = 10; if ~isempty(a), last = (a(end)+b(end))/2; end
    plot(ax, [0 last], [v v], '-', 'Color', ink, 'LineWidth', 1.6);
    if isempty(a), plot(ax, last, v, '>', 'MarkerSize', 7, 'MarkerFaceColor', ink, 'MarkerEdgeColor', ink); end
    for j = 1:numel(a)
        m = (a(j)+b(j))/2; if head(k) ~= "imprecise", plot(ax, [m m], [v .12], '-', 'Color', org, 'LineWidth', 2.2); plot(ax, m, .12, 'v', 'MarkerSize', 10, 'MarkerFaceColor', org, 'MarkerEdgeColor', org), end
        plot(ax, [a(j) b(j)], [0 0], '-', 'Color', org, 'LineWidth', 6)
    end
    plot(ax, 0, v, 'o', 'MarkerSize', 9, 'MarkerFaceColor', ink, 'MarkerEdgeColor', 'w', 'Clipping','off')
    lx = [6.2 2.85 .2 .2]; if head(k) == "ok", plot(ax, [last 8.6], [v v], ':', 'Color', mute, 'LineWidth', 1.2); end
    va = ["bottom" "top" "bottom" "bottom"]; dy = [.08 -.08 .08 .08]; text(ax, lx(k), v+dy(k), sprintf('response %g', v), 'Color', ink, 'FontSize', 13, 'VerticalAlignment', va(k))
    switch head(k)
        case "ok",        text(ax, b+.25, .75, sprintf('dose %.2f\n(%.2f to %.2f)', r.x(k), r.lo(k), r.hi(k)), 'Color', ink, 'FontSize', 13)
        case "multiple",  text(ax, b(1)+.25, .55, sprintf('%.1f to %.1f', a(1), b(1)), 'Color', ink, 'FontSize', 13); text(ax, b(2)+.25, .55, sprintf('or %.1f to %.1f', a(2), b(2)), 'Color', ink, 'FontSize', 13)
        case "imprecise", text(ax, b+.25, .75, sprintf('anywhere from\n%.1f to %.1f', a, b), 'Color', ink, 'FontSize', 13)
        otherwise,        text(ax, 5, 5.2, 'the line never meets the curve', 'Color', ink, 'FontSize', 13, 'HorizontalAlignment','center')
    end
    xlim(ax,[0 10]); ylim(ax,[0 7]); yticks(ax,0:2:6); ax.FontSize = 12; ax.Box='off'; ax.TickDir='out'; ax.XColor=mute; ax.YColor=mute;
    title(ax, "\bf"+head(k)+"\rm:  "+sub(k), 'FontSize', 15, 'Color', ink, 'FontWeight','normal');
    xlabel(ax,'dose'); ylabel(ax,'response');
end
exportgraphics(f, 'readmeStatuses.png', 'Resolution', 140, 'Padding', 20)
