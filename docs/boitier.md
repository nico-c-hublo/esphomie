# Boîtier imprimé de l'interface chaudière

Complète [chauffage-cablage.md](chauffage-cablage.md). Rédigé le 11 décembre 2026.

Modèle : [`hardware/boitier_chaudiere.scad`](../hardware/boitier_chaudiere.scad), paramétrable sous OpenSCAD.

## Pourquoi un boîtier à deux compartiments

Le contact `COM`/`NO` du relais coupe la phase du thermostat d'ambiance, en **230 V** (voir chauffage-cablage.md, § « Raccordement »). Le boîtier doit donc :

- **séparer** le 230 V de l'ESP32 par une cloison pleine hauteur, pour qu'un fil qui se détache du bornier ne puisse pas toucher la basse tension ;
- **retenir le câble 230 V** par une bride ou un presse-étoupe, pour qu'une traction ne l'arrache pas du bornier ;
- **ne s'ouvrir qu'avec un outil** : le couvercle est tenu par 6 vis ;
- **se fixer au mur sans vis dans le compartiment 230 V** : les vis passent dans deux oreilles extérieures.

## LEDs et écran : les deux, chacun son rôle

En 0.4.0, l'écran OLED SH1106 avait été retiré au profit des 3 LEDs : allumé 24 h/24, il marquait, et il n'affichait que « chauffe » / « arrêt ». En 0.5.0, il revient **en plus des LEDs**, avec un bouton rotatif :

| | Module 3 LEDs « feu tricolore » | Écran OLED + bouton rotatif |
|---|---|---|
| Rôle | Voyant permanent, lisible d'un coup d'œil | Détail à la demande |
| Ce qu'il montre | Demande de chauffe, connexion HA, Wi-Fi perdu, watchdog déclenché | 7 pages : accueil, présence, journée, pièces, historique 24 h, forçage, système (voir chauffage.md, « Écran et bouton rotatif ») |
| Allumé | Toujours | Seulement après un geste sur le bouton, 30 s. Il ne reste pas assez allumé pour marquer. |
| Boîtier | 3 trous de 8,4 mm en colonne et deux plots | Fenêtre de 31 × 16 mm avec 4 plots, et un trou de 7,4 mm avec deux plots pour le bouton |
| Câblage | 3 fils et une masse | Bus I²C à 4 fils, et 5 fils pour le bouton |
| Firmware | Inchangé | Polices stockées dans `fonts/`, plus de téléchargement à la compilation |

Les LEDs restent la référence en cas de problème : elles ne dépendent ni de HA ni de l'écran. Pour un couvercle sans écran ni bouton, passer `oled = false` dans le modèle.

## Carte support : adaptateur à borniers ou plaque pastillée

Les deux cartes disponibles :

| | « ESP32 Terminal Adapter » 38 broches (66,2 × 78,5 mm) | Plaque pastillée 5 × 7 cm (18 × 24 trous) |
|---|---|---|
| Montage | L'ESP32 s'enfiche, les fils se vissent sur 2 × 19 borniers | Barrettes femelles à souder, fils soudés |
| Démontage de l'ESP32 | Immédiat | Immédiat si on soude des barrettes femelles |
| Fiabilité des contacts | Bonne, avec des embouts de câblage | Très bonne |
| Encombrement du boîtier | 164 × 113 mm : il faut de la place pour les fils des borniers | Environ 147 × 105 mm |
| Réglage dans le modèle | `lv_board = "adaptateur"` (défaut) | `lv_board = "plaque_5x7"`, vis M2 |

**Recommandé : l'adaptateur à borniers.** Tout se visse ou s'enfiche, rien n'est à souder, et on peut changer l'ESP32 sans outil. La plaque pastillée donne un boîtier plus compact, au prix d'une demi-heure de soudure.

L'adaptateur a deux rangées de connecteurs femelles de chaque côté. Le DevKit v4 s'enfiche dans les deux rangées **écartées de 25,4 mm**, a priori les deux intérieures : vérifier à la règle avant d'enficher. Les rangées extérieures restent libres : leurs prises femelles reçoivent les fils Dupont (voir chauffage-cablage.md, « Raccordement sur l'adaptateur à borniers »).

Dans le boîtier, l'adaptateur est posé **borniers à gauche et à droite**, l'ESP32 debout avec l'antenne en haut et la prise USB en bas :

