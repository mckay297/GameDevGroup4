// Connor DeWeerd
class Enemy {
  // Member Variables
  int x, y, w, h, health;
  float fx, fy;
  float detectRange; // Single range for detection, chasing, and chase animation
  boolean isChasing;
  int attackCooldown;
  Gif idleAnim, chaseAnim, currentAnim;

  // Constructor
  Enemy(int x, int y, Gif idleAnim, Gif chaseAnim) {
    this.x = x;
    this.y = y;
    this.fx = x;
    this.fy = y;
    this.w = 100;
    this.h = 100;
    this.health = 100;
    this.detectRange = 350; // Adjust this one value to change detect, chase, and animation range
    this.isChasing = false;
    this.attackCooldown = 0;

    this.idleAnim = idleAnim;
    this.chaseAnim = chaseAnim;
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
    boolean canSee = (d <= detectRange) && hasLineOfSight(p, maze, d);

    if (canSee) {
      isChasing = true;
      currentAnim = chaseAnim;
      move(p, maze, d);
      attack(p, d);
    } else {
      isChasing = false;
      currentAnim = idleAnim;
    }

    // Sync integer coordinates for rendering and sword hitboxes
    x = int(fx);
    y = int(fy);
  }

  void display() {
    imageMode(CENTER);
    image(currentAnim, x, y, 125, 125);
  }

  void move(Player p, MazeGen maze, float d) {
    if (d <= detectRange && d > 45) {
      float speed = 2.5;
      float angle = atan2(p.y - fy, p.x - fx);
      float dx = cos(angle) * speed;
      float dy = sin(angle) * speed;

      // Move X and Y separately so the snake slides smoothly along walls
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

  // Custom centered hitbox for snakes
  boolean hitsSnakeWall(float nx, float ny, MazeGen maze) {
    float half = 18;
    return maze.isWall(floor((nx - half) / maze.tile), floor((ny - half) / maze.tile)) ||
           maze.isWall(floor((nx + half) / maze.tile), floor((ny - half) / maze.tile)) ||
           maze.isWall(floor((nx - half) / maze.tile), floor((ny + half) / maze.tile)) ||
           maze.isWall(floor((nx + half) / maze.tile), floor((ny + half) / maze.tile));
  }

  // Checks points along the line between snake and player to see if a wall blocks vision
  boolean hasLineOfSight(Player p, MazeGen maze, float d) {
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
