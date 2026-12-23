function makeReadmeFigure(outFile)
%MAKEREADMEFIGURE The README picture: one panel per status, read as a path.
%   Across from the response to the curve, then down to the doses that fit.
%   Doses that fit = every dose whose curve value is within Z SE of the response.
%   The curve settles above 2, so that 'ok' stays unique if the dose range is
%   extended. Saves images/readmeStatuses.png unless outFile is given.
%
%   Seed: rng(1), for the simulated draws behind the curve.
arguments
    outFile (1,1) string = fullfile(fileparts(mfilename("fullpath")), "readmeStatuses.png")
end
here = fileparts(mfilename("fullpath"));
addpath(fullfile(here, "..", "toolbox"));
rng(1);
maxWidth = 0.5;
dose = linspace(0, 10, 41);
draws = 2.6*(1-exp(-dose)) + 2*exp(-(dose-4).^2/3) + 0.3*randn(50, 41);
[y, se] = curveFromReplicates(draws);
responses = [2 3.5 4.5 6];
Z = 1.96;
r = invertCurve(dose, y, responses, SE=se, Z=Z, MaxWidth=maxWidth);
assert(isequal(r.status, ["ok" "multiple" "imprecise" "outside"]), strjoin(r.status));

% The curve and its band on a fine grid, to shade the doses that fit.
fineDose = linspace(0, 10, 10001);
fineY = interp1(dose, y, fineDose);
fineBand = Z*interp1(dose, se, fineDose);
statuses = ["ok" "multiple" "imprecise" "outside"];
subtitles = ["one dose, with an interval" "two separate doses fit" "one stretch, but too wide" "no dose reaches it"];
ink = [.15 .15 .15];
mute = [.42 .42 .42];
blue = [.165 .47 .84];
orange = [.92 .41 .20];

f = figure('Visible', 'off', 'Color', 'w', 'Units', 'pixels', 'Position', [0 0 1150 860], 'Theme', 'light');
t = tiledlayout(f, 2, 2, 'TileSpacing', 'loose', 'Padding', 'loose');
for k = 1:4
    ax = nexttile(t);
    hold(ax, 'on');
    response = responses(k);

    % Stretches of dose whose band contains the response.
    fits = abs(fineY - response) <= fineBand;
    % edges is one longer than fineDose, so find (not a logical index) picks the positions.
    edges = diff([false fits false]);
    starts = fineDose(find(edges == 1)); %#ok<FNDSB>
    ends = fineDose(find(edges == -1) - 1);
    if statuses(k) == "outside"
        starts = [];
        ends = [];
    end
    for j = 1:numel(starts)
        fill(ax, [starts(j) ends(j) ends(j) starts(j)], [0 0 response response], orange, 'FaceAlpha', .30, ...
            'EdgeColor', 'none');
    end
    fill(ax, [dose fliplr(dose)], [y+Z*se fliplr(y-Z*se)], blue, 'FaceAlpha', .25, 'EdgeColor', 'none');
    plot(ax, dose, y, 'Color', blue, 'LineWidth', 2.5)

    % The path across from the response, ending at the last stretch (or the edge, with an arrow).
    pathEnd = 10;
    if ~isempty(starts)
        pathEnd = (starts(end)+ends(end))/2;
    end
    plot(ax, [0 pathEnd], [response response], '-', 'Color', ink, 'LineWidth', 1.6);
    if isempty(starts)
        plot(ax, pathEnd, response, '>', 'MarkerSize', 7, 'MarkerFaceColor', ink, 'MarkerEdgeColor', ink);
    end
    for j = 1:numel(starts)
        middle = (starts(j)+ends(j))/2;
        if statuses(k) ~= "imprecise"
            plot(ax, [middle middle], [response .12], '-', 'Color', orange, 'LineWidth', 2.2);
            plot(ax, middle, .12, 'v', 'MarkerSize', 10, 'MarkerFaceColor', orange, 'MarkerEdgeColor', orange)
        end
        plot(ax, [starts(j) ends(j)], [0 0], '-', 'Color', orange, 'LineWidth', 6)
    end
    plot(ax, 0, response, 'o', 'MarkerSize', 9, 'MarkerFaceColor', ink, 'MarkerEdgeColor', 'w', 'Clipping', 'off')

    % Labels.
    labelX = [6.2 2.85 .2 .2];
    if statuses(k) == "ok"
        plot(ax, [pathEnd 8.6], [response response], ':', 'Color', mute, 'LineWidth', 1.2);
    end
    alignment = ["bottom" "top" "bottom" "bottom"];
    offset = [.08 -.08 .08 .08];
    text(ax, labelX(k), response+offset(k), sprintf('response %g', response), 'Color', ink, 'FontSize', 13, ...
        'VerticalAlignment', alignment(k))
    switch statuses(k)
        case "ok"
            text(ax, ends+.25, .75, sprintf('dose %.2f\n(%.2f to %.2f)', r.x(k), r.lo(k), r.hi(k)), ...
                'Color', ink, 'FontSize', 13)
        case "multiple"
            text(ax, ends(1)+.25, .55, sprintf('%.1f to %.1f', starts(1), ends(1)), 'Color', ink, 'FontSize', 13);
            text(ax, ends(2)+.25, .55, sprintf('or %.1f to %.1f', starts(2), ends(2)), 'Color', ink, 'FontSize', 13)
        case "imprecise"
            text(ax, ends+.25, .75, sprintf('anywhere from\n%.1f to %.1f', starts, ends), 'Color', ink, 'FontSize', 13)
        otherwise
            text(ax, 5, 5.2, 'the line never meets the curve', 'Color', ink, 'FontSize', 13, ...
                'HorizontalAlignment', 'center')
    end
    xlim(ax, [0 10]);
    ylim(ax, [0 7]);
    yticks(ax, 0:2:6);
    ax.FontSize = 12;
    ax.Box = 'off';
    ax.TickDir = 'out';
    ax.XColor = mute;
    ax.YColor = mute;
    title(ax, "\bf"+statuses(k)+"\rm:  "+subtitles(k), 'FontSize', 15, 'Color', ink, 'FontWeight', 'normal');
    xlabel(ax, 'dose');
    ylabel(ax, 'response');
end
exportgraphics(f, outFile, 'Resolution', 140, 'Padding', 20)
close(f)
end
