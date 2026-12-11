// Made by McKay Essig, David Madden, Marz Meyer, Connor Deweerd
import gifAnimation.*;
Player p1;
Boss minotaur;
MazeGen maze;
ArrayList<Enemy> enemies;
ArrayList<Item> items;
int px, py;
float speed, stamina;
boolean upPressed, downPressed, leftPressed, rightPressed, sprinting, isStarted, isGameOver, isWin;
boolean isPaused = false;
int mazeNumber = 1;      // 1-3 are mazes, then the boss room
boolean inBossRoom = false;
int winTimer = 0;
PImage startScreen;
PImage guiOverlay;
PImage pauseScreen;
PImage archImg;   // gateway to the next maze (drawn on the exit tile)
// Maze tile art: ground, and the wall pieces (each rotated copy is made once at startup)
PImage groundTile, wallLone, wallX;
PImage[] wallI = new PImage[2];
PImage[] wallR = new PImage[4];
PImage[] wallT = new PImage[4];
Gif gifRest, gifUp, gifDown, gifLeft, gifRight;
Gif snakeIdle, snakeAttack;

void setup() {
  isStarted = false;
  isGameOver = false;
  isWin = false;
  isPaused = false;
  size(1080, 720);
  frameRate(30);
  speed = 3;
  stamina = 100;
  startScreen = loadImage("Labyrinthine.png");
  guiOverlay = loadImage("GUI.png");
  pauseScreen = loadImage("PauseScn.png");
  archImg = loadImage("Arch.png");
  loadTileArt();
  p1 = new Player(width/2, height/2, this);
  minotaur = new Boss(0, 0, this);

  gifRest  = new Gif(this, "Theseus.gif");
  gifUp    = new Gif(this, "TheseusBak.gif");
  gifDown  = new Gif(this, "TheseusFwd.gif");
  gifLeft  = new Gif(this, "TheseusLeft.gif");
  gifRight = new Gif(this, "TheseusRight.gif");

  // Preload snake idle and attack animations once
  snakeIdle   = new Gif(this, "enemy.png");
  snakeAttack = new Gif(this, "snakeAttack.gif");
  snakeIdle.loop();
  snakeAttack.loop();

  enemies = new ArrayList<Enemy>();
  items = new ArrayList<Item>();
  mazegenerate();
}

// Loads the ground and wall tile pictures and makes the rotated versions of each wall piece
void loadTileArt() {
  groundTile = loadImage("GroundTile.png");
  wallLone = loadImage("Wall___.png");   // wall tile with no wall touching it
  wallX = loadImage("Wall_X.png");       // wall on all 4 sides
  PImage i0 = loadImage("Wall_I.png");   // straight, drawn vertical
  PImage r0 = loadImage("Wall_R.png");   // corner, drawn with borders top + left
  PImage t0 = loadImage("Wall_T.png");   // junction, drawn with the border on top
  for (int k = 0; k < 4; k++) {
    if (k < 2) wallI[k] = rotateCW(i0, k);
    wallR[k] = rotateCW(r0, k);
    wallT[k] = rotateCW(t0, k);
  }
}

// Returns a copy of a square image turned clockwise by 90 degrees, 'turns' times
PImage rotateCW(PImage src, int turns) {
  if (src == null) return null;
  PImage cur = src.copy();
  int n = cur.width;
  for (int t = 0; t < turns; t++) {
    PImage next = createImage(n, n, ARGB);
    cur.loadPixels();
    next.loadPixels();
    for (int y = 0; y < n; y++) {
      for (int x = 0; x < n; x++) {
        next.pixels[x * n + (n - 1 - y)] = cur.pixels[y * n + x];
      }
    }
    next.updatePixels();
    cur = next;
  }
  return cur;
}

// Builds a new random maze and puts the player at the start, Minotaur in the center, and snakes/potions along paths
void mazegenerate() {
  inBossRoom = false;
  maze = new MazeGen(25, 25, 80);   // 25x25 cells, 80px per tile
  maze.generate();
  p1.x = int(maze.startX());
  p1.y = int(maze.startY());
  minotaur.setPosition(int(maze.centerX()), int(maze.centerY()));
  minotaur.reset();   // asleep and stationary in the maze levels

  // Spawn snakes and health potions randomly along open floor tiles
  enemies.clear();
  items.clear();
  int midX = maze.gw / 2;
  int midY = maze.gh / 2;

  for (int gx = 1; gx < maze.gw - 1; gx++) {
    for (int gy = 1; gy < maze.gh - 1; gy++) {
      boolean isStart    = (gx == 1 && gy == 1);
      boolean isExit     = (gx == maze.gw - 2 && gy == maze.gh - 2);
      boolean isBossRoom = (abs(gx - midX) <= 1 && abs(gy - midY) <= 1);
      if (isStart || isExit || isBossRoom) continue;

      if (maze.grid[gx][gy] == 0) {
        int spawnX = int((gx + 0.5) * maze.tile);
        int spawnY = int((gy + 0.5) * maze.tile);
        float roll = random(1);

        if (roll < 0.05) {
          // 5% chance to spawn a snake
          enemies.add(new Enemy(spawnX, spawnY, snakeIdle, snakeAttack));
        } else if (roll < 0.065) {
          // 1.5% chance to spawn a health potion ('p')
          items.add(new Item(spawnX, spawnY, 'p'));
        }
      }
    }
  }

  // Mazes 2 and 3: two guaranteed potions near the start (maze 1 skips them, player is at full HP)
  if (mazeNumber > 1) {
    spawnStartPotions(2);
  }
}

