% Jaka część sezonu na trening? (ustalenie z zajęć 25.11)
% Każdy sezon 2013-2023 osobno, tak jak w kolumnie zbior_sezon: pierwsze gonitwy sezonu (całymi dniami wyścigowymi)
% to trening, reszta to test. Udział 0,75 to nasz dotychczasowy podział, sprawdzamy od 0,5 do 0,9.
% Las na 50 drzewach, 10 uruchomień na sezon. Razem z f zmienia się zbiór testowy, dlatego na tym samym teście
% liczymy też regułę (koń z najlepszą średnią miejsca) i losowy typ.

T0 = readtable('cechy_partynice.csv', 'TextType', 'string');
T0 = T0(T0.kompletna == 1 & T0.rok <= 2023, :);    % gonitwy z pełnymi wynikami, bez 2026
if ~isdatetime(T0.data)
    T0.data = datetime(T0.data, 'InputFormat', 'yyyy-MM-dd');
end
N = 3;                                              % próg: liczba wcześniejszych startów konia

cechy = ["starty_przed" "odsetek_wygranych" "odsetek_top3" "srednia_wzgl" "mediana_wzgl" ...
         "srednia_wzgl_5" "ostatnie_wzgl" "dni_od_ostatniego" "starty_rok" "ranga_srednia_wzgl" ...
         "dystans_m" "liczba_koni" "wiek" "waga_kg"];
sezony = 2013:2023;
udzialy = [0.5 0.6 0.7 0.75 0.8 0.9];               % część gonitw sezonu na trening
drzewa = 50;
proby = 10;                                         % 10 uruchomień lasu

ns = numel(sezony);
nu = numel(udzialy);
las = zeros(ns, nu);            % średnia z 10 uruchomień
las_sd = zeros(ns, nu);         % odchylenie standardowe między uruchomieniami
regula = zeros(ns, nu);         % koń z najlepszą średnią miejsca
losowo = zeros(ns, nu);
gonitwy_test = zeros(ns, nu);
udzial_rzecz = zeros(ns, nu);   % faktyczna część gonitw w treningu (tniemy całymi dniami)
zgodne = true(ns, 1);           % kontrola: przy 0,75 podział ma być taki sam jak zbior_sezon

traf = @(p, w) sum(w(p == max(p))) / sum(p == max(p));   % remis kilku koni: szansa 1/k

for s = 1:ns
    S = T0(T0.rok == sezony(s), :);
    [~, iu] = unique(S.race_id);
    daty = sort(S.data(iu));                    % data każdej gonitwy sezonu, od najwcześniejszej
    for u = 1:nu
        dzien = daty(ceil(udzialy(u) * numel(daty)));   % ostatni dzień treningu
        w_tren = S.data <= dzien;
        if udzialy(u) == 0.75
            zgodne(s) = isequal(w_tren, S.zbior_sezon == "trening");
        end
        udzial_rzecz(s, u) = sum(daty <= dzien) / numel(daty);
        tren = S(w_tren & S.starty_przed >= N, :);
        test = S(~w_tren & S.starty_przed >= N, :);
        g = findgroups(test.race_id);
        gonitwy_test(s, u) = max(g);

        wyn = zeros(1, proby);
        for i = 1:proby
            rng(i);
            mdl = TreeBagger(drzewa, tren(:, cechy), tren.wygral, 'Method', 'classification', 'MinLeafSize', 5);
            [~, wynik] = predict(mdl, test(:, cechy));
            p = wynik(:, strcmp(mdl.ClassNames, '1'));
            wyn(i) = 100 * mean(splitapply(traf, p, test.wygral, g));
        end
        las(s, u) = mean(wyn);
        las_sd(s, u) = std(wyn);
        regula(s, u) = 100 * mean(splitapply(traf, -test.srednia_wzgl, test.wygral, g));   % mniejsza średnia = lepszy koń
        losowo(s, u) = 100 * mean(splitapply(@(w) sum(w) / numel(w), test.wygral, g));
    end
    fprintf('sezon %d gotowy\n', sezony(s));
end
if ~all(zgodne)
    warning('Przy 0,75 podział różni się od zbior_sezon w sezonach: %s', mat2str(sezony(~zgodne)));
end

roznica = las - regula;
p_roznicy = zeros(1, nu);
for u = 1:nu
    [~, p_roznicy(u)] = ttest(roznica(:, u));
end
wyniki = table(udzialy', mean(udzial_rzecz)' * 100, sum(gonitwy_test)', mean(las)', std(las)', mean(las_sd)', ...
    mean(regula)', std(regula)', mean(losowo)', mean(roznica)', sum(roznica > 0)', p_roznicy', ...
    'VariableNames', {'udzial', 'trening_proc', 'gonitwy_test', 'las', 'las_odch_sezony', 'las_odch_uruchomienia', ...
    'regula', 'regula_odch_sezony', 'losowo', 'las_minus_regula', 'sezony_las_lepszy', 'p'});
disp(wyniki)

f = figure('Color', 'w', 'Position', [100 100 900 480]);
sr = [mean(las); mean(regula); mean(losowo)]';
od = [std(las); std(regula); std(losowo)]';
b = bar(sr, 'grouped');
hold on
for k = 1:3
    errorbar(b(k).XEndPoints, sr(:, k)', od(:, k)', 'k.', 'LineWidth', 1.2);
end
text(1:nu, max(sr + od, [], 2)' + 1.5, sum(gonitwy_test) + " gonitw", 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'bottom', 'FontSize', 10);
xticklabels(compose('%d%%', round(100 * udzialy)));
ylim([0 10 * ceil((max(sr(:) + od(:)) + 8) / 10)]); set(gca, 'FontSize', 10); grid on
legend(b, {sprintf('las losowy (%d drzew)', drzewa), 'najlepsza średnia', 'losowo'}, 'Location', 'northwest');
xlabel('część sezonu na trening (reszta to test)');
ylabel('trafione gonitwy w teście [%]');
title('Jaka część sezonu na trening?');
subtitle(sprintf('średnia z %d sezonów ± odch. std między sezonami; nad słupkami: gonitwy testowe ze wszystkich sezonów', ns));
ax = gca;
ax.Toolbar.Visible = 'off';
exportgraphics(f, 'podzial_sezonu.png', 'Resolution', 200);
