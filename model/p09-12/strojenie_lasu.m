T0 = readtable('cechy_partynice.csv', 'TextType', 'string');
cechy = ["starty_przed" "odsetek_wygranych" "odsetek_top3" "srednia_wzgl" "mediana_wzgl" ...
         "srednia_wzgl_5" "ostatnie_wzgl" "dni_od_ostatniego" "starty_rok" "ranga_srednia_wzgl" ...
         "dystans_m" "liczba_koni" "wiek" "waga_kg"];
prog = 3;
okno = 3;
lata_wal = 2018:2021;
lata_test = 2022:2023;
proby_szukanie = 3;
proby_test = 10;
drzewa_g = [10 50 200];
minleaf_g = [1 5 20];
mtry_g = [3 7 14];
n_losowan = 10;

T = T0(T0.starty_przed >= prog & T0.kompletna == 1, :);

[A, B, Cc] = ndgrid(drzewa_g, minleaf_g, mtry_g);
siatka = [A(:) B(:) Cc(:)];
wal_grid = zeros(size(siatka, 1), 1);
tic
for i = 1:size(siatka, 1)
    wal_grid(i) = ocena_lasu(T, cechy, lata_wal, okno, siatka(i, 1), siatka(i, 2), siatka(i, 3), proby_szukanie);
    fprintf('grid %d/%d: drzewa %d, minleaf %d, mtry %d -> %.1f%%\n', i, size(siatka, 1), siatka(i, :), wal_grid(i));
end
czas_grid = toc;
[wal_g, ig] = max(wal_grid);
par_grid = siatka(ig, :);

rng(1);
losowe = [randi([10 200], n_losowan, 1) randi([1 20], n_losowan, 1) randi([2 14], n_losowan, 1)];
wal_rand = zeros(n_losowan, 1);
tic
for i = 1:n_losowan
    wal_rand(i) = ocena_lasu(T, cechy, lata_wal, okno, losowe(i, 1), losowe(i, 2), losowe(i, 3), proby_szukanie);
    fprintf('random %d/%d: drzewa %d, minleaf %d, mtry %d -> %.1f%%\n', i, n_losowan, losowe(i, :), wal_rand(i));
end
czas_rand = toc;
[wal_r, ir] = max(wal_rand);
par_rand = losowe(ir, :);

mnoznik = [0.7 1 1.4];
drz_f = unique(max(10, round(par_grid(1) * mnoznik)));
min_f = unique(max(1, round(par_grid(2) * mnoznik)));
mtry_f = unique(min(14, max(1, round(par_grid(3) * mnoznik))));
[A2, B2, C2] = ndgrid(drz_f, min_f, mtry_f);
siatka_f = [A2(:) B2(:) C2(:)];
wal_fine = zeros(size(siatka_f, 1), 1);
tic
for i = 1:size(siatka_f, 1)
    wal_fine(i) = ocena_lasu(T, cechy, lata_wal, okno, siatka_f(i, 1), siatka_f(i, 2), siatka_f(i, 3), proby_szukanie);
    fprintf('fine %d/%d: drzewa %d, minleaf %d, mtry %d -> %.1f%%\n', i, size(siatka_f, 1), siatka_f(i, :), wal_fine(i));
end
czas_fine = toc;
[wal_f, if_] = max(wal_fine);
par_fine = siatka_f(if_, :);

konfig = [300 5 4; par_grid; par_rand; par_fine];
nazwy_k = {'domyślny las'; 'najlepszy z grid search'; 'najlepszy z random search'; 'coarse to fine'};
wynik_test = zeros(4, 1);
for i = 1:4
    wynik_test(i) = ocena_lasu(T, cechy, lata_test, okno, konfig(i, 1), konfig(i, 2), konfig(i, 3), proby_test);
end
reszta = ocena_reszty(T, cechy, lata_test, okno);

Z = table(nazwy_k, konfig(:, 1), konfig(:, 2), konfig(:, 3), [NaN; wal_g; wal_r; wal_f], wynik_test, ...
    'VariableNames', {'konfiguracja', 'drzewa', 'minleaf', 'mtry', 'walidacja_proc', 'test_proc'});
