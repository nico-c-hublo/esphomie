# Câblage du prototype ESP32 + relais

Complète [chauffage.md](chauffage.md), § « 1. ESP32 ». Rédigé le 8 décembre 2026.

## Matériel

| Élément | Référence | Rôle |
|---|---|---|
| ESP32 | AZ-Delivery DevKit v4 (ESP32-WROOM-32) | `board: az-delivery-devkit-v4` |
| Module relais | Yizhet 2 canaux 5 V avec optocoupleurs : relais Songle SRD-05VDC-SL-C, cavalier JD-VCC (sérigraphié `RY-VCC` sur ce lot), **déclenchement au niveau bas** | Contact sec vers la chaudière. Seul le canal 1 sert. |
| LEDs | Module « feu tricolore » : LEDs rouge, jaune et verte sur une carte, résistances intégrées, broches `R`, `Y`, `G`, `GND` | État permanent (voir chauffage.md) |
| Écran | OLED SH1106 1,3" 128 × 64, I²C, adresse `0x3C` | Détail à la demande, éteint par défaut |
| Bouton rotatif | Module KY-040 (encodeur EC11 avec poussoir) | Réveille l'écran, change de page, forçage |
| Alimentation | Chargeur USB 5 V, 1 A minimum | Alimente l'ESP32, et la bobine du relais par la broche 5V de la carte |
| Boîtier | Imprimé, deux compartiments 230 V / basse tension | Voir [boitier.md](boitier.md) |

L'écran OLED SH1106, retiré en 0.4.0, revient en 0.5.0 avec un bouton rotatif, **en plus** des LEDs : il ne s'allume qu'à la demande, ce qui évite qu'il marque. Voir [boitier.md](boitier.md).

Consommation : environ 70 mA pour la bobine du relais, plus 80 à 250 mA pour l'ESP32 selon le Wi-Fi.

## Le point délicat : piloter un module 5 V avec un ESP32 en 3,3 V

Sur ce module, l'entrée `IN1` allume la LED de l'optocoupleur, qui est alimentée par la broche `VCC` :

```
VCC ──► LED opto (+ LED témoin) ──► résistance 1 kΩ ──► IN1
```

Le relais colle quand `IN1` est à 0 V, et il est relâché quand `IN1` est au même potentiel que `VCC`.

- **Avec le cavalier en place et `VCC` = 5 V**, une sortie ESP32 à l'état haut ne monte qu'à 3,3 V. Il reste 1,7 V aux bornes de la LED de l'opto, assez pour qu'un faible courant passe : le relais peut rester collé ou vibrer. C'est la panne classique de ces modules sur ESP32.
- **Sans le cavalier**, on alimente `VCC` en 3,3 V depuis l'ESP32 : un état haut correspond alors exactement à `VCC` et coupe franchement l'opto. Il faut alimenter `JD-VCC` séparément en 5 V, puisque c'est la bobine qui en a besoin.

→ **Retirer le cavalier JD-VCC.** C'est le câblage retenu.

**Validé le 8 décembre 2026** sur le module Yizhet : avec `VCC` en 3,3 V et `JD-VCC` sur le 5V de l'USB, le relais colle et décolle franchement, piloté depuis l'API ESPHome. Aucune modification du module n'a été nécessaire.

## Schéma

