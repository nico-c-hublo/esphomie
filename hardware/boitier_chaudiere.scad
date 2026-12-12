// Boîtier de l'interface chaudière : ESP32 + module relais 2 canaux.
//
// Le contact du relais coupe le 230 V du thermostat d'ambiance. Le boîtier a
// donc deux compartiments séparés par une cloison pleine hauteur :
//   - à gauche (vu de face), le compartiment 230 V : module relais, arrivée du
//     câble de la chaudière (par l'arrière ou par un presse-étoupe), bride ;
//   - à droite, le compartiment basse tension : ESP32 sur sa carte support,
//     arrivée du câble USB ; dans le couvercle, les LEDs, l'écran OLED et le
//     bouton rotatif.
// Le couvercle se visse (6 vis M3) : il faut un outil pour l'ouvrir.
//
// Les cotes des cartes ont été mesurées sur les pièces achetées. Pour d'autres
// cartes, les reprendre au pied à coulisse avant d'imprimer. Voir docs/boitier.md.
//
// Export : choisir `part`, puis F6 et « Export STL ». En ligne de commande :
//   openscad -D 'part="boitier"'   -o boitier.stl   boitier_chaudiere.scad
//   openscad -D 'part="couvercle"' -o couvercle.stl boitier_chaudiere.scad
//   openscad -D 'part="bride"'     -o bride.stl     boitier_chaudiere.scad
// Les pièces sont déjà orientées pour l'impression, sans supports.

/* [Pièce] */
part = "assemblage"; // [assemblage, boitier, couvercle, bride, controle]

/* [Parois] */
wall = 2.4;      // parois et cloison (6 périmètres de 0,4 mm)
floor_t = 2.4;   // fond (côté mur)
lid_t = 2.4;     // couvercle
lid_chamfer = 0.5;  // chanfrein du bord de la face avant
inner_h = 32;    // hauteur utile intérieure
corner_r = 3;    // arrondi des angles extérieurs
fit = 0.3;       // jeu d'emboîtement du couvercle

// Cotes des cartes mesurées au pied à coulisse le 12 décembre 2026 (voir
// docs/boitier.md, « Cotes mesurées »).

/* [Module relais 2 canaux] */
// Longueur (côté borniers) × profondeur de la carte
relay_pcb = [38, 50];
// Trous de fixation [u, v] : u le long du côté borniers, v depuis ce côté.
// Trous de 3 mm à 3 mm des bords.
relay_holes = [[3, 3], [35, 3], [3, 47], [35, 47]];
relay_hole_d = 2.6;        // avant-trou pour vis M3 autotaraudeuse
relay_standoff_h = 5;
relay_h = 15.5;            // dessus des relais au-dessus de la carte
relay_term = [8.5, 10];    // borniers : largeur × hauteur
relay_term_inset = 4.5;    // les borniers sont en retrait du bord de la carte
relay_header_h = 8.5;      // connecteur basse tension, picots droits, bord opposé aux borniers
term_gap = 26;             // place devant les borniers pour les fils 230 V
header_gap = 8;            // entre les connecteurs basse tension et la cloison

/* [Carte ESP32] */
lv_board = "adaptateur"; // [adaptateur, plaque_5x7]
lv_standoff_h = 5;
usb_space = 16;  // sous la carte : bout de la fiche micro-USB et câble
top_space = 14;  // au-dessus de la carte : connecteur de l'écran

/* [Entrée du câble 230 V] */
hv_entry = "arriere"; // [arriere, presse_etoupe, les_deux]
gland_d = 16.3;       // presse-étoupe M16 × 1,5 (câble Ø 4–8 mm)
gland_z = 13;         // hauteur de l'axe au-dessus du fond

/* [Câble USB] */
usb_w = 6;        // largeur de l'encoche
usb_depth = 12;   // profondeur de l'encoche depuis le haut de la paroi
usb_cable_d = 4.5;

