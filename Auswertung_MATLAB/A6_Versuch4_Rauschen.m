%% A6_Versuch4_Rauschen - eigenstaendige Auswertung von Versuch 4
%  (verrauschtes Signal / Stossfolge, T162024, fs = 51200 Hz, T = 31 s)
% (a) Zeitsignale, gleitender Effektivwert (1 s), Amplitudenverteilung, Kennwerte
% (b) Sx, Sxx und Gxx aller drei Kanaele (df = 1 Hz, Hanning, 2/3 Ueberlappung)
% (c) Bandeffektivwerte aus Gxx und Energiebilanz (Parseval)

clear; close all;
addpath(fullfile(fileparts(mfilename('fullpath')), 'lib'));
P = init_pfade();
fprintf('A6: Versuch 4 (verrauschtes Signal)\n');

M  = lade_messung('V4_Rauschen', P);
fs = M.fs;
ik = [M.iF M.iE M.iB];                       % Reihenfolge Kraft, Einleitung, Mitte
X  = M.x(:, ik);
Y  = X - mean(X, 1);                          % Gleichanteil entfernen
kanalTxt = {'Kraft F', 'a_{Einl.}', 'a_{Mitte}'};
kanalTex = {'Kraft $F$', '$a_\text{Einl.}$', '$a_\text{Mitte}$'};
einhTxt  = {'N', 'm/s^2', 'm/s^2'};
einhTex  = {'\si{\newton}', '\si{\metre\per\second\squared}', '\si{\metre\per\second\squared}'};
farben   = [P.farben3; P.farbe.grau];

%% (a) Zeitbereich: Huellkurve, gleitender Effektivwert, Amplitudenverteilung
nS   = floor(M.T);                            % ganze Sekunden
eff1 = zeros(nS, 3);
for c = 1:3
    eff1(:,c) = sqrt(mean(reshape(Y(1:nS*fs, c), fs, nS).^2, 1))';