// Puts n health potions on open floor close to the start of the maze
void spawnStartPotions(int n) {
  ArrayList<int[]> spots = new ArrayList<int[]>();
  for (int gx = 1; gx < maze.gw - 1; gx++) {
    for (int gy = 1; gy < maze.gh - 1; gy++) {
      int steps = abs(gx - 1) + abs(gy - 1);   // tiles away from the start tile
      if (maze.grid[gx][gy] == 0 && steps >= 2 && steps <= 8) {
        spots.add(new int[] {gx, gy});
      }
    }
  }
  for (int i = 0; i < n && spots.size() > 0; i++) {
    int[] sp = spots.remove(int(random(spots.size())));
    items.add(new Item(int((sp[0] + 0.5) * maze.tile), int((sp[1] + 0.5) * maze.tile), 'p'));
  }
}

// Builds the open boss arena, puts the player on the left and wakes the Minotaur in the center
void bossRoomGenerate() {
  inBossRoom = true;
  maze = new MazeGen(15, 11, 80);
  maze.generateArena();
  p1.x = int(3.5 * maze.tile);
  p1.y = int(maze.centerY());
  enemies.clear();
  items.clear();

  // two guaranteed potions right by the player's spawn
  items.add(new Item(int(3.5 * maze.tile), int(maze.centerY() - 2 * maze.tile), 'p'));
  items.add(new Item(int(3.5 * maze.tile), int(maze.centerY() + 2 * maze.tile), 'p'));

  // plus a potion in each corner so the fight is winnable
  items.add(new Item(int(2.5 * maze.tile), int(2.5 * maze.tile), 'p'));
  items.add(new Item(int((maze.gw - 2.5) * maze.tile), int(2.5 * maze.tile), 'p'));
  items.add(new Item(int(2.5 * maze.tile), int((maze.gh - 2.5) * maze.tile), 'p'));
  items.add(new Item(int((maze.gw - 2.5) * maze.tile), int((maze.gh - 2.5) * maze.tile), 'p'));

  minotaur.setPosition(int(maze.centerX()), int(maze.centerY()));
  minotaur.wake();
}

// Resets player stats, movement keys, and builds a fresh maze
void restartGame() {
  p1.health = 100;
  p1.pDir = 'r';
  p1.isAttacking = false;
  stamina = 100;
  speed = 3;
  upPressed = false;
  downPressed = false;
  leftPressed = false;
  rightPressed = false;
  sprinting = false;
  isGameOver = false;
  isWin = false;
  isPaused = false;
  winTimer = 0;
  mazeNumber = 1;
  mazegenerate();
}

void draw() {
  imageMode(CENTER);
  background(120, 120, 120);

  // Everything that moves or changes is frozen while paused
  if (!isPaused) {
    pMoveLogic();
    // Update snakes
    for (int i = enemies.size() - 1; i >= 0; i--) {
      Enemy e = enemies.get(i);
      if (e.health <= 0) {
        enemies.remove(i);
      } else {
        e.update(p1, maze);
      }
    }
    // Boss fight
    if (inBossRoom) {
      minotaur.update(p1, maze);
    }
    // Check if enemies drained all player health
    if (p1.health <= 0) {
      p1.health = 0;
      isGameOver = true;
    }
    // Boss dead -> short pause, then the win screen
    if (inBossRoom && !isGameOver && minotaur.health <= 0) {
      winTimer++;
      if (winTimer > 45) isWin = true;
    }
    // Reached the exit -> next maze, or the boss room after the third maze
    if (!isGameOver && !inBossRoom && maze.atExit(p1.x, p1.y)) {
      if (mazeNumber < 3) {
        mazeNumber++;
        mazegenerate();
      } else {
        bossRoomGenerate();
      }
    }
  }
  camMove();

  gameOver();
  if (!isStarted) {
    image(startScreen, width/2, height/2);
  }

  // Pause screen covers everything (only ever on while playing, see mousePressed)
  if (isPaused) {
    image(pauseScreen, width/2, height/2, width, height);
  }
}