/* [Module feu tricolore 3 LEDs] */
// Carte verticale en T, LED rouge en haut : une tête qui porte les 3 LEDs, un
// col étroit, puis un pied avec 2 trous et le connecteur 4 broches, coudé dans
// le plan de la carte, vers le bas. Les trois parties sont centrées sur l'axe des LEDs.
led_d = 8;                 // diamètre des LEDs (trou : + 0,4)
led_collar_d = 9;          // collerette à la base des LEDs
led_pitch = 11;            // entraxe des LEDs
led_head = [13, 35];       // tête : largeur × hauteur
led_neck = [5, 10];        // col (12 mesuré ; 10 pour retomber sur led_holes, à vérifier)
led_foot = [21.5, 8.5];    // pied, broches non comprises
led_top = 5.5;             // centre de la LED rouge depuis le haut de la tête
led_mod_h = 12.5;          // du dessous de la carte au sommet des LEDs
led_proud = 2;             // les LEDs dépassent d'autant de la face avant
led_holes = [15, 42.5];    // trous Ø 3 du pied : entraxe, distance de leur ligne au centre de la LED rouge
led_peg_hole = 1.7;        // avant-trou pour vis M2 × 6 autotaraudeuse

/* [Écran OLED SH1106 1,3"] */
oled = true;                 // false : couvercle à LEDs seules, comme en 0.4.0
oled_pcb = [35.4, 33.5];     // carte de l'écran, connecteur en haut
oled_holes = [30.4, 28.4];   // entraxe des 4 trous de fixation Ø 3
oled_win = [31, 16];         // fenêtre : zone active (29,4 × 14,7) + marge
oled_win_dy = 1.5;           // centre de la zone active au-dessus du centre de la carte
oled_glass = [35, 22];       // verre
oled_glass_dy = -0.25;       // centre du verre au-dessus du centre de la carte
oled_glass_t = 3.0;          // du dessus de la carte à la face avant du verre
oled_back_h = 1.5;           // composants au dos de la carte
oled_peg_hole = 1.7;         // avant-trou pour vis M2 × 4 autotaraudeuse

/* [Bouton rotatif KY-040] */
// Monté broches vers le haut du boîtier. Cotes dans cette position, alors qu'il
// a été mesuré broches en bas (voir docs/boitier.md, « Cotes mesurées »).
enc_hole_d = 7.4;            // canon fileté M7
enc_pcb = [19, 26];          // carte, connecteur coudé non compris
enc_axis = [8, 10];          // axe de l'encodeur depuis le bord gauche et le bord bas de la carte
enc_body = 12.5;             // côté du corps carré de l'encodeur
enc_body_h = 7;              // corps : du dessus de la carte à la base du canon
// Trous Ø 3 de la carte, depuis l'axe : sur le bord droit, au-dessus et en dessous
enc_holes = [[8.5, -5.5], [8.5, 11.5]];
enc_tab = [0, -5.8];         // ergot anti-rotation, depuis l'axe : logé dans une cuvette du couvercle (7,8 mesuré, -2 après essai)
enc_header_x = -0.5;         // centre du connecteur coudé, depuis l'axe
enc_header_h = 4;            // connecteur : hauteur depuis le dessous de la carte
enc_peg_hole = 1.7;          // avant-trou pour vis M2 × 6 autotaraudeuse

/* [Couvercle] */
skirt_t = 1.6;   // jupe d'emboîtement
skirt_h = 4;

/* [Vis] */
post_d = 7;
post_hole = 2.6;  // M3 autotaraudeuse ; 4,0 pour un insert fileté M3
post_depth = 10;
lid_screw_d = 3.4;
csk_d = 6.8;      // tête fraisée M3

$fn = 48;

// ---------------------------------------------------------------------------
// Cartes basse tension, vues de face dans le boîtier : ESP32 debout, antenne
// en haut, prise USB en bas. Cotes [largeur, hauteur] dans cette position.
// « adaptateur » : « ESP32 Terminal Adapter » 38 broches, 66,2 × 78,5 mm,
//   posé borniers à gauche (rang 5V…3V3, côté cloison) et à droite (rang
//   CLK…GND). Trous Ø 3,5 à 3 mm des bords. Borniers de 7 × 9 mm sur 67 mm
//   de long, en retrait de 5,5 mm du bord. ESP32 enfiché : prise USB à 33 mm
//   du bord gauche, bas de l'ESP32 à 14,5 mm du bas de la carte, point le plus
//   haut à 17,5 mm au-dessus de la carte.
// « plaque_5x7 » : plaque pastillée 50 × 70 mm, trous Ø 2 (vis M2).