```
                     ESP32 DevKit v4                      Module relais (cavalier JD-VCC retiré)
                   ┌──────────────────┐
   USB 5 V ───────►│ USB              │                 Connecteur d'entrée
                   │              3V3 ├────────────────► VCC
                   │           GPIO17 ├────────────────► IN1
                   │                  │                  IN2   (non câblée : relais 2 au repos)
                   │                  │                  GND   (non câblée : même masse que ci-dessous)
                   │                  │
                   │                  │                 Connecteur d'alimentation
                   │               5V ├────────────────► JD-VCC
                   │                  │                  VCC   (ne rien brancher)
                   │              GND ├──┬─────────────► GND
                   │                  │  │
                   │                  │  │              Module feu tricolore
                   │           GPIO25 ├──┼─────────────► R   🔴
                   │           GPIO26 ├──┼─────────────► Y   🟡
                   │           GPIO27 ├──┼─────────────► G   🟢
                   │                  │  └─────────────► GND
                   │                  │
                   │                  │                 Écran SH1106 (I²C)
                   │              3V3 ├────────────────► VCC
                   │              GND ├────────────────► GND
                   │           GPIO22 ├────────────────► SCL
                   │           GPIO21 ├────────────────► SDA
                   │                  │
                   │                  │                 Bouton rotatif KY-040
                   │              3V3 ├────────────────► +     (même borne que l'écran)
                   │              GND ├────────────────► GND
                   │           GPIO32 ├────────────────► CLK
                   │           GPIO33 ├────────────────► DT
                   │           GPIO14 ├────────────────► SW
                   └──────────────────┘

                                          Bornier de puissance K1 :  NO ── vers la chaudière
                                                                     COM ── vers la chaudière
                                                                     NC   (non utilisé)
```

Le module feu tricolore a ses résistances sur la carte : on le relie directement aux GPIO. Elles sont prévues pour 5 V, donc en 3,3 V les LEDs éclairent un peu moins fort, ce qui suffit en intérieur.

### Tableau des connexions

| De (ESP32) | Vers | Remarque |
|---|---|---|
| `3V3` | Relais : `VCC` du connecteur d'entrée | Alimente les LEDs des optocoupleurs |
| `GPIO17` | Relais : `IN1` | Niveau bas = relais collé (`inverted: true`) |
| `5V` | Relais : `JD-VCC` | Bobine du relais. Environ 4,7 V sur USB, suffisant (le relais colle dès 3,75 V) |
| `GND` | Relais : `GND` du connecteur d'alimentation | Masse commune |
| `GPIO25` / `26` / `27`, `GND` | Module feu tricolore : `R`, `Y`, `G`, `GND` | Quelques mA par LED, limités par les résistances du module |
| `3V3`, `GND`, `GPIO21`, `GPIO22` | Écran : `VCC`, `GND`, `SDA`, `SCL` | Alimenter l'écran en 3,3 V : ses résistances de tirage ramènent alors SDA et SCL au 3,3 V de l'ESP32 |
| `3V3`, `GND`, `GPIO32`, `GPIO33`, `GPIO14` | Bouton : `+`, `GND`, `CLK`, `DT`, `SW` | L'encodeur n'est qu'un jeu de contacts vers `GND`. Le `+` du KY-040 alimente les résistances de tirage de 10 kΩ de sa carte, qui sont reliées entre elles par le `+`. **Le relier au 3V3, jamais au 5V** : l'ESP32 ne supporte pas 5 V sur ses entrées. Laissé libre, le `+` relierait `CLK` et `DT` par 20 kΩ : quand le contact met l'une à la masse, l'autre descend vers 1 V, une tension mal lue, et le sens de rotation n'est plus détecté. Pour savoir si la carte a ces résistances : mesurer à l'ohmmètre entre `CLK` et `DT`, rien de branché (environ 20 kΩ si elles existent). Les résistances internes de l'ESP32 (`INPUT_PULLUP`) restent actives en parallèle, sans effet gênant. Si le sens de rotation est inversé, échanger `CLK` et `DT` dans `climate.yaml` |

Lire la sérigraphie du module : l'ordre et le nom des broches changent selon les lots. Sur le module installé, `JD-VCC` est sérigraphié **`RY-VCC`**. Ses deux connecteurs portent `RY-VCC`, `VCC`, `GND` pour l'alimentation, et `GND`, `IN1`, `IN2`, `VCC` pour la commande. La broche `VCC` du connecteur d'alimentation est celle du milieu, que le cavalier reliait à `JD-VCC`. Elle reste libre : c'est le même conducteur que le `VCC` de commande. Un 5 V branché là au lieu de `RY-VCC` laisserait la bobine sans courant et enverrait du 5 V sur le `3V3` de l'ESP.

**Raccordement sur l'adaptateur à borniers**, sans soudure. Chaque broche de l'ESP32 y est disponible deux fois : sur une prise femelle de la rangée extérieure, l'ESP32 occupant la rangée intérieure, et sur une borne à vis.

