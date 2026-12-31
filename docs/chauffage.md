# Gestion du chauffage dans Home Assistant

Étude et mise en place (décembre 2026). Contexte :

- chaudière **De Dietrich MS 24 BIC** commandée par **contact sec** (pas d'OpenTherm). Le contact du thermostat d'ambiance est **en 230 V** (bornes 1-2 du bornier d'alimentation, d'après la notice) : voir [chauffage-cablage.md](chauffage-cablage.md) ;
- **têtes thermostatiques Zigbee** sur les radiateurs, plus des thermomètres Zigbee par pièce ;
- Home Assistant **2026.12**, zigbee2mqtt et EMQX disponibles ;
- un ESP32 avec relais (`climate.yaml`) remplace le thermostat d'ambiance en panne.

## Architecture retenue

```
 thermomètre Zigbee ─┐
                     ├─► VTherm « Salon » (over_climate) ──► tête Zigbee salon
 tête Zigbee salon ──┘          │
                                │  hvac_action = heating ?
 … une VTherm par pièce …       ▼
                     VTherm « chaudière centrale » (seuil pondéré par pièce)
                                │  input_boolean.vtherm_demande_chaudiere
                                ▼
                     Package HA « pilotage économe »   ◄── seuil d'arrêt, marche mini,
                                │                           filet « pièce froide »,
                                │                           forçage manuel, alertes
                                │  switch.turn_on / turn_off + keep-alive 5 min
                                ▼
                     ESP32 « Demande de chauffe » ──► relais ──► bornier TA chaudière
                         (watchdog : coupe après 15 min sans confirmation)
```

- **Régulation par pièce** : chaque tête Zigbee est pilotée par une VTherm qui utilise le thermomètre de la pièce, et non le capteur de la tête, faussé par la chaleur du radiateur.
- **Chaudière** : l'objectif est de la faire tourner le moins possible. La « chaudière centrale » de VTherm ne l'allume que si assez de pièces, pondérées par leur importance, demandent de la chaleur. Un package HA ajoute un filet de sécurité pour une pièce seule trop froide, des alertes et une durée minimale d'arrêt. Voir « 4. Pilotage économe ».
- **Sécurité** : l'ESP coupe la chaudière si Home Assistant ne confirme plus la demande. Cela couvre HA planté, le Wi-Fi perdu et un MQTT ou une automatisation bloqués.

## Options étudiées

| Solution | Adapté ici ? | Commentaire |
|---|---|---|
| **Versatile Thermostat** (HACS) | ✅ **Retenu** | v12.0.0 (7 déc. 2026), très actif, auteur et documentation en français. Il fait la régulation par pièce sur les têtes (type `over_climate`, auto-régulation par consigne) et gère nativement la chaudière centrale : seuils en nombre de têtes ou en puissance pondérée, délai, keep-alive. Il gère aussi les presets, les fenêtres, la présence, le délestage et l'auto-TPI. Il demande HA ≥ 2026.10.4. |
| Better Thermostat 2.0 (HACS) | ⚠️ Possible | Très bonne calibration des têtes, mais il ne commande pas la chaudière : il faut écrire une automatisation sur `hvac_action`. Il demande HA ≥ 2026.11. Intéressant si la régulation des têtes par VTherm déçoit. |
| Generic Thermostat (natif HA) | ❌ | Un thermostat à hystérésis pour un seul interrupteur. Il convient à une seule zone sans vannes, pas à des têtes pièce par pièce. |
| Thermostat ESPHome local | ❌ seul / ✅ en secours | Il faudrait une sonde sur l'ESP et il ne gère qu'une zone. Il reste utile pour un mode hors-gel autonome (voir « Évolutions »). |
| SAT – Smart Autotune Thermostat | ❌ | Pensé pour l'OpenTherm. Le mode relais/PWM est signalé peu fiable par la communauté. |
| OpenTherm (composant ESPHome natif) | ❌ | La chaudière n'a qu'un contact sec. |
| Nouveaux projets 2026 : Central Heating (ErikVabu), Smart Heating Control, Multi-TRV Heating Controller | 👀 À surveiller | Têtes vers chaudière, plannings, présence. Ils sont récents et ont peu de recul. Central Heating est encore en développement actif. |
| Planificateurs : Smart Heating Schedule (HACS par défaut), Temperature Scheduler, Hestia, Scheduler card | ✅ En complément | VTherm n'a pas de planning hebdomadaire intégré. Un planificateur change les presets de chaque VTherm (`eco` / `comfort` / `boost`). |

## Mise en place

### 1. ESP32 (`climate.yaml`)

1. Ajouter dans `secrets.yaml` (non versionné) :
   ```yaml
   climate_encrypt_key: "<clé générée : openssl rand -base64 32>"
   climate_fallback_password: "<mot de passe du point d'accès de secours>"
   ```
   L'ancienne version réutilisait la clé `alarm_panel_encrypt_key`. Chaque appareil doit avoir sa propre clé.
2. Câblage : voir **[chauffage-cablage.md](chauffage-cablage.md)**, avec le schéma, les essais sur table et le dépannage. Boîtier à imprimer : **[boitier.md](boitier.md)**. Le module relais 2 canaux est utilisé avec le cavalier JD-VCC retiré. Côté chaudière, utiliser le contact **NO** (normalement ouvert) du relais sur le bornier « thermostat d'ambiance ». Si l'ESP est hors tension, la chaudière ne reçoit alors pas de demande. Vérifier que le relais supporte la tension du bornier : souvent basse tension, mais parfois 230 V.
3. Flasher : `esphome run climate.yaml`, ou par le Wi-Fi depuis le Mac sans installer ESPHome : `uvx --from esphome esphome run climate.yaml --device 192.168.1.93`. **Hors de la maison**, l'ESP n'est pas joignable directement : on fait passer la mise à jour dans un tunnel SSH par `sick-remote` (sickberry, sur le réseau de la maison), puis on envoie sur `127.0.0.1`. Avec un fichier de config, `esphome upload` prend le port de la config (3232) et ignore `--ota-port`, d'où le port local 3232 :
   ```sh
   ssh -f -N -o ExitOnForwardFailure=yes -L 3232:192.168.1.93:3232 sick-remote
   uvx --from esphome esphome upload climate.yaml --device 127.0.0.1
   # puis fermer le tunnel (kill du processus ssh)
   ```
   Fait ainsi pour la 0.7.0 le 15 décembre 2026. La 0.5.2 compile avec ESPHome 2026.11.3. Pendant une mise à jour par le Wi-Fi, l'écran se rallume et affiche la progression, puis « Redémarrage... ». Ne pas débrancher l'ESP à ce moment-là. En cas d'échec, il affiche « Mise à jour échouée » pendant 10 s, et l'ancienne version reste en place.
4. Dans HA, l'appareil « Chaudière » expose `switch.chaudiere_demande_de_chauffe` : c'est l'identifiant attendu, à vérifier après l'adoption de l'appareil.
5. Pour la page « Forçage » de l'écran : dans HA, *Paramètres → Appareils et services → ESPHome → Chaudière → Configurer*, cocher **« Autoriser l'appareil à effectuer des actions Home Assistant »**. Sans cela, l'appui sur le bouton ne fait rien : HA refuse l'action, et son journal affiche `Service call input_boolean.toggle … rejected`. Depuis la 0.5.3, l'écran affiche alors « Refusé par HA » si le forçage n'a pas changé d'état 3 s après l'appui. Option activée le 13 décembre 2026, avec « Subscribe to logs from the device », qui recopie le journal de l'ESP dans celui de HA.

Comportement :
- Le relais est toujours ouvert au démarrage (`restore_mode: ALWAYS_OFF`).
- Chaque `switch.turn_on` reçu repousse le délai du watchdog, même si le relais est déjà fermé.
- Sans nouveau `turn_on` pendant **15 min** (`watchdog_timeout_min`), le relais s'ouvre.

LEDs d'état : un module « feu tricolore » à 3 LEDs, résistances intégrées (GPIO25 rouge, GPIO26 jaune, GPIO27 verte, masse commune) :

| LED | Fixe | Clignote |
|---|---|---|
| 🔴 Rouge | Watchdog déclenché : HA n'a plus confirmé la demande. S'éteint à la prochaine commande de HA. | Vite : Wi-Fi perdu |
| 🟡 Jaune | Relais fermé : demande de chauffe en cours | – |
| 🟢 Verte | Connecté à Home Assistant | Lentement : Wi-Fi OK, HA non connecté |

Au démarrage, les trois LEDs s'allument pendant 3 s pour vérifier qu'elles fonctionnent.

**Écran et bouton rotatif** (0.5.0). Les LEDs restent le voyant permanent. L'écran OLED est **éteint par défaut** : on le rallume en tournant ou en appuyant sur le bouton, et il s'éteint après 30 s sans action (`screen_timeout_s`). Le premier geste ne fait que rallumer l'écran. Ensuite, tourner le bouton change de page :

| Page | Contenu | Appui |
|---|---|---|
| Accueil | Chauffe ou arrêt, origine de la demande (VTherm, pièce froide, forçage), nombre de pièces en demande, puissance demandée / seuil, température moyenne, temps de chauffe du jour, pièce la plus froide par rapport à sa consigne. Si le watchdog s'est déclenché, l'alarme à la place. Si HA est déconnecté, ce que l'ESP sait seul : Wi-Fi, minutes avant la coupure de sécurité. | – |
| Présence | `input_select.chauffage_absence` (Présent, Nuit, Absent, Départ) et preset en cours de chaque zone (RDC, parents, enfants), voir § 5 | Ouvre le choix sur l'option actuelle : tourner fait défiler les options, un second appui envoie l'option choisie à HA. Sans action pendant 10 s (`mode_choice_timeout_s`), le choix est annulé sans rien envoyer. Passe par HA comme le Forçage, avec le même « Refusé par HA » si l'option n'a pas changé 3 s après. Depuis la 0.6.0 (page « Mode »), renommée en 0.7.0. |
| Journée | `input_select.chauffage_journee_type` (Travail, Télétravail, Vacances à la maison) et les mêmes presets de zone | Comme Présence. Depuis la 0.7.0. |
| Pièces | Température / consigne de chaque pièce reliée à la chaudière, flamme si elle chauffe, « arrêt » si sa VTherm est arrêtée. Lucas n'y est pas : son radiateur électrique n'est pas relié à la chaudière. | Page suivante de la liste, au-delà de 5 pièces |
| Historique | Courbe de la température moyenne sur 24 h, avec le temps de chauffe en barres dessous. Gardée en mémoire seulement : elle repart de zéro au redémarrage de l'ESP. | – |
| Forçage | État du forçage manuel | Active ou arrête `input_boolean.chauffage_forcage_manuel` (arrêt seul après 1 h). Passe par HA : impossible si HA est déconnecté. Si l'état ne change pas dans les 3 s, la page affiche « Refusé par HA » jusqu'au geste suivant. |
| Système | Signal Wi-Fi, connexion HA, watchdog (minutes depuis la dernière confirmation), uptime, version, adresse IP | – |

Sur les pages autres que Présence, Journée, Pièces et Forçage, l'appui ramène à l'Accueil. Les données des pièces viennent des sensors du package HA (voir § 4).

### 2. Zigbee

- Appairer les têtes et les thermomètres dans zigbee2mqtt.
- Les têtes sont des **Eurotronic Spirit**. HA les voit comme des entités `climate`, et VTherm les pilote en ajustant leur consigne. Leur vanne ne se règle directement qu'en mode manuel (`trv_mode`, échelle 0–255), ce qui court-circuite leur régulation : on ne s'en sert pas.
- Les têtes mesurent la température près du radiateur, donc trop haut : relevé du 7 déc., 19,5 °C sur la tête d'Aliénor pour 18,1 °C dans la pièce. C'est ce que corrige l'auto-régulation de VTherm avec le thermomètre de la pièce.
- Les thermomètres SNZB-02/02P ne publient que quand la température change, avec un rapport de base environ toutes les heures. VTherm garde la dernière valeur connue.
- **Aliénor et Louison (SNZB-02P) publient dès 0,2 °C d'écart** depuis le 24 décembre 2026. Zigbee2MQTT règle ces sondes à 1 °C par défaut : VTherm ne voyait alors les aérations et les rebonds qu'après coup, par bonds de 1 °C. À refaire après un réappairage, qui remet sans doute la valeur par défaut : dans zigbee2mqtt, onglet « Reporting » de la sonde, `msTemperatureMeasurement` / `measuredValue`, min 10, max 3600, changement 20. La sonde doit être réveillée : l'envoyer juste après un appui court sur son bouton.

**Le décalage des têtes ne se corrige pas par un offset.** Mesure sur 14 jours (du 25 nov. au 9 déc. 2026, moyennes horaires), en comparant la tête d'Aliénor à la sonde SNZB-02P de la pièce :

| | Écart tête − pièce |
|---|---|
| Moyenne | +1,2 °C |
| Écart-type d'une heure à l'autre | 1,1 °C |
| Extrêmes | −3,2 °C à +7,9 °C |
| Moyenne d'un jour à l'autre | de +0,2 à +1,2 °C |
| Selon la demande de la vanne | +2,8 °C vanne fermée, +1,1 °C à 1–30 %, +2,6 °C à 30–60 %, −1,1 °C au-delà de 60 % |

L'écart dépend de l'état du radiateur, de l'heure et du jour. Un offset fixe (`local_temperature_calibration`) ne corrige que la moyenne. Il resterait plus de 1 °C d'erreur une heure sur trois, pour une régulation qui vise ±0,3 °C. **Une tête calibrée ne remplace donc pas une sonde de pièce.** Elle peut seulement servir de solution provisoire pour une pièce sans sonde.

La tête de Louison montre un écart du même ordre, en moyenne +2,1 °C. Ce chiffre reste indicatif, car on ne sait pas où est réellement la sonde de Louison.

**À faire avant de configurer VTherm** (état au 9 déc. 2026) :

1. **Reconnecter les sondes muettes**, probablement perdues après un déplacement :
   - `temperature_parents` (SNZB-02P), muette depuis le 21 nov. ;
   - `temperature_etage1_palier` (SNZB-02), muette depuis le 28 nov. ;
   - `0x00124b00251320bd` (SNZB-02, sans nom), muette depuis le 27 nov.

   Commencer par un appui court sur le bouton, ou retirer la pile puis la remettre. Si la sonde ne revient pas, la réappairer avec « Permit join » et un appui long de 5 s : l'adresse IEEE ne change pas, donc le nom est conservé.
2. **Identifier chaque sonde physiquement** : souffler dessus ou la tenir en main, puis regarder laquelle réagit dans zigbee2mqtt. L'humidité fait un bond de 10 à 20 % en quelques secondes. Ensuite :
   - renommer la sonde si son nom ne correspond pas à la pièce, en cochant « mettre à jour l'identifiant de l'entité HA » ;
   - coller une étiquette sur le boîtier, avec le nom et la fin de l'adresse IEEE ;
   - vérifier en particulier `temperature_louison`, dont l'emplacement est inconnu.

   La SNZB-02 sans nom pourrait servir de sonde pour le salon / l'entrée / la cuisine, qui n'en a pas.
3. **Changer les piles des têtes** :
   - à 0,5 % : `radiateur_parents_nico` (muette depuis le 19 nov.), `radiateur_parents_caro` et `radiateur_entree` ;
   - à 25 % : `radiateur_louison`.
4. **Vérifier dans les journaux de zigbee2mqtt** que chaque sonde et chaque tête publie à nouveau.

### 3. Versatile Thermostat

Installer via HACS **Versatile Thermostat** et la carte **versatile-thermostat-ui-card**.

**Mis en service le 13 décembre 2026** (VTherm 12.0.0). Configuration en place :

**Configuration centrale** (créée en premier) :
- capteur de température extérieure : `sensor.temperature_exterieure`, obligatoire. Faute de sonde dehors, le package (§ 4) le tire de la météo `weather.forecast_maison` ;
- température min / max / pas : 7 / 30 / 0,1 °C ;
- **chaudière centrale**. VTherm ne commande pas l'ESP directement mais un helper du package (voir § 4) :
  - commande d'activation : `input_boolean.vtherm_demande_chaudiere/input_boolean.turn_on`
  - commande de désactivation : `input_boolean.vtherm_demande_chaudiere/input_boolean.turn_off`
  - délai d'activation : 30 s, le temps que les vannes s'ouvrent ;
  - keep-alive : **0**. Le package envoie lui-même le keep-alive à l'ESP.
- **fenêtres** : réglages de la détection automatique, partagés par toutes les VTherm : seuil d'ouverture 3 °C/h, seuil de fermeture 0, durée max 30 min, délais 30 s, action **hors-gel** ;
- avancé : délai de sécurité **120 min** au lieu de 60, car les sondes ne publient qu'au changement, avec un rapport de base environ toutes les heures ; « réparer un état incorrect » coché ;
- TPI et verrouillage : valeurs par défaut, inutilisés par les VTherm `over_climate`.

Les presets et les seuils sont des entités de la configuration centrale, pas des champs de l'assistant :

| Entité | Valeur |
|---|---|
| `number.central_configuration_preset_frost_temp` | 7 °C |
| `number.central_configuration_preset_eco_temp` | 18 °C (17 °C à l’origine, monté à 18 °C le 13 déc. depuis le dashboard) |
| `number.central_configuration_preset_comfort_temp` | 19 °C |
| `number.central_configuration_preset_boost_temp` | 21 °C |
| `number.central_configuration_number_activation_threshold` (nombre de têtes actives) | **0**, désactivé |
| `number.central_configuration_power_activation_threshold` | **3** |

**Exception, le RDC (Salon / Entrée / Cuisine)** : depuis le 14 décembre 2026, cette VTherm a ses **propres presets** (« utiliser la configuration centrale » décoché dans l'étape Presets). Son éco est à **16 °C** au lieu de 18 °C, parce que le RDC est inoccupé la nuit : la consigne sert de plancher, et les vannes restent fermées tant que la pièce ne descend pas jusque-là. Ses autres presets reprennent les valeurs centrales (`number.salon_entree_cuisine_preset_{frost,eco,comfort,boost}_temp` = 7 / 16 / 19 / 21 °C). Ils ne suivent plus la configuration centrale : un changement du confort central est à reporter à la main sur le RDC. Au décochage, VTherm crée ces entités à **7 °C**, ce qui met la pièce à 7 °C jusqu'à ce qu'on les règle. Les valeurs sont restaurées au redémarrage (`RestoreEntity`).

VTherm allume la chaudière dès qu'un des deux seuils est atteint, et un seuil à 0 est désactivé. Le seuil en nombre de têtes ne convient pas ici, car une Spirit compte comme active dès que sa demande dépasse 0 %.

**Une VTherm par pièce**, type « Thermostat sur un autre thermostat » (`over_climate`) :
- capteur de température : le thermomètre Zigbee de la pièce ;
- auto-régulation : **par position de vanne** (voir « Régulation par position de vanne » plus bas). Avant le 13 décembre 2026 au soir : par consigne, niveau `medium`, écart 0,5 °C, période 5 min ;
- cocher « Utilisée par la chaudière centrale », sauf pour Lucas, dont l'Acova Taffetas est électrique. Même chose pour le bureau, dont la tête Zehnder est sans doute sur un radiateur électrique ;
- fonctions : fenêtre seulement (détection automatique, réglages de la configuration centrale) ;
- presets, fenêtre et avancé : « utiliser la configuration centrale », sauf les presets du RDC (voir plus haut) ;
- **puissance** (unité W) : c'est le poids de la pièce dans la décision d'allumer la chaudière. Elle compte **au prorata de l'ouverture calculée par le TPI** : puissance × `on_percent` (code de VTherm 12.0.0, `feature_power_manager.py`, `mean_cycle_power`). Une pièce ouverte à 62 % avec une puissance de 3 pèse donc 1,9. Une version antérieure de cette doc disait « en entier dès le seuil d'ouverture » : c'était faux.

  | VTherm | Têtes | Sonde | Puissance |
  |---|---|---|---|
  | `climate.salon_entree_cuisine` | salon, entrée, cuisine | `temperature_salon` | 4 |
  | `climate.etage_1` | escalier, fenêtre | `temperature_palier1` | 2 |
  | `climate.alienor` | `radiateur_alienor` | `temperature_alienor` | 1 |
  | `climate.louison` | `radiateur_louison` | `temperature_louison` | 1 |
  | `climate.parents` | `radiateur_parents_nico`, `radiateur_parents_caro` | `temperature_parents` (TH01 / SNZB-02) | 2 |

  Avec un seuil de 3, le RDC allume seul la chaudière à partir d'environ 75 % d'ouverture calculée. Une chambre d'enfant seule ne l'allume jamais. Le RDC est passé de 3 à 4 le 15 décembre 2026 à 12:30 : à 3, il lui fallait 100 %, et ce jour-là il est resté à 18,1 °C, sous ses 19 °C de consigne, de 8:35 à 12:30 sans chaudière, avec les chambres en éco (puissance totale 2,3).

**Parents** : VTherm créée le 13 décembre 2026 au soir. Le SNZB-02P d'origine est perdu (renommé `temperature_parents_lost`). La sonde est désormais le TH01 `0x00124b00251372e7`, qui ne publiait plus depuis le 8 décembre : il s'annonçait sur le réseau sans envoyer de mesures. Il a fallu le supprimer de force dans zigbee2mqtt, redémarrer zigbee2mqtt et le réappairer. Au renommage, cocher « mettre à jour l'identifiant de l'entité HA », sinon les entités gardent le nom en `0x…`.

**Ne pas garder une sonde en main avant de l'appairer.** Le TH01 a d'abord envoyé 27 °C, puis sa mesure est redescendue d'environ 4 °C en 30 min. La détection automatique de fenêtre de VTherm a pris cette baisse pour une fenêtre ouverte et a passé Parents en hors-gel (7 °C, motif `hvac_off_window_detection`). Recharger l'entrée VTherm ne remet pas cet état à zéro, car il est restauré. Pour en sortir : `versatile_thermostat.set_window_bypass` avec `window_bypass: true` sur la VTherm, puis le remettre à `false` une fois que la sonde a publié une température stable ou en hausse.

**Régulation par position de vanne**, pour toutes les VTherm : essayée sur Salon / Entrée / Cuisine le 13 décembre 2026 à 22:20, puis généralisée à 22:33 après un redémarrage de HA réussi. Avec la régulation par consigne, les têtes recevaient 19,5 à 20 °C pour une pièce à 19 °C, et leur propre régulation, avec une sonde collée au radiateur, gardait les vannes ouvertes alors que la pièce était à sa consigne. En régulation par vanne, VTherm calcule lui-même l'ouverture à partir de la sonde de la pièce (algorithme TPI) et l'envoie aux têtes.
- Chaque tête Spirit doit être en `select.radiateur_*_trv_mode` = **1** (vanne pilotée par `valve_position`) ; en mode 2, elle régule seule sur sa consigne. Vérifié sur la tête du salon : la position 0 ferme la vanne et la 128 l'ouvre à mi-course (moteur entendu ; l'écran affiche 0, puis 52 %).
- Dans la VTherm, réglages de l'étape « type » : auto-régulation `auto_regulation_valve`, écart 3 (en %), période 5 min.
- Réglages de l'étape « valve_regulation » : vannes d'ouverture `number.radiateur_<tête>_valve_position`, dans l'ordre des têtes de la VTherm, sans vanne de fermeture ; algorithme `tpi` ; seuil d'ouverture **10 %** ; fermeture maximale 100.
- Réglages de l'étape « tpi » : ceux de la configuration centrale (coefficients 0,6 et 0,01), **sauf le RDC et l'étage 1**. Le RDC est à **0,6 et 0,02** depuis le 23 décembre 2026. Du 18 au 23 décembre, il se stabilisait vers 18,7 °C, même chaudière allumée en continu : par 8 °C dehors, il lui faut une ouverture demandée d'environ 25 %, et le coefficient extérieur de 0,01 n'en donne que 11 % à la consigne. Ne pas trop monter ce coefficient : à la consigne, le RDC pèse 4 × coefficient × (19 − température extérieure) dans la puissance demandée, et au-dessus du seuil d'arrêt (1,5) l'hystérésis ne lâche plus la chaudière. Ça arrive vers 0 °C dehors avec 0,02, et dès 4 °C avec 0,025.
- **L'étage 1 a aussi ses propres coefficients : 0,35 et 0,01** depuis le 23 décembre 2026 au soir. À 0,6, il dépassait sa consigne de 0,4 °C en médiane après chaque remontée (0,6 au pire, du 15 au 23 décembre) : ses radiateurs chauffent encore la pièce une vingtaine de minutes après la fermeture des vannes. Rejoué sur les remontées réelles, 0,35 ramène ce rebond sous 0,1 °C et la pièce reste à 18,8–19 °C au bout d'une heure ; plus bas, elle chauffe trop lentement sans gain sur le rebond. À vérifier sur les courbes.
- **La pièce ne compte pour la chaudière qu'au-dessus du seuil d'ouverture** de 10 %. Ce n'est plus le « en chauffe » des têtes qui décide, alors qu'il était peu fiable.
- **Après un redémarrage de HA, `valve_position` vaut `unknown`** : les Spirit ne la rapportent jamais d'elles-mêmes, et une VTherm ne démarre pas tant qu'il lui manque une position numérique pour une de ses vannes. Au premier ajout, son amorçage automatique a échoué (`invalid_bounds` dans `vtherm_over_climate_valve`) et il a fallu envoyer 0 à la main. Au redémarrage de HA du 13 décembre à 22:30, en revanche, VTherm a renvoyé lui-même une position et la VTherm du salon est repartie en 1 min 30. Par sécurité, l'automatisation « Chauffage : amorçage des vannes pilotées » du package envoie 0 aux vannes encore inconnues 1 min après le démarrage, puis toutes les 15 min. **Ajouter à sa liste toute nouvelle vanne pilotée.**
- **VTherm ne lit l'échelle des vannes qu'à son initialisation.** Il prend le `min`/`max` de l'entité `number` (0–255 pour les Spirit), et 0–100 s'il ne les trouve pas. La VTherm du salon, démarrée pendant le redémarrage du 13 décembre à 22:30 alors que les vannes MQTT n'étaient pas encore prêtes, a ainsi envoyé 77 (30 %) au lieu de 195 pour une ouverture de 79 % ; les quatre autres, rechargées à 22:33, étaient à la bonne échelle. Au démarrage de HA, la même automatisation attend donc que chaque vanne expose son `max` (5 min au plus) puis recharge les 5 VTherm. **Ajouter toute nouvelle VTherm à sa liste de rechargement.**
- **Tête qui décroche du réseau Zigbee** : la nuit du 13 au 14 décembre, `radiateur_salon` s'est tue à 23:31 (batterie 70 %) ; toutes les commandes échouaient ensuite (`NWK_NO_ROUTE` dans le log Zigbee2MQTT) et la tête est restée fermée, VTherm la « réparant » en vain toutes les 5 min (`RepairIncorrectStateManager` dans le log HA). Un redémarrage de la tête l'a fait revenir.
- **Une tête qui redémarre repasse en `trv_mode` 2, sans le signaler.** Le 14 décembre 2026 au soir, 5 têtes sur 9 (salon, cuisine, parents_caro, parents_nico, etage1_fenetre) affichaient de nouveau une température cible. Ce sont exactement celles qui s'étaient ré-annoncées sur le réseau (`device_announce` dans le log Zigbee2MQTT) depuis le passage en mode 1. Zigbee2MQTT et le `select` HA affichaient pourtant toujours 1 : seule une lecture sur la tête (`zigbee2mqtt/<tête>/get` avec `{"trv_mode": ""}`) a montré le 2. En mode 2, la tête ignore `valve_position` et régule sur la consigne que VTherm lui écrit, jusqu'à 30 °C. L'automatisation « Chauffage : têtes maintenues en mode vanne » du package remet une tête en mode 1 dès qu'elle s'annonce. Chaque heure (à :17), elle relit aussi le mode des 9 têtes, et un 2 relu déclenche la même remise en mode 1. Elle renvoie ensuite la dernière position écrite par VTherm et note l'opération dans le journal de bord. **Ajouter à ses listes toute nouvelle tête pilotée.**
- Retour arrière, pièce par pièce : remettre l'auto-régulation `medium` par consigne dans la VTherm, puis les têtes en mode 2 (et retirer la tête de l'automatisation ci-dessus).

**Une VTherm neuve démarre arrêtée et éteint ses têtes** (consigne 5 °C). La passer aussitôt en chauffage, preset confort.

> **v12.0** : la fonction « Follow underlying temp change » a été retirée du cœur. Une consigne réglée à la main sur une tête n'est plus reprise par VTherm, qui réapplique la sienne. Pour retrouver ce comportement, installer le plugin [VTherm Follow device changes](https://www.versatile-thermostat.org/fr/plugins/#jmcollin78/vtherm_follow_device_changes).

Entités utiles pour le suivi : `binary_sensor.central_configuration_chaudiere_centrale`, `sensor.central_configuration_number_of_active_devices_for_boiler` et `sensor.central_configuration_total_active_power_for_boiler`. L'écran de l'ESP lit les deux dernières depuis la 0.5.4.

**Détection de fenêtre ouverte : ne pas compter sur les têtes.** Les Spirit ne publient aucun état « fenêtre ouverte » dans zigbee2mqtt.

Essai du 9 décembre 2026 : la fenêtre du palier de l'étage 1 a été ouverte vers 13:00, puis l'étage suivi pendant 10 minutes. Les deux têtes ont vu la température baisser de 0,5 °C. Elles ont réagi en **ouvrant davantage** leur vanne au lieu de la fermer : la demande de `radiateur_etage1_fenetre` est passée de 20 à 27 %, celle de `radiateur_etage1_escalier` est restée à 36 %. Leur sonde, collée au radiateur chaud, voit trop peu le courant d'air.