is_plaque = lv_board == "plaque_5x7";
lv_pcb = is_plaque ? [50, 70] : [66.2, 78.5];
lv_holes = is_plaque
    ? [[2.5, 2.5], [47.5, 2.5], [2.5, 67.5], [47.5, 67.5]]
    : [[3, 3], [63.2, 3], [3, 75.5], [63.2, 75.5]];
lv_hole_d = is_plaque ? 1.7 : 2.6;
lv_term = [7, 9, 67];         // borniers de l'adaptateur : largeur, hauteur, longueur
lv_term_inset = 5.5;          // retrait des borniers depuis le bord de la carte
esp_usb_x = 33;               // centre de la prise USB depuis le bord gauche de la carte
esp_y0 = 14.5;                // bas de l'ESP32 depuis le bas de la carte
esp_top = 17.5;               // point le plus haut de l'ESP32 au-dessus de la carte
// Les borniers de l'adaptateur s'ouvrent vers ses bords : 11 mm devant chaque
// rangée pour les fils
lv_margin_x = is_plaque ? 5 : 11 - lv_term_inset;

// ---------------------------------------------------------------------------
// Cotes dérivées. Origine : angle extérieur bas gauche du fond, vu de face.
// x vers la droite, y vers le haut (sur le mur), z vers l'avant.

hv_w = term_gap - relay_term_inset + relay_pcb[1] + header_gap;   // largeur intérieure 230 V
lv_w = lv_pcb[0] + 2 * lv_margin_x;            // largeur intérieure BT
in_y = max(relay_pcb[0] + 30, lv_pcb[1] + usb_space + top_space);

W = 3 * wall + hv_w + lv_w;
D = 2 * wall + in_y;
H = floor_t + inner_h;   // hauteur du boîtier sans couvercle

hv_x0 = wall;
part_x0 = wall + hv_w;          // cloison
lv_x0 = part_x0 + wall;
in_y0 = wall;

relay_x0 = hv_x0 + term_gap - relay_term_inset;   // bord de la carte relais, côté borniers
relay_y0 = in_y0 + (in_y - relay_pcb[0]) / 2;
lv_bx0 = lv_x0 + lv_margin_x;
lv_by0 = in_y0 + usb_space;

// Passage des fils basse tension dans la cloison (VCC, IN1, JD-VCC, GND)
notch_y = relay_y0 + relay_pcb[0] / 2;
notch_w = 14;
notch_depth = 10;

// Bride du câble 230 V, devant les borniers
clamp_x = hv_x0 + term_gap / 2;
clamp_y = in_y0 + 26;
clamp_pitch = 15;
clamp_post_h = 8;
clamp_len = clamp_pitch + 8;
clamp_w = 8;
clamp_plate_t = 4;
clamp_tongue_w = clamp_pitch - post_d - 1;
clamp_tongue_h = clamp_post_h - 2.5;   // serre un câble dès 2,5 mm

// Passage arrière du câble 230 V (fils sortant du mur)
rear_slot = [16, 10];
rear_slot_c = [hv_x0 + 14, in_y0 + 12];
gland_x = hv_x0 + 18;

usb_x = lv_bx0 + (is_plaque ? lv_pcb[0] / 2 : esp_usb_x);

// Vis du couvercle : 4 angles + 2 aux extrémités de la cloison.
// Les colonnes mordent de 1 mm dans les parois pour s'y souder.
po = wall + post_d / 2 - 1;
post_pos = [
    [po, po], [W - po, po], [po, D - po], [W - po, D - po],
    [part_x0 + wall / 2, po], [part_x0 + wall / 2, D - po],
];