- côté cloison, le rang `5V … 3V3` : `3V3`, `5V` et `GND` pour le module relais, `P25`, `P26` et `P27` pour les LEDs, `P32`, `P33` et `P14` pour le bouton rotatif ;
- côté droit, le rang `CLK … GND` : `P17` (commande du relais), avec un fil qui passe au-dessus de l'ESP32, et `P21` / `P22` pour l'écran.

## Vue d'ensemble

Vu de face, couvercle retiré. Dimensions extérieures avec l'adaptateur : **164 × 113 × 37 mm**, plus deux oreilles de 15 mm de chaque côté. OpenSCAD affiche les cotes exactes dans la console (`echo`).

```
  ┌──────────────────────────────────┬──┬─────────────────────────────┐
  │ ◎                                │◎ │ (LEDs, écran : couvercle)  ◎ │
  │                                  │  │  ┌───────────────────────┐   │
  │            ┌───────────────────┐ │  │  │ carte support         │   │
  │          ┌─┤  relais           │ │  │  │b     ┌───────┐       b│   │
  │ ◄ fils   │b│                   │ ╞══╪══╡o     │ESP32  │       o│   │
  │   230 V  │o│                   │ │  │  │r     │antenne│       r│   │
  │          └─┤  relais           │ │  │  │      └───────┘        │   │
  │  ◎[bride]◎ └───────────────────┘ │  │  └───────────────────────┘   │
  │   (fente arrière)                │  │          [collier]           │
  │ ◎                                │◎ │                            ◎ │
  └────(presse-étoupe)───────────────┴──┴────────[encoche USB]────────┘
         compartiment 230 V         cloison     basse tension
```

![Boîtier ouvert, cartes en transparence : relais en bleu, adaptateur et ESP32 en vert, bride en orange](img/boitier_iso.png)

![Face avant du couvercle](img/boitier_couvercle.png)

- **Compartiment 230 V**, à gauche : le module relais est posé borniers à gauche (`bo`), face à l'arrivée du câble. Ses borniers sont sur le petit côté de la carte (38 mm), et son connecteur basse tension à picots droits sur le bord opposé, côté cloison.
- **Cloison** : une encoche de 14 × 10 mm en haut laisse passer les 4 fils `VCC`, `IN1`, `JD-VCC` et `GND`. Deux nervures du couvercle viennent l'encadrer.
- **Compartiment basse tension**, à droite : l'ESP32 est debout, antenne en haut. Rien de métallique ne doit se trouver devant l'antenne.
- **Couvercle** : en haut, la fenêtre de l'écran, chanfreinée côté face avant. À droite, le module LEDs en colonne comme un feu tricolore, avec la légende gravée à gauche de chaque LED (« Alarme », « Chauffe », « HA »). En bas à gauche, le bouton rotatif. Un pictogramme « 230 V » est gravé au-dessus du compartiment 230 V.
  - Le **module LEDs** est debout contre la paroi droite, LED rouge en haut et broches vers le bas. Sa carte est en T : une tête de 13 mm de large qui porte les LEDs, un col étroit, puis un pied de 21,5 mm percé de deux trous, d'où sort le connecteur coudé. Ses LEDs traversent le couvercle et dépassent de 2 mm. Le pied se visse sur deux plots sous le couvercle, à 8 mm au-dessus des borniers de droite, à l'écart de l'ESP32. Ses 4 fils traversent au-dessus de l'ESP32 vers GPIO25 à 27, côté cloison, comme celui de GPIO17 en sens inverse.
  - L'**écran** est vissé sous le couvercle sur 4 plots de 3 mm, verre contre le couvercle, entre la cloison et le module LEDs, assez à gauche pour que sa fenêtre laisse 2 mm aux légendes des LEDs. Son connecteur, en haut, tombe au-dessus de l'antenne et non de l'ESP32.
  - Le **bouton** est au-dessus des borniers de gauche, broches vers le haut, à l'inverse de la position où il a été mesuré. Sa carte se visse sur deux plots de 7 mm, la hauteur du corps de l'encodeur, et l'écrou serre le canon sur le couvercle. L'ergot anti-rotation tombe dans une cuvette du couvercle : rien à couper. La carte reste sous le bas de l'ESP32, et son connecteur à gauche de l'ESP32. Il reste environ 8 mm entre la carte et le haut des borniers.

### Arrivée du câble 230 V

Paramètre `hv_entry` :

