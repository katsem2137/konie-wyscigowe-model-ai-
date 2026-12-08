# Wnioski z wykresów (okna wstecz, strojenie lasu, boosting)

**Metryka:** % gonitw, w których koń z najwyższym wynikiem modelu wygrał (remisy liczone jako 1/k). Losowe typowanie daje około **14%**.

## okna_wstecz.m (4 wykresy)

1. **Średnia z sezonów ± odch. std.** Wszystkie metody trafiają około **2 razy częściej niż losowo**. Regresja, las i najlepsza średnia są blisko siebie (około 29-31%), a odchylenie między sezonami jest większe niż różnice między metodami.
2. **Las w kolejnych sezonach.** Wynik mocno skacze z sezonu na sezon, żadne okno nie wyróżnia się wyraźnie. Dłuższa historia (2-3 sezony) **nie daje wyraźnej przewagi**.
3. **Regresja w kolejnych sezonach.** Podobnie jak las: duże wahania między sezonami. Regresja bywa nad najlepszą średnią, ale **nie w każdym sezonie**.
4. **Tendencja w czasie.** Nachylenia są blisko zera i nieistotne statystycznie. Skuteczność **nie rośnie ani nie spada** wyraźnie z latami.

## strojenie_lasu.m (3 wykresy)

5. **27 kombinacji grid search.** Słupki są blisko siebie, więc **ustawienia lasu mają mały wpływ**. Najlepszy wynik z random search jest blisko szczytu, czyli 10 losowych prób dało prawie tyle co 27 kombinacji.
6. **Czas szukania.** Random search jest **wyraźnie szybszy** od grid search przy podobnym wyniku. Coarse to fine kosztuje najwięcej, bo dokłada się do grida.
7. **Test 2022-2023.** Wystrojony las mieści się w granicach szumu względem lasu domyślnego i prostych metod. **Strojenie niewiele poprawia**, bo ograniczeniem są dane, a nie ustawienia lasu.

## boosting_early_stopping.m (3 wykresy)

8. **Las a liczba drzew.** Trafność rośnie na początku, a od około 20-50 drzew się spłaszcza. **Więcej drzew tylko wydłuża czas.**
9. **Boosting, early stopping.** Strata na walidacji najpierw spada, a potem rośnie, bo model się przeucza. Najlepsze jest **wolniejsze tempo uczenia** z zatrzymaniem po kilkudziesięciu drzewach.
10. **Test 2022-2023.** Boosting zatrzymany wcześniej jest lepszy od pełnego, więc **early stopping pomaga**. Nadal nie bije wyraźnie lasu ani najlepszej średniej, różnice mieszczą się w szumie.

## Wniosek ogólny

Żadna metoda ani żadne ustawienie nie dało wyraźnej przewagi nad prostą regułą **"koń z najlepszą średnią"**. Wszystkie modele są około 2 razy lepsze od losowego typowania, a ograniczeniem są dane i mała liczba gonitw w teście (około 70 na sezon).