> **Se fier aux noms gravés à côté des pattes de l'ESP32, pas à la sérigraphie de l'adaptateur.** Celle de l'adaptateur ne correspond pas aux broches de l'ESP. Le 13 décembre 2026, en suivant l'adaptateur, le `GND` du relais s'est retrouvé sur `CMD`, la ligne de la mémoire flash, juste à côté du `5V`. Résultat : relais qui bourdonne et ESP qui redémarre (voir le dépannage). Après chaque recâblage, vérifier chaque fil au multimètre, en mode continuité, jusqu'à la patte de l'ESP.

- **Par défaut, un fil Dupont mâle-femelle** : le côté mâle dans la prise femelle de l'adaptateur, le côté femelle sur le picot du module.
- **La borne à vis sert de deuxième point de connexion** quand plusieurs fils partent de la même broche. Le fil y arrive dénudé sur 6 à 8 mm et serti dans un **embout simple** de 0,25 à 0,5 mm². Ne pas serrer la broche métallique d'un fil Dupont sous la vis : elle est trop fine et prend du jeu.
- **Deux fils sur la même borne à vis** (c'est le cas du `3V3`) : dénuder les deux fils, torsader leurs brins ensemble et les sertir dans **un seul embout simple** de 0,34 ou 0,5 mm². Deux fils Dupont font environ 0,3 mm² à eux deux et remplissent bien l'embout. Tirer sur chaque fil après serrage pour vérifier qu'il tient. Un embout double ne convient pas : prévu pour 2 × 0,5 mm², il serre mal deux fils Dupont d'environ 0,15 mm².

| Broche de l'ESP32 | Prise Dupont | Borne à vis |
|---|---|---|
| `3V3` (une seule) | `VCC` du relais | `VCC` de l'écran et `+` du bouton, dans un même embout |
| `5V` | `JD-VCC` du relais | — |
| `GND`, côté cloison | `GND` du relais | `GND` du bouton |
| `GND`, côté droit (deux broches) | `GND` du module LEDs sur l'une, `GND` de l'écran sur l'autre | — |
| Toutes les autres | Un fil chacune | — |

Avant de câbler, vérifier au multimètre, en mode continuité, que la prise femelle et la borne à vis d'une même broche sont bien reliées. Un connecteur Dupont tient moins bien qu'une vis : une fois le câblage validé, bloquer les connecteurs par un point de colle chaude, surtout `GPIO17` et l'alimentation du relais.

### Repérage sur la carte (DevKit v4, 38 broches)

Carte vue de dessus, antenne en haut, prise USB en bas. Les broches utilisées sont annotées :

```
            ┌───── antenne ─────┐
   3V3      │ 1              38 │  GND         ← GND LEDs ou écran
     EN     │                   │  GPIO23
     VP 36  │                   │  GPIO22      → écran SCL
     VN 39  │                   │  TX 1
     34     │                   │  RX 3
     35     │                   │  GPIO21      → écran SDA
 GPIO32     │  → bouton CLK     │  GND         ← GND LEDs ou écran
 GPIO33     │  → bouton DT      │  19
 GPIO25     │  → LED rouge      │  18
 GPIO26     │  → LED jaune      │  5
 GPIO27     │  → LED verte      │  GPIO17      → relais IN1
 GPIO14     │  → bouton SW      │  16
     12     │                   │  4
   GND      │  ← relais, bouton │  0
     13     │                   │  2
     D2     │                   │  15
     D3     │                   │  D1
     CMD    │                   │  D0
   5V       │ 19             20 │  CLK
            └────── USB ────────┘
```

GPIO25, 26 et 27 sont côte à côte. Le GND juste en dessous sert au relais et au bouton ; les LEDs et l'écran prennent les deux GND du côté droit. Le bouton rotatif prend les broches voisines, GPIO32, 33 et 14, toutes du côté de la cloison. GPIO34 à 39 ont été écartées : elles n'ont pas de résistance de tirage interne. GPIO14 émet quelques impulsions au démarrage, sans effet sur une entrée de bouton. L'écran garde ses broches I²C d'origine, GPIO21 et 22, sur l'autre rangée. Les noms sont sérigraphiés sur la carte, et ils font foi si un lot diffère.

Ce plan a été vérifié le 8 décembre 2026 avec deux sources : le [plan de brochage AZ-Delivery](https://cdn.shopify.com/s/files/1/1509/1638/files/ESP32_devKitCV4_datasheet.pdf) (p. 4) et les tableaux J2/J3 du [guide Espressif ESP32-DevKitC V4](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp32-devkitc/user_guide.html). La fiche AZ-Delivery limite le courant à 10 mA par GPIO : c'est largement suffisant pour les LEDs (quelques mA) et pour l'entrée de l'optocoupleur (environ 1 mA).

### Pourquoi GPIO17

- Ce n'est pas une broche de démarrage (« strapping » : 0, 2, 5, 12 et 15), donc le relais n'influence pas le boot.
- Entre la mise sous tension et le démarrage d'ESPHome, GPIO17 est une entrée flottante. `IN1` est tirée vers `VCC` par la LED de l'opto, donc **le relais reste au repos** pendant le boot, un flash ou un reset. Ensuite, `restore_mode: ALWAYS_OFF` le maintient ouvert.
- Sur les modules WROVER, GPIO16 et 17 servent à la PSRAM. Le DevKit v4 utilise un WROOM-32, donc pas de conflit. À vérifier si on change de carte.

## Essais sur table, avant de toucher à la chaudière

Le prototype reste sur table, **sans rien brancher sur le bornier de puissance**. On contrôle le contact avec un multimètre en mode continuité entre `COM` et `NO`.

1. **Mise sous tension** : les trois LEDs s'allument 3 s, le relais ne claque pas, et il n'y a pas de continuité entre `COM` et `NO`. L'écran affiche la page Accueil, puis s'éteint au bout de 30 s. Tourner le bouton le rallume ; chaque cran suivant change de page, dans les deux sens.
2. **Commande depuis HA** : allumer `switch.chaudiere_demande_de_chauffe`. Le relais claque, la LED du module relais et la LED jaune s'allument, et le multimètre bipe. Éteindre : tout revient au repos.
3. **Relâchement franc** : le switch éteint, mesurer la tension entre `IN1` et `VCC`. Elle doit être proche de 0 V, et le relais ne doit pas vibrer.
4. **Watchdog**, avec un délai réduit à 1 min, puis reflasher avec la valeur normale :
   ```sh
   esphome -s watchdog_timeout_min 1 run climate.yaml
   ```
   Désactiver l'automatisation « Chauffage : pilotage chaudière », sans quoi son keep-alive relancerait la demande. Allumer le switch une seule fois à la main. Entre 1 min et 1 min 30 plus tard, le relais s'ouvre, la LED rouge reste fixe et le journal affiche `Aucune confirmation de demande…`. Rallumer le switch éteint la LED rouge.
5. **Coupure du Wi-Fi**, en éteignant la box ou en éloignant l'ESP : la LED rouge clignote vite et la verte s'éteint. Si le relais était fermé, le watchdog l'ouvre au bout de 15 min.
6. **Coupure de courant relais fermé** : débrancher puis rebrancher l'USB. Le relais reste ouvert au redémarrage, puis HA le referme au keep-alive suivant (5 min au plus).
7. **Durée** : laisser tourner une nuit avec l'automatisation active. Vérifier `sensor.chaudiere_temps_de_chauffe_aujourd_hui`, et que l'uptime de l'ESP ne repart jamais à zéro.

### Résultats du 8 décembre 2026

Firmware 0.3.0, ESPHome 2026.11.2. Les commandes ont été envoyées depuis un Mac par l'API native ESPHome (`aioesphomeapi`), avec HA connecté.

| Essai | Résultat |
|---|---|
| Commande du relais (2 et 30 s) | ✅ Claquement franc à la fermeture et à l'ouverture. `VCC` en 3,3 V suffit. |
| Watchdog (délai réduit à 1 min) | ✅ Relais ouvert 68,6 s après l'unique `turn_on`, journal `Aucune confirmation de demande depuis 1 min`, LED rouge fixe |
| Coupure de courant relais fermé | ✅ Pas de claquement au redémarrage, écran « arret », switch OFF |
| Écran I²C | ✅ Détecté à l'adresse `0x3C` |
| Wi-Fi | Signal de −57 dB sur table |
| Coupure du Wi-Fi | Non testé |
| Durée (nuit du 8 au 9 déc.) | ✅ Package HA installé, demande simulée par `input_boolean.vtherm_demande_chaudiere`. Relais fermé sans interruption de 23:56 à 09:42 (9 h 45) : les confirmations toutes les 5 min ont empêché le watchdog de se déclencher. Aucune perte de connexion avec HA. Compteur de temps de chauffe juste, et remis à zéro à minuit. |

### Résultats du 12 décembre 2026

Firmware 0.5.0, ESPHome 2026.11.3, flashé par OTA. Bouton KY-040 câblé avec le `+` au 3V3.

| Essai | Résultat |
|---|---|
| Rotation du bouton | ✅ Chaque cran change de page, avec `resolution: 1` et `CLK` sur GPIO32, `DT` sur GPIO33 |
| Appui sur le bouton (défilement des pièces, forçage) | Non testé |

### Résultats du 13 décembre 2026 : raccordement à la chaudière

Firmware 0.5.0, puis 0.5.1 et 0.5.2, ESPHome 2026.11.3. Les fils de l'ancien thermostat sont sur K1 : le marron sur `COM`, le bleu sur `NO` (voir le relevé plus bas).

| Essai | Résultat |
|---|---|
| Premier essai, ESP sur un bloc d'alimentation autonome | ❌ Relais fermé, LED jaune allumée, mais **bourdonnement continu** dans le boîtier, qui s'arrête dès que le relais s'ouvre. Relais coupé par sécurité. Cause : `GND` du relais sur la broche `CMD` de l'ESP (voir le dépannage) |
| Même câblage, sur un bon chargeur USB-C | ❌ L'ESP redémarre à chaque fermeture de K1. K2 bourdonne sans redémarrage |
| `GND` du relais remis sur une broche `GND` de l'ESP | ✅ Clac net, plus de bruit, pas de redémarrage |
| Wi-Fi sur place | ⚠️ −64 à −73 dBm, contre −57 sur table. En 0.5.0, l'ESP est devenu injoignable au bout de quelques minutes, LED verte clignotante. En 0.5.1, avec `power_save_mode: none` : pas de nouvelle perte constatée pendant le suivi |
| Mise à jour par le Wi-Fi (0.5.2) | ✅ L'écran affiche la progression puis « Redémarrage... ». Envoi en 10 à 21 s |
| Appui sur la page Forçage | ❌ Puis ✅ : refusé par HA tant que l'option « Autoriser l'appareil à effectuer des actions Home Assistant » n'était pas cochée |
| Première chauffe, par le forçage | ✅ Relais fermé à 18:31:08, la chaudière démarre, aucun bruit dans le boîtier |

### Dépannage

| Symptôme | Cause probable |
|---|---|
| Le relais ne colle jamais, la LED du module reste éteinte | `IN1` et `VCC` inversés, ou `VCC` non relié au 3V3 |
| La LED du module s'allume mais le relais ne claque pas | `JD-VCC` non alimenté, ou masse du connecteur d'alimentation absente |
| Le relais reste collé ou vibre quand il devrait être ouvert | Cavalier JD-VCC encore en place, avec `VCC` en 5 V |
| Le relais colle mal en 3,3 V : LED du module faible, claquement aléatoire | Courant d'opto trop faible sur ce lot. Remplacer la résistance d'entrée de 1 kΩ (marquée `102`) par environ 470 Ω, ou piloter `IN1` par un transistor NPN |
| L'ESP redémarre quand le relais colle | Chute de tension : chargeur USB trop faible ou câble trop long et fin |
| Le relais bourdonne au lieu de claquer, le bruit s'arrête quand il s'ouvre ; ou l'ESP redémarre dès que le relais est commandé, même sur un bon chargeur | `GND` du relais sur la broche `CMD` de l'ESP au lieu d'un `GND`. Le courant de la bobine repart par la ligne de la mémoire flash : il est haché, d'où le bourdonnement, et il perturbe la lecture du programme, d'où les redémarrages. Constaté le 13 décembre 2026, en suivant la sérigraphie de l'adaptateur. Vérifier au multimètre, en mode continuité, que le `GND` du relais va à une patte `GND` de l'ESP |
| LED verte qui clignote lentement, ESP introuvable sur le réseau (ni ping ni mDNS), alors que la page Système de l'écran affiche un signal Wi-Fi | Signal faible et économie d'énergie du Wi-Fi : la radio dort entre deux balises de la box, en rate, et l'ESP reste « connecté » sans plus rien recevoir. Corrigé en 0.5.1 par `power_save_mode: none`. En attendant le flash, débrancher et rebrancher l'ESP le fait revenir |
| L'appui sur la page Forçage ne fait rien, le journal de HA affiche `Service call input_boolean.toggle … rejected` | Option « Autoriser l'appareil à effectuer des actions Home Assistant » non cochée dans l'intégration ESPHome (voir chauffage.md, § 1). Depuis la 0.5.3, l'écran affiche « Refusé par HA » |
| L'ESP redémarre à chaque fermeture du relais, l'écran se fige (`I2C hardware timeout` au démarrage suivant), une mise à jour OTA est annulée (`OTA rollback detected`) | Alimentation par le port USB d'un ordinateur : il ne tient pas l'appel de courant de la bobine en plus de l'écran et des LEDs. Constaté le 12 décembre 2026 sur le port USB d'un Mac. Avec le chargeur USB, six fermetures sans un seul redémarrage. Pour lire le journal série, débrancher le relais (`JD-VCC`), ou couper la demande dans HA |

## Raccordement à la chaudière De Dietrich MS 24 BIC

> **Source.** Notice d'installation De Dietrich **MS 24 BIC / MS 24 BIC FF**, réf. 71.06199.02 : § 17 et 18 (p. 14, figure 9), § 21 et 22 (p. 18–19), schéma de câblage de la 24 BIC (§ 35, p. 28). La « 24 BIC » est la version à chambre ouverte (thermostat de fumées), la « 24 BIC FF » la version à ventouse. Le raccordement du thermostat est le même pour les deux.

### Ce que dit la notice

- **Bornier** : le thermostat d'ambiance se branche sur les **bornes 1 et 2 du bornier d'alimentation**. Sur la figure 9, les bornes sont dans cet ordre : `2 1 ⏚ N L`.
- **Shunt** : en sortie d'usine, un pontage relie les bornes 1 et 2, et la chaudière chauffe alors en permanence. § 18 : « enlever le pontage entre les bornes (1) et (2) ; passer le câble à deux fils dans le passe-câble et effectuer le raccordement au bornier. »
- **Tension : 230 V.** La notice ne donne pas de valeur explicite pour les bornes 1-2. Mais sur le schéma de câblage (p. 28), elles sont sur le même bornier que l'arrivée « ~230V », et leurs deux fils noirs vont au connecteur X3 de la carte, celui de la pompe et de la vanne trois voies. La notice de la MPX, de la même gamme, l'écrit en toutes lettres : « Les connexions sur le bornier M1 sont à haute tension (230 V). » **On traite donc ce contact comme du 230 V.**
- **Accès** (§ 17) :
  1. couper l'alimentation par l'interrupteur bipolaire ;
  2. dévisser les deux vis qui fixent le tableau de commande ;
  3. faire basculer le tableau ;
  4. enlever le couvercle du bornier.

  Le bornier contient des fusibles rapides de 2 A.
- **Mode de la chaudière** : le contact du thermostat ne commande que le chauffage. Le sélecteur doit être sur **Hiver** (chauffage + eau chaude) ou **Chauffage seulement**. En mode Été, la chaudière ne produit que l'eau chaude, quel que soit l'état du relais.
- **Eau chaude** : le ballon intégré est géré par sa propre sonde. Le relais n'a donc **aucun effet sur l'eau chaude**, qui reste disponible même si HA ou l'ESP sont en panne.
- **Protections de la chaudière** (§ 21 et 22) :
  - **post-circulation** : la pompe tourne encore **180 s** après l'ouverture du contact du thermostat ;
  - **délai avant rallumage**, paramètre `F11`, de 0 à 10 min, **3 min** par défaut : un anti-court-cycle intégré à la chaudière ;
  - **antigel** : sous **5 °C** de température de départ, le brûleur chauffe jusqu'à environ **30 °C**. Il faut que la chaudière soit alimentée en électricité et en gaz, et qu'elle ait sa pression. Ce dispositif protège la chaudière et le circuit, pas la maison ;
  - **by-pass automatique** avec clapet anti-retour (repère 29 du schéma hydraulique). Il évite la surpression quand toutes les têtes thermostatiques sont fermées ;
  - **anti-blocage** : la pompe tourne 10 s et la vanne trois voies fait un cycle toutes les 24 h, sans demande de chauffe.

### Conséquences pour le projet

Le contact `COM`/`NO` du relais va **couper la phase du thermostat d'ambiance, en 230 V**. Le relais le supporte (10 A sous 250 V~ pour un courant réel de quelques milliampères), et le 230 V nettoie ses contacts à chaque fermeture : l'oxydation sous faible courant ne pose plus problème. Par contre :

- **Ne pas utiliser de relais statique (SSR) ni de triac.** Ils laissent passer un faible courant même ouverts, ce qui peut suffire à déclencher une demande sur une entrée 230 V.
- **Le proto sur breadboard ne doit jamais recevoir de 230 V.** Les essais sur table se font au multimètre, comme décrit plus haut.
- **Pour l'installation définitive :**
  - Tout mettre dans un **boîtier fermé et isolant** : le boîtier imprimé décrit dans [boitier.md](boitier.md), ou une boîte de dérivation du commerce.
  - **Séparer physiquement** les fils 230 V, qui ne vont qu'au bornier `COM`/`NO` du relais, de l'ESP32 et des LEDs.
  - **Bloquer les câbles** avec des presse-étoupes ou des serre-câbles, pour qu'un fil arraché ne puisse pas toucher la partie basse tension.
  - Utiliser du câble souple 2 × 0,75 mm² **adapté au 230 V** (H05VV-F), pas du fil de breadboard.
  - Sur ces modules bleus, le 230 V passe à quelques millimètres de la partie basse tension. Si le module n'a pas de fente d'isolation entre les deux, envisager un relais d'interface sur rail DIN (bobine 5 V) dans un coffret. Il reste piloté par le même GPIO, via le module actuel ou un transistor.
- **Alimentation de l'ESP** : le plus simple est un chargeur USB sur une prise voisine. Éviter de prendre le 230 V sur le bornier d'alimentation de la chaudière : les fusibles de 2 A de la chaudière protégeraient alors aussi l'ESP, et on ajouterait du câblage dans la chaudière.

### Où placer le boîtier

L'ancien thermostat d'ambiance (en panne) est relié à la chaudière par **2 fils qui arrivent déjà aux bornes 1 et 2 du bornier d'alimentation**. Deux options :

| Option | Avantages | Inconvénients |
|---|---|---|
| **A. À la place de l'ancien thermostat**, au mur, au bout du câble existant | Aucun travail dans la chaudière : on raccorde ses 2 fils à `COM`/`NO`. Le Wi-Fi est souvent meilleur dans la pièce de vie. Les LEDs restent visibles. | Il faut une prise à proximité pour le chargeur USB, ou une alimentation 230 V → 5 V encastrée, plus délicate à installer. Le 230 V arrive dans le boîtier mural. |
| **B. Près de la chaudière** | Proche du bornier, et accessible pour la maintenance. | Il faut ouvrir la chaudière et retirer les fils de l'ancien thermostat du bornier d'alimentation. Le Wi-Fi est parfois faible en chaufferie. Le local est chaud. |

L'option A est la plus simple si une prise est disponible près de l'ancien thermostat.

### Relevé de l'ancien thermostat et correspondance sur K1

Relevé le 13 décembre 2026, d'après des photos du dos de l'ancien thermostat et du module relais.

**Ancien thermostat.** Son bornier a 3 bornes, avec un contact sec repéré `R`, `C` et `T`. L'étiquette indique « 230V~50Hz – Max 5A, Cos phi=1 » : c'est bien un contact qui coupe du 230 V, comme la notice de la chaudière le laissait supposer. Il n'y a ni neutre ni alimentation sur ce bornier, seulement les 2 fils de la boucle de la chaudière.

| Borne | Repère | Rôle | Fil |
|---|---|---|---|
| 1 | `R` | Repos : fermé avec `C` au repos | rien |
| 2 | `C` | Commun | marron |
| 3 | `T` | Travail : fermé avec `C` quand il demande du chauffage | bleu |

Le thermostat utilise donc `C`/`T`, un contact ouvert au repos qui se ferme à la demande. C'est la même logique que `COM`/`NO` sur le relais, avec `inverted: true` et `restore_mode: ALWAYS_OFF` dans `climate.yaml`.

**Bornier de K1 sur le module.** C'est le bornier de droite quand on regarde le module de face, vis vers soi et relais derrière. La sérigraphie « K1 » est juste en dessous, et il est du côté de `IN1`. Le dessin du contact imprimé sous le bornier relie la borne du milieu à celle de droite au repos.

| Position (vu de face) | Borne du relais | Fil de l'ancien thermostat |
|---|---|---|
| Gauche, contre la séparation entre les deux borniers | `NO` | bleu (ancienne borne 3, `T`) |
| Milieu | `COM` | marron (ancienne borne 2, `C`) |
| Droite, côté bord de la carte | `NC` | rien (comme l'ancienne borne 1, `R`) |

L'ordre des bornes change selon les fabricants : **vérifier au multimètre avant de brancher**, module débranché du 230 V, en mode continuité :

- relais au repos : continuité entre le milieu et la droite, et pas entre le milieu et la gauche ;
- relais collé (demande allumée depuis HA) : l'inverse.

L'extrémité du fil bleu est effilochée : la recouper, la redénuder sur 6 à 8 mm et la sertir dans un embout avant de la serrer dans le bornier. Un brin libre à 230 V ne doit pas pouvoir toucher la partie basse tension.

### Procédure de raccordement (option A)

1. Laisser le proto passer les essais sur table, en particulier le watchdog et la coupure de courant.
2. **Couper le disjoncteur de la chaudière.** L'interrupteur en façade de la chaudière ne suffit pas.
3. Déposer l'ancien thermostat. Repérer ses 2 fils et vérifier au testeur qu'aucun n'est sous tension.
4. Raccorder ces 2 fils au bornier du relais 1 : le marron sur `COM`, le bleu sur `NO`, comme sur l'ancien thermostat (voir le relevé ci-dessus). **Rien sur `NC`.** Il n'y a pas de polarité.
5. Refermer le boîtier, rétablir le courant, puis vérifier dans l'ordre :
   - sélecteur de la chaudière sur Hiver ou Chauffage seulement ;
   - relais ouvert : la chaudière ne chauffe pas, avec le shunt toujours retiré ;
   - demande depuis HA : la chaudière démarre après son temps d'allumage ;
   - fin de la demande : le brûleur s'arrête, puis la pompe tourne encore 180 s (post-circulation). Une nouvelle demande n'allume le brûleur qu'après le délai `F11` (3 min par défaut).
6. Vérifier le Wi-Fi sur place avec le capteur `Signal Wi-Fi` (viser mieux que −75 dBm). Près de la chaudière, le signal est de −64 à −73 dBm : c'est ce qui a imposé `power_save_mode: none` (0.5.1).

En cas de doute sur le 230 V, faire valider ou réaliser le raccordement final par un électricien. Les essais sur table, eux, ne présentent aucun risque.

## Canal 2 du module

Il n'est pas câblé. `IN2` en l'air laisse le relais 2 au repos. On peut s'en servir plus tard, par exemple pour un circulateur ou une autre zone.
