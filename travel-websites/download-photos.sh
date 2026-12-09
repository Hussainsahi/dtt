#!/usr/bin/env bash
# Downloads every photo used on both sites into ./img for self-hosting.
# Run from this folder: bash download-photos.sh
set -e
mkdir -p img
curl -fL -A "Mozilla/5.0" -o "img/hero_3.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/7/7c/Kangchenjunga_at_Sunrise.jpg/1920px-Kangchenjunga_at_Sunrise.jpg" && sleep 2
curl -fL -A "Mozilla/5.0" -o "img/hero_2.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/f/f1/Kangchenjunga-from-Darjeeling.jpg/1920px-Kangchenjunga-from-Darjeeling.jpg" && sleep 2
curl -fL -A "Mozilla/5.0" -o "img/darjeeling_0.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/f/f2/Kangchenjunga_view_from_Darjeeling.jpg/1920px-Kangchenjunga_view_from_Darjeeling.jpg" && sleep 2
curl -fL -A "Mozilla/5.0" -o "img/darjeeling_4.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/5/55/Darjeeling_City_View.jpg/1920px-Darjeeling_City_View.jpg" && sleep 2
curl -fL -A "Mozilla/5.0" -o "img/toytrain_0.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/8/80/Batasia_Loop_Darjeeling_Himalayan_Railway.jpg/1920px-Batasia_Loop_Darjeeling_Himalayan_Railway.jpg" && sleep 2
curl -fL -A "Mozilla/5.0" -o "img/gangtok_0.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/e/eb/View_of_Gangtok_city_from_Ropeway.jpg/1920px-View_of_Gangtok_city_from_Ropeway.jpg" && sleep 2
curl -fL -A "Mozilla/5.0" -o "img/nsikkim_2.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/3/3a/Gurudongmar_Lake_Sikkim%2C_India.jpg/1920px-Gurudongmar_Lake_Sikkim%2C_India.jpg" && sleep 2
curl -fL -A "Mozilla/5.0" -o "img/yumthang_6.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/0/05/Yumthang_Valley_2.jpg/1920px-Yumthang_Valley_2.jpg" && sleep 2
curl -fL -A "Mozilla/5.0" -o "img/kalimpong_0.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/8/88/View_of_Kalimpong%2C_India.jpg/1920px-View_of_Kalimpong%2C_India.jpg" && sleep 2
curl -fL -A "Mozilla/5.0" -o "img/dooars_1.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/5/55/Jaldapara_National_Park_Rhinoceros_Unicornis.jpg/1920px-Jaldapara_National_Park_Rhinoceros_Unicornis.jpg" && sleep 2
curl -fL -A "Mozilla/5.0" -o "img/dooars_7.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/8/84/Elephant_Safari_in_Jaldapara_National_Park.jpg/1920px-Elephant_Safari_in_Jaldapara_National_Park.jpg" && sleep 2
curl -fL -A "Mozilla/5.0" -o "img/pelling_6.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/a/a8/Kanchenjunga_from_Pelling.jpg/1920px-Kanchenjunga_from_Pelling.jpg" && sleep 2
curl -fL -A "Mozilla/5.0" -o "img/pemayangtse_0.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/d/df/Pemayangtse_Monastery_Sikkim_India.jpg/1920px-Pemayangtse_Monastery_Sikkim_India.jpg" && sleep 2
curl -fL -A "Mozilla/5.0" -o "img/mirik_1.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/a/ac/Mirik_Lake_a.k.a_Sumendu_Lake.jpg/1920px-Mirik_Lake_a.k.a_Sumendu_Lake.jpg" && sleep 2
curl -fL -A "Mozilla/5.0" -o "img/punakha_0.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/c/c3/Punakha_Dzong%2C_Bhutan_05.jpg/1920px-Punakha_Dzong%2C_Bhutan_05.jpg" && sleep 2
curl -fL -A "Mozilla/5.0" -o "img/rumtek_0.jpg" "https://upload.wikimedia.org/wikipedia/commons/thumb/e/e4/Rumtek_Monastery_04.jpg/1920px-Rumtek_Monastery_04.jpg" && sleep 2
echo "Done. Then change the photo() function in each index.html to: const photo = (k) => `../img/${k}.jpg`;"