// Module feu tricolore : debout contre la paroi droite, au-dessus des borniers
// de droite, à l'écart de l'ESP32. Son haut reste sous la colonne d'angle.
led_mod_w = max(led_head[0], led_neck[0], led_foot[0]);
led_mod_len = led_foot[1] + led_neck[1] + led_head[1];
led_mod_x = W - wall - fit - skirt_t - 1 - led_mod_w / 2;   // axe des LEDs
led_mod_top = D - po - (post_d + 2 * fit) / 2 - 1;
led_mod_bot = led_mod_top - led_mod_len;                    // bas du pied
led_y = [for (i = [0 : 2]) led_mod_top - led_top - i * led_pitch];
led_pcb_z = H + lid_t + led_proud - led_mod_h;   // dessous de la carte
// Plots repérés depuis la LED rouge, qui cale la carte : ils ne dépendent pas des longueurs tête, col, pied.
led_pegs = [for (s = [-1, 1]) [led_mod_x + s * led_holes[0] / 2, led_y[0] - led_holes[1]]];
led_labels = ["Alarme", "Chauffe", "HA"];
led_colors = ["red", "yellow", "green"];

// Écran : entre la cloison et le module LEDs, en haut. Son connecteur (en haut)
// tombe dans la marge haute, au-dessus de l'antenne et non de l'ESP32.
// Centré entre la cloison et le module LEDs, mais la fenêtre, chanfrein compris
// (1,3 mm), garde 2 mm avec les légendes gravées à gauche des LEDs.
led_label_size = 3.3;   // gras : traits d'environ 0,6 mm. Plus grand, l'écran poussé à gauche touche la colonne de la cloison
led_label_w = 17;       // largeur de la plus longue légende, « Chauffe »
oled_c = [min((part_x0 + wall + post_d / 2 + led_mod_x - led_mod_w / 2) / 2,
              led_mod_x - led_d / 2 - 3 - led_label_w - 2 - 1.3 - oled_win[0] / 2),
          D - wall - fit - skirt_t - 0.5 - oled_pcb[1] / 2];
oled_win_c = oled_c + [0, oled_win_dy];
// Bouton rotatif : en bas à gauche, au-dessus des borniers de gauche. Sa carte
// reste sous le bas de l'ESP32 et son connecteur à gauche de l'ESP32.
enc_c = [lv_x0 + 18, in_y0 + 13];
enc_pcb_z = H - enc_body_h - 1.6;   // dessous de la carte du bouton


echo(str("Boîtier : ", W, " × ", D, " × ", H + lid_t, " mm (hors oreilles)"));

// ---------------------------------------------------------------------------

module rounded_rect(size, r) {
    offset(r) offset(-r) square(size);
}

module rounded_block(size, r) {
    linear_extrude(size[2]) rounded_rect([size[0], size[1]], r);
}

module standoff(p, h, hole_d) {
    translate([p[0], p[1], floor_t - 0.01]) cylinder(d = hole_d + 3.4, h = h + 0.01);
}

module standoff_hole(p, h, hole_d) {
    translate([p[0], p[1], 0.8]) cylinder(d = hole_d, h = floor_t + h);
}

function relay_hole_pos(h) = [relay_x0 + h[1], relay_y0 + h[0]];
function lv_hole_pos(h) = [lv_bx0 + h[0], lv_by0 + h[1]];

// Oreille de fixation murale, côté gauche ; mirror() pour le côté droit
module ear_2d() {
    difference() {
        hull() {
            translate([1, D / 2 - 10]) square([1, 20]);
            translate([-8, D / 2]) circle(d = 14);
        }
        hull() for (dy = [-2, 2]) translate([-8, D / 2 + dy]) circle(d = 4.5);
    }
}

module ears() {
    linear_extrude(4) ear_2d();
    translate([W, 0, 0]) mirror([1, 0, 0]) linear_extrude(4) ear_2d();
}

// Ancrage pour collier de serrage (câble USB)
tie = [10, 8, 5];
tie_c = [usb_x, in_y0 + 9];