disp(Z)
fprintf('regresja (test): %.1f%% | najlepsza srednia: %.1f%% | losowo: %.1f%%\n', reszta(1), reszta(2), reszta(3));
fprintf('coarse to fine: %d kombinacji, %.0f s (razem z grid: %.0f s)\n', size(siatka_f, 1), czas_fine, czas_grid + czas_fine);
fprintf('grid: %d kombinacji, %.0f s | random: %d kombinacji, %.0f s | random szybszy %.1f razy\n', ...
    size(siatka, 1), czas_grid, n_losowan, czas_rand, czas_grid / czas_rand);
writetable(Z, 'strojenie_lasu_wyniki.csv');

f = figure('Color', 'w', 'Position', [50 50 1400 480]);
tiledlayout(1, 3);

nexttile
bar(sort(wal_grid, 'descend'));
hold on
yline(wal_r, 'r', 'najlepszy random', 'LineWidth', 1.5);
xlabel('kombinacje z grid search (od najlepszej)');
ylabel('trafione gonitwy na walidacji [%]');
title('Grid search: wszystkie 27 kombinacji');
grid on

nexttile
bar([czas_grid czas_rand czas_grid + czas_fine]);
xticklabels({'grid search', 'random search', 'coarse to fine'});
ylabel('czas [s]');
title('Czas szukania');
grid on

nexttile
bar([wynik_test; reszta(1); reszta(2); reszta(3)]);
xticklabels({'domyślny las', 'las grid', 'las random', 'las c2f', 'regresja', 'najlepsza średnia', 'losowo'});
xtickangle(20);
ylabel('trafione gonitwy na teście [%]');
title('Test: sezony 2022-2023');
grid on

exportgraphics(f, 'strojenie_lasu.png', 'Resolution', 200);
figure(f);

function w = ocena_lasu(T, cechy, lata, okno, drz, minleaf, mtry, proby)
    traf = @(s, w) sum(w(s == max(s))) / sum(s == max(s));
    w = zeros(numel(lata), 1);
    for k = 1:numel(lata)
        tren = T(T.rok < lata(k) & T.rok >= lata(k) - okno, :);
        test = T(T.rok == lata(k), :);
        g = findgroups(test.race_id);
        a = zeros(1, proby);
        for i = 1:proby
            rng(i);
            las = TreeBagger(drz, tren(:, cechy), tren.wygral, 'Method', 'classification', ...
                'MinLeafSize', minleaf, 'NumPredictorsToSample', mtry);
            [~, wynik] = predict(las, test(:, cechy));
            p = wynik(:, strcmp(las.ClassNames, '1'));
            a(i) = 100 * mean(splitapply(traf, p, test.wygral, g));
        end
        w(k) = mean(a);
    end
    w = mean(w);
end

function w = ocena_reszty(T, cechy, lata, okno)
    traf = @(s, w) sum(w(s == max(s))) / sum(s == max(s));
    w = zeros(numel(lata), 3);
    for k = 1:numel(lata)
        tren = T(T.rok < lata(k) & T.rok >= lata(k) - okno, :);
        test = T(T.rok == lata(k), :);
        g = findgroups(test.race_id);
        Xtr = tren{:, cechy};
        Xte = test{:, cechy};
        mu = mean(Xtr);
        sg = std(Xtr);
        sg(sg == 0) = 1;
        mdl = fitglm((Xtr - mu) ./ sg, tren.wygral, 'linear', 'Distribution', 'binomial');
        p = predict(mdl, (Xte - mu) ./ sg);
        w(k, :) = [100 * mean(splitapply(traf, p, test.wygral, g)), ...
                   100 * mean(splitapply(traf, -test.srednia_wzgl, test.wygral, g)), ...
                   100 * mean(splitapply(@(x) sum(x) / numel(x), test.wygral, g))];
    end
    w = mean(w, 1);
end