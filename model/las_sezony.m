% Las losowy w każdym sezonie osobno (ustalenie z zajęć 13.11): 3/4 sezonu trening, 1/4 test (kolumna zbior_sezon).
% Las na 50 i na 100 drzewach, 10 uruchomień na sezon; wynik: średnia i odchylenie standardowe trafności.

T0 = readtable('cechy_partynice.csv', 'TextType', 'string');
N = 3;                                          % próg: liczba wcześniejszych startów konia
T0 = T0(T0.starty_przed >= N, :);

cechy = ["starty_przed" "odsetek_wygranych" "odsetek_top3" "srednia_wzgl" "mediana_wzgl" ...
         "srednia_wzgl_5" "ostatnie_wzgl" "dni_od_ostatniego" "starty_rok" "ranga_srednia_wzgl" ...
         "dystans_m" "liczba_koni" "wiek" "waga_kg"];
sezony = 2013:2023;
liczby_drzew = [50 100];
proby = 10; % 10 uruchomien
trafnosc = zeros(numel(sezony), numel(liczby_drzew), proby);   % sezon x liczba drzew x próba
gonitwy = zeros(numel(sezony), 1);              % ile gonitw testowych w sezonie
koni = zeros(numel(sezony), 1);                 % ilu koni średnio startuje w gonitwie testowej
losowo = zeros(numel(sezony), 1);               % trafność losowego typu w tym samym teście

for s = 1:numel(sezony)
    T = T0(T0.rok == sezony(s), :);
    tren = T(T.zbior_sezon == "trening", :);
    test = T(T.zbior_sezon == "test", :);
    g = findgroups(test.race_id);
    gonitwy(s) = max(g);
    koni(s) = height(test) / gonitwy(s);
    losowo(s) = 100 * mean(splitapply(@(w) sum(w) / numel(w), test.wygral, g));
    for k = 1:numel(liczby_drzew)
        for i = 1:proby
            rng(i);
            las = TreeBagger(liczby_drzew(k), tren(:, cechy), tren.wygral, 'Method', 'classification', 'MinLeafSize', 5);
            [~, wynik] = predict(las, test(:, cechy));
            p = wynik(:, strcmp(las.ClassNames, '1'));
            trafiona = splitapply(@(p, w) w(find(p == max(p), 1)) == 1, p, test.wygral, g);
            trafnosc(s, k, i) = 100 * mean(trafiona);
        end
    end
    fprintf('%d: %2d gonitw, średnio %.1f konia, losowo %.1f%%; 50 drzew %.1f%% ± %.1f; 100 drzew %.1f%% ± %.1f\n', ...
        sezony(s), gonitwy(s), koni(s), losowo(s), mean(trafnosc(s, 1, :)), std(trafnosc(s, 1, :)), ...
        mean(trafnosc(s, 2, :)), std(trafnosc(s, 2, :)));
end

sr = mean(trafnosc, 3);                         % średnia z 10 uruchomień: sezon x liczba drzew
sd = std(trafnosc, 0, 3);                       % odchylenie standardowe z 10 uruchomień
fprintf('\nŚrednio po sezonach: 50 drzew %.1f%% (odchylenie między sezonami %.1f), 100 drzew %.1f%% (%.1f), losowo %.1f%%\n', ...
    mean(sr(:, 1)), std(sr(:, 1)), mean(sr(:, 2)), std(sr(:, 2)), mean(losowo));
fprintf('Średnie odchylenie między uruchomieniami w sezonie: 50 drzew %.1f, 100 drzew %.1f\n', mean(sd(:, 1)), mean(sd(:, 2)));

figure('Color', 'w', 'Position', [100 100 900 620]);
tiledlayout(2, 1);
nexttile
b = bar(sezony, sr, 'grouped'); hold on           % dwa słupki na sezon: 50 i 100 drzew
for k = 1:numel(liczby_drzew)
    errorbar(b(k).XEndPoints, sr(:, k)', sd(:, k)', 'k.', 'LineWidth', 1.2);   % kreska nad środkiem słupka
end
legend(b, {'50 drzew', '100 drzew'}, 'Location', 'northwest');
xticks(sezony); xlim([2012.5 2023.5]); ylim([0 80]); set(gca, 'FontSize', 10); grid on
ylabel('trafione gonitwy [%]');
title(sprintf('Las losowy, każdy sezon osobno (próg %d startów): średnia ± odchylenie std z %d uruchomień', N, proby));
nexttile
bar(sezony, koni, 'FaceColor', [0.6 0.6 0.6]);
text(sezony, koni + 0.2, gonitwy + " gonitw", 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 10);
xticks(sezony); xlim([2012.5 2023.5]); ylim([0 max(koni) + 2]); set(gca, 'FontSize', 10); grid on
xlabel('sezon'); ylabel('koni w gonitwie');
title('Test: średnia liczba koni w gonitwie (nad słupkiem: liczba gonitw testowych)');