**Étape VTherm : brancher la détection de fenêtre.** C'est VTherm qui gère les fenêtres : quand une fenêtre s'ouvre, il coupe le chauffage de la pièce. Il y a deux façons de faire :
- **La détection automatique** de VTherm, **en attendant les détecteurs**. Elle surveille la vitesse de baisse de la température mesurée par la sonde de la pièce. Elle ne fonctionne que si la sonde publie assez souvent, et elle réagit en plusieurs minutes. À activer dans chaque VTherm.
- **Les détecteurs d'ouverture**, la solution cible. La plupart des fenêtres en sont équipées, mais ces détecteurs n'ont sans doute jamais été associés au nouveau réseau Zigbee : au 9 décembre 2026, ils n'apparaissent ni dans zigbee2mqtt ni dans HA. Voir « Évolutions possibles ».

### 4. Pilotage économe (package HA)

Fichier : [`homeassistant/packages/chauffage.yaml`](../homeassistant/packages/chauffage.yaml).

1. Dans `configuration.yaml` de HA :
   ```yaml
   homeassistant:
     packages: !include_dir_named packages
   ```
2. Copier le fichier dans `<config>/packages/`, vérifier la configuration, puis redémarrer HA.
3. **Régler les helpers la première fois.** Sans valeur enregistrée, HA les initialise à leur minimum :

   | Helper | Valeur conseillée |
   |---|---|
   | `input_number.chauffage_ecart_forcage` | 1,0 °C |
   | `input_number.chauffage_ecart_liberation` | 0,3 °C |
   | `input_number.chauffage_delai_forcage` | 45 min |
   | `input_number.chauffage_ecart_alerte` | 0,5 °C |
   | `input_number.chauffage_delai_alerte` | 30 min |
   | `input_number.chauffage_arret_minimum` | 10 min |
   | `input_number.chauffage_seuil_arret` | 1,5 |
   | `input_number.chauffage_marche_minimum` | 30 min |

