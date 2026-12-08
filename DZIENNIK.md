# Dziennik projektu

Model przewidujący zwycięzcę gonitwy na torze Partynice we Wrocławiu. Metody sztucznej inteligencji, II semestr
studiów magisterskich. Kasia: baza danych i las losowy, Kacper: regresja logistyczna, strojenie i boosting.

Miarą jest odsetek trafionych gonitw, czyli takich, w których wygrał koń z najwyższą oceną modelu. Punktem
odniesienia jest reguła „koń z najlepszą średnią miejsca z przeszłości”. Próg to najmniejsza liczba wcześniejszych
startów, jaką musi mieć koń, żeby został w gonitwie.

## 7.10.2026 (lab 1): temat i dane

**Ustalenia:** model ma przed gonitwą ocenić szansę wygranej każdego konia i wytypować zwycięzcę na danych
z Partynic, w dowolnym narzędziu (Python albo MATLAB).

**Zrobione i wyniki:** baza z koniewyscigowe.pl i torpartynice.pl obejmuje na Partynicach 998 gonitw i 7972 starty
z lat 2013–2023 oraz 71 gonitw z 2026 r., a do tego całe kariery tych koni z lat 1998–2023. Brakuje lat 2024–2025
i kursów totalizatora.

![Ile mamy danych](eda/wykresy/eda_1_ile_danych.png)

## 14.10.2026 (lab 2): baza i analiza danych

**Ustalenia:** prowadzący zalecił tylko konie z Polski, analizę danych z dużą liczbą wykresów i okno przeszłości
konia (3 lata, 100 startów albo pół sezonu) ze średnią, medianą lub dominantą. Wybraliśmy dwa modele: regresję
logistyczną i las losowy.

**Zrobione i wyniki:** baza jest oczyszczona i opisana (`SLOWNIK.md`, `kontrola_jakosci.txt`), ma pogodę z IMGW,
a w `eda/wykresy/` jest 13 wykresów. Połowa koni ma najwyżej 6 startów, stan toru zmienia się z roku na rok,
a koń z najlepszą średnią miejsca wygrywa w ok. 30% gonitw, gdy losowy typ trafia w 13%.

![Liczba startów na konia](eda/wykresy/okno_1_starty_na_konia.png)

![Stan toru w kolejnych latach](eda/wykresy/eda_4_stan_toru_lata.png)

![Trafność reguły dla różnych okien przeszłości](eda/wykresy/okno_5_trafnosc.png)

## 28.10.2026 (lab 3): pierwszy model

**Ustalenia:** zaczynamy od sezonu 2013 i koni doświadczonych (np. co najmniej 10 wcześniejszych startów), a sezon
dzielimy raz na 3/4 treningu i 1/4 testu, te same zbiory dla wszystkich modeli. Las losowy w MATLAB-ie robi Kasia, regresję logistyczną
Kacper.

**Zrobione i wyniki:** powstała tabela cech liczonych tylko ze startów sprzed gonitwy (`model/cechy_partynice.csv`)
i pierwszy las (`model/test1.m`). W teście jest tylko 10–16 gonitw, więc pojedynczy wynik bywa przypadkowy, a średnia
z 10 uruchomień wynosi 28–54% zależnie od progu. Czas uczenia rośnie z liczbą drzew, a trafność nie rośnie.

![Czas uczenia a trafność lasu](model/wykresy/las_czas_vs_trafnosc.png)

## 13.11.2026 (lab 4): każdy sezon osobno, las i regresja

**Ustalenia:** sprawdzić, ile koni zostaje w gonitwie przy kolejnych progach, policzyć każdy sezon 2013–2023 osobno
na lesie z 50 i ze 100 drzewami i porównać las z regresją razem z odchyleniem standardowym.

**Zrobione i wyniki:** przy progu 15 w gonitwie zostaje średnio 2,5 konia, a przy progu 3 aż 7,5, więc dalej liczymy
z progiem 3. Średnio z 11 sezonów las trafia w 34,3% gonitw, regresja w 28,2%, reguła w 31,9%, a losowy typ
w 13,6%, ale przewaga lasu nad regułą mieści się w przypadku (p = 0,15), a wynik skacze między sezonami o ok. 10 pp.
100 drzew nie trafia częściej niż 50, tylko stabilniej (odchylenie między uruchomieniami 4,6 wobec 5,2 pp).

![Trafność lasu i liczba koni przy progach](model/wykresy/las_trafnosc_progi.png)

![Las z 50 i ze 100 drzewami w każdym sezonie](model/wykresy/las_sezony.png)

![Las, regresja i reguła w kolejnych sezonach](model/wykresy/porownanie_sezony_prog3.png)

## 25.11.2026 (lab 5): walidacja i strojenie

**Ustalenia:** sprawdzić wyciek danych i stabilność, dodać early stopping, dobrać hiperparametry (liczbę drzew
10/50/200, część sezonu na trening, liczbę wcześniejszych sezonów) metodami grid search, random search i coarse
to fine z porównaniem czasu, rozważyć inny model i podawać średnią ± odchylenie standardowe.

**Zrobione i wyniki** (Kacper: `model/p09-12/`, Kasia: `model/podzial_sezonu.m`): uczenie na 1, 2 albo 3 poprzednich
sezonach daje podobnie (28–32% wobec 14% losowo), a strojenie zmienia wynik lasu w sezonach 2022–2023 tylko z 26,8
do 27,5–28,4%. Random search z 10 próbami daje prawie tyle, co pełna siatka 27 kombinacji, w 2,4 raza krótszym czasie.
Boosting z early stopping (42 cykle) trafia w 26,4% gonitw, tyle co las, regresja i reguła (26,5–27,8%), więc
ograniczeniem są dane, a nie model. Im większa część sezonu idzie na trening, tym bardziej las wyprzedza regułę
(od −0,4 pp przy połowie sezonu do +2,6 pp przy 80%), ale żadna różnica nie jest istotna (p ≥ 0,25), a przy 90%
w teście zostaje ok. 6 gonitw na sezon, więc inny podział nie jest wyraźnie lepszy od 3/4. Wycieku danych nie ma,
bo cechy pochodzą tylko ze startów sprzed gonitwy, a standaryzację regresji liczymy tylko na zbiorze treningowym.

![Ile poprzednich sezonów do treningu](model/p09-12/okna_wstecz.png)

![Strojenie lasu: grid search, random search, coarse to fine](model/p09-12/strojenie_lasu.png)

![Las a liczba drzew, boosting z early stopping](model/p09-12/boosting_early_stopping.png)

![Jaka część sezonu na trening](model/wykresy/podzial_sezonu.png)