module box() {
    difference() {
        union() {
            difference() {
                rounded_block([W, D, H], corner_r);
                translate([wall, wall, floor_t]) cube([W - 2 * wall, D - 2 * wall, H]);
            }
            // Cloison 230 V / basse tension
            translate([part_x0, in_y0 - 0.01, floor_t - 0.01]) cube([wall, in_y + 0.02, inner_h + 0.01]);
            // Colonnes des vis du couvercle
            for (p = post_pos) translate([p[0], p[1], floor_t - 0.01]) cylinder(d = post_d, h = inner_h + 0.01);
            // Entretoises
            for (h = relay_holes) standoff(relay_hole_pos(h), relay_standoff_h, relay_hole_d);
            for (h = lv_holes) standoff(lv_hole_pos(h), lv_standoff_h, lv_hole_d);
            // Colonnes de la bride 230 V
            for (s = [-1, 1])
                translate([clamp_x + s * clamp_pitch / 2, clamp_y, floor_t - 0.01])
                    cylinder(d = post_d, h = clamp_post_h + 0.01);
            // Ancrage du collier USB
            translate([tie_c[0] - tie[0] / 2, tie_c[1] - tie[1] / 2, floor_t - 0.01]) cube(tie + [0, 0, 0.01]);
            ears();
        }
        // Avant-trous des vis
        for (p = post_pos) translate([p[0], p[1], H - post_depth]) cylinder(d = post_hole, h = post_depth + 1);
        for (h = relay_holes) standoff_hole(relay_hole_pos(h), relay_standoff_h, relay_hole_d);
        for (h = lv_holes) standoff_hole(lv_hole_pos(h), lv_standoff_h, lv_hole_d);
        for (s = [-1, 1])
            translate([clamp_x + s * clamp_pitch / 2, clamp_y, floor_t + clamp_post_h - 7.5])
                cylinder(d = post_hole, h = 8);
        // Tunnel du collier (largeur 4,5 × hauteur 2)
        translate([tie_c[0] - tie[0] / 2 - 1, tie_c[1] - 2.25, floor_t + 1]) cube([tie[0] + 2, 4.5, 2]);
        // Passage des fils basse tension dans la cloison
        translate([part_x0 - 1, notch_y - notch_w / 2, H - notch_depth]) cube([wall + 2, notch_w, notch_depth + 1]);
        // Encoche du câble USB, en bas du compartiment basse tension
        translate([usb_x - usb_w / 2, -1, H - usb_depth]) cube([usb_w, wall + 2, usb_depth + 1]);
        // Entrée du câble 230 V
        if (hv_entry != "presse_etoupe")
            translate([rear_slot_c[0], rear_slot_c[1], -1]) linear_extrude(floor_t + 2)
                hull() for (dx = [-1, 1]) translate([dx * (rear_slot[0] - rear_slot[1]) / 2, 0]) circle(d = rear_slot[1]);
        if (hv_entry != "arriere")
            translate([gland_x, -1, floor_t + gland_z]) rotate([-90, 0, 0]) cylinder(d = gland_d, h = wall + 2);
    }
}

// ---------------------------------------------------------------------------
// Couvercle, modélisé en position montée (face avant en z = H + lid_t)

module bolt_2d() {
    polygon([[0.8, 5], [-2.6, -0.4], [-0.2, -0.4], [-1.2, -5], [2.6, 0.6], [0.2, 0.6]]);
}

module warning_2d(s) {
    tri = [[0, s / sqrt(3)], [s / 2, -s / (2 * sqrt(3))], [-s / 2, -s / (2 * sqrt(3))]];
    difference() {
        polygon(tri);
        offset(-1.6) polygon(tri);
    }
    translate([0, -0.8]) scale(s / 24) bolt_2d();
}