void pMoveLogic() {
  // Only update sprint, movement, items, and enemies while playing and alive
  if (isStarted && !isGameOver && !isWin) {
    // Sprint System
    boolean isMoving = upPressed || downPressed || leftPressed || rightPressed;
    if (sprinting && isMoving && stamina > 0) {
      speed = 8;
      stamina -= .8;
    } else {
      if (stamina < 100) {
        stamina += .5;
      }
      speed = 3;
    }
    if (stamina < 0) {
      stamina = 0;
      speed = 3;
    }

    // Movement management
    int step = int(speed);
    int dx = 0, dy = 0;
    if (upPressed)    dy -= step;
    if (downPressed)  dy += step;
    if (leftPressed)  dx -= step;
    if (rightPressed) dx += step;

    if (!maze.hitsWall(p1.x + dx, p1.y)) p1.x += dx;
    if (!maze.hitsWall(p1.x, p1.y + dy)) p1.y += dy;

    // Check potion pickups
    for (int i = items.size() - 1; i >= 0; i--) {
      if (items.get(i).checkPickup(p1)) {
        items.remove(i);
      }
    }
    // Player animation
    Gif target = gifRest;
    if      (p1.pDir == 'w') target = gifUp;
    else if (p1.pDir == 's') target = gifDown;
    else if (p1.pDir == 'a') target = gifLeft;
    else if (p1.pDir == 'd') target = gifRight;

    if (p1.picon != target) {
      p1.picon.stop();
      p1.picon = target;
      p1.picon.loop();
    }
  }
}
void camMove() {
  // CAMERA: shift the world so the player lands in the middle of the screen
  pushMatrix();
  float shakeX = 0, shakeY = 0;
  if (inBossRoom && minotaur.wakeTimer > 0 && !isGameOver && !isPaused) {
    shakeX = random(-6, 6);
    shakeY = random(-6, 6);
  }
  translate(width/2 - p1.x + shakeX, height/2 - p1.y + shakeY);
  maze.display(p1.x, p1.y);
  for (Item item : items) {
    item.display();
  }
  for (Enemy e : enemies) {
    e.display();
  }
  if (minotaur.health > 0) {
    minotaur.display();
  }
  p1.display();
  popMatrix();
}

void gameOver() {
  // Startscreen / Game Over / UI
  if (isWin) {
    fill(0, 0, 0, 190);
    rectMode(CORNER);
    rect(0, 0, width, height);

    textAlign(CENTER, CENTER);
    fill(240, 200, 60);
    textSize(72);
    text("VICTORY", width/2, height/2 - 80);

    fill(230);
    textSize(24);
    text("Theseus slew the Minotaur and escaped the labyrinth.", width/2, height/2 - 15);

    rectMode(CENTER);
    fill(40, 140, 60);
    stroke(255);
    strokeWeight(2);
    rect(width/2, height/2 + 75, 260, 65, 10);

    fill(255);
    textSize(28);
    text("PLAY AGAIN", width/2, height/2 + 75);

    rectMode(CORNER);
    noStroke();
  } else if (isGameOver) {
    // Dark translucent overlay
    fill(0, 0, 0, 190);
    rectMode(CORNER);
    rect(0, 0, width, height);

    // Game Over text & restart button
    textAlign(CENTER, CENTER);
    fill(220, 40, 40);
    textSize(72);
    text("YOU DIED", width/2, height/2 - 80);

    fill(230);
    textSize(24);
    text("The labyrinth claimed another soul.", width/2, height/2 - 15);

    // Restart Button
    rectMode(CENTER);
    fill(180, 40, 40);
    stroke(255);
    strokeWeight(2);
    rect(width/2, height/2 + 75, 260, 65, 10);

    fill(255);
    textSize(28);
    text("RESTART", width/2, height/2 + 75);

    // Reset drawing modes for the rest of the sketch
    rectMode(CORNER);
    noStroke();
  } else {
    noStroke();
    image(guiOverlay, width/2, height/2, width, height);
    fill(256, 0, 0);
    rect(500, 83, p1.health*1.75, 45);
    fill(0, 256, 0);
    rect(500, 20, stamina*1.75, 40);

    if (inBossRoom) {
      drawBossUI();
    } else {
      drawExitHint();
    }
  }
}
// Arrow around the player pointing along the real path to the exit
void drawExitHint() {
  float ang = maze.hintAngle(p1.x, p1.y);
  textAlign(RIGHT, TOP);
  textSize(90);
  fill(0);
  text(mazeNumber, 380, 15);

  if (!Float.isNaN(ang)) {
    int steps = maze.stepsToExit(p1.x, p1.y);
    fill(230, 200, 60);
    text(steps, 180, 15);
textSize(22);
    pushMatrix();
    translate(width/2, height/2);
    rotate(ang);
    noStroke();
    fill(230, 200, 60, 210);
    triangle(120, 0, 92, -16, 92, 16);
    popMatrix();
  }
}

