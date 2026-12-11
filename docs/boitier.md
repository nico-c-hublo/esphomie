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
| Ce qu'il montre | Demande de chauffe, connexion HA, Wi-Fi perdu, watchdog déclenché | 5 pages : accueil, pièces, historique 24 h, forçage, système (voir chauffage.md, « Écran et bouton rotatif ») |
| Allumé | Toujours | Seulement après un geste sur le bouton, 30 s. Il ne reste pas assez allumé pour marquer. |
| Boîtier | 3 trous de 8,4 mm en colonne et un plot | Fenêtre de 31 × 16 mm avec 4 plots, et un trou de 7,4 mm pour le bouton |
| Câblage | 3 fils et une masse, sans résistance (elles sont sur le module) | Bus I²C à 4 fils, et 5 fils pour le bouton |
| Firmware | Inchangé | Polices stockées dans `fonts/`, plus de téléchargement à la compilation |

Les LEDs restent la référence en cas de problème : elles ne dépendent ni de HA ni de l'écran. Pour un couvercle sans écran ni bouton, passer `oled = false` dans le modèle.

## Carte support : adaptateur à borniers ou plaque pastillée

Les deux cartes disponibles :

| | « ESP32 Terminal Adapter » 38 broches (environ 74 × 67 mm) | Plaque pastillée 5 × 7 cm (18 × 24 trous) |
|---|---|---|
| Montage | L'ESP32 s'enfiche, les fils se vissent sur 2 × 19 borniers | Barrettes femelles à souder, fils soudés |
| Démontage de l'ESP32 | Immédiat | Immédiat si on soude des barrettes femelles |
| Fiabilité des contacts | Bonne, avec des embouts de câblage | Très bonne |
| Encombrement du boîtier | Environ 169 × 109 mm : il faut de la place pour les fils des borniers | Environ 140 × 105 mm |
| Réglage dans le modèle | `lv_board = "adaptateur"` (défaut) | `lv_board = "plaque_5x7"`, vis M2 |

**Recommandé : l'adaptateur à borniers.** Tout se visse ou s'enfiche, rien n'est à souder, et on peut changer l'ESP32 sans outil. La plaque pastillée donne un boîtier plus compact, au prix d'une demi-heure de soudure.

L'adaptateur a deux rangées de connecteurs femelles de chaque côté. Le DevKit v4 s'enfiche dans les deux rangées **écartées de 25,4 mm**, a priori les deux intérieures : vérifier à la règle avant d'enficher.

Dans le boîtier, l'adaptateur est posé **borniers à gauche et à droite**, l'ESP32 debout avec l'antenne en haut et la prise USB en bas :

- côté cloison, le rang `5V … 3V3` : `3V3`, `5V` et `GND` pour le module relais, `P25`, `P26` et `P27` pour les LEDs, `P32`, `P33` et `P14` pour le bouton rotatif ;
- côté droit, le rang `CLK … GND` : `P17` (commande du relais), avec un fil qui passe au-dessus de l'ESP32, et `P21` / `P22` pour l'écran.

## Vue d'ensemble

Vu de face, couvercle retiré. Dimensions extérieures avec l'adaptateur : environ **169 × 109 × 37 mm**, plus deux oreilles de 15 mm de chaque côté. OpenSCAD affiche les cotes exactes dans la console (`echo`).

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

- **Compartiment 230 V**, à gauche : le module relais est posé borniers à gauche (`bo`), face à l'arrivée du câble. Ses connecteurs basse tension sont côté cloison.
- **Cloison** : une encoche de 14 × 10 mm en haut laisse passer les 4 fils `VCC`, `IN1`, `JD-VCC` et `GND`. Deux nervures du couvercle viennent l'encadrer.
- **Compartiment basse tension**, à droite : l'ESP32 est debout, antenne en haut. Rien de métallique ne doit se trouver devant l'antenne.
- **Couvercle** : en haut, la fenêtre de l'écran, chanfreinée côté face avant. À droite, le module LEDs en colonne comme un feu tricolore, avec la légende gravée à gauche de chaque LED (« Alarme », « Chauffe », « HA »). En bas à gauche, le bouton rotatif. Un pictogramme « 230 V » est gravé au-dessus du compartiment 230 V.
  - Le **module LEDs** est debout contre la paroi droite, LED rouge en haut et broches vers le bas. Ses LEDs traversent le couvercle et dépassent de 2 mm. Sa carte se visse sur un plot sous le couvercle, à 8 mm au-dessus des borniers de droite, à l'écart de l'ESP32. Ses 4 fils traversent au-dessus de l'ESP32 vers GPIO25 à 27, côté cloison, comme celui de GPIO17 en sens inverse.
  - L'**écran** est vissé sous le couvercle sur 4 plots de 2 mm, verre contre le couvercle, entre la cloison et le module LEDs. Son connecteur, en haut, tombe au-dessus de l'antenne et non de l'ESP32.
  - Le **bouton** est au-dessus des borniers de gauche : il reste environ 4 mm entre son module et le haut des borniers.

