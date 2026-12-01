% The README picture: the README example, drawn. Run from images/ with ../toolbox on the path.
addpath('../toolbox'); rng(1)
dose = linspace(0, 10, 41); draws = 3*dose.*exp(-dose/4) + 0.3*randn(50, 41);
[y, se] = curveFromReplicates(draws); r = invertCurve(dose, y, [2 3 6], SE=se);
ink = [.15 .15 .15]; mute = [.42 .42 .42]; blue = [.16 .47 .84];
f = figure('Visible','off','Color','w','Units','pixels','Position',[0 0 900 520],'Theme','light'); ax = axes(f); hold(ax,'on')
plot(ax, dose, draws.', 'Color', [.86 .86 .86], 'LineWidth', .5)
fill(ax, [dose fliplr(dose)], [y+2.77*se fliplr(y-2.77*se)], blue, 'FaceAlpha', .22, 'EdgeColor', 'none')
plot(ax, dose, y, 'Color', blue, 'LineWidth', 2.5)
plot(ax, [0 10], [2 2], '--', 'Color', ink); plot(ax, [0 10], [3 3], '--', 'Color', ink); plot(ax, [0 10], [6 6], '--', 'Color', ink)
plot(ax, [r.x(1) r.x(1)], [0 2], ':', 'Color', ink, 'LineWidth', 1.2); plot(ax, r.x(1), 2, 'o', 'MarkerSize', 10, 'MarkerFaceColor', ink, 'MarkerEdgeColor', 'w', 'LineWidth', 1.5)
d = y - 3; i = find(d(1:end-1).*d(2:end) < 0); xc = dose(i) + .25*d(i)./(d(i) - d(i+1)); plot(ax, xc, 3*ones(size(xc)), 'o', 'MarkerSize', 10, 'MarkerFaceColor', 'w', 'MarkerEdgeColor', ink, 'LineWidth', 1.8)
text(ax, 10.2, 2, sprintf('response 2: one answer\n(dose %.2f)', r.x(1)), 'Color', ink, 'FontSize', 13)
text(ax, 10.2, 3, sprintf('response 3: more than one\nanswer, so it says "multiple"'), 'Color', ink, 'FontSize', 13)
text(ax, 10.2, 6, sprintf('response 6: the curve never\ngets there, "outside"'), 'Color', ink, 'FontSize', 13)
xlim(ax, [0 10]); ylim(ax, [0 7]); xlabel(ax, 'dose'); ylabel(ax, 'response'); title(ax, 'Which dose gave this response?', 'FontSize', 17, 'FontWeight', 'bold', 'Color', ink)
ax.FontSize = 13; ax.Box = 'off'; ax.XColor = mute; ax.YColor = mute; ax.TickDir = 'out'; ax.Position = [.08 .13 .60 .76]; grid(ax,'off')
assert(isequal(r.status, ["ok" "multiple" "outside"])); exportgraphics(f, 'readmeExample.png', 'Resolution', 160, 'Padding', 20)