// Boss health bar + wake-up message
void drawBossUI() {
  float barW = 500;
  rectMode(CORNER);
  noStroke();
  fill(30, 0, 0, 210);
  rect(width/2 - barW/2 - 4, height - 60, barW + 8, 40);
  fill(200, 30, 30);
  rect(width/2 - barW/2, height - 56, barW * max(0, minotaur.health) / float(minotaur.maxHealth), 32);

  textAlign(CENTER, CENTER);
  textSize(18);
  fill(255);
  text("THE MINOTAUR   " + max(0, minotaur.health) + " / " + minotaur.maxHealth, width/2, height - 40);

  if (minotaur.wakeTimer > 0) {
    textSize(40);
    fill(220, 40, 40);
    text("THE MINOTAUR AWAKENS...", width/2, 120);
  }
}

// Is the mouse over the PAUSE tab (GUI) / Resume tab (pause screen) in the top right corner?
boolean overPauseButton() {
  if (isPaused) {
    return mouseX > 885 && mouseY < 108;   // "Resume" tab on the pause screen
  }
  return mouseX > 872 && mouseY < 92;      // "PAUSE" tab on the GUI
}

// Keybinds
void keyPressed() {
  if ((isGameOver || isWin) && (key == 'r' || key == 'R')) {
    restartGame();
    return;
  }

  if (key == 'w' || key == 'W') {
    upPressed = true;
    p1.pDir = 'w';
  } else if (key == 's' || key == 'S') {
    downPressed = true;
    p1.pDir = 's';
  } else if (key == 'a' || key == 'A') {
    leftPressed = true;
    p1.pDir = 'a';
  } else if (key == 'd' || key == 'D') {
    rightPressed = true;
    p1.pDir = 'd';
  }
  if (key == CODED) {
    if (keyCode == SHIFT) {
      sprinting = true;
    }
  }
}

void keyReleased() {
  if (key == 'w' || key == 'W') {
    upPressed = false;
  } else if (key == 's' || key == 'S') {
    downPressed = false;
  } else if (key == 'a' || key == 'A') {
    leftPressed = false;
  } else if (key == 'd' || key == 'D') {
    rightPressed = false;
  }
  if (key == CODED) {
    if (keyCode == SHIFT) {
      sprinting = false;
    }
  }
  if (!upPressed && !downPressed && !leftPressed && !rightPressed) {
    p1.pDir = 'r';
  }
}

void mousePressed() {
  println(mouseX,mouseY);
  if (!isStarted) {
    // Check start button bounds
    if (mouseX > 200 && mouseY > 207 && mouseX < 525 && mouseY < 333) {
      isStarted = true;
      restartGame();
    }
  } else if (isWin) {
    // Play Again button
    if (mouseX > width/2 - 130 && mouseX < width/2 + 130 &&
      mouseY > height/2 + 42 && mouseY < height/2 + 108) {
      restartGame();
    }
  } else if (isGameOver) {
    // Check Restart button bounds
    if (mouseX > width/2 - 130 && mouseX < width/2 + 130 &&
      mouseY > height/2 + 42 && mouseY < height/2 + 108) {
      restartGame();
    }
  } else {
    // Top right corner toggles pause / resume
    if (overPauseButton()) {
      isPaused = !isPaused;
      return;
    }
    if (isPaused) return;   // no sword swings while paused

    // Left Click to swing sword toward the mouse cursor
    if (stamina>7) {
      if (mouseButton == LEFT) {
        stamina -= 14;
        float angleToMouse = atan2(mouseY - height/2, mouseX - width/2);
        p1.attack(angleToMouse);

        // One hit on the Minotaur (30 hits to kill). He only takes damage once awake in the boss room.
        if (inBossRoom && minotaur.awake && minotaur.health > 0 && p1.checkHit(minotaur.x, minotaur.y, 150)) {
          minotaur.hit();
          println("Minotaur hit! Health: " + minotaur.health);
        }

        // Deal 50 damage to any snake within 110 pixels
        for (Enemy e : enemies) {
          if (e.health > 0 && p1.checkHit(e.x, e.y, 110)) {
            e.health -= 50;
            println("Snake hit! Health: " + e.health);
          }
        }
      }
    }
  }
}