| Valeur | Usage |
|---|---|
| `arriere` (par défaut) | Option A de chauffage-cablage.md : le boîtier remplace l'ancien thermostat, et les fils sortent du mur derrière lui. Fente de 16 × 10 mm dans le fond, à placer face à la sortie des fils. |
| `presse_etoupe` | Câble apparent qui arrive par le dessous. Trou de 16,3 mm pour un presse-étoupe M16 × 1,5, câble de 4 à 8 mm. |
| `les_deux` | Les deux ouvertures. Celle qui ne sert pas doit être bouchée. |

Dans tous les cas, la **bride** plaque le câble sur le fond juste devant les borniers. Sa languette serre tout ce qui fait plus de 2,5 mm d'épaisseur, que ce soit un câble gainé ou deux fils côte à côte.

## Cotes mesurées

Toutes les cartes ont été mesurées au pied à coulisse le 12 décembre 2026, et les valeurs reportées au début du fichier `.scad`. Pour une autre carte, reprendre ces cotes et les corriger.

| Carte | Cotes retenues | Paramètres |
|---|---|---|
| Module relais 2 canaux | Carte 38 mm le long des borniers × 50 mm de profondeur. Trous Ø 3 à 3 mm des bords. Relais de 15,5 mm de haut. Borniers de 8,5 × 10 mm, en retrait de 4,5 mm du bord. Connecteur basse tension à picots droits, 8,5 mm, sur le bord opposé aux borniers. K1 est le relais du bas. Soudures : 2 mm | `relay_pcb`, `relay_holes`, `relay_h`, `relay_term`, `relay_term_inset`, `relay_header_h` |
| Adaptateur à borniers | Carte 66,2 × 78,5 mm, trous Ø 3,5 à 3 mm des bords. Borniers de 7 × 9 mm sur 67 mm de long, en retrait de 5,5 mm du bord. ESP32 enfiché : prise USB à 33 mm du bord gauche, bas de l'ESP32 à 14,5 mm du bas de la carte, point le plus haut à 17,5 mm au-dessus de la carte. Soudures : 1,5 mm | `lv_pcb`, `lv_holes`, `lv_term`, `lv_term_inset`, `esp_usb_x`, `esp_y0`, `esp_top` |
| Écran SH1106 1,3" | Carte 35,4 × 33,5 mm, trous Ø 3 à 30,4 × 28,4 mm d'entraxe. Verre 35 × 22 mm à 6 mm du haut de la carte, face avant à 3 mm au-dessus de la carte. Zone allumée 29,4 × 14,7 mm, centrée en largeur, à 7,9 mm du haut. Picots droits au dos. Composants au dos : 1,5 mm | `oled_pcb`, `oled_holes`, `oled_win`, `oled_win_dy`, `oled_glass`, `oled_glass_t`, `oled_back_h` |
| Module LEDs | Carte en T : tête 13 × 35 mm, col 5 × 10 mm (12 mesuré, à revérifier), pied 21,5 × 8,5 mm. LEDs Ø 8 (collerette Ø 9) à 11 mm d'entraxe, LED rouge à 5,5 mm du haut. 12,5 mm du dessous de la carte au sommet des LEDs. Deux trous Ø 3 à 15 mm d'entraxe, à 5,5 mm du bas du pied (pas centrés), et leur ligne à 42,5 mm du centre de la LED rouge. Connecteur coudé dans le plan, broches marquées G, Y, R, GND de gauche à droite | `led_d`, `led_collar_d`, `led_pitch`, `led_head`, `led_neck`, `led_foot`, `led_top`, `led_mod_h`, `led_holes` |
| Bouton KY-040 | Carte 19 × 26 mm. Mesuré broches en bas : axe à 16 mm du bas et 11 mm de la gauche, deux trous Ø 3 à 2,5 mm du bord gauche, à 4,5 et 21,5 mm du bas. Canon M7 de 7 mm, écrou de 2 mm et rondelle de 0,5 mm. Corps de 12,5 mm de côté et 7 mm de haut. Axe de 6 mm à méplat, 13 mm au-delà du canon. Ergot à 5,8 mm de l'axe, du côté opposé aux broches (7,8 mesuré : cuvette trop loin de 2 mm au premier essai). Connecteur coudé dans le plan, centré à 11,5 mm de la gauche | `enc_pcb`, `enc_axis`, `enc_body`, `enc_body_h`, `enc_holes`, `enc_tab`, `enc_header_x` (cotes du bouton converties pour sa position dans le boîtier, broches en haut) |

