// A potted Monstera

// Pot top outer diameter (mm)
pot_d = 72;          // [45:2:100]
// Pot height (mm)
pot_h = 58;          // [35:2:85]
// Decorative vertical flutes on pot (0 for smooth)
pot_ribs = 20;       // [0:2:32]
// Leaves in lower layer
lower_leaves = 6;    // [3:1:7]
// Leaves in upper layer
upper_leaves = 6;    // [3:1:7]
// Plant height above pot rim (mm)
plant_height = 165;  // [100:5:200]
// Leaf size multiplier
leaf_scale = 1.1;    // [0.7:0.05:1.3]
// Leaf blade thickness (mm)
leaf_thick = 2.6;    // [1.8:0.2:4.0]
// Stem base diameter (mm)
stem_d = 4.8;        // [3.0:0.2:6.5]
// Downward leaf droop angle (deg)
droop_angle = 46;    // [24:2:64]

$fn = 48;

// ---- PART 1 ----
// Quadratic Bezier point helper
function bez2(p0, p1, p2, t) =
  (1 - t) * (1 - t) * p0 + 2 * (1 - t) * t * p1 + t * t * p2;

// Cubic Bezier point helper
function bez3(p0, p1, p2, p3, t) =
  let(u = 1 - t)
  u*u*u * p0 + 3*u*u*t * p1 + 3*u*t*t * p2 + t*t*t * p3;

// Smoothstep helper clamped to [0, 1]
function smoothstep(e0, e1, x) =
  let(t = max(0, min(1, (x - e0) / (e1 - e0))))
  t * t * (3 - 2 * t);

// Curved leaf surface Z height: arches strongly downward along Y and domes across X
function leaf_z(x, y, r_arch, r_cup) =
  -(y * y) / (2 * r_arch) - (x * x) / (2 * r_cup);

// Deep cordate (heart-shaped) 2D Monstera deliciosa leaf outline with full basal lobes
function leaf_outline_2d(L, n = 20) =
  let(
    // Basal sinus sweeping back into rounded heart ears, then out to broad lower belly
    a0 = [0.02 * L,  0.00 * L],
    a1 = [0.11 * L, -0.17 * L],
    a2 = [0.35 * L, -0.15 * L],
    a3 = [0.45 * L,  0.14 * L],
    // Broad belly curving smoothly up to the pointed Monstera apex (C1 tangent at a3)
    b0 = a3,
    b1 = [0.55 * L,  0.43 * L],
    b2 = [0.27 * L,  0.80 * L],
    b3 = [0.00 * L,  1.00 * L],
    r_low  = [for (i = [0 : n - 1]) bez3(a0, a1, a2, a3, i / n)],
    r_high = [for (i = [0 : n])     bez3(b0, b1, b2, b3, i / n)],
    right  = concat(r_low, r_high),
    left   = [for (i = [len(right) - 2 : -1 : 0]) [-right[i][0], right[i][1]]]
  )
  concat(right, left);

// 2D fenestrated Monstera leaf with radiating marginal splits & inner oval fenestration eyes
module monstera_leaf_2d(L, many_splits = true, add_eyes = false) {
  r_in  = 0.019 * L;
  r_out = 0.032 * L;
  r_tip = 0.016 * L;

  // Deep naturally fanning marginal splits [side, x_in, y_in, slope]
  splits = many_splits ? [
    [ 1, 0.180 * L, 0.05 * L, -0.06],
    [ 1, 0.175 * L, 0.25 * L,  0.14],
    [ 1, 0.165 * L, 0.45 * L,  0.32],
    [ 1, 0.145 * L, 0.65 * L,  0.48],
    [-1, 0.180 * L, 0.10 * L, -0.02],
    [-1, 0.175 * L, 0.30 * L,  0.18],
    [-1, 0.165 * L, 0.50 * L,  0.36],
    [-1, 0.140 * L, 0.69 * L,  0.52]
  ] : [
    [ 1, 0.180 * L, 0.14 * L,  0.04],
    [ 1, 0.165 * L, 0.38 * L,  0.26],
    [ 1, 0.150 * L, 0.60 * L,  0.44],
    [-1, 0.180 * L, 0.20 * L,  0.10],
    [-1, 0.165 * L, 0.45 * L,  0.32],
    [-1, 0.145 * L, 0.66 * L,  0.50]
  ];

  difference() {
    // Round outer lobe tips cleanly before adding inner fenestration holes
    offset(r = r_tip) offset(r = -r_tip)
      difference() {
        polygon(leaf_outline_2d(L));
        for (s = splits) {
          side  = s[0];
          x0    = s[1];
          y0    = s[2];
          slope = s[3];
          dx    = 0.48 * L;
          hull() {
            translate([side * x0, y0]) circle(r = r_in);
            translate([side * (x0 + dx), y0 + dx * slope]) circle(r = r_out);
          }
        }
      }

    // Iconic inner oval fenestrations centered inside solid lobes between midrib and splits
    if (add_eyes) {
      eyes = [
        [ 0.105 * L, 0.15 * L,   6],
        [ 0.105 * L, 0.35 * L,  16],
        [ 0.100 * L, 0.55 * L,  26],
        [-0.105 * L, 0.20 * L,  -8],
        [-0.105 * L, 0.40 * L, -18],
        [-0.098 * L, 0.59 * L, -28]
      ];
      for (e = eyes) {
        translate([e[0], e[1]])
          rotate(e[2])
            scale([0.044 * L, 0.023 * L])
              circle(r = 1);
      }
    }
  }
}

// Smooth watertight compound-curved sheet polyhedron for sculpting each leaf
module curved_sheet(w, l, r_arch, r_cup, t, nx = 14, ny = 20) {
  x0 = -w / 2;
  y0 = -0.24 * l;
  y1 = 1.08 * l;
  dx = w / nx;
  dy = (y1 - y0) / ny;
  stride = nx + 1;
  n_layer = (nx + 1) * (ny + 1);

  function ib(i, j) = j * stride + i;
  function it(i, j) = n_layer + j * stride + i;

  pts_bot = [
    for (j = [0 : ny], i = [0 : nx])
      let(x = x0 + i * dx, y = y0 + j * dy)
      [x, y, leaf_z(x, y, r_arch, r_cup) - t]
  ];
  pts_top = [
    for (j = [0 : ny], i = [0 : nx])
      let(x = x0 + i * dx, y = y0 + j * dy)
      [x, y, leaf_z(x, y, r_arch, r_cup)]
  ];

  f_top = [
    for (j = [0 : ny - 1], i = [0 : nx - 1])
      each [
        [it(i, j), it(i, j + 1), it(i + 1, j + 1)],
        [it(i, j), it(i + 1, j + 1), it(i + 1, j)]
      ]
  ];
  f_bot = [
    for (j = [0 : ny - 1], i = [0 : nx - 1])
      each [
        [ib(i, j), ib(i + 1, j + 1), ib(i, j + 1)],
        [ib(i, j), ib(i + 1, j), ib(i + 1, j + 1)]
      ]
  ];
  f_front = [
    for (i = [0 : nx - 1])
      each [
        [ib(i, 0), it(i, 0), it(i + 1, 0)],
        [ib(i, 0), it(i + 1, 0), ib(i + 1, 0)]
      ]
  ];
  f_back = [
    for (i = [0 : nx - 1])
      each [
        [ib(i, ny), it(i + 1, ny), it(i, ny)],
        [ib(i, ny), ib(i + 1, ny), it(i + 1, ny)]
      ]
  ];
  f_left = [
    for (j = [0 : ny - 1])
      each [
        [ib(0, j + 1), it(0, j + 1), it(0, j)],
        [ib(0, j + 1), it(0, j), ib(0, j)]
      ]
  ];
  f_right = [
    for (j = [0 : ny - 1])
      each [
        [ib(nx, j), it(nx, j), it(nx, j + 1)],
        [ib(nx, j), it(nx, j + 1), ib(nx, j + 1)]
      ]
  ];

  polyhedron(
    points = concat(pts_bot, pts_top),
    faces  = concat(f_top, f_bot, f_front, f_back, f_left, f_right),
    convexity = 4
  );
}

// Sculpted 3D Monstera leaf blade + tapered curved midrib (local frame: origin at leaf sinus)
module monstera_leaf_3d(L, t, d_stem, blade_col, many_splits = true, add_eyes = false) {
  r_arch = 1.55 * L;  // dramatic ~34 deg downward arch along the blade length
  r_cup  = 2.05 * L;  // natural convex dome across the broad cordate blade
  z_drop = (L * L) / (2 * r_arch) + (0.56 * L) * (0.56 * L) / (2 * r_cup) + t + 8;

  // Leaf blade
  color(blade_col)
    intersection() {
      translate([0, 0, -z_drop])
        linear_extrude(height = z_drop + 6)
          monstera_leaf_2d(L, many_splits, add_eyes);
      curved_sheet(L * 1.16, L, r_arch, r_cup, t);
    }

  // Tapered midrib along curved center spine in stem green
  steps = 10;
  rib_len = 0.82 * L;
  r0 = d_stem * 0.46;
  r1 = t * 0.36;
  color("#3E8248") {
    // Smooth geniculum knuckle joining petiole tip into the heart sinus
    hull() {
      translate([0, -0.8, -t * 0.50]) sphere(r = d_stem * 0.54);
      translate([0, 0.08 * L, leaf_z(0, 0.08 * L, r_arch, r_cup) - t * 0.55]) sphere(r = r0);
    }
    for (i = [0 : steps - 1]) {
      u0 = i / steps;
      u1 = (i + 1) / steps;
      y0 = u0 * rib_len;
      y1 = u1 * rib_len;
      z0 = leaf_z(0, y0, r_arch, r_cup) - t * 0.55;
      z1 = leaf_z(0, y1, r_arch, r_cup) - t * 0.55;
      rad0 = r0 * (1 - u0) + r1 * u0;
      rad1 = r0 * (1 - u1) + r1 * u1;
      hull() {
        translate([0, y0, z0]) sphere(r = rad0);
        translate([0, y1, z1]) sphere(r = rad1);
      }
    }
  }
}

// Tapered curved stem or root along a quadratic Bezier path
module curved_tube(p0, p1, p2, d0, d1, steps = 12) {
  for (i = [0 : steps - 1]) {
    t0 = i / steps;
    t1 = (i + 1) / steps;
    a = bez2(p0, p1, p2, t0);
    b = bez2(p0, p1, p2, t1);
    r0 = (d0 * (1 - t0) + d1 * t0) / 2;
    r1 = (d0 * (1 - t1) + d1 * t1) / 2;
    hull() {
      translate(a) sphere(r = r0);
      translate(b) sphere(r = r1);
    }
  }
}

// Tapered curved cane along a cubic Bezier path
module curved_tube3(p0, p1, p2, p3, d0, d1, steps = 16) {
  for (i = [0 : steps - 1]) {
    t0 = i / steps;
    t1 = (i + 1) / steps;
    a = bez3(p0, p1, p2, p3, t0);
    b = bez3(p0, p1, p2, p3, t1);
    r0 = (d0 * (1 - t0) + d1 * t0) / 2;
    r1 = (d0 * (1 - t1) + d1 * t1) / 2;
    hull() {
      translate(a) sphere(r = r0);
      translate(b) sphere(r = r1);
    }
  }
}

// Smooth lofted fluted pot shell: flutes fade seamlessly into base foot and upper collar
module fluted_pot_shell(r_top, r_bot, h, ribs, amp, nt = 144) {
  r_neck = r_top - 2.4;
  foot_h = 1.8;
  collar_z = h - 8.2;
  body_h = collar_z - foot_h;
  fade = min(7.0, body_h * 0.25);
  n_body = 24;

  body_stations = [
    for (k = [0 : n_body])
      let(
        u  = k / n_body,
        z  = foot_h + u * body_h,
        rb = r_bot + u * (r_neck - r_bot),
        fw = smoothstep(foot_h + 0.4, foot_h + 0.4 + fade, z)
           * (1 - smoothstep(collar_z - 0.4 - fade, collar_z - 0.4, z))
      )
      [z, rb, fw]
  ];

  stations = concat(
    [[0.0, r_bot - 1.5, 0.0]],
    body_stations,
    [
      [h - 6.8, r_neck + 1.2, 0.0],
      [h - 5.4, r_top,        0.0],
      [h - 1.2, r_top,        0.0],
      [h,       r_top - 1.0,  0.0]
    ]
  );
  nz = len(stations) - 1;

  ring_pts = [
    for (j = [0 : nz], i = [0 : nt - 1])
      let(
        z  = stations[j][0],
        rb = stations[j][1],
        fw = stations[j][2],
        a  = i * 360 / nt,
        rr = rb + (ribs > 0 ? amp * fw * cos(ribs * a) : 0)
      )
      [rr * cos(a), rr * sin(a), z]
  ];

  c_bot = len(ring_pts);
  c_top = c_bot + 1;
  pts = concat(ring_pts, [[0, 0, 0], [0, 0, h]]);

  function idx(j, i) = j * nt + (i % nt);

  f_sides = [
    for (j = [0 : nz - 1], i = [0 : nt - 1])
      each [
        [idx(j, i), idx(j + 1, i), idx(j + 1, i + 1)],
        [idx(j, i), idx(j + 1, i + 1), idx(j, i + 1)]
      ]
  ];
  f_bot = [for (i = [0 : nt - 1]) [c_bot, idx(0, i), idx(0, i + 1)]];
  f_top = [for (i = [0 : nt - 1]) [c_top, idx(nz, i + 1), idx(nz, i)]];

  polyhedron(
    points = pts,
    faces  = concat(f_sides, f_bot, f_top),
    convexity = 4
  );
}

// Sturdy fluted terracotta pot resting flat on Z=0
module terracotta_pot() {
  r_top = pot_d / 2;
  r_bot = r_top * 0.80;
  flute_amp = pot_ribs > 0 ? 0.85 : 0;
  wall = 4.2;
  recess = 5.0;

  color("#C86442")
    difference() {
      fluted_pot_shell(r_top, r_bot, pot_h, pot_ribs, flute_amp);
      translate([0, 0, pot_h - recess])
        cylinder(h = recess + 2, r = r_top - wall);
    }
}

// Domed dark potting soil mound with organic surface texture nestled inside the pot
module potting_soil() {
  r_soil = pot_d / 2 - 2.6;
  soil_base = pot_h - 12;
  soil_rim  = pot_h - 4.4;

  color("#4A3525")
    union() {
      translate([0, 0, soil_base])
        cylinder(h = soil_rim - soil_base, r = r_soil);

      translate([0, 0, soil_rim - 0.5])
        intersection() {
          cylinder(h = 9, r = r_soil - 1.0);
          scale([1, 1, 0.22])
            sphere(r = r_soil - 1.0);
        }

      for (k = [0 : 9]) {
        ang = k * 36 + 12;
        rad = r_soil * (0.36 + 0.34 * ((k % 3) / 2));
        z_clod = soil_rim + 2.2 * (1 - (rad / r_soil) * (rad / r_soil));
        translate([rad * cos(ang), rad * sin(ang), z_clod])
          rotate([0, 0, ang])
            scale([1.25, 0.90, 0.52])
              sphere(r = 3.0 + (k % 3) * 0.7);
      }
    }
}

// Sinuous climbing Monstera cane spine (returns 3D point along the main stalk for u in [0, 1])
function cane_pt(u, soil_top, cane_h) =
  bez3(
    [ 0.0,  0.0, soil_top - 8.0],
    [ 8.5, -5.0, soil_top + 0.32 * cane_h],
    [-7.5,  6.5, soil_top + 0.68 * cane_h],
    [ 2.5,  1.5, soil_top + cane_h],
    u
  );

// Sculpted central climbing Monstera stalk with node rings and arching aerial roots
module climbing_cane(soil_top, cane_h) {
  d_bot = stem_d * 2.15;
  d_top = stem_d * 1.40;
  p0 = [ 0.0,  0.0, soil_top - 8.0];
  p1 = [ 8.5, -5.0, soil_top + 0.32 * cane_h];
  p2 = [-7.5,  6.5, soil_top + 0.68 * cane_h];
  p3 = [ 2.5,  1.5, soil_top + cane_h];

  color("#3E8248") {
    // Anchored rootstock base
    hull() {
      translate([0, 0, soil_top - 9]) cylinder(h = 1, r = d_bot * 0.68);
      translate(cane_pt(0.14, soil_top, cane_h)) sphere(r = d_bot * 0.52);
    }

    // Main sinuous segmented climbing cane
    curved_tube3(p0, p1, p2, p3, d_bot, d_top, steps = 16);

    // Subtle swollen growth nodes along the cane
    for (k = [1 : 6]) {
      u = 0.16 + k * 0.125;
      pt = cane_pt(u, soil_top, cane_h);
      rad = (d_bot * (1 - u) + d_top * u) * 0.58;
      translate(pt)
        scale([1.08, 1.08, 0.78])
          sphere(r = rad);
    }
  }

  // Earthy-tan aerial roots arching from cane nodes down into the potting soil
  color("#7A6848") {
    root_specs = [
      [0.20,  25, 16],
      [0.34, 145, 19],
      [0.48, 260, 17],
      [0.58,  85, 20]
    ];
    for (rs = root_specs) {
      u   = rs[0];
      ang = rs[1];
      rad = min(rs[2], pot_d * 0.34);
      pa = cane_pt(u, soil_top, cane_h);
      pb = [rad * cos(ang), rad * sin(ang), soil_top - 4.5];
      pm = [
        (pa[0] + pb[0]) * 0.5 + 6.5 * cos(ang),
        (pa[1] + pb[1]) * 0.5 + 6.5 * sin(ang),
        (pa[2] + pb[2]) * 0.55
      ];
      curved_tube(pa, pm, pb, 2.3, 2.7, steps = 10);
    }
  }
}

// One petiole + downward-pointing sculpted Monstera leaf attached at a cane node
module mounted_leaf(node_pt, az, reach, rise, L, pitch_down, roll_ang, d_base, blade_col, many_splits, add_eyes) {
  d_tip = d_base * 0.72;
  // Compute petiole endpoints in world coordinates so it starts squarely inside the curved cane
  ux = -sin(az);
  uy =  cos(az);

  p0 = node_pt;
  p2 = [node_pt[0] + ux * reach, node_pt[1] + uy * reach, node_pt[2] + rise];
  // Graceful upward-arching petiole that crests smoothly before the downward-drooping leaf
  p1 = [
    node_pt[0] + ux * (reach * 0.52),
    node_pt[1] + uy * (reach * 0.52),
    node_pt[2] + rise * 0.92 + 12
  ];

  color("#3E8248")
    curved_tube(p0, p1, p2, d_base, d_tip, steps = 12);

  // Mount broad fenestrated leaf at petiole tip, pitching DOWNWARD (-pitch_down around local X)
  translate(p2)
    rotate([0, 0, az])
      rotate([-pitch_down, roll_ang, 0])
        translate([0, 0, leaf_thick * 0.45])
          monstera_leaf_3d(L, leaf_thick, d_tip, blade_col, many_splits, add_eyes);
}

// Complete two-layer potted Monstera assembly (one connected manifold solid)
module potted_monstera() {
  soil_top = pot_h - 1.5;
  h_scale  = plant_height / 156;
  cane_h   = plant_height * 0.64;

  union() {
    terracotta_pot();
    potting_soil();
    climbing_cane(soil_top, cane_h);

    // ---- LAYER 1: Lower canopy tier draping outward and downward around the pot ----
    for (i = [0 : lower_leaves - 1]) {
      frac = lower_leaves > 1 ? i / (lower_leaves - 1) : 0.5;
      az = 18 + i * (360 / lower_leaves);

      // Attach along the lower third of the climbing cane for a crisp two-tier silhouette
      u_node  = 0.14 + 0.24 * frac;
      node_pt = cane_pt(u_node, soil_top, cane_h);

      // Reach well clear of pot rim so hanging blades drape gracefully outside the pot
      reach = (40 + 4 * (i % 2)) * h_scale;
      rise  = (16 + 12 * frac) * h_scale;
      L     = (52 + 6 * (1 - abs(frac - 0.5))) * leaf_scale * h_scale;

      // Strong downward pitch so foliage hangs dramatically; subtle alternating roll
      pitch_down = droop_angle + 6 + 6 * (1 - frac);
      roll_ang   = ((i % 2 == 0) ? 1 : -1) * (5 + 3 * frac);
      d_base     = stem_d * (1.02 - 0.08 * frac);

      mounted_leaf(
        node_pt, az, reach, rise, L, pitch_down, roll_ang, d_base,
        "#1A522B", true, (L >= 52)
      );
    }

    // ---- LAYER 2: Upper canopy tier rising cleanly above Layer 1 with open stem space ----
    for (i = [0 : upper_leaves - 1]) {
      frac = upper_leaves > 1 ? i / (upper_leaves - 1) : 0.5;
      // Offset half a sector from lower layer so upper blades frame the gaps cleanly
      az = 18 + (180 / lower_leaves) + i * (360 / upper_leaves);

      // Attach along the upper section of the climbing cane, leaving visible stem between tiers
      u_node  = 0.64 + 0.34 * frac;
      node_pt = cane_pt(u_node, soil_top, cane_h);

      is_top_shoot = (i == upper_leaves - 1);
      reach = (is_top_shoot ? 26 : (40 + 6 * (1 - frac))) * h_scale;
      rise  = (is_top_shoot ? 56 : (36 + 16 * frac)) * h_scale;
      L     = (is_top_shoot ? 46 : (61 - 4 * frac)) * leaf_scale * h_scale;

      // Lush cascading downward drape; topmost fresh shoot nods higher like the reference photo
      pitch_down = is_top_shoot ? max(24, droop_angle - 14) : (droop_angle - 2 + 6 * frac);
      roll_ang   = ((i % 2 == 0) ? -1 : 1) * (5 + 3 * frac);
      d_base     = stem_d * (is_top_shoot ? 0.86 : (1.10 - 0.10 * frac));

      blade_col  = is_top_shoot ? "#4A9438" : "#226635";
      mounted_leaf(
        node_pt, az, reach, rise, L, pitch_down, roll_ang, d_base,
        blade_col, !is_top_shoot, (!is_top_shoot && L >= 55)
      );
    }
  }
}

potted_monstera();
// ---- PART 1 END ----