### Arrivée du câble 230 V

Paramètre `hv_entry` :

| Valeur | Usage |
|---|---|
| `arriere` (par défaut) | Option A de chauffage-cablage.md : le boîtier remplace l'ancien thermostat, et les fils sortent du mur derrière lui. Fente de 16 × 10 mm dans le fond, à placer face à la sortie des fils. |
| `presse_etoupe` | Câble apparent qui arrive par le dessous. Trou de 16,3 mm pour un presse-étoupe M16 × 1,5, câble de 4 à 8 mm. |
| `les_deux` | Les deux ouvertures. Celle qui ne sert pas doit être bouchée. |

Dans tous les cas, la **bride** plaque le câble sur le fond juste devant les borniers. Sa languette serre tout ce qui fait plus de 2,5 mm d'épaisseur, que ce soit un câble gainé ou deux fils côte à côte.

## Cotes à mesurer avant d'imprimer

Les valeurs par défaut sont celles de cartes courantes. Elles varient d'un vendeur à l'autre : **les vérifier au pied à coulisse** et corriger le début du fichier `.scad`.

**État au 11 décembre 2026 : aucune de ces cotes n'a encore été mesurée sur les pièces réelles.** Les STL de `hardware/stl/` et l'image du couvercle utilisent les valeurs par défaut. Après saisie des mesures : régénérer les STL, vérifier que `part = "controle"` reste vide, puis mettre à jour l'image du couvercle.

| Paramètre | Quoi mesurer | Défaut |
|---|---|---|
| `relay_pcb` | Module relais : longueur du côté borniers × profondeur | 50 × 39 mm |
| `relay_holes` | Centre de chaque trou : `u` le long du côté borniers, `v` depuis le bord des borniers | 3 mm des bords |
| `lv_pcb`, `lv_holes` | Carte support posée comme dans le boîtier (borniers à gauche et à droite) : largeur × hauteur, et centres des trous depuis l'angle bas gauche | Adaptateur : 67 × 74 mm, estimé sur photo. Plaque : 50 × 70 mm. Trous à 3 mm des bords |
| `usb_x` | Position de l'encoche USB, dans les cotes dérivées : à aligner sur la prise de l'ESP32 ou de la carte support | Centre de la carte |
| `term_gap` | Place devant les borniers. L'augmenter pour du fil rigide de 1,5 mm² | 26 mm |
| `inner_h` | Hauteur du plus haut composant + connecteurs Dupont coudés. Avec des Dupont droits, prévoir environ 25 mm au-dessus du fond | 32 mm |
| `oled_pcb`, `oled_holes` | Carte de l'écran (connecteur en haut) et entraxe de ses 4 trous | 35,4 × 33,5 mm, entraxe 30,4 × 28,4 mm |
| `oled_win`, `oled_win_dy` | Zone qui s'allume : sa taille plus 1 mm de marge, et la position de son centre au-dessus du centre de la carte. L'allumer avec le firmware et mesurer | 31 × 16 mm, 1,5 mm |
| `oled_glass_t` | Épaisseur du verre au-dessus de la carte : c'est la hauteur des plots | 2,0 mm |
| `enc_hole_d`, `enc_pcb`, `enc_off` | Canon fileté du bouton, carte du module et position de l'axe sur cette carte | 7,4 mm, 19 × 26 mm, 7 mm |
| `led_d`, `led_pitch`, `led_top` | Module LEDs : diamètre des LEDs, entraxe, et centre de la LED rouge depuis le haut de la carte | 8 mm, 13 mm, 8 mm |
| `led_mod_pcb`, `led_mod_h` | Carte du module (largeur × longueur, broches non comprises), et hauteur du dessous de la carte au sommet des LEDs | 21 × 56 mm, 11 mm |
| `led_mod_hole` | Trou de fixation du module : décalage depuis l'axe des LEDs (négatif = à gauche, LEDs face à soi, broches en bas) et distance depuis le haut de la carte | −6 mm, 50 mm |

