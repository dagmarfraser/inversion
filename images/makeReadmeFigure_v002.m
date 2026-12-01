% The README picture: one panel per status, all on the README example curve. Run from images/.
% The bars under each curve are the set the toolbox finds: every dose whose curve value is within Z SE of the response.
addpath('../toolbox'); rng(1); W = 1;
dose = linspace(0, 10, 41); draws = 3*dose.*exp(-dose/4) + 0.3*randn(50, 41); [y, se] = curveFromReplicates(draws);
y0 = [2 3 4.4 6]; r = invertCurve(dose, y, y0, SE=se, MaxWidth=W);
assert(isequal(r.status, ["ok" "multiple" "imprecise" "outside"]), strjoin(r.status));
xf = linspace(0, 10, 4001); yf = interp1(dose, y, xf); bf = 2.77*interp1(dose, se, xf);
head = ["ok" "multiple" "imprecise" "outside"];
sub = ["One answer, with an interval" "Several doses fit" "One stretch, but too wide to be useful" "The curve never reaches it"];
ink = [.15 .15 .15]; mute = [.42 .42 .42]; blue = [.16 .47 .84];
f = figure('Visible','off','Color','w','Units','pixels','Position',[0 0 1100 800],'Theme','light'); t = tiledlayout(f, 2, 2, 'TileSpacing','loose','Padding','loose');
for k = 1:4
    ax = nexttile(t); hold(ax,'on');
    fill(ax, [dose fliplr(dose)], [y+2.77*se fliplr(y-2.77*se)], blue, 'FaceAlpha', .25, 'EdgeColor', 'none')
    plot(ax, dose, y, 'Color', blue, 'LineWidth', 2.5); plot(ax, [0 10], y0(k)*[1 1], '--', 'Color', ink, 'LineWidth', 1.2)
    in = abs(yf - y0(k)) <= bf; e = diff([false in false]); a = find(e==1); b = find(e==-1)-1;
    if head(k) ~= "outside"
        for j = 1:numel(a), plot(ax, xf([a(j) b(j)]), [-.35 -.35], '-', 'Color', ink, 'LineWidth', 9); end
    end
    if head(k) == "ok", plot(ax, r.x(k)*[1 1], [-.35 y0(k)], ':', 'Color', ink, 'LineWidth', 1.4); plot(ax, r.x(k), y0(k), 'o', 'MarkerSize', 9, 'MarkerFaceColor', ink, 'MarkerEdgeColor', 'w', 'LineWidth', 1.5); end
    lx = [5.6 5.2 9.9 9.9]; text(ax, lx(k), y0(k)+.1, sprintf('response %g', y0(k)), 'Color', mute, 'FontSize', 12, 'HorizontalAlignment','right','VerticalAlignment','bottom')
    xlim(ax,[0 10]); ylim(ax,[-.7 7.2]); yticks(ax,0:2:6); ax.FontSize = 12; ax.Box='off'; ax.TickDir='out'; ax.XColor=mute; ax.YColor=mute;
    title(ax, ["\bf"+head(k) "\rm"+sub(k)], 'FontSize', 15, 'Color', ink, 'FontWeight','normal');
    if k > 2, xlabel(ax,'dose'); end, if mod(k,2) == 1, ylabel(ax,'response'); end
end
for k = 1:4, fprintf('%s: y0 %.2f x %.3f lo %.3f hi %.3f nCross %d\n', head(k), y0(k), r.x(k), r.lo(k), r.hi(k), r.nCrossings(k)); end
exportgraphics(f, 'readmeStatuses.png', 'Resolution', 140, 'Padding', 20)
