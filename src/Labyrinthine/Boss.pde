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
    // pillars and walls stop the gusts
    if (life <= 0 || maze.isWall(floor(x / maze.tile), floor(y / maze.tile))) {
      dead = true;
    }
    if (!dead && dist(x, y, p.x, p.y) < 30) {
      p.health = max(0, p.health - 10);
      dead = true;
    }
  }

  // img = the Windburst gif, heading = the direction the gif art points on its own
  void display(PImage img, float heading) {
    if (img == null) {
      noStroke();
      fill(200, 220, 255);
      ellipse(x, y, 24, 24);
      return;
    }
    pushMatrix();
    translate(x, y);
    rotate(atan2(vy, vx) - heading);
    imageMode(CENTER);
    image(img, 0, 0, 64, 64);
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

  // Sizes (half of what they used to be)
  float awakeSize = 320;   // drawn size of the awake sprites (the art is 1024x1024)
  float sleepSize = 250;   // drawn size of the sleeping gif in the mazes

  // Hitboxes
  float contactRadius = 70;   // standing this close to his center hurts. Smaller than the sword's reach so he can still be hit.
  float bodyRadius = 80;      // how big he is for bumping into pillars and walls

  // Dash: 32 frames of movement at dashSpeed = about 1000 pixels
  float dashSpeed = 32;
  int dashFrames = 32;
  float dashHitRadius = 100;
  float dashAng;

  // State
  boolean awake;
  int wakeTimer;           // frames of "waking up" before he starts fighting
  int hurtTimer;           // red flash when hit
  int stunTimer;           // frames left stunned (30 = 1 second)
  int contactCooldown;     // frames until contact damage can hurt again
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
    this.maxHealth = 60;   // 60 hits to kill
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
    stunTimer = 0;
    contactCooldown = 0;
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

  // One sword hit from the player = 1 damage (60 hits to kill)
  void hit() {
    if (!awake || health <= 0) return;
    if (isAirborne()) return;   // can't be hit while he's up in the air during the leap slam
    health--;
    hurtTimer = 6;
  }

  boolean isAirborne() {
    return current != null && current.type == SLAM && attackTime >= 20 && attackTime <= 44;
  }

  // Knocked silly by a pillar: can't move, attack or hurt you by touching him for 1 second
  void stun() {
    if (current != null && current.gif != null) current.gif.stop();
    current = null;
    pending = null;
    stunTimer = 30;
    cooldown = 45;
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
    if (contactCooldown > 0) contactCooldown--;

    // stunned: no moving, no attacking, no contact damage (he can still be hit)
    if (stunTimer > 0) {
      stunTimer--;
      return;
    }

    float d = dist(fx, fy, pl.x, pl.y);

    // Contact damage: standing directly under him hurts (not while he's in the air)
    if (!isAirborne() && contactCooldown == 0 && d <= contactRadius) {
      damagePlayer(pl, 8);
      contactCooldown = 24;
    }

    if (current == null) {
      facing = (pl.x >= fx) ? 1 : -1;
      if (cooldown > 0) cooldown--;
      if (d > 110) chase(pl.x, pl.y, 2.2, maze);

      if (cooldown == 0 && attacks.size() > 0) {
        if (pending == null) pending = pickAttack();
        if (d <= rangeOf(pending)) startAttack(pending, pl);
      }
    } else {
      runAttack(pl, maze);
    }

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
    if (a.type == CHOP) return 160;
    if (a.type == SLAM) return 350;
    if (a.type == DASH) return 500;
    return 700;
  }

  void startAttack(BossAttack a, Player pl) {
    current = a;
    pending = null;
    last = a;
    attackTime = 0;
    didHit = false;
    facing = (pl.x >= fx) ? 1 : -1;
    dashAng = atan2(pl.y - fy, pl.x - fx);
    if (a.gif != null) {
      a.gif.stop();
      a.gif.loop();
    }
  }

  // Lengths and hit moments are matched to each gif (30 fps game frames):
  // chop 1.28s, leap slam 3.52s, wave 1.84s. The dash only uses the gif for its wind-up.
  void runAttack(Player pl, MazeGen maze) {
    attackTime++;
    float d = dist(fx, fy, pl.x, pl.y);
    int len = 38;

    if (current.type == CHOP) {
      len = 38;
      // axe comes down around 1.0s; only hits in front of him
      if (attackTime == 31 && d <= 150 && (pl.x - fx) * facing > -30) damagePlayer(pl, 15);

    } else if (current.type == SLAM) {
      len = 106;
      // he leaps up and homes in on the player, then freezes his landing spot before coming down
      if (attackTime >= 14 && attackTime <= 28) chase(pl.x, pl.y, 10, maze);
      if (attackTime == 47 && d <= 130) damagePlayer(pl, 25);

    } else if (current.type == DASH) {
      len = 49 + dashFrames + 15;
      // wind-up (red warning lane): he aims at you for the first 24 frames, then the lane locks
      if (attackTime <= 24) dashAng = atan2(pl.y - fy, pl.x - fx);
      if (attackTime == 49) {
        facing = (cos(dashAng) >= 0) ? 1 : -1;
        if (current.gif != null) current.gif.stop();
      }
      // the dash itself: he really runs across the arena
      if (attackTime >= 49 && attackTime < 49 + dashFrames) {
        int blockedBy = move(cos(dashAng) * dashSpeed, sin(dashAng) * dashSpeed, maze);
        float dd = dist(fx, fy, pl.x, pl.y);
        if (!didHit && dd <= dashHitRadius) {
          damagePlayer(pl, 20);
          didHit = true;
          contactCooldown = 24;
        }
        if (blockedBy == 2) {   // slammed into a pillar
          stun();
          return;
        }
      }

    } else {
      len = 55;
      // two bursts of wind gusts from the front of him
      if (attackTime == 20 || attackTime == 32) {
        float sx = fx + facing * 75;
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

  void chase(float tx, float ty, float spd, MazeGen maze) {
    float a = atan2(ty - fy, tx - fx);
    move(cos(a) * spd, sin(a) * spd, maze);
  }

  // Moves him one step, one axis at a time so he slides along walls.
  // Returns 0 = free, 1 = blocked by the arena wall, 2 = blocked by a pillar.
  int move(float dx, float dy, MazeGen maze) {
    int blocked = 0;
    int b = solidAt(fx + dx, fy, maze);
    if (b == 0) fx += dx;
    else blocked = max(blocked, b);
    b = solidAt(fx, fy + dy, maze);
    if (b == 0) fy += dy;
    else blocked = max(blocked, b);
    return blocked;
  }

  // Does a circle of bodyRadius at (cx, cy) overlap a wall (1) or a pillar (2)?
  int solidAt(float cx, float cy, MazeGen maze) {
    int result = 0;
    int t = maze.tile;
    int x0 = floor((cx - bodyRadius) / t);
    int x1 = floor((cx + bodyRadius) / t);
    int y0 = floor((cy - bodyRadius) / t);
    int y1 = floor((cy + bodyRadius) / t);
    for (int tx = x0; tx <= x1; tx++) {
      for (int ty = y0; ty <= y1; ty++) {
        if (!maze.isWall(tx, ty)) continue;
        float nx = constrain(cx, tx * t, (tx + 1) * t);
        float ny = constrain(cy, ty * t, (ty + 1) * t);
        if (dist(cx, cy, nx, ny) < bodyRadius) {
          boolean interior = tx >= 1 && ty >= 1 && tx <= maze.gw - 2 && ty <= maze.gh - 2;
          result = max(result, interior ? 2 : 1);
        }
      }
    }
    return result;
  }

  // ---- drawing ----

  void display() {
    imageMode(CENTER);

    // ground warnings first, so the Minotaur is drawn on top
    if (current != null) {
      noFill();
      if (current.type == DASH && attackTime <= 48) {
        // red lane showing exactly where the dash will go
        pushMatrix();
        translate(x, y);
        rotate(dashAng);
        noStroke();
        fill(255, 0, 0, 60);
        rectMode(CORNER);
        rect(0, -dashHitRadius, dashSpeed * dashFrames, dashHitRadius * 2);
        popMatrix();
      } else if (current.type == SLAM && attackTime >= 12 && attackTime <= 47) {
        stroke(255, 0, 0, 120);
        strokeWeight(5);
        ellipse(x, y, 260, 260);
      } else if (current.type == SLAM && attackTime > 47 && attackTime <= 70) {
        float r = map(attackTime, 47, 70, 40, 150);
        stroke(255, 160, 0, map(attackTime, 47, 70, 255, 20));
        strokeWeight(10);
        ellipse(x, y, r * 2, r * 2);
      }
      noStroke();
      strokeWeight(1);
    }

    // speed lines trailing behind him while he dashes
    if (current != null && current.type == DASH && attackTime >= 49 && attackTime < 49 + dashFrames) {
      pushMatrix();
      translate(x, y);
      rotate(dashAng);
      stroke(160, 190, 255, 200);
      strokeWeight(5);
      line(-60, -50, -220, -50);
      line(-70, 0, -280, 0);
      line(-60, 50, -220, 50);
      popMatrix();
      noStroke();
      strokeWeight(1);
    }

    if (hurtTimer > 0) tint(255, 110, 110);
    else if (stunTimer > 0) tint(255, 255, 140);

    if (!awake) {
      image(loopingGif, x, y, sleepSize, sleepSize);   // asleep: stationary
    } else {
      PImage img = awakeImg;
      if (current != null && current.img != null) img = current.img;
      // during the dash he is drawn standing (he really moves across the arena)
      if (current != null && current.type == DASH && attackTime > 48) img = awakeImg;
      if (img != null) {
        pushMatrix();
        translate(x, y);
        scale(facing, 1);   // flip so he always faces the player
        image(img, 0, 0, awakeSize, awakeSize);
        popMatrix();
      }
    }
    noTint();

    // dizzy stars while stunned
    if (stunTimer > 0) {
      noStroke();
      fill(255, 230, 60);
      for (int i = 0; i < 3; i++) {
        float a = frameCount * 0.15 + i * TWO_PI / 3;
        ellipse(x + cos(a) * 50, y - 140 + sin(a) * 14, 18, 18);
      }
    }

    for (BossProjectile s : shots) {
      s.display(windGif, windHeading);
    }
  }
}