Pour vérifier : `part = "assemblage"` affiche les cartes en transparence (bleu : relais, vert : support et ESP32, bleu nuit : écran, gris : bouton, noir : module LEDs). Leurs dimensions doivent tenir sans toucher les colonnes ni la cloison. `part = "controle"` calcule les chevauchements, couvercle monté : OpenSCAD doit répondre « Current top level object is empty ».

## Impression

| Réglage | Valeur |
|---|---|
| Matière | **PETG** ou ASA. Le PLA se déforme dès 55 °C environ : à éviter près de la chaudière. |
| Couche | 0,2 mm |
| Parois | 6 périmètres : les parois de 2,4 mm sont alors pleines |
| Remplissage | 25 % |
| Supports | Aucun |
| Orientation | Déjà faite dans le modèle : boîtier sur le fond, couvercle face avant sur le plateau (gravures côté plateau), bride à plat |

Les STL du réglage par défaut (adaptateur à borniers, entrée par l'arrière) sont dans `hardware/stl/`. Après une modification des cotes, les régénérer :

```sh
cd hardware
openscad -D 'part="boitier"'   -o boitier.stl   boitier_chaudiere.scad
openscad -D 'part="couvercle"' -o couvercle.stl boitier_chaudiere.scad
openscad -D 'part="bride"'     -o bride.stl     boitier_chaudiere.scad
```

Pour une plaque pastillée : ajouter `-D 'lv_board="plaque_5x7"'` à la commande du boîtier.

Les gravures utilisent la police Liberation Sans. Si elle n'est pas installée, OpenSCAD en prend une autre, un peu plus large : les légendes des LEDs ont la place de s'allonger vers la gauche.

Vérifié le 11 décembre 2026 avec OpenSCAD 2021.01 : les trois pièces sont des solides fermés et valides. Ni les cartes, ni la bride, ni les LEDs ne touchent le boîtier ou le couvercle. Le couvercle ne fait que se poser sur le haut des parois. Avec l'écran, le bouton et le module LEDs (connecteurs droits et fils Dupont, le cas le plus encombrant), `part = "controle"` est vide.

Conseil : imprimer d'abord le couvercle seul, puis un essai rapide du boîtier à 2 ou 3 couches de hauteur. On vérifie ainsi l'emboîtement et la position des entretoises avant la vraie impression.

## Visserie et petit matériel

| Quantité | Pièce | Usage |
|---|---|---|
| 6 | Vis M3 × 10 tête fraisée | Couvercle. Elles se taraudent dans les colonnes. Pour des inserts à chaud M3, passer `post_hole` à 4,0. |
| 4 | Vis M3 × 6 | Module relais |
| 4 | Vis M3 × 6 (M2 × 6 pour la plaque pastillée) | Carte support |
| 2 | Vis M3 × 16 | Bride du câble 230 V |
| 2 | Vis Ø 4 mm + chevilles | Fixation murale, par les oreilles |
| 1 | Collier de serrage de 2,5 à 3,6 mm de large | Câble USB, sur l'ancrage prévu au fond |
| 1 | Module LEDs « feu tricolore » rouge, jaune, verte, résistances intégrées | Voyants |
| 1 | Vis M2 × 6 autotaraudeuse | Module LEDs, sur son plot |
| 1 | Écran OLED SH1106 1,3" I²C, 4 broches | Écran |
| 4 | Vis M2 × 4 autotaraudeuses | Écran, sur ses plots. Pas plus long : la vis sortirait en face avant |
| 1 | Module bouton rotatif KY-040, avec son écrou M7 | Bouton |
| 1 | Bouton de 15 à 20 mm de diamètre, pour axe 6 mm crénelé | Bouton |
| 12 | Fils Dupont femelle, ou fils souples | Liaison ESP32 ↔ module LEDs (4), écran (4) et bouton (4, le `+` reste libre) |
| 2 | Embouts de câblage doubles 2 × 0,5 mm² | Deux fils dans une même borne : `3V3` (relais + écran) et `GND` (relais + bouton). Voir chauffage-cablage.md, « Partage des bornes d'alimentation » |
| 4 | Fils Dupont femelle, ou fils souples | Liaison ESP32 ↔ module relais |
| 2 | Embouts de câblage 0,75 mm² | Fils souples 230 V, si câble H05VV-F |
| 1 | Presse-étoupe M16 × 1,5 avec écrou (option `presse_etoupe`) | Câble 230 V apparent |

## Montage

1. **Câble USB** : le passer dans l'encoche du bas, l'attacher sur l'ancrage avec le collier, puis le brancher sur l'ESP32.
2. **Carte support** : la visser sur ses 4 entretoises, ESP32 enfiché antenne en haut.
3. **Module relais** : retirer le cavalier JD-VCC, puis visser le module borniers à gauche. Repérer lequel des deux borniers est **K1**, celui piloté par `IN1`.
4. **Fils basse tension** : 4 fils par l'encoche de la cloison, selon le tableau de chauffage-cablage.md. Ce sont `3V3` vers `VCC`, `GPIO17` vers `IN1`, `5V` vers `JD-VCC` et `GND` vers `GND`.
5. **Module LEDs** : engager ses 3 LEDs par l'intérieur dans les trous du couvercle, LED rouge en haut, et visser la carte sur son plot avec la vis M2 × 6. Câbler `R` à GPIO25, `Y` à GPIO26, `G` à GPIO27 et `GND` à GND.
6. **Écran** : retirer le film de protection, poser l'écran verre contre le couvercle, connecteur vers les LEDs, et le visser sur ses 4 plots avec les vis M2 × 4. Câbler `VCC` au 3V3, `GND`, `SDA` à GPIO21 et `SCL` à GPIO22.
7. **Bouton rotatif** : passer son canon par l'intérieur, broches vers le haut du boîtier, et serrer l'écrou côté face avant. Si l'encodeur a un ergot anti-rotation, le couper à la pince ou percer un trou de 2,5 mm en face. Câbler `GND`, `CLK` à GPIO32, `DT` à GPIO33 et `SW` à GPIO14. Laisser le `+` libre : les résistances de tirage internes de l'ESP32 suffisent. Poser le bouton sur l'axe.
8. **Essais sur table**, couvercle fermé et **sans aucun 230 V** : refaire les essais 1 à 3 de chauffage-cablage.md, au multimètre entre `COM` et `NO`.
9. **Pose** : suivre la procédure de raccordement de chauffage-cablage.md, disjoncteur coupé. Fixer le boîtier par ses oreilles, la fente arrière face à la sortie des fils. Raccorder `COM` et `NO` de K1, serrer la bride, visser le couvercle, puis rétablir le courant.

## Sécurité : points à vérifier

- **Rien de 230 V hors du compartiment de gauche.** Dénuder juste ce qu'il faut pour le bornier, soit environ 7 mm, et sertir des embouts sur le fil souple.
- **Bride serrée** : tirer sur le câble ne doit pas faire bouger les fils dans le bornier.
- **Isolation du module relais** : regarder sous la carte. Entre les pistes 230 V (pattes de contact du relais et bornier) et le reste, il faut une fente fraisée ou au moins 3 mm de distance. Sinon, prévoir un autre module (voir chauffage-cablage.md).
- **Encoche de la cloison** : une fois les 4 fils passés, une goutte de colle chaude peut la refermer.
- **Plastique imprimé** : il n'est pas classé anti-feu comme un boîtier électrique du commerce. Le risque reste faible ici, car il n'y a ni neutre ni terre dans le boîtier : seulement les deux fils du thermostat, protégés par les fusibles de 2 A de la chaudière. Un contact entre ces deux fils provoque une demande de chauffe, pas un court-circuit. Si le boîtier doit aller dans un local technique, ou au moindre doute, une boîte de dérivation du commerce avec la même séparation reste la référence.