Il reste deux réglages à ajuster sans pied à coulisse :

| Paramètre | Quoi | Défaut |
|---|---|---|
| `term_gap` | Place devant les borniers du relais. L'augmenter pour du fil rigide de 1,5 mm² | 26 mm |
| `inner_h` | Hauteur utile sous le couvercle. Avec les cotes mesurées, l'ESP32 monte à 24,1 mm au-dessus du fond intérieur, sous l'écran | 32 mm |

Pour vérifier : `part = "assemblage"` affiche les cartes en transparence (bleu : relais, vert : support et ESP32, bleu nuit : écran, gris : bouton, noir : module LEDs). Leurs dimensions doivent tenir sans toucher les colonnes ni la cloison. `part = "controle"` calcule les chevauchements, couvercle monté : OpenSCAD doit répondre « Current top level object is empty ».

## Impression

| Réglage | Valeur |
|---|---|
| Matière | **PETG** ou ASA. Le PLA se déforme dès 55 °C environ : à éviter près de la chaudière. |
| Couche | 0,2 mm |
| Parois | 6 périmètres pour le boîtier : ses parois de 2,4 mm sont alors pleines. 2 pour le couvercle (voir ci-dessous) |
| Remplissage | 25 % |
| Supports | Aucun |
| Orientation | Déjà faite dans le modèle : boîtier sur le fond, couvercle face avant sur le plateau (gravures côté plateau), bride à plat |

### Finition de la face avant du couvercle

Le couvercle s'imprime face avant sur le plateau, sans supports : la face avant est la première couche, et les gravures (0,6 mm, soit 3 couches) sont des creux dans les premières couches. Le premier essai a montré trois défauts : un halo de périmètres autour de chaque lettre, le petit texte bouché, et des zones brillantes arrachées par la buse. Le modèle en tient compte (textes en gras, traits de 0,6 mm au moins, chanfrein de 0,5 mm sur le bord de la face pour le pied d'éléphant). Le reste se règle dans le trancheur.

Réglé pour une Prusa MK4S, buse HF 0,4, profils « 0.20mm STRUCTURAL @MK4S 0.4 » et « Overture PETG @MK4S HF0.4 ». Ces profils ont déjà une première couche de 0,2 mm (les gravures de 0,6 mm tombent pile sur 3 couches), 2 périmètres, des ponts fins (Thick bridges décoché), une face en Monotonic, la compensation du pied d'éléphant à 0,2 mm et le ventilateur coupé sur les 3 premières couches. Il ne reste à changer que :

| Réglage PrusaSlicer (mode Expert) | Profil | Couvercle | Pourquoi |
|---|---|---|---|
| Print Settings › Layers and perimeters › Perimeters, sur les couches gravées seulement | 2 | **1** de 0 à 0,6 mm | Chaque lettre est entourée de ses périmètres, qui tournent autour d'elle alors que la face est remplie en lignes droites : c'est le halo. Un seul le réduit de moitié. Clic droit sur l'objet › Height range Modifier, plage 0 – 0,6 mm |
| Print Settings › Speed › First layer speed | 40 mm/s | **20 mm/s** | Contours des lettres plus précis, écrasement plus régulier |
| Print Settings › Advanced › Extrusion width › First layer | 0,5 mm | **0,45 mm** | Des lignes plus fines referment moins les petites lettres |
| Print Settings › Infill › Fill angle | 45° | 0° (facultatif) | Lignes de la face parallèles aux textes plutôt qu'en diagonale |
| Filament Settings › Cooling › Bridges fan speed | 40 % | 60 % (facultatif) | Fond des lettres (pont de la 4e couche) mieux tendu |

Le couvercle garde les 2 périmètres du profil au-dessus de 0,6 mm (pas les 6 du boîtier). Les autres réglages de Print Settings s'ajoutent au couvercle seul. Ceux de Filament Settings valent pour tout le plateau : imprimer le couvercle seul.

Côté imprimante : la MK4S mesure la hauteur de la buse elle-même, pas de Live Adjust Z à régler. Mais une buse encrassée de PETG fausse cette mesure : la nettoyer avant l'impression. Dégraisser le plateau au liquide vaisselle (les traces de doigts donnent des zones ternes). Une plaque en PEI texturé donne une face mate et régulière qui cache les lignes, et le PETG s'en décolle sans l'abîmer.