end
fig = neue_abb(16, 13);
tl  = tiledlayout(fig, 3, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
m   = fs/200;                                 % 5 ms je Huellkurvenpunkt
nn  = floor(M.n/m);
tt  = M.t(1:m:nn*m) + m/fs/2;
zeilen = cell(1, 3);
for c = 1:3
    ax = nexttile(tl, 3*(c-1)+1, [1 2]); hold(ax, 'on');
    yy = reshape(Y(1:nn*m, c), m, nn);
    mn = min(yy, [], 1)'; mx = max(yy, [], 1)';
    h1 = fill(ax, [tt; flipud(tt)], [mn; flipud(mx)], farben(c,:), ...
              'EdgeColor', 'none', 'FaceAlpha', 0.55);
    h2 = stairs(ax, [0:nS]', 3*[eff1(:,c); eff1(end,c)], 'k', 'LineWidth', 1);
    xlim(ax, [0 M.T]);
    ylabel(ax, sprintf('%s in %s', kanalTxt{c}, einhTxt{c}));
    if c == 1
        legend(ax, [h1 h2], {'Zeitsignal', '3\times gleitender Effektivwert (1 s)'}, ...
               'Location', 'north', 'Orientation', 'horizontal');
    end
    if c == 3, xlabel(ax, 'Zeit in s'); end

    % Amplitudenverteilung, normiert auf den Effektivwert
    ax2 = nexttile(tl, 3*c);
    eff = sqrt(mean(Y(:,c).^2));
    kanten = linspace(-12, 12, 121);
    mitte  = (kanten(1:end-1) + kanten(2:end))/2;
    h = histcounts(Y(:,c)/eff, kanten, 'Normalization', 'pdf');
    semilogy(ax2, mitte, h, 'Color', farben(c,:)); hold(ax2, 'on');
    semilogy(ax2, mitte, exp(-mitte.^2/2)/sqrt(2*pi), '--', 'Color', P.farbe.grau);
    ylim(ax2, [1e-6 2]); xlim(ax2, [-12 12]); ylabel(ax2, 'Dichte');
    if c == 1
        title(ax2, 'Amplitudenverteilung');
        legend(ax2, {'gemessen', 'Gauß'}, 'Location', 'south', 'FontSize', 7);
    end
    if c == 3, xlabel(ax2, 'x / x_{eff}'); end

    % Kennwerte
    spitze = max(abs(Y(:,c)));
    kurt   = mean(Y(:,c).^4)/eff^4;
    zeilen{c} = sprintf('%s & %s & %s & %s & %s & %s & %s & %s\\ldots%s \\\\', ...
        kanalTex{c}, einhTex{c}, num(mean(X(:,c)),3), num(eff,3), num(spitze,3), ...
        num(spitze/eff,3), num(kurt,3), num(min(eff1(:,c)),2), num(max(eff1(:,c)),2));
end
speichere_abb(fig, 'V4_zeit_statistik', P, 'image');
schreibe_tabelle('tab_V4_statistik', zeilen, P);

%% (b) Sx, Sxx, Gxx aller Kanaele (df = 1 Hz, Hanning, 2/3 Ueberlappung)
R = cell(1, 3);
for c = 1:3
    R{c} = spektrum(Y(:,c), fs, 1, 'hanning');
end
fprintf('  Bloecke bei df = 1 Hz, 2/3 Ueberlappung: %d\n', R{1}.nBloecke);
fig = neue_abb(16, 16);
tl  = tiledlayout(fig, 3, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
groessen = {'Sx', 'Sxx', 'Gxx'};
ylab = {'S_x in N', 'S_{xx} in N^2', 'G_{xx} in N^2/Hz'; ...
        'S_x in m/s^2', 'S_{xx} in (m/s^2)^2', 'G_{xx} in (m/s^2)^2/Hz'};
for g = 1:3
    for s = 1:2
        ax = nexttile(tl, 2*(g-1)+s); hold(ax, 'on');
        set(ax, 'XScale', 'log', 'YScale', 'log');
        if s == 1, kan = 1; else, kan = [2 3]; end
        for c = kan
            plot(ax, R{c}.f(2:end), R{c}.(groessen{g})(2:end), 'Color', farben(c,:), 'LineWidth', 0.6);
        end
        xlim(ax, [10 fs/2]); ylabel(ax, ylab{s,g});
        if g == 1
            if s == 1, title(ax, 'Kraft'); else
                title(ax, 'Beschleunigungen');
                legend(ax, kanalTxt(2:3), 'Location', 'southwest');
            end
        end
        if g == 3, xlabel(ax, 'Frequenz in Hz'); end
    end
end
speichere_abb(fig, 'V4_sx_sxx_gxx', P, 'image');

%% (c) Bandeffektivwerte aus Gxx und Energiebilanz
baender = [1 200; 200 500; 500 1000; 1000 2000; 2000 5000; 5000 25600];
zeilen = {};
for i = 1:size(baender, 1)
    z = sprintf('%s\\ldots%s', num(baender(i,1),4), num(baender(i,2),5));
    for c = 1:3
        f = R{c}.f; G = R{c}.Gxx;
        if baender(i,2) < fs/2, b = f >= baender(i,1) & f < baender(i,2);
        else,                   b = f >= baender(i,1); end
        eb  = sqrt(sum(G(b))*R{c}.df);
        ges = sum(G(2:end))*R{c}.df;
        z = [z sprintf(' & %s & %s', num(eb,3), num(100*eb^2/ges,2))]; %#ok<AGROW>
    end
    zeilen{end+1} = [z ' \\']; %#ok<SAGROW>
end
zeilen{end+1} = '\midrule';
z1 = 'Summe $\sqrt{\sum \Gxx\,\Delta f}$';
z2 = 'Zeitsignal $\tilde x$';
for c = 1:3
    eff = sqrt(mean(Y(:,c).^2));
    eg  = sqrt(sum(R{c}.Gxx(2:end))*R{c}.df);
    z1  = [z1 sprintf(' & %s & %s', num(eg,3), num(100,3))]; %#ok<AGROW>
    z2  = [z2 sprintf(' & %s & (%s\\,\\%%)', num(eff,3), num(100*(eg/eff-1),2))]; %#ok<AGROW>
    fprintf('  Kanal %d: eff %.4f, aus Gxx %.4f (%+.1f %%)\n', c, eff, eg, 100*(eg/eff-1));
end
zeilen{end+1} = [z1 ' \\'];
zeilen{end+1} = [z2 ' \\'];
schreibe_tabelle('tab_V4_baender', zeilen, P);