Fonctionnement :
- `sensor.temperature_exterieure` : la température de la météo `weather.forecast_maison`, pour la configuration centrale de VTherm.
- `sensor.chauffage_deficit_max` : le plus grand écart « consigne − température » parmi les VTherm reliées à la chaudière et en mode chauffage. L'attribut `pieces` liste les pièces sous leur consigne. Les VTherm sont trouvées automatiquement, sans liste à maintenir.
- `binary_sensor.chauffage_forcage_piece_froide` (**filet de sécurité**) : une pièce est à au moins 1 °C sous sa consigne depuis 45 min. Il reste actif jusqu'à ce que toutes les pièces soient à 0,3 °C ou moins de leur consigne (`input_number.chauffage_ecart_liberation`, depuis le 23 décembre 2026). Avant, il attendait qu'elles l'aient toutes atteinte : armé chaque matin par la remontée, il tenait la chaudière jusqu'à 22:30 (17 h de relais les 21 et 22 décembre), sans que le RDC soit plus chaud. Sans lui, une pièce seule pourrait ne jamais être chauffée.
- `binary_sensor.chauffage_alerte_piece_froide` : une pièce est à au moins 0,5 °C sous sa consigne depuis 30 min, chaudière éteinte. Une notification HA s'affiche et disparaît d'elle-même.
- `input_boolean.chauffage_forcage_manuel` : force la chaudière, puis s'arrête seul au bout d'une heure.
- `binary_sensor.chauffage_demande_vtherm` (**hystérésis**) : la demande de VTherm, tenue jusqu'à ce que la puissance demandée passe sous `input_number.chauffage_seuil_arret` (1,5). VTherm allume et éteint au même seuil, entier, sans hystérésis (`feature_central_boiler_manager.py`, 12.0.0). Le 17 décembre 2026, la chaudière s'est ainsi coupée à 10:27 avec une puissance de 2,84 : le salon est resté à 18,5 °C pour 19 °C, vannes ouvertes et radiateurs froids. Rejouées sur les températures du 14 au 17 décembre, les règles donnaient la chaudière en marche pendant 34 % des minutes où une pièce en confort était à 0,3 °C sous sa consigne avec un seuil unique de 3, contre 73 % avec arrêt sous 1,5, et 3,4 démarrages par jour au lieu de 6. Ce rejeu ignore que les pièces se seraient réchauffées : les pourcentages sont des majorants.
- `binary_sensor.chauffage_besoin_chaudiere` : la décision finale (demande VTherm avec hystérésis **ou** pièce froide **ou** forçage manuel). Son attribut `raison` en donne l'origine.
- L'automatisation « Chauffage : pilotage chaudière » applique cette décision à `switch.chaudiere_demande_de_chauffe`. Elle respecte une durée minimale d'arrêt et une durée minimale de marche (`input_number.chauffage_marche_minimum`, 30 min, comptée depuis `input_datetime.chauffage_dernier_allumage`, que l'automatisation écrit à chaque allumage : le `last_changed` du relais repart à zéro quand l'ESP se reconnecte), et envoie un keep-alive toutes les 5 min pour le watchdog de l'ESP. Les radiateurs du RDC ne chauffent qu'au bout de 17 à 38 min (température de la tête du salon, 14–17 décembre) : avant la marche minimale, 2 à 3 marches par jour duraient moins de 20 min.
- `sensor.chaudiere_temps_de_chauffe_aujourd_hui` : le temps de chauffe par jour, l'indicateur pour mesurer les économies.
- `sensor.chauffage_temperature_moyenne` : la moyenne simple des températures des pièces reliées à la chaudière.
- `sensor.chauffage_pieces_en_demande` : le nombre de pièces dont la VTherm chauffe. À ne pas confondre avec `sensor.central_configuration_number_of_active_devices_for_boiler`, qui compte les têtes (l'étage 1 en a deux).
- `sensor.chauffage_pieces_ecran` : un résumé compact des pièces (`nom|température|consigne|état;…`) pour l'écran de l'ESP. Il ne sert qu'à lui et peut être exclu du recorder.

### 5. Programme par zone

Dans le même package, sans planificateur HACS. Les VTherm sont réparties en **trois zones**, chacune avec son capteur de programme. L'attribut `pieces` du capteur donne la liste des VTherm de la zone, et son attribut `preset` la valeur VTherm :

| Zone | VTherm | Capteur | Nuit | Journée de travail |
|---|---|---|---|---|
| RDC | `climate.salon_entree_cuisine` | `sensor.chauffage_programme_rdc` | `binary_sensor.chauffage_nuit_rdc` | `binary_sensor.chauffage_journee_rdc` (déjeuner exclu) |
| Parents et palier | `climate.etage_1`, `climate.parents` | `sensor.chauffage_programme_parents` | `binary_sensor.chauffage_nuit` | `binary_sensor.chauffage_journee_chambres` |
| Enfants | `climate.alienor`, `climate.louison` | `sensor.chauffage_programme_enfants` | `binary_sensor.chauffage_nuit` | `binary_sensor.chauffage_journee_chambres` |

Une nouvelle VTherm doit être ajoutée à l'attribut `pieces` d'une zone dans le package, sinon le programme ne la pilote pas.

Deux réglages manuels, indépendants, sur le dashboard et sur l'écran de l'ESP :
- **Présence** (`input_select.chauffage_absence`, l'id date d'avant le mode Nuit) : Présent / Nuit (éco) / Absent (éco) / Départ (hors-gel). « Départ (hors-gel) » s'appelait « Vacances (hors-gel) » jusqu'au 15 décembre 2026, renommé pour ne pas le confondre avec les vacances à la maison.
- **Journée** (`input_select.chauffage_journee_type`) : qui est là pendant une journée de travail.

| Journée | RDC | Parents et palier | Enfants |
|---|---|---|---|
| Travail | éco, sauf le déjeuner | éco | éco |
| Télétravail | confort | confort | éco |
| Vacances à la maison | confort | confort | confort |

Le preset de chaque zone est choisi par priorité :

| Situation | Preset | RDC | Chambres |
|---|---|---|---|
| Présence = « Départ (hors-gel) » | `frost` | 7 °C | 7 °C |
| Présence = « Absent (éco) » | `eco` | 16 °C | 18 °C |
| Présence = « Nuit (éco) », ou nuit programmée de la zone | `eco` | 16 °C | 18 °C |
| Journée de travail, selon le tableau ci-dessus | `eco` | 16 °C | 18 °C |
| Sinon | `comfort` | 19 °C | 19 °C |

- **Nuit.** `input_boolean.chauffage_programme_nuit` l'active. La nuit va de `input_datetime.chauffage_nuit_debut` (22:30) jusqu'au réveil **moins l'anticipation de la zone**. Le réveil est `input_datetime.chauffage_reveil_semaine` (6:30), ou `input_datetime.chauffage_reveil_weekend` (8:00) les samedis et dimanches matin, et tous les matins en « Vacances à la maison » (depuis le 23 décembre 2026), et le jour retenu est celui du prochain matin. Il y a une anticipation par zone, le temps de remonter de l'éco au confort : `input_number.chauffage_anticipation_reveil` pour les chambres (l'id date d'avant les zones) et `input_number.chauffage_anticipation_rdc` pour le RDC, toutes deux à 60 min le 14 décembre 2026. Le RDC part de plus bas (16 °C) : par grand froid, son anticipation devra sans doute être plus longue. `binary_sensor.chauffage_nuit` (chambres) et `binary_sensor.chauffage_nuit_rdc` indiquent si la nuit est en cours, et leur attribut `fin` donne l'heure de fin de la prochaine nuit. Ils restent éteints si le début n'est pas après la fin (les heures doivent passer minuit).
- **Journée de travail.** Les jours de travail et d'école sont cochés un par un (`input_boolean.chauffage_journee_lundi` … `_dimanche`, réglés sur lundi, mardi, jeudi et vendredi). La journée va du départ `input_datetime.chauffage_journee_debut` (8:30 depuis le 15 décembre 2026) jusqu'au retour `input_datetime.chauffage_journee_fin` (16:00) moins l'anticipation de la zone. Pour le RDC, le déjeuner en est retiré : de `input_datetime.chauffage_midi_debut` (12:00) moins l'anticipation du RDC jusqu'à `input_datetime.chauffage_midi_fin` (13:00). `binary_sensor.chauffage_journee_chambres` et `binary_sensor.chauffage_journee_rdc` indiquent si elle est en cours, sans tenir compte du type de journée. Leur attribut `fin` donne l'heure du retour au confort, et l'attribut `midi` du RDC l'heure de remontée pour le déjeuner. `input_boolean.chauffage_programme_journee`, à couper pendant les vacances scolaires, est remplacé par « Vacances à la maison ».
- **Télétravail au jour le jour.** L'automatisation « Chauffage : fin du télétravail » repasse en « Travail » à l'heure de retour (`input_datetime.chauffage_journee_fin`, 16:00), quand la journée de travail est finie pour tout le monde. Choisi le soir, le télétravail vaut donc pour le lendemain, et choisi le matin, pour le jour même. « Vacances à la maison » reste jusqu'à ce qu'on le change.
- **Présence.** À régler à la main, car `person.caro` n'a pas de suivi de position. L'écran connaît les libellés des options des deux réglages (globals `presence_options` et `journee_options` de `climate.yaml`) : les changer aux deux endroits. Si `input_datetime.chauffage_retour` est renseigné, l'automatisation « Chauffage : retour d'absence » repasse d'Absent ou Départ en Présent **2 h avant** le retour, pour que la maison soit chaude à l'arrivée. Une date de retour antérieure au début de l'absence est ignorée.
- **Nuit manuelle.** « Nuit (éco) » met toutes les zones en éco tout de suite, pour se coucher plus tôt que le programme. L'automatisation « Chauffage : fin de la nuit manuelle » repasse en Présent à la première fin de nuit programmée (attribut `fin` des deux capteurs de nuit) ; les zones qui se réveillent plus tard restent en éco par leur propre nuit jusqu'à sa fin. Choisie en journée, elle dure donc jusqu'au matin suivant. Elle fonctionne aussi programme nuit coupé, puisque les heures de fin restent calculées, mais toutes les zones repassent alors en confort en même temps.
- L'automatisation « Chauffage : programme » applique le preset d'une zone à ses VTherm en mode heat **à chaque changement du capteur de la zone**, et à toutes les zones au démarrage de HA. Un preset choisi à la main dans une pièce, par exemple confort la nuit pour un enfant malade, tient donc jusqu'au changement suivant de sa zone.
- **Les capteurs de zone sont indisponibles tant qu'une de leurs entrées l'est**, et l'automatisation ignore ce passage. Au démarrage ou à un rechargement des templates, la nuit passe un instant à `unavailable`. Sans cette garde, la zone affichait « Confort » une fraction de seconde. Le 14 décembre 2026 à 23:22, au déploiement des zones, ce « Confort » a été appliqué, et les 5 pièces sont passées en confort en pleine nuit jusqu'à ce qu'on relance le programme.
- **Au déploiement, recharger les templates et les automatisations avant de supprimer un helper dont dépend un ancien capteur.** Le 15 décembre 2026 à 12:36, le rechargement des `input_boolean` a supprimé `chauffage_programme_journee` alors que l'ancien capteur des chambres en dépendait encore. Il a calculé « Confort », l'ancienne automatisation l'a appliqué, et les 4 chambres sont restées 25 s en confort. Ça s'est corrigé en relançant « Chauffage : programme » (`automation.trigger`), qui réapplique toutes les zones.
- Les températures des presets se règlent dans la configuration centrale de VTherm (`number.central_configuration_preset_*_temp`), sauf pour le RDC, qui a ses propres presets (§ 3). Les deux éco sont sur le dashboard.
- La nuit du 13 au 14 décembre (6–7 °C dehors, vannes fermées), le RDC est passé de 19,7 °C à 22:30 à 17,9 °C à 5:45. Par une nuit douce, l'éco à 16 °C ne déclenche donc pas de chauffe au RDC. Par grand froid il peut l'atteindre, et sa remontée vers 19 °C demandera plus de temps : à surveiller.
- **Pas de valeur `initial` dans les helpers** : HA la réimposerait à chaque démarrage. Les heures, les jours et les anticipations ont été réglés une fois par service (`input_datetime.set_datetime`, `input_boolean.turn_on`, `input_number.set_value`). Sans réglage, les heures valent 00:00 : la nuit reste éteinte, et la journée ne se déclenche pas ou, pour le RDC, sans déjeuner. Les heures du déjeuner ont été réglées le 15 décembre 2026, avant le rechargement des templates.

### 6. Dashboard

Source : [`homeassistant/dashboards/chauffage.yaml`](../homeassistant/dashboards/chauffage.yaml), publiée en dashboard « Chauffage » (`/dashboard-chauffage`, mode stockage). Elle n'utilise que des cartes natives de HA.

- Vue **Chauffage** : état de la maison et de la chaudière (relais, besoin et sa raison, puissance VTherm, écart maximal, temps de chauffe, Wi-Fi de l'ESP, forçages et alerte), tous les seuils de chauffe (allumage, arrêt et durées minimales de la chaudière, démarrage et arrêt du forçage pièce froide, alerte), programme par zone (presets en cours, présence, journée, nuit, journée de travail, déjeuner et jours), températures des presets, pièces (consigne et preset modifiables), têtes (état, consigne envoyée par VTherm, ouverture de vanne) et piles.
- Vue **Courbes** : sur 24 h, la commande de la chaudière, les températures des pièces et de l'extérieur, les seules températures intérieures (axe calé sur les pièces, pour lire l'écart entre elles), la demande VTherm face aux seuils d'allumage et d'arrêt, le plus grand écart face aux seuils du forçage pièce froide, et l'ouverture des vannes. Un graphique par pièce montre la température, la consigne et les plages de chauffe en couleur. Sur 30 jours : temps de chauffe par jour, températures extérieure et intérieure moyennes.

Le dashboard étant en mode stockage, HA garde sa configuration dans `.storage`. Après une modification du fichier source, le republier : le convertir en JSON, puis l'envoyer par le WebSocket `lovelace/config/save` avec `url_path: dashboard-chauffage`.

**Dashboard simplifié.** Pour la commande de tous les jours, le dashboard « Chauffage simple » (`/dashboard-chauffage-simple`, source [`homeassistant/dashboards/chauffage-simple.yaml`](../homeassistant/dashboards/chauffage-simple.yaml), créé le 15 décembre 2026) ne garde que :
- le **mode de chauffage** : Présence et Journée en liste déroulante, la date de retour quand on est absent, et le preset en cours de chaque zone ;
- les **températures** : l'extérieur, l'état du relais de la chaudière, et pour chaque pièce la température relevée, la consigne et le preset, avec trois boutons confort / éco / hors-gel. Un preset choisi ainsi tient jusqu'au prochain changement de la zone (§ 5) ;
- un lien « Tout le détail » vers le dashboard « Chauffage ».

Il se republie de la même façon, avec `url_path: dashboard-chauffage-simple`.

### 7. Réglages de la chaudière

Ces réglages se font sur la façade de la chaudière (notice MS 24 BIC, réf. 71.06199.02). HA ne les voit pas.

| Réglage | Valeur | Depuis |
|---|---|---|
| Température de départ du chauffage | **65 °C** (56 °C auparavant) | 14 déc. 2026, 22:30 |
| Température de l'eau chaude sanitaire | **57 °C** (un peu moins auparavant, valeur non relevée) | 14 déc. 2026, 22:30 |

- **Régler** (§ 4, p. 5) : touches +/- **avec le symbole radiateur** pour le chauffage, touches +/- **avec le symbole robinet** pour l'eau chaude. Hors du menu I, sans validation. La plage du chauffage va de 30 à 85 °C, celle de l'eau chaude de 35 à 60 °C (p. 29).
- **Lire** (§ 20, p. 17) : appui de 5 s sur **I**, puis défilement avec les +/- **de l'eau chaude**. `A00` donne la température du ballon, `A04` la consigne du chauffage, `A05` la température de départ réelle et `A06` la consigne de l'eau chaude. Le menu se ferme seul au bout de 3 min, ou par un nouvel appui de 5 s sur I.
- **`A05` peut dépasser la consigne du chauffage.** Le 14 décembre à 22:30, il affichait 79 °C pour une consigne de 65 °C, alors que HA venait d'ouvrir le relais pour la nuit. C'était sans doute la chaudière qui réchauffait son ballon. Ce réchauffage ne dépend pas du relais, ce qui n'a pas été vérifié. Quelques minutes plus tard, `A00` valait 58 °C, soit le ballon à sa consigne de 57 °C, `A02` valait 0 (brûleur éteint) et `A05` était redescendu à 57 °C : c'est cohérent avec cette explication.
- **Pourquoi 65 °C** : à 56 °C, le matin du 14 décembre, Parents est resté vanne à 100 % pendant 2 h pour ne gagner que 0,7 °C. Aucune pièce n'avait atteint 19 °C à 9:29. La MS 24 BIC n'est pas une chaudière à condensation : ses fumées sortent à 85 °C au minimum (p. 29). Un départ à 56 °C ramène sans doute un retour vers 45–50 °C. C'est sous le repère courant d'environ 55 °C, en dessous duquel les fumées condensent dans une chaudière classique, mais ce repère ne vient pas de la notice. Une eau plus chaude accentue en revanche les oscillations des pièces. On règle donc d'abord l'eau, puis `coef_int` de VTherm si une pièce oscille encore.
- **À vérifier le 15 décembre au matin** : la vitesse de remontée de Parents, l'oscillation d'Étage 1 (19,0 → 18,4 → 19,0 °C entre 06:50 et 07:34 le 14 décembre) et le temps de chauffe du jour.

## Points de vigilance

- **Toutes les vannes fermées alors que la chaudière tourne** : risque de surpression ou de surchauffe du circuit. La MS 24 BIC a un **by-pass automatique** avec clapet anti-retour (notice, schéma hydraulique), qui couvre ce cas. Garder quand même au moins un radiateur bien ouvert, par exemple dans la salle de bain.
- **Post-circulation de 180 s après l'arrêt** (notice, p. 19) : les vannes pilotées sont en général déjà fermées à ce moment-là. Le 14 décembre, aux deux arrêts de 9:29 et 12:21, toutes étaient à 0 dans les 6 s, car c'est leur fermeture qui fait passer la puissance VTherm sous le seuil et couper le relais. Cette eau passe donc par le by-pass et par le radiateur de la salle de bain, qui n'a pas de tête pilotée et reste ouvert. Il n'est donc **pas utile de retarder la fermeture des vannes** de 180 s. Ce serait d'ailleurs contrarié par VTherm, d'après son code (12.0.0) : l'option « Réparer l'état incorrect », activée sur les 5 VTherm, renvoie la consigne de la vanne à chaque cycle de contrôle dès que l'écart dépasse 0,5. Une vanne rouverte par une automatisation serait donc refermée au cycle suivant (`feature_repair_incorrect_state_manager.py`, `underlyings.py` `check_and_repair`). Une telle réouverture ne relancerait pas la chaudière, car la puissance VTherm vient du pourcentage calculé par le TPI, pas de l'ouverture réelle (`feature_power_manager.py` `mean_cycle_power`). Elle coûterait en revanche deux mouvements de moteur de plus par arrêt à des têtes à piles.
- **Panne de HA pendant l'hiver** : le watchdog coupe la chaudière, et la maison refroidit jusqu'au retour de HA. L'antigel intégré à la chaudière continue de fonctionner, mais il ne protège que la chaudière et le circuit, pas la maison : sous 5 °C de température de départ, le brûleur chauffe jusqu'à 30 °C (notice MS 24 BIC, § 22). Voir l'évolution « secours local » ci-dessous.
- **Courts cycles** : ils sont limités par le délai d'activation de VTherm, les durées minimales d'arrêt et de marche du package, le seuil d'arrêt et le délai de la chaudière avant rallumage (paramètre `F11`, 3 min par défaut, réglable jusqu'à 10 min).
- **Pièce seule mal chauffée** : c'est le prix des seuils pondérés. Le filet « pièce froide » et l'alerte le compensent. Si une pièce déclenche souvent le forçage, augmenter sa puissance dans VTherm.

