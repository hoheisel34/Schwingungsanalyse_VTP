%% A6_Versuch4_Rauschen - eigenstaendige Auswertung von Versuch 4
%  (verrauschtes Signal / Stossfolge, T162024, fs = 51200 Hz, T = 31 s)
% (a) Zeitsignale, gleitender Effektivwert (1 s), Amplitudenverteilung, Kennwerte
% (b) Sx, Sxx und Gxx aller drei Kanaele (df = 1 Hz, Hanning, 2/3 Ueberlappung)
% (c) Einfluss der Mittelungsanzahl auf Gxx, effektive Mittelungsanzahl
% (d) Bandeffektivwerte aus Gxx und Energiebilanz (Parseval)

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

%% (c) Mittelungsanzahl und Streuung von Gxx (Beschleunigung Einleitung)
% Bloecke ohne Ueberlappung ab Messbeginn, df = 1 Hz. Streuung von Gxx relativ
% zu einem geglaetteten Verlauf (gleitender Mittelwert ueber 41 Linien) im
% Band 2...5 kHz. Effektive Mittelungsanzahl n_eff = (sum p)^2/sum p^2 mit der
% Leistung p je Block.
band   = [2000 5000];
ndListe = [1 4 16 31];
c = 2;
fig = neue_abb(16, 7);
tl  = tiledlayout(fig, 1, 5, 'TileSpacing', 'compact', 'Padding', 'compact');
ax1 = nexttile(tl, 1, [1 3]); hold(ax1, 'on'); set(ax1, 'YScale', 'log');
zeilen = {}; epsMess = zeros(size(ndListe)); nEff = epsMess;
h = gobjects(1, numel(ndListe));
for k = 1:numel(ndListe)
    nd = ndListe(k);
    r  = spektrum(Y(1:nd*fs, c), fs, 1, 'hanning', 0);
    h(k) = plot(ax1, r.f, r.Gxx, 'Color', farben(numel(ndListe)+1-k,:), 'LineWidth', 0.8);
    p  = mean(reshape(Y(1:nd*fs, c), fs, nd).^2, 1);
    nEff(k)    = sum(p)^2/sum(p.^2);
    epsMess(k) = streuung(r, band);
    zeilen{end+1} = sprintf('%d & %s & %s & %s & %s & %s \\\\', nd, num(nd,3), ...
        num(1/sqrt(nd),2), num(nEff(k),3), num(1/sqrt(nEff(k)),2), num(epsMess(k),2)); %#ok<SAGROW>
end
for ov = [0.5 2/3]
    r = spektrum(Y(:,c), fs, 1, 'hanning', ov);
    zeilen{end+1} = sprintf('%d (\\SI{%g}{\\percent} %sberl.) & %s & -- & -- & -- & %s \\\\', ...
        r.nBloecke, round(100*ov, 1), char(220), num(M.T,3), num(streuung(r, band),2)); %#ok<SAGROW>
end
xlim(ax1, [2000 2500]); ylim(ax1, [1e-8 1e-2]);
xlabel(ax1, 'Frequenz in Hz'); ylabel(ax1, 'G_{xx} in (m/s^2)^2/Hz');
title(ax1, 'G_{xx} von a_{Einl.} ohne Überlappung (Ausschnitt)');
legend(ax1, fliplr(h), arrayfun(@(n) sprintf('n_d = %d (%d s)', n, n), fliplr(ndListe), ...
       'UniformOutput', false), 'Location', 'northeast', 'FontSize', 7);
ax2 = nexttile(tl, 4, [1 2]); hold(ax2, 'on'); set(ax2, 'XScale', 'log', 'YScale', 'log');
n = logspace(0, log10(40), 50);
plot(ax2, n, 1./sqrt(n), '--', 'Color', P.farbe.grau);
plot(ax2, ndListe, 1./sqrt(nEff), 's-', 'Color', P.farbe.orange, 'MarkerSize', 4);
plot(ax2, ndListe, epsMess, 'o', 'Color', P.farbe.blau, 'MarkerFaceColor', P.farbe.blau, 'MarkerSize', 4);
ylim(ax2, [0.1 1.3]); xlabel(ax2, 'Anzahl Mittelungen n_d'); ylabel(ax2, 'rel. Zufallsfehler \epsilon');
legend(ax2, {'1/\surd{n_d} (stationär)', '1/\surd{n_{eff}}', 'gemessen (2...5 kHz)'}, ...
       'Location', 'southwest', 'FontSize', 7);
speichere_abb(fig, 'V4_mittelung', P, 'image');
schreibe_tabelle('tab_V4_mittelung', zeilen, P);

%% (d) Bandeffektivwerte aus Gxx und Energiebilanz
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
fprintf('  eps gemessen: %s   n_eff: %s\n', mat2str(epsMess, 3), mat2str(nEff, 4));

% -------------------------------------------------------------------------
function e = streuung(r, band)
% Standardabweichung von Gxx relativ zum ueber 41 Linien geglaetteten Verlauf
b  = r.f >= band(1) & r.f < band(2);
g  = r.Gxx(b);
gl = conv(g, ones(41,1)/41, 'same');
q  = g ./ gl;
e  = std(q(26:end-25), 1);
end
