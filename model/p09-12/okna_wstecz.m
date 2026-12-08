T0 = readtable('cechy_partynice.csv', 'TextType', 'string');
cechy = ["starty_przed" "odsetek_wygranych" "odsetek_top3" "srednia_wzgl" "mediana_wzgl" ...
         "srednia_wzgl_5" "ostatnie_wzgl" "dni_od_ostatniego" "starty_rok" "ranga_srednia_wzgl" ...
         "dystans_m" "liczba_koni" "wiek" "waga_kg"];
prog = 3;
okna = [1 2 3];
lata = 2016:2023;
proby = 10;
drzewa = 100;
traf = @(s, w) sum(w(s == max(s))) / sum(s == max(s));
nazwy = {'regresja logistyczna', 'las losowy', 'najlepsza średnia', 'losowo'};

T = T0(T0.starty_przed >= prog & T0.kompletna == 1, :);
wyniki = zeros(numel(lata), numel(okna), 4);
odch_las = zeros(numel(lata), numel(okna));

tic
for o = 1:numel(okna)
    for k = 1:numel(lata)
        tren = T(T.rok < lata(k) & T.rok >= lata(k) - okna(o), :);
        test = T(T.rok == lata(k), :);
        g = findgroups(test.race_id);

        Xtr = tren{:, cechy};
        Xte = test{:, cechy};
        mu = mean(Xtr);
        sg = std(Xtr);
        sg(sg == 0) = 1;
        mdl = fitglm((Xtr - mu) ./ sg, tren.wygral, 'linear', 'Distribution', 'binomial');
        p = predict(mdl, (Xte - mu) ./ sg);
        reg = 100 * mean(splitapply(traf, p, test.wygral, g));

        lasy = zeros(1, proby);
        for i = 1:proby
            rng(i);
            las = TreeBagger(drzewa, tren(:, cechy), tren.wygral, 'Method', 'classification', 'MinLeafSize', 5);
            [~, wynik] = predict(las, test(:, cechy));
            p = wynik(:, strcmp(las.ClassNames, '1'));
            lasy(i) = 100 * mean(splitapply(traf, p, test.wygral, g));
        end

        najlepsza = 100 * mean(splitapply(traf, -test.srednia_wzgl, test.wygral, g));
        losowo = 100 * mean(splitapply(@(w) sum(w) / numel(w), test.wygral, g));

        wyniki(k, o, :) = [reg mean(lasy) najlepsza losowo];
        odch_las(k, o) = std(lasy);
        fprintf('okno %d, sezon %d gotowy, %.0f s od startu\n', okna(o), lata(k), toc);
    end
end

srednia = squeeze(mean(wyniki, 1));
odch = squeeze(std(wyniki, 0, 1));
trend = zeros(numel(okna), 4);
pval = zeros(numel(okna), 4);
for o = 1:numel(okna)
    for m = 1:4
        mt = fitlm(lata', wyniki(:, o, m));
        trend(o, m) = mt.Coefficients.Estimate(2);
        pval(o, m) = mt.Coefficients.pValue(2);
    end
end

W2 = array2table(odch_las, 'VariableNames', compose('okno_%d', okna), 'RowNames', string(lata));
disp(W2)
fprintf('srednie odch. std. lasu miedzy uruchomieniami w sezonie: %s pp\n', mat2str(mean(odch_las, 1), 3));
writetable(W2, 'okna_wstecz_odch_lasu.csv', 'WriteRowNames', true);

[Ok, Me] = ndgrid(1:numel(okna), 1:4);
Z = table(okna(Ok(:))', nazwy(Me(:))', srednia(:), odch(:), trend(:), pval(:), ...
    'VariableNames', {'okno_sezonow', 'metoda', 'srednia', 'odch_std', 'trend_pp_na_rok', 'p_trendu'});
disp(Z)
writetable(Z, 'okna_wstecz_statystyki.csv');

f = figure('Color', 'w', 'Position', [50 50 1300 800]);
tiledlayout(2, 2);

nexttile
b = bar(srednia);
hold on
for m = 1:4
    errorbar(b(m).XEndPoints, srednia(:, m), odch(:, m), 'k', 'LineStyle', 'none', 'LineWidth', 1.2);
end
xticklabels(string(okna));
xlabel('ile sezonów wstecz uczyło model');
ylabel('trafione gonitwy [%]');
legend(b, nazwy, 'Location', 'best');
title('Średnia z sezonów ± odch. std.');
ylim([0 50]);
grid on

etyk = arrayfun(@(x) sprintf('%d sez. wstecz', x), okna, 'UniformOutput', false);

nexttile
plot(lata, squeeze(wyniki(:, :, 2)), '-o', 'LineWidth', 1.5);
hold on
plot(lata, wyniki(:, 1, 3), 'k--', 'LineWidth', 1.5);
legend([etyk, {'najlepsza średnia'}], 'Location', 'best');
xlabel('sezon testowy');
ylabel('trafione gonitwy [%]');
title('Las losowy w kolejnych sezonach');
grid on

nexttile
plot(lata, squeeze(wyniki(:, :, 1)), '-o', 'LineWidth', 1.5);
hold on
plot(lata, wyniki(:, 1, 3), 'k--', 'LineWidth', 1.5);
legend([etyk, {'najlepsza średnia'}], 'Location', 'best');
xlabel('sezon testowy');
ylabel('trafione gonitwy [%]');
title('Regresja logistyczna w kolejnych sezonach');
grid on

nexttile
bar(trend);
yline(0, 'k');
xticklabels(string(okna));
xlabel('ile sezonów wstecz uczyło model');
ylabel('trend skuteczności [pp na rok]');
legend(nazwy, 'Location', 'best');
title('Tendencja w czasie (nachylenie prostej)');
grid on

exportgraphics(f, 'okna_wstecz.png', 'Resolution', 200);
figure(f);