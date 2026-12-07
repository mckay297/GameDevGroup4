// Connor DeWeerd
class Enemy {
  // Member Variables
  int x, y, w, h, health, maxHealth;
  float fx, fy;
  float attackRange;
  boolean isAttacking;
  int attackCooldown;
  Gif idleAnim, attackAnim, currentAnim;

  // Constructor
  Enemy(int x, int y, Gif idleAnim, Gif attackAnim) {
    this.x = x;
    this.y = y;
    this.fx = x;
    this.fy = y;
    this.w = 100;
    this.h = 100;
    this.maxHealth = 100;
    this.health = maxHealth;
    this.attackRange = 110;
    this.isAttacking = false;
    this.attackCooldown = 0;

    this.idleAnim = idleAnim;
    this.attackAnim = attackAnim;
    this.currentAnim = idleAnim;
  }

  // Member Methods
  void update(Player p, MazeGen maze) {
    if (attackCooldown > 0) {
      attackCooldown--;
    }

    // Safety unstuck: if a snake ever overlaps a wall, nudge it toward the open tile center
    if (hitsSnakeWall(fx, fy, maze)) {
      float tileCenterX = (floor(fx / maze.tile) + 0.5) * maze.tile;
      float tileCenterY = (floor(fy / maze.tile) + 0.5) * maze.tile;
      fx += (tileCenterX - fx) * 0.2;
      fy += (tileCenterY - fy) * 0.2;
    }

    float d = dist(fx, fy, p.x, p.y);
    boolean canSee = hasLineOfSight(p, maze);

    if (canSee) {
      move(p, maze, d);

      if (d <= attackRange) {
        isAttacking = true;
        currentAnim = attackAnim;
        attack(p, d);
      } else {
        isAttacking = false;
        currentAnim = idleAnim;
      }
    } else {
      isAttacking = false;
      currentAnim = idleAnim;
    }

    x = int(fx);
    y = int(fy);
  }

  void display() {
    imageMode(CENTER);
    image(currentAnim, x, y, 125, 125);
    drawHealthBar();
  }

  // Visual feedback: individual health bar following each enemy in the ArrayList
  void drawHealthBar() {
    rectMode(CORNER);
    noStroke();
    fill(180, 40, 40);
    rect(x - 30, y - 62, 60, 7, 3);
    fill(80, 220, 120);
    rect(x - 30, y - 62, 60 * (health / float(maxHealth)), 7, 3);
  }

  void move(Player p, MazeGen maze, float d) {
    if (d < 450 && d > 45) {
      float speed = 2.5;
      float angle = atan2(p.y - fy, p.x - fx);
      float dx = cos(angle) * speed;
      float dy = sin(angle) * speed;

      if (!hitsSnakeWall(fx + dx, fy, maze)) {
        fx += dx;
      }
      if (!hitsSnakeWall(fx, fy + dy, maze)) {
        fy += dy;
      }
    }
  }

  void attack(Player p, float d) {
    if (d < 65 && attackCooldown == 0) {
      p.health = max(0, p.health - 10);
      attackCooldown = 30;
    }
  }

  boolean hitsSnakeWall(float nx, float ny, MazeGen maze) {
    float half = 18;
    return maze.isWall(floor((nx - half) / maze.tile), floor((ny - half) / maze.tile)) ||
           maze.isWall(floor((nx + half) / maze.tile), floor((ny - half) / maze.tile)) ||
           maze.isWall(floor((nx - half) / maze.tile), floor((ny + half) / maze.tile)) ||
           maze.isWall(floor((nx + half) / maze.tile), floor((ny + half) / maze.tile));
  }

  boolean hasLineOfSight(Player p, MazeGen maze) {
    float d = dist(fx, fy, p.x, p.y);
    if (d > 450) return false;

    int steps = int(d / 16);
    for (int i = 1; i < steps; i++) {
      float t = i / float(steps);
      float checkX = lerp(fx, p.x, t);
      float checkY = lerp(fy, p.y, t);
      if (maze.isWall(floor(checkX / maze.tile), floor(checkY / maze.tile))) {
        return false;
      }
    }
    return true;
  }

  void Jump() {}
}