module engravings_2d() {
    hv_cx = hv_x0 + hv_w / 2;
    translate([hv_cx, D / 2 + 14]) warning_2d(24);
    translate([hv_cx, D / 2 - 6]) text("230 V", size = 7, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");
    translate([hv_cx, D / 2 - 18]) text("Couper le disjoncteur", size = 4, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");
    translate([hv_cx, D / 2 - 23.5]) text("avant d'ouvrir", size = 4, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");
    for (i = [0 : 2])
        translate([led_mod_x - led_d / 2 - 3, led_y[i]]) text(led_labels[i], size = led_label_size, font = "Liberation Sans:style=Bold", halign = "right", valign = "center");
    if (oled)
        translate([oled_c[0], (oled_win_c[1] - oled_win[1] / 2 + enc_c[1]) / 2]) text("Chaudière", size = 6, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");
    else
        translate([lv_x0 + lv_w / 2, D / 2 - 10]) text("Chaudière", size = 6, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");
}

function enc_hole_pos() = [for (h = enc_holes) enc_c + h];
function oled_hole_pos() = [for (sx = [-1, 1], sy = [-1, 1]) oled_c + [sx * oled_holes[0] / 2, sy * oled_holes[1] / 2]];

module lid() {
    post_clear = post_d + 2 * fit;
    difference() {
        union() {
            // Plaque, face avant chanfreinée : le chanfrein absorbe le pied d'éléphant
            // de la première couche, puisque la face est imprimée sur le plateau.
            hull() {
                translate([0, 0, H]) linear_extrude(lid_t - lid_chamfer) rounded_rect([W, D], corner_r);
                translate([0, 0, H + lid_t - 0.01]) linear_extrude(0.01) offset(delta = -lid_chamfer) rounded_rect([W, D], corner_r);
            }
            // Jupe d'emboîtement le long des parois extérieures
            translate([0, 0, H - skirt_h]) difference() {
                linear_extrude(skirt_h + 0.01) difference() {
                    translate([wall + fit, wall + fit]) square([W - 2 * (wall + fit), D - 2 * (wall + fit)]);
                    translate([wall + fit + skirt_t, wall + fit + skirt_t])
                        square([W - 2 * (wall + fit + skirt_t), D - 2 * (wall + fit + skirt_t)]);
                }
                translate([part_x0 - fit, 0, -1]) cube([wall + 2 * fit, D, skirt_h + 2]);
            }
            // Deux nervures qui encadrent le haut de la cloison
            for (x = [part_x0 - fit - skirt_t, part_x0 + wall + fit])
                difference() {
                    translate([x, wall + fit, H - skirt_h]) cube([skirt_t, in_y - 2 * fit, skirt_h + 0.01]);
                    translate([x - 1, notch_y - notch_w / 2, H - skirt_h - 1]) cube([skirt_t + 2, notch_w, skirt_h + 1]);
                }
            // Languette qui referme l'encoche USB au-dessus du câble
            translate([usb_x - usb_w / 2 + fit, 0, H - usb_depth + usb_cable_d])
                cube([usb_w - 2 * fit, wall, usb_depth - usb_cable_d + 0.01]);
            // Plots de fixation du module LEDs, sous les 2 trous du pied
            for (p = led_pegs) translate([p[0], p[1], led_pcb_z + 1.6]) cylinder(d = 4, h = H - led_pcb_z - 1.6 + 0.01);
            if (oled) {
                // Plots de l'écran : la carte s'y visse, le verre vient contre le couvercle
                for (p = oled_hole_pos()) translate([p[0], p[1], H - oled_glass_t]) cylinder(d = 4, h = oled_glass_t + 0.01);
                // Plots du bouton : ils tiennent la carte à la hauteur du corps de l'encodeur
                for (p = enc_hole_pos()) translate([p[0], p[1], H - enc_body_h]) cylinder(d = 4, h = enc_body_h + 0.01);
            }
        }
        for (p = post_pos) {
            translate([p[0], p[1], H - skirt_h - 1]) cylinder(d = post_clear, h = skirt_h + 1);
            translate([p[0], p[1], H - 1]) cylinder(d = lid_screw_d, h = lid_t + 2);
            translate([p[0], p[1], H + lid_t - (csk_d - lid_screw_d) / 2]) cylinder(d1 = lid_screw_d, d2 = csk_d, h = (csk_d - lid_screw_d) / 2 + 0.01);
        }
        for (y = led_y) translate([led_mod_x, y, H - 1]) cylinder(d = led_d + 0.4, h = lid_t + 2);
        for (p = led_pegs) translate([p[0], p[1], led_pcb_z]) cylinder(d = led_peg_hole, h = H - led_pcb_z + 1.4);
        if (oled) {
            // Fenêtre de l'écran, chanfreinée à 45° côté face avant
            translate([oled_win_c[0], oled_win_c[1], H - 1]) linear_extrude(1 + lid_t - 1.2 + 0.01)
                square(oled_win, center = true);
            translate([oled_win_c[0], oled_win_c[1], H + lid_t - 1.2])
                linear_extrude(1.2 + 0.01, scale = [(oled_win[0] + 2.6) / oled_win[0], (oled_win[1] + 2.6) / oled_win[1]])
                    square(oled_win, center = true);
            for (p = oled_hole_pos()) translate([p[0], p[1], H - oled_glass_t - 1]) cylinder(d = oled_peg_hole, h = oled_glass_t + 1 + 1.4);
            // Canon du bouton rotatif, cuvette de son ergot anti-rotation, avant-trous de ses plots
            translate([enc_c[0], enc_c[1], H - 1]) cylinder(d = enc_hole_d, h = lid_t + 2);
            translate([enc_c[0] + enc_tab[0], enc_c[1] + enc_tab[1], H - 1]) cylinder(d = 2.8, h = 1 + lid_t - 0.8);
            for (p = enc_hole_pos()) translate([p[0], p[1], H - enc_body_h - 1]) cylinder(d = enc_peg_hole, h = enc_body_h + 1 + 1.4);
        }
        translate([0, 0, H + lid_t - 0.6]) linear_extrude(1) engravings_2d();
    }
}

// ---------------------------------------------------------------------------
// Bride du câble 230 V, modélisée à plat (languette vers le haut pour l'impression)

module clamp() {
    difference() {
        union() {
            translate([-clamp_len / 2, -clamp_w / 2, 0]) cube([clamp_len, clamp_w, clamp_plate_t]);
            translate([-clamp_tongue_w / 2, -clamp_w / 2, clamp_plate_t - 0.01]) cube([clamp_tongue_w, clamp_w, clamp_tongue_h + 0.01]);
        }
        for (s = [-1, 1]) translate([s * clamp_pitch / 2, 0, -1]) cylinder(d = 3.4, h = clamp_plate_t + 2);
    }
}

// ---------------------------------------------------------------------------
// Fantômes des cartes, pour vérifier l'encombrement dans l'assemblage

// Module relais : carte, deux relais, borniers côté gauche (en retrait du bord),
// connecteur basse tension à picots droits côté cloison, avec ses fils Dupont
module ghost_relay() {
    translate([relay_x0, relay_y0, floor_t + relay_standoff_h]) {
        cube([relay_pcb[1], relay_pcb[0], 1.6]);
        for (u = [relay_pcb[0] * 0.25, relay_pcb[0] * 0.75])
            translate([relay_term_inset + relay_term[0] + 2, u - 7.75, 1.6]) cube([19, 15.5, relay_h]);
        translate([relay_term_inset, 2, 1.6]) cube([relay_term[0], relay_pcb[0] - 4, relay_term[1]]);
        translate([relay_pcb[1] - 4.5, relay_pcb[0] / 2 - 8, 1.6]) cube([2.5, 16, relay_header_h + 14]);
    }
}

// Carte support, ses borniers (adaptateur), l'ESP32 DevKit (28 × 55) compté
// sur toute sa hauteur, et la fiche micro-USB
module ghost_lv() {
    translate([lv_bx0, lv_by0, floor_t + lv_standoff_h]) {
        cube([lv_pcb[0], lv_pcb[1], 1.6]);
        if (is_plaque)
            translate([(lv_pcb[0] - 28) / 2, (lv_pcb[1] - 55) / 2, 1.6 + 8.5]) cube([28, 55, 4.8]);
        else {
            translate([esp_usb_x - 14, esp_y0, 1.6]) cube([28, 55, esp_top]);
            translate([esp_usb_x - 5.5, esp_y0 - 19, 1.6 + esp_top - 5.1]) cube([11, 19, 7]);
            for (x = [lv_term_inset, lv_pcb[0] - lv_term_inset - lv_term[0]])
                translate([x, (lv_pcb[1] - lv_term[2]) / 2, 1.6]) cube([lv_term[0], lv_term[2], lv_term[1]]);
        }
    }
}

// Écran et bouton rotatif, en position montée sous le couvercle (z = H).
// Connecteurs avec fils Dupont, le cas le plus encombrant.
module ghost_oled() {
    translate([oled_c[0] - oled_pcb[0] / 2, oled_c[1] - oled_pcb[1] / 2, H - oled_glass_t - 1.6]) {
        cube([oled_pcb[0], oled_pcb[1], 1.6]);
        translate([4, 4, -oled_back_h]) cube([oled_pcb[0] - 8, oled_pcb[1] - 12, oled_back_h]);
        translate([(oled_pcb[0] - 10.2) / 2, oled_pcb[1] - 3.8, -16.5]) cube([10.2, 2.5, 16.5]);
    }
    translate([oled_c[0] - oled_glass[0] / 2, oled_c[1] + oled_glass_dy - oled_glass[1] / 2, H - oled_glass_t])
        cube([oled_glass[0], oled_glass[1], oled_glass_t - 0.05]);
}

// Bouton : corps de l'encodeur contre le couvercle, carte percée de ses 2 trous,
// connecteur coudé dans le plan de la carte, vers le haut, avec ses fils Dupont
module ghost_encoder() {
    translate([enc_c[0], enc_c[1], 0]) {
        translate([-enc_body / 2, -enc_body / 2, H - enc_body_h]) cube([enc_body, enc_body, enc_body_h - 0.05]);
        difference() {
            translate([-enc_axis[0], -enc_axis[1], enc_pcb_z]) cube([enc_pcb[0], enc_pcb[1], 1.6 - 0.05]);
            for (h = enc_holes) translate([h[0], h[1], enc_pcb_z - 1]) cylinder(d = 3, h = 4);
        }
        translate([enc_header_x - 6.5, enc_pcb[1] - enc_axis[1] - 2.5, enc_pcb_z]) cube([13, 22.5, enc_header_h]);
    }
}

module led_mod_2d() {
    translate([-led_foot[0] / 2, 0]) square(led_foot);
    translate([-led_neck[0] / 2, led_foot[1] - 0.01]) square([led_neck[0], led_neck[1] + 0.02]);
    translate([-led_head[0] / 2, led_foot[1] + led_neck[1]]) square(led_head);
}

// Module feu tricolore : carte en T percée de ses 2 trous, LEDs à travers le
// couvercle, connecteur coudé et fils Dupont dans le plan de la carte, vers le bas.
module ghost_leds(colored = false) {
    translate([led_mod_x, led_mod_bot, led_pcb_z]) {
        difference() {
            linear_extrude(1.6) led_mod_2d();
            for (s = [-1, 1]) translate([s * led_holes[0] / 2, led_y[0] - led_holes[1] - led_mod_bot, -1]) cylinder(d = 3, h = 4);
        }
        translate([-5.1, -20, 0]) cube([10.2, 22.5, 4.1]);
    }
    for (i = [0 : 2])
        color(colored ? led_colors[i] : undef) translate([led_mod_x, led_y[i], led_pcb_z + 1.6]) {
            cylinder(d = led_collar_d, h = 1);
            cylinder(d = led_d, h = led_mod_h - 1.6);
        }
}

module ghosts() {
    color("royalblue", 0.6) ghost_relay();
    color("darkgreen", 0.6) ghost_lv();
}

module lid_ghosts() {
    color("black", 0.8) ghost_leds(true);
    if (oled) {
        color("midnightblue", 0.8) ghost_oled();
        color("dimgray", 0.8) ghost_encoder();
    }
}

// ---------------------------------------------------------------------------

if (part == "boitier") {
    box();
} else if (part == "couvercle") {
    translate([0, D, H + lid_t]) rotate([180, 0, 0]) lid();
} else if (part == "bride") {
    clamp();
} else if (part == "assemblage") {
    color("lightgray") box();
    color("white", 0.35) translate([0, 0, 20]) lid();
    translate([0, 0, 20]) lid_ghosts();
    color("orange") translate([clamp_x, clamp_y, floor_t + clamp_post_h + clamp_plate_t]) rotate([180, 0, 0]) clamp();
    ghosts();
} else if (part == "controle") {
    // Contrôle d'encombrement, couvercle monté : doit être vide.
    intersection() {
        lid_ghosts();
        union() { box(); ghosts(); }
    }
    intersection() { ghost_oled(); ghost_encoder(); }
    intersection() { ghost_oled(); ghost_leds(); }
    intersection() { ghost_encoder(); ghost_leds(); }
    intersection() {
        lid_ghosts();
        lid();
    }
}