## Évolutions possibles

### Prochaine itération

- **Détecteurs d'ouverture des fenêtres**. La détection automatique a déjà donné un faux positif : le 13 décembre 2026, elle a mis Parents en hors-gel parce qu'une sonde fraîchement appairée refroidissait (voir « Parents » au §3). La plupart des fenêtres ont un détecteur, mais ils ne sont pas en service depuis de nombreux mois : ils sont sans doute hors du nouveau réseau Zigbee, et peut-être sans pile. Pour les utiliser :
  1. changer leurs piles, puis les réappairer dans zigbee2mqtt : « Permit join », puis le bouton ou la procédure de réinitialisation propre à chaque modèle ;
  2. les nommer par pièce et par fenêtre ;
  3. faire un groupe de capteurs binaires par pièce si elle a plusieurs fenêtres ;
  4. renseigner ce groupe dans chaque VTherm, avec un délai d'environ 30 s et l'action hors-gel ;
  5. désactiver alors la détection automatique.

  La détection devient immédiate et fiable, au lieu de prendre plusieurs minutes.

### Plus tard

- **Secours local** : ajouter une sonde DS18B20 sur l'ESP et un `climate: thermostat` ESPHome hors-gel à environ 12 °C, actif seulement quand l'API HA est déconnectée.
- **Sonde extérieure De Dietrich** sur les bornes M2 (1)-(2) de la chaudière (§ 26, p. 21). La température de départ suit alors une courbe climatique « kt », que la notice conseille de régler à 25 pour une maison moyennement isolée avec des radiateurs. L'eau serait moins chaude à la mi-saison et plus chaude par grand froid, et les vannes travailleraient dans une plage plus régulière.
- **Forçage local sans HA** : l'écran ne peut forcer la chaudière qu'à travers HA. Un forçage local, utilisable quand HA est en panne, contournerait le watchdog : il faudrait au minimum le limiter à 30 min.

