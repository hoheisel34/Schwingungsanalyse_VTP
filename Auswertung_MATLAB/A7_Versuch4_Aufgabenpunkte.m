%% A7_Versuch4_Aufgabenpunkte - Versuch 4 zu den Punkten Abtastrate,
%  Fensterfunktion, Frequenzaufloesung und Sensorposition der Aufgabenstellung
%  (verrauschtes Signal / Stossfolge, T162024, fs = 51200 Hz, T = 31 s)
% (a) Abtastrate: Reduktion auf 3,2 kHz ohne und mit Filter, Spitzenwerte
%     der Stoesse bei reduzierter Abtastrate (Vorgehen wie A1 b, d)
% (b) Fensterfunktion: Gxx mit Rechteck, Hanning und Flattop am kleinsten Wert
% (c) Sensorposition: Gxx an beiden Positionen und ihr Verhaeltnis in dB

clear; close all;
addpath(fullfile(fileparts(mfilename('fullpath')), 'lib'));
P = init_pfade();
fprintf('A7: Versuch 4, Abtastrate, Fenster, Frequenzaufloesung, Sensorposition\n');

M  = lade_messung('V4_Rauschen', P);
fs = M.fs;
Y  = M.x(:, [M.iF M.iE M.iB]);
Y  = Y - mean(Y, 1);                          % Kraft, Einleitung, Mitte
kanalTxt = {'Kraft F', 'a_{Einl.}', 'a_{Mitte}'};
kanalTex = {'Kraft $F$', '$a_\text{Einl.}$', '$a_\text{Mitte}$'};
ylabG    = {'G_{xx} in N^2/Hz', 'G_{xx} in (m/s^2)^2/Hz', 'G_{xx} in (m/s^2)^2/Hz'};

