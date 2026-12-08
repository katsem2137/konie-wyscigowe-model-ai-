T0 = readtable('cechy_partynice.csv', 'TextType', 'string');
cechy = ["starty_przed" "odsetek_wygranych" "odsetek_top3" "srednia_wzgl" "mediana_wzgl" ...
         "srednia_wzgl_5" "ostatnie_wzgl" "dni_od_ostatniego" "starty_rok" "ranga_srednia_wzgl" ...
         "dystans_m" "liczba_koni" "wiek" "waga_kg"];
prog = 3;
okno = 3;
lata_wal = 2018:2021;
lata_test = 2022:2023;
max_drzew = 300;
punkty = [1 5 10 20 50 100 200 300];
proby_las = 3;
tempo = [0.05 0.1 0.3 1];

T = T0(T0.starty_przed >= prog & T0.kompletna == 1, :);
traf = @(s, w) sum(w(s == max(s))) / sum(s == max(s));

kol_las = zeros(numel(lata_wal), numel(punkty), proby_las);
for k = 1:numel(lata_wal)
    tren = T(T.rok < lata_wal(k) & T.rok >= lata_wal(k) - okno, :);
    test = T(T.rok == lata_wal(k), :);
    g = findgroups(test.race_id);
    for i = 1:proby_las
        rng(i);
        las = TreeBagger(max_drzew, tren(:, cechy), tren.wygral, 'Method', 'classification', 'MinLeafSize', 5);
        kol = find(strcmp(las.ClassNames, '1'));
        for j = 1:numel(punkty)
            [~, wynik] = predict(las, test(:, cechy), 'Trees', 1:punkty(j));
            kol_las(k, j, i) = 100 * mean(splitapply(traf, wynik(:, kol), test.wygral, g));
        end
    end
    fprintf('krzywa lasu: sezon %d gotowy\n', lata_wal(k));
end
krzywa_las = squeeze(mean(mean(kol_las, 3), 1));
disp(table(punkty', krzywa_las', 'VariableNames', {'drzewa', 'trafione_proc'}))

strata = zeros(max_drzew, numel(tempo), numel(lata_wal));
for k = 1:numel(lata_wal)
    tren = T(T.rok < lata_wal(k) & T.rok >= lata_wal(k) - okno, :);
    wal = T(T.rok == lata_wal(k), :);
    for t = 1:numel(tempo)
        szablon = templateTree('MaxNumSplits', 4);
        mdl = fitcensemble(tren{:, cechy}, tren.wygral, 'Method', 'LogitBoost', ...
            'NumLearningCycles', max_drzew, 'Learners', szablon, 'LearnRate', tempo(t));
        strata(:, t, k) = loss(mdl, wal{:, cechy}, wal.wygral, 'LossFun', 'binodeviance', 'Mode', 'cumulative');
    end
    fprintf('boosting: sezon walidacyjny %d gotowy\n', lata_wal(k));
end
strata_sr = mean(strata, 3);
[min_kolumn, k_najl] = min(strata_sr, [], 1);
[~, t_najl] = min(min_kolumn);
tempo_wyb = tempo(t_najl);
cykle_wyb = k_najl(t_najl);
fprintf('wybrane: LearnRate %.2f, liczba cykli (early stopping) %d z %d\n', tempo_wyb, cykle_wyb, max_drzew);
tabela_tempo = table(tempo', k_najl', min_kolumn', 'VariableNames', {'LearnRate', 'najlepszy_cykl', 'strata_walidacji'});
disp(tabela_tempo)

wyn_test = zeros(numel(lata_test), 5);
for k = 1:numel(lata_test)
    tren = T(T.rok < lata_test(k) & T.rok >= lata_test(k) - okno, :);
    test = T(T.rok == lata_test(k), :);
    g = findgroups(test.race_id);
    Xtr = tren{:, cechy};
    Xte = test{:, cechy};

    mdl = fitcensemble(Xtr, tren.wygral, 'Method', 'LogitBoost', 'NumLearningCycles', max_drzew, ...
        'Learners', templateTree('MaxNumSplits', 4), 'LearnRate', tempo_wyb);
    kol = find(mdl.ClassNames == 1);
    [~, s_stop] = predict(mdl, Xte, 'Learners', 1:cykle_wyb);
    [~, s_pelny] = predict(mdl, Xte);
    b_stop = 100 * mean(splitapply(traf, s_stop(:, kol), test.wygral, g));
    b_pelny = 100 * mean(splitapply(traf, s_pelny(:, kol), test.wygral, g));

    a = zeros(1, 5);
    for i = 1:5
        rng(i);
        las = TreeBagger(100, tren(:, cechy), tren.wygral, 'Method', 'classification', 'MinLeafSize', 5);
        [~, wynik] = predict(las, test(:, cechy));
        p = wynik(:, strcmp(las.ClassNames, '1'));
        a(i) = 100 * mean(splitapply(traf, p, test.wygral, g));
    end

    mu = mean(Xtr);
    sg = std(Xtr);
    sg(sg == 0) = 1;
    reg = fitglm((Xtr - mu) ./ sg, tren.wygral, 'linear', 'Distribution', 'binomial');
    pr = predict(reg, (Xte - mu) ./ sg);
    r = 100 * mean(splitapply(traf, pr, test.wygral, g));

    najl = 100 * mean(splitapply(traf, -test.srednia_wzgl, test.wygral, g));
    wyn_test(k, :) = [b_stop b_pelny mean(a) r najl];
end
srednia_test = mean(wyn_test, 1);
nazwy = {'boosting (early stopping)', 'boosting (wszystkie cykle)', 'las 100 drzew', 'regresja', 'najlepsza średnia'};
Z = table(nazwy', srednia_test', 'VariableNames', {'metoda', 'test_2022_2023_proc'});
disp(Z)
writetable(Z, 'boosting_early_stopping_wyniki.csv');
writetable(tabela_tempo, 'boosting_learnrate.csv');

f = figure('Color', 'w', 'Position', [50 50 1400 480]);
tiledlayout(1, 3);

nexttile
semilogx(punkty, krzywa_las, '-o', 'LineWidth', 1.5);
xlabel('liczba drzew w lesie');
ylabel('trafione gonitwy na walidacji [%]');
title('Las: ile drzew wystarczy');
grid on

nexttile
plot(1:max_drzew, strata_sr, 'LineWidth', 1.5);
hold on
plot(cykle_wyb, strata_sr(cykle_wyb, t_najl), 'k*', 'MarkerSize', 12, 'LineWidth', 1.5);
xlabel('liczba cykli boostingu');
ylabel('strata na walidacji (binodeviance)');
legend([compose('LearnRate %.2f', tempo'); {'wybrany punkt stopu'}], 'Location', 'best');
title('Boosting: early stopping');
grid on

nexttile
bar(srednia_test);
xticklabels(nazwy);
xtickangle(20);
ylabel('trafione gonitwy na teście [%]');
title('Test: sezony 2022-2023');
grid on

exportgraphics(f, 'boosting_early_stopping.png', 'Resolution', 200);
figure(f);