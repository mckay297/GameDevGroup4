// David Madden
import gifAnimation.*;

// One attack the Minotaur can use. Built automatically from an image in the data folder.
class BossAttack {
  String name;
  int type;       // 0 = chop, 1 = dash, 2 = leap slam, 3 = wave
  PImage img;     // what gets drawn (a Gif is also a PImage)
  Gif gif;        // null if the file is a png/jpg

  BossAttack(String name, int type, PImage img, Gif gif) {
    this.name = name;
    this.type = type;
    this.img = img;
    this.gif = gif;
  }
}

// Wind gust fired by the Minotaur (minoAttack3), drawn with Windburst.gif
class BossProjectile {
  float x, y, vx, vy;
  int life = 150;
  boolean dead = false;

  BossProjectile(float x, float y, float angle) {
    this.x = x;
    this.y = y;
    vx = cos(angle) * 9;
    vy = sin(angle) * 9;
  }

  void update(Player p, MazeGen maze) {
    x += vx;
    y += vy;
    life--;
    if (life <= 0 || maze.isWall(floor(x / maze.tile), floor(y / maze.tile))) {
      dead = true;
    }
    if (!dead && dist(x, y, p.x, p.y) < 40) {
      p.health = max(0, p.health - 10);
      dead = true;
    }
  }

  // img = the Windburst gif, heading = the direction the gif art points on its own
  void display(PImage img, float heading) {
    if (img == null) {
      noStroke();
      fill(200, 220, 255);
      ellipse(x, y, 30, 30);
      return;
    }
    pushMatrix();
    translate(x, y);
    rotate(atan2(vy, vx) - heading);
    imageMode(CENTER);
    image(img, 0, 0, 96, 96);
    popMatrix();
  }
}

class Boss {
  int x, y, health, maxHealth;
  int p;
  Gif loopingGif;          // sleeping animation (Minotaurinthemaze.gif)
  PImage awakeImg;         // standing sprite used while awake and not attacking (TourNorm.png)
  Gif windGif;             // projectile art (Windburst.gif)
  float windHeading = -QUARTER_PI;   // direction the Windburst art points on its own (up-right). Change if the gusts fly backwards.
  float fx, fy;            // smooth position used for movement
  float awakeSize = 640;   // drawn size of the awake sprites (the art is 1024x1024)

  // State
  boolean awake;
  int wakeTimer;           // frames of "waking up" before he starts fighting
  int hurtTimer;           // red flash when hit
  int facing = 1;          // 1 = faces right (how the art is drawn), -1 = flipped to face left

  // Attacks (loaded from the data folder)
  final int CHOP = 0, DASH = 1, SLAM = 2, WAVE = 3;
  String[] typeNames = {"chop", "dash", "leap slam", "wave"};
  ArrayList<BossAttack> attacks = new ArrayList<BossAttack>();
  ArrayList<BossProjectile> shots = new ArrayList<BossProjectile>();
  BossAttack current;      // attack being performed (null = walking toward player)
  BossAttack pending;      // attack chosen, waiting until the player is in range
  BossAttack last;
  int attackTime, cooldown;
  boolean didHit;

  Boss(int x, int y, PApplet parent) {
    this.x = x;
    this.y = y;
    this.fx = x;
    this.fy = y;
    this.maxHealth = 30;   // 30 hits to kill
    this.health = maxHealth;
    this.p = 0;
    this.awake = false;
    this.cooldown = 60;

    this.loopingGif = new Gif(parent, "Minotaurinthemaze.gif");
    this.loopingGif.loop();
    this.awakeImg = parent.loadImage("TourNorm.png");
    this.windGif = new Gif(parent, "Windburst.gif");
    this.windGif.loop();

    loadAttacks(parent);
  }

  // Finds the attack gifs in the data folder (names starting with "mino").
  void loadAttacks(PApplet parent) {
    java.io.File folder = new java.io.File(parent.dataPath(""));
    String[] names = folder.list();
    if (names == null) return;
    java.util.Arrays.sort(names);

    String[] best = new String[4];
    long[] bestSize = new long[4];
    int index = 0;
    for (String n : names) {
      String low = n.toLowerCase();
      boolean rightName = low.startsWith("mino");
      boolean isGif = low.endsWith(".gif");
      // standing / sleeping art is not an attack
      boolean isIdle = low.equals("minotaurinthemaze.gif") || low.contains("idle") || low.contains("sleep");
      if (!rightName || !isGif || isIdle) continue;

      int type = classify(low, index);
      index++;
      long size = new java.io.File(folder, n).length();
      if (best[type] == null || size < bestSize[type]) {
        best[type] = n;
        bestSize[type] = size;
      }
    }

    for (int t = 0; t < 4; t++) {
      if (best[t] == null) continue;
      Gif g = new Gif(parent, best[t]);
      g.stop();
      attacks.add(new BossAttack(best[t], t, g, g));
      println("Boss attack loaded: " + best[t] + " -> " + typeNames[t]);
    }
    if (attacks.size() == 0) {
      println("Boss: no mino... attack gifs found in data folder");
    }
  }

  // minoAttack1 = axe chop, minoAttack2 = leap slam, minoAttack3 = magic wave, minoDash = dash
  int classify(String low, int index) {
    if (low.contains("attack1")) return CHOP;
    if (low.contains("attack2")) return SLAM;
    if (low.contains("attack3")) return WAVE;
    if (has(low, "dash", "charge", "rush")) return DASH;
    if (has(low, "slam", "stomp", "smash", "leap", "jump")) return SLAM;
    if (has(low, "wave", "shoot", "throw", "fire")) return WAVE;
    if (has(low, "chop", "swing", "slash", "swipe")) return CHOP;
    int[] cycle = {CHOP, SLAM, WAVE, DASH};
    return cycle[index % 4];
  }

  boolean has(String s, String... words) {
    for (String w : words) {
      if (s.contains(w)) return true;
    }
    return false;
  }

  // ---- state control ----

  void setPosition(int nx, int ny) {
    x = nx;
    y = ny;
    fx = nx;
    fy = ny;
  }

  // Back to sleeping at full health (used for every maze level)
  void reset() {
    awake = false;
    wakeTimer = 0;
    hurtTimer = 0;
    health = maxHealth;
    current = null;
    pending = null;
    last = null;
    cooldown = 60;
    shots.clear();
    for (BossAttack a : attacks) {
      if (a.gif != null) a.gif.stop();
    }
    loopingGif.loop();
  }

  // Called when the player enters the boss room
  void wake() {
    reset();
    awake = true;
    wakeTimer = 75;   // ~2.5 seconds of rumbling before the fight starts
  }

  // One sword hit from the player = 1 damage (30 hits to kill)
  void hit() {
    if (!awake || health <= 0) return;
    if (isAirborne()) return;   // can't be hit while he's up in the air during the leap slam
    health--;
    hurtTimer = 6;
  }

  boolean isAirborne() {
    return current != null && current.type == SLAM && attackTime >= 20 && attackTime <= 44;
  }

  // ---- fighting ----

  void update(Player pl, MazeGen maze) {
    for (int i = shots.size() - 1; i >= 0; i--) {
      BossProjectile s = shots.get(i);
      s.update(pl, maze);
      if (s.dead) shots.remove(i);
    }

    if (!awake || health <= 0) return;
    if (wakeTimer > 0) {
      wakeTimer--;
      return;
    }
    if (hurtTimer > 0) hurtTimer--;

    float d = dist(fx, fy, pl.x, pl.y);

    if (current == null) {
      facing = (pl.x >= fx) ? 1 : -1;
      if (cooldown > 0) cooldown--;
      if (d > 220) chase(pl.x, pl.y, 2.2);

      if (cooldown == 0 && attacks.size() > 0) {
        if (pending == null) pending = pickAttack();
        if (d <= rangeOf(pending)) startAttack(pending, pl);
      }
    } else {
      runAttack(pl, d);
    }

    clampToArena(maze);
    x = int(fx);
    y = int(fy);
  }

  BossAttack pickAttack() {
    BossAttack a = attacks.get(int(random(attacks.size())));
    if (attacks.size() > 1) {
      while (a == last) a = attacks.get(int(random(attacks.size())));
    }
    return a;
  }

  // How close the player has to be before this attack gets used
  float rangeOf(BossAttack a) {
    if (a.type == CHOP) return 300;
    if (a.type == SLAM) return 700;
    if (a.type == DASH) return 450;
    return 900;
  }

  void startAttack(BossAttack a, Player pl) {
    current = a;
    pending = null;
    last = a;
    attackTime = 0;
    didHit = false;
    facing = (pl.x >= fx) ? 1 : -1;
    if (a.gif != null) {
      a.gif.stop();
      a.gif.loop();
    }
  }

  // Lengths and hit moments are matched to each gif (30 fps game frames):
  // chop 1.28s, leap slam 3.52s, wave 1.84s, dash 4.84s
  void runAttack(Player pl, float d) {
    attackTime++;
    int len = 38;

    if (current.type == CHOP) {
      len = 38;
      // axe comes down around 1.0s; only hits in front of him
      if (attackTime == 31 && d <= 300 && (pl.x - fx) * facing > -60) damagePlayer(pl, 15);

    } else if (current.type == SLAM) {
      len = 106;
      // he leaps up and homes in on the player, then freezes his landing spot before coming down
      if (attackTime >= 14 && attackTime <= 28) chase(pl.x, pl.y, 10);
      if (attackTime == 47 && d <= 260) damagePlayer(pl, 25);

    } else if (current.type == DASH) {
      len = 145;
      // 1.6s wind-up (warning band), then he blasts across the room in the gif
      boolean pass1 = attackTime >= 49 && attackTime <= 80;
      boolean pass2 = attackTime >= 95 && attackTime <= 119;
      if ((pass1 || pass2) && !didHit && abs(pl.y - fy) < 170 && abs(pl.x - fx) < 380) {
        damagePlayer(pl, 20);
        didHit = true;
      }

    } else {
      len = 55;
      // two bursts of magic waves from the front of him
      if (attackTime == 20 || attackTime == 32) {
        float sx = fx + facing * 150;
        float ang = atan2(pl.y - fy, pl.x - sx);
        shots.add(new BossProjectile(sx, fy, ang - 0.25));
        shots.add(new BossProjectile(sx, fy, ang));
        shots.add(new BossProjectile(sx, fy, ang + 0.25));
      }
    }

    if (attackTime >= len) {
      if (current.gif != null) current.gif.stop();
      current = null;
      cooldown = int(random(30, 60));
    }
  }

  void damagePlayer(Player pl, int amount) {
    pl.health = max(0, pl.health - amount);
  }

  void chase(float tx, float ty, float spd) {
    float a = atan2(ty - fy, tx - fx);
    fx += cos(a) * spd;
    fy += sin(a) * spd;
  }

  void clampToArena(MazeGen maze) {
    fx = constrain(fx, 300, maze.gw * maze.tile - 300);
    fy = constrain(fy, 300, maze.gh * maze.tile - 300);
  }

  // ---- drawing ----

  void display() {
    imageMode(CENTER);

    // ground warnings first, so the Minotaur is drawn on top
    if (current != null) {
      noFill();
      if (current.type == DASH && attackTime <= 95) {
        noStroke();
        fill(255, 0, 0, 60);
        rectMode(CENTER);
        rect(x, y, 760, 340);
        rectMode(CORNER);
      } else if (current.type == SLAM && attackTime >= 12 && attackTime <= 47) {
        stroke(255, 0, 0, 120);
        strokeWeight(5);
        ellipse(x, y, 520, 520);
      } else if (current.type == SLAM && attackTime > 47 && attackTime <= 70) {
        float r = map(attackTime, 47, 70, 80, 300);
        stroke(255, 160, 0, map(attackTime, 47, 70, 255, 20));
        strokeWeight(10);
        ellipse(x, y, r * 2, r * 2);
      }
      noStroke();
      strokeWeight(1);
    }

    if (hurtTimer > 0) tint(255, 110, 110);

    if (!awake) {
      image(loopingGif, x, y, 500, 500);   // asleep: small and stationary
    } else {
      PImage img = awakeImg;
      if (current != null && current.img != null) img = current.img;
      if (img != null) {
        pushMatrix();
        translate(x, y);
        scale(facing, 1);   // flip so he always faces the player
        image(img, 0, 0, awakeSize, awakeSize);
        popMatrix();
      }
    }
    noTint();

    for (BossProjectile s : shots) {
      s.display(windGif, windHeading);
    }
  }
}