## Sources

- Notice d'installation De Dietrich MS 24 BIC / MS 24 BIC FF, réf. 71.06199.02 (PDF local, non versionné) : raccordement du thermostat d'ambiance, paramètres et schéma de câblage
- Versatile Thermostat : <https://github.com/jmcollin78/versatile_thermostat>, avec la documentation `documentation/en/feature-central-boiler.md` et `feature-autotpi.md`, et le site <https://www.versatile-thermostat.org>
- Better Thermostat : <https://better-thermostat.org/>
- Composant OpenTherm ESPHome : <https://esphome.io/components/opentherm/>
- SAT : <https://github.com/Alexwijn/SAT> et le fil de discussion <https://community.home-assistant.io/t/custom-component-smart-autotune-thermostat/550542>
- Generic Thermostat : <https://www.home-assistant.io/integrations/generic_thermostat>
- Central Heating : <https://github.com/ErikVabu-Personal/heating-homeassistant>
- Smart Heating Control : <https://github.com/sandreialexandru/Smart-Heating-Control>
- Multi-TRV Heating Controller : <https://github.com/angelinid/MultiTRVHeating>
- Temperature Scheduler : <https://github.com/cpiekacz/ha-temperature-scheduler>
- Hestia Scheduler : <https://github.com/davidanderle/hacs-hestia-scheduler>
- Smart Heating Schedule : <https://community.home-assistant.io/t/smart-heating-schedule-weekly-home-away-heating-schedules-for-any-climate-entity/1034569>
- Secours ESPHome si HA plante : <https://community.home-assistant.io/t/shelly-esphome-to-act-as-a-thermostat-in-case-ha-crashes/1002575>