`hardware/stl/couvercle.3mf` est le projet PrusaSlicer tout prêt : ces réglages, supports désactivés, et les deux changements de couleur ci-dessous. Il contient sa propre copie du maillage : après une modification du modèle, réimporter `couvercle.stl` dedans.

Pour des lettres en couleur : dans l'aperçu, monter le curseur vertical sur la couche de **0,80 mm** (la première au-dessus des gravures) et cliquer sur le **+** pour insérer un changement de filament (M600), puis faire de même sur **1,60 mm** pour revenir à la couleur de départ. Le fond des gravures est alors fait de 4 couches de la deuxième couleur (0,8 mm, assez pour qu'elle soit franche), et la tranche du couvercle n'en garde qu'un liseré. À chaque pause, purger jusqu'à ce que la nouvelle couleur sorte franche.

Les STL du réglage par défaut (adaptateur à borniers, entrée par l'arrière) sont dans `hardware/stl/`. Après une modification des cotes, les régénérer :

```sh
cd hardware
openscad -D 'part="boitier"'   -o boitier.stl   boitier_chaudiere.scad
openscad -D 'part="couvercle"' -o couvercle.stl boitier_chaudiere.scad
openscad -D 'part="bride"'     -o bride.stl     boitier_chaudiere.scad
```

Pour une plaque pastillée : ajouter `-D 'lv_board="plaque_5x7"'` à la commande du boîtier.

Les gravures utilisent la police Liberation Sans. Si elle n'est pas installée, OpenSCAD en prend une autre, un peu plus large : les légendes des LEDs ont la place de s'allonger vers la gauche.

Vérifié le 12 décembre 2026 avec OpenSCAD 2021.01, avec les cotes mesurées : les trois pièces sont des solides fermés et valides, et `part = "controle"` est vide. Ni les cartes, ni la bride, ni les LEDs ne touchent le boîtier ou le couvercle. Le couvercle ne fait que se poser sur le haut des parois. Le contrôle compte l'ESP32 sur toute sa hauteur (17,5 mm), la fiche micro-USB, et des fils Dupont sur tous les connecteurs, le cas le plus encombrant.

Conseil : imprimer d'abord le couvercle seul, puis un essai rapide du boîtier à 2 ou 3 couches de hauteur. On vérifie ainsi l'emboîtement et la position des entretoises avant la vraie impression.

## Visserie et petit matériel

| Quantité | Pièce | Usage |
|---|---|---|
| 6 | Vis M3 × 10 tête fraisée | Couvercle. Elles se taraudent dans les colonnes. Pour des inserts à chaud M3, passer `post_hole` à 4,0. |
| 4 | Vis M3 × 6 | Module relais. Ses trous font 3 mm : la vis M3 passe juste. Sinon, prendre des M2,5 × 6 |
| 4 | Vis M3 × 6 (M2 × 6 pour la plaque pastillée) | Carte support |
| 2 | Vis M3 × 16 | Bride du câble 230 V |
| 2 | Vis Ø 4 mm + chevilles | Fixation murale, par les oreilles |
| 1 | Collier de serrage de 2,5 à 3,6 mm de large | Câble USB, sur l'ancrage prévu au fond |
| 1 | Module LEDs « feu tricolore » rouge, jaune, verte | Voyants |
| 2 | Vis M2 × 6 autotaraudeuses | Module LEDs, sur ses deux plots |
| 1 | Écran OLED SH1106 1,3" I²C, 4 broches | Écran |
| 4 | Vis M2 × 4 autotaraudeuses | Écran, sur ses plots. Pas plus long : la vis sortirait en face avant |
| 1 | Module bouton rotatif KY-040, avec son écrou M7 et sa rondelle | Bouton |
| 2 | Vis M2 × 6 autotaraudeuses | Bouton, sur ses deux plots |
| 1 | Bouton de 15 à 20 mm de diamètre, pour axe de 6 mm à méplat (en D) | Bouton. L'axe dépasse de 13 mm au-dessus du canon |
| 14 | Fils Dupont mâle-femelle | Mâle dans les prises femelles de l'adaptateur, femelle sur les modules : module relais (4), module LEDs (4), écran (3) et bouton (3) |
| 3 | Fils Dupont femelle, ou fils souples, dénudés côté ESP32 | Sur les bornes à vis, fils en plus d'une même broche : `3V3` vers `VCC` de l'écran et vers `+` du bouton, `GND` vers `GND` du bouton. Voir chauffage-cablage.md, « Raccordement sur l'adaptateur à borniers » |
| 2 | Embouts simples : un de 0,34 ou 0,5 mm², un de 0,25 à 0,5 mm² | Le premier reçoit les deux fils du `3V3` (écran et bouton), torsadés ensemble. Le second, le fil `GND` du bouton |
| 2 | Embouts de câblage 0,75 mm² | Fils souples 230 V, si câble H05VV-F |
| 1 | Presse-étoupe M16 × 1,5 avec écrou (option `presse_etoupe`) | Câble 230 V apparent |

## Montage

1. **Câble USB** : le passer dans l'encoche du bas, l'attacher sur l'ancrage avec le collier, puis le brancher sur l'ESP32.
2. **Carte support** : la visser sur ses 4 entretoises, ESP32 enfiché antenne en haut.
3. **Module relais** : retirer le cavalier JD-VCC, puis visser le module borniers à gauche. Repérer lequel des deux borniers est **K1**, celui piloté par `IN1`.
4. **Fils basse tension** : 4 fils par l'encoche de la cloison, selon le tableau de chauffage-cablage.md. Ce sont `3V3` vers `VCC`, `GPIO17` vers `IN1`, `5V` vers `JD-VCC` et `GND` vers `GND`.
5. **Module LEDs** : engager ses 3 LEDs par l'intérieur dans les trous du couvercle, LED rouge en haut, et visser le pied de la carte sur ses deux plots avec les vis M2 × 6. Câbler `R` à GPIO25, `Y` à GPIO26, `G` à GPIO27 et `GND` à GND. Sur le module, les broches sont dans l'ordre `G`, `Y`, `R`, `GND` de gauche à droite, LEDs face à soi.
6. **Écran** : retirer le film de protection, poser l'écran verre contre le couvercle, connecteur vers les LEDs, et le visser sur ses 4 plots avec les vis M2 × 4. Câbler `VCC` au 3V3, `GND`, `SDA` à GPIO21 et `SCL` à GPIO22. Le fil `VCC` va sur la borne à vis du 3V3 : attendre l'étape 7 pour le sertir avec le `+` du bouton.
7. **Bouton rotatif** : passer son canon par l'intérieur, broches vers le haut du boîtier, l'ergot anti-rotation dans sa cuvette. Visser la carte sur ses deux plots avec les vis M2 × 6, puis serrer la rondelle et l'écrou côté face avant. Câbler `+` au 3V3, `GND`, `CLK` à GPIO32, `DT` à GPIO33 et `SW` à GPIO14. Le `+` partage la borne à vis du 3V3 avec l'écran : sertir les deux fils dans un même embout (voir chauffage-cablage.md). **Jamais le `+` au 5V.** Poser le bouton sur l'axe.
8. **Essais sur table**, couvercle fermé et **sans aucun 230 V** : refaire les essais 1 à 3 de chauffage-cablage.md, au multimètre entre `COM` et `NO`.
9. **Pose** : suivre la procédure de raccordement de chauffage-cablage.md, disjoncteur coupé. Fixer le boîtier par ses oreilles, la fente arrière face à la sortie des fils. Raccorder `COM` et `NO` de K1, serrer la bride, visser le couvercle, puis rétablir le courant.

## Sécurité : points à vérifier

- **Rien de 230 V hors du compartiment de gauche.** Dénuder juste ce qu'il faut pour le bornier, soit environ 7 mm, et sertir des embouts sur le fil souple.
- **Bride serrée** : tirer sur le câble ne doit pas faire bouger les fils dans le bornier.
- **Isolation du module relais** : regarder sous la carte. Entre les pistes 230 V (pattes de contact du relais et bornier) et le reste, il faut une fente fraisée ou au moins 3 mm de distance. Sinon, prévoir un autre module (voir chauffage-cablage.md).
- **Encoche de la cloison** : une fois les 4 fils passés, une goutte de colle chaude peut la refermer.
- **Plastique imprimé** : il n'est pas classé anti-feu comme un boîtier électrique du commerce. Le risque reste faible ici, car il n'y a ni neutre ni terre dans le boîtier : seulement les deux fils du thermostat, protégés par les fusibles de 2 A de la chaudière. Un contact entre ces deux fils provoque une demande de chauffe, pas un court-circuit. Si le boîtier doit aller dans un local technique, ou au moindre doute, une boîte de dérivation du commerce avec la même séparation reste la référence.