%% (a) Abtastrate: nachträgliche Reduktion 51,2 kHz -> 3,2 kHz
% Die Messung liegt nur mit fs = 51,2 kHz vor. Wie in A1 wird die Abtastrate
% daher in Software reduziert: jeder q-te Wert ohne Filter (downsample) und
% mit Tiefpass vor der Reduktion (resample).
q = 16; fsq = fs/q;
fig = neue_abb(16, 13);
tl  = tiledlayout(fig, 3, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
zeilen = {};
for c = 1:3
    R0 = spektrum(Y(:,c), fs, 1, 'hanning');
    Ra = spektrum(downsample(Y(:,c), q), fsq, 1, 'hanning');
    Rf = spektrum(resample(Y(:,c), 1, q), fsq, 1, 'hanning');
    anteil = sum(R0.Gxx(R0.f > fsq/2)) / sum(R0.Gxx(R0.f > 0));
    bnd    = Ra.f > 0 & Ra.f < 1280;
    erh    = sum(Ra.Gxx(bnd)) / sum(Rf.Gxx(bnd));
    ax = nexttile(tl); hold(ax, 'on'); set(ax, 'YScale', 'log');
    plot(ax, Ra.f, Ra.Gxx, 'Color', P.farbe.orange);
    plot(ax, R0.f, R0.Gxx, 'Color', P.farbe.blau);
    plot(ax, Rf.f, Rf.Gxx, 'Color', P.farbe.gruen);
    xlim(ax, [0 fsq/2]); ylabel(ax, ylabG{c}); title(ax, kanalTxt{c});
    if c == 1
        legend(ax, 'f_s = 3,2 kHz ohne AA-Filter', 'f_s = 51,2 kHz (Referenz)', ...
               'f_s = 3,2 kHz mit AA-Filter', 'Location', 'southwest', 'FontSize', 7);
    end
    if c == 3, xlabel(ax, 'Frequenz in Hz'); end
    zeilen{end+1} = sprintf('%s & %s & %s \\\\', kanalTex{c}, num(100*anteil,2), num(erh,3)); %#ok<SAGROW>
    fprintf('  Kanal %d: Anteil > %g Hz %.3f %%, Faktor ohne AA %.3f\n', c, fsq/2, 100*anteil, erh);
end
speichere_abb(fig, 'V4_abtastrate', P, 'image');
schreibe_tabelle('tab_V4_abtastrate', zeilen, P);

% Spitzenwert des größten Stoßes je Kanal über alle Rasterlagen (wie A1 d)
fsListe = [51200 25600 12800 6400 3200];
for k = 1:numel(fsListe)
    q = fs/fsListe(k); fehler = [];
    for c = 1:3
        s = Y(:,c);
        [~, ip] = max(abs(s)); bereich = max(1, ip-200):min(M.n, ip+200);
        ref = max(abs(s(bereich)));
        for ph = 0:q-1
            ii = bereich(mod(bereich - 1 - ph, q) == 0);
            fehler(end+1) = 1 - max(abs(s(ii)))/ref; %#ok<AGROW>
        end
    end
    fprintf('  fs %5d Hz: Spitzenwert im Mittel %.1f %%, maximal %.1f %% zu niedrig\n', ...
        fsListe(k), 100*mean(fehler), 100*max(fehler));
end

%% (b) Fensterfunktion: Dynamik von Gxx (df = 1 Hz, 2/3 Überlappung)
% Dynamik = Verhältnis von größtem zu kleinstem Wert von Gxx in 5...2000 Hz
typen = {'rechteck', 'hanning', 'flattop'};
namen = {'Rechteck', 'Hanning', 'Flattop'};
fb = [5 2000];
dyn = zeros(3, 3); fmin = dyn; Rw = cell(3, 3);
for c = 1:3
    for k = 1:3
        r = spektrum(Y(:,c), fs, 1, typen{k});
        Rw{c,k} = struct('f', r.f, 'Gxx', r.Gxx);
        b = r.f >= fb(1) & r.f <= fb(2);
        g = r.Gxx(b); fx = r.f(b);
        [gmin, imin] = min(g);
        dyn(c,k) = 10*log10(max(g)/gmin); fmin(c,k) = fx(imin);
    end
    fprintf('  Kanal %d: Dynamik R/H/F %.1f / %.1f / %.1f dB, Minimum bei %g / %g / %g Hz\n', ...
        c, dyn(c,:), fmin(c,:));
end
fig = neue_abb(16, 6.5);
tl  = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
for c = 2:3
    ax = nexttile(tl); hold(ax, 'on'); set(ax, 'YScale', 'log');
    for k = 1:3
        plot(ax, Rw{c,k}.f, Rw{c,k}.Gxx, 'Color', P.farben3(k,:));
    end
    xb = fmin(c,2) + [-100 100]; xlim(ax, xb); xlabel(ax, 'Frequenz in Hz');
    % ganze Dekaden als Achsengrenzen (sonst Exponent über der Achse)
    gb = [];
    for k = 1:3
        gb = [gb; Rw{c,k}.Gxx(Rw{c,k}.f >= xb(1) & Rw{c,k}.f <= xb(2))]; %#ok<AGROW>
    end
    ylim(ax, 10.^[floor(log10(min(gb))) ceil(log10(max(gb)))]);
    ylabel(ax, ylabG{c}); title(ax, sprintf('%s, Umgebung des Minimums', kanalTxt{c}));
    if c == 2, legend(ax, namen, 'Location', 'southwest', 'FontSize', 7); end
end
speichere_abb(fig, 'V4_fenster', P);

%% (c) Sensorposition: Gxx an Einleitung und Balkenmitte und ihr Verhältnis
% df = 2 Hz, Hanning, 2/3 Überlappung wie A5 b. Das Verhältnis
% 10 lg(Gxx,Mitte/Gxx,Einl.) entspricht 20 lg|a_Mitte/a_Einl.| und ist mit
% |T| in dB aus der Sinusmessung (A5 a) vergleichbar.
RE = spektrum(Y(:,2), fs, 2, 'hanning');
RB = spektrum(Y(:,3), fs, 2, 'hanning');
LT = 10*log10(RB.Gxx ./ RE.Gxx);
fmax = 5000; b = RE.f > 0 & RE.f <= fmax;
fig = neue_abb(16, 11);
tl  = tiledlayout(fig, 2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
ax1 = nexttile(tl); hold(ax1, 'on'); set(ax1, 'YScale', 'log');
plot(ax1, RE.f(b), RE.Gxx(b), 'Color', P.farbe.orange);
plot(ax1, RB.f(b), RB.Gxx(b), 'Color', P.farbe.blau);
ylabel(ax1, 'G_{xx} in (m/s^2)^2/Hz'); legend(ax1, 'Einleitung', 'Balkenmitte', 'Location', 'southwest');
title(ax1, sprintf('%s (%s), \\Delta f = 2 Hz, Hanning, 2/3 Überlappung', M.beschreibung, M.id));
ax2 = nexttile(tl); hold(ax2, 'on');
plot(ax2, RE.f(b), LT(b), 'Color', P.farbe.grau);
yline(ax2, 0, 'k-');
fH = 501.1*[1 2 3 4 5 7 8 9];                     % Harmonische aus tab_positionen
LH = zeros(size(fH));
for k = 1:numel(fH)
    bb = abs(RE.f - fH(k)) <= 4;
    LH(k) = 10*log10(sum(RB.Gxx(bb))/sum(RE.Gxx(bb)));
end
plot(ax2, fH, LH, 'o', 'Color', P.farbe.orange, 'MarkerFaceColor', P.farbe.orange, 'MarkerSize', 4);
ylabel(ax2, '10 lg(G_{xx,Mitte}/G_{xx,Einl.}) in dB'); xlabel(ax2, 'Frequenz in Hz');
xlim([ax1 ax2], [0 fmax]); ylim(ax2, [-40 40]);
speichere_abb(fig, 'V4_positionen', P);
fprintf('  Verhaeltnis Mitte/Einl. bei %s Hz: %s dB\n', mat2str(round(fH)), mat2str(LH, 3));
