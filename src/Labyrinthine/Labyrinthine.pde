// Made by McKay Essig, David Madden, Marz Meyer, Connor Deweerd
import gifAnimation.*;
Player p1;
Boss minotaur;
MazeGen maze;
ArrayList<Enemy> enemies;
ArrayList<Item> items;
int px, py;
int enemiesKilled = 0;
int score = 0;
float speed, stamina;
boolean upPressed, downPressed, leftPressed, rightPressed, sprinting, isStarted, isGameOver, isWin;
int mazeNumber = 1;      // 1-3 are mazes, then the boss room
boolean inBossRoom = false;
int winTimer = 0;
PImage startScreen;
PImage guiOverlay;
PImage archImg;   // gateway to the next maze (drawn on the exit tile)
Gif gifRest, gifUp, gifDown, gifLeft, gifRight;
Gif snakeIdle, snakeAttack;

void setup() {
  isStarted = false;
  isGameOver = false;
  isWin = false;
  size(1080, 720);
  frameRate(30);
  speed = 3;
  stamina = 100;
  startScreen = loadImage("Labyrinthine.png");
  guiOverlay = loadImage("GUI.png");
  archImg = loadImage("Arch.png");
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
          enemies.add(new Enemy(spawnX, spawnY, snakeIdle, snakeAttack));
        } else if (roll < 0.065) {
          items.add(new Item(spawnX, spawnY, 'p'));
        }
      }
    }
  }

  // Mazes 2 and 3: two guaranteed potions near the start
  if (mazeNumber > 1) {
    spawnStartPotions(2);
  }
}

// Puts n health potions on open floor close to the start of the maze
void spawnStartPotions(int n) {
  ArrayList<int[]> spots = new ArrayList<int[]>();
  for (int gx = 1; gx < maze.gw - 1; gx++) {
    for (int gy = 1; gy < maze.gh - 1; gy++) {
      int steps = abs(gx - 1) + abs(gy - 1);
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
  enemiesKilled = 0;
  score = 0;
  upPressed = false;
  downPressed = false;
  leftPressed = false;
  rightPressed = false;
  sprinting = false;
  isGameOver = false;
  isWin = false;
  winTimer = 0;
  mazeNumber = 1;
  mazegenerate();
}

void draw() {
  imageMode(CENTER);
  background(120, 120, 120);

  // Only update sprint, movement, items, and enemies while playing and alive
  if (isStarted && !isGameOver && !isWin) {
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

    // Update snakes (+50 score per enemy defeated)
    for (int i = enemies.size() - 1; i >= 0; i--) {
      Enemy e = enemies.get(i);
      if (e.health <= 0) {
        enemies.remove(i);
        enemiesKilled++;
        score += 50;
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

    // Boss dead -> +1000 score, short pause, then the win screen
    if (inBossRoom && !isGameOver && minotaur.health <= 0) {
      if (winTimer == 0) score += 1000;
      winTimer++;
      if (winTimer > 45) isWin = true;
    }

    // Reached the exit -> advance mazeNumber (1/3 -> 2/3 -> 3/3), then boss room
    if (!isGameOver && !inBossRoom && maze.atExit(p1.x, p1.y)) {
      if (mazeNumber < 3) {
        mazeNumber++;
        mazegenerate();
      } else {
        bossRoomGenerate();
      }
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

  // CAMERA: shift the world so the player lands in the middle of the screen
  pushMatrix();
  float shakeX = 0, shakeY = 0;
  if (inBossRoom && minotaur.wakeTimer > 0 && !isGameOver) {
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

  // Startscreen / Game Over / UI
  if (!isStarted) {
    drawStartScreen();
  } else if (isWin) {
    drawEndScreen("VICTORY", "Theseus slew the Minotaur and escaped the labyrinth.", color(240, 200, 60), color(40, 140, 60), "PLAY AGAIN");
  } else if (isGameOver) {
    drawEndScreen("YOU DIED", "The labyrinth claimed another soul.", color(220, 40, 40), color(180, 40, 40), "RESTART");
  } else {
    drawHUD();
    if (inBossRoom) {
      drawBossUI();
    } else {
      drawExitHint();
    }
  }
}

// Start Screen with clear player controls
void drawStartScreen() {
  imageMode(CENTER);
  image(startScreen, width/2, height/2);

  rectMode(CORNER);
  noStroke();
  fill(15, 15, 15, 215);
  rect(0, height - 56, width, 56);

  textAlign(CENTER, CENTER);
  fill(255);
  textSize(20);
  text("CONTROLS:   WASD to Move   |   SHIFT to Sprint   |   LEFT CLICK to Swing Sword   |   Click START or Press SPACE", width/2, height - 28);
}

// Separate HUD method: draws GUI overlay, visible HP/Stamina bars, Score, and Maze Level (1/3 - 3/3)
void drawHUD() {
  rectMode(CORNER);
  noStroke();

  // Draw GUI overlay FIRST so the dark boxes don't hide the bars
  imageMode(CENTER);
  image(guiOverlay, width/2, height/2, width, height);

  // Stamina (top green bar) and HP (bottom red bar) drawn ON TOP inside the black borders
  fill(0, 220, 70);
  rect(504, 21, stamina * 1.66, 36);

  fill(225, 35, 35);
  rect(504, 83, p1.health * 1.66, 40);

  // Far-left box: Score (+50 per enemy, +1000 for Minotaur)
  textAlign(CENTER, CENTER);
  fill(235, 200, 90);
  textSize(22);
  text("SCORE", 123, 44);
  fill(255);
  textSize(42);
  text(score, 123, 92);

  // Second box ("LVL:"): Maze 1/3, 2/3, 3/3, or BOSS
  String roomLabel = inBossRoom ? "BOSS" : (mazeNumber + "/3");
  fill(255);
  textSize(36);
  text(roomLabel, 345, 76);
}

// Conclusion Screen showing outcome + global run stats (Score and Enemies Slain)
void drawEndScreen(String title, String subtitle, color titleColor, color btnColor, String btnLabel) {
  fill(0, 0, 0, 195);
  rectMode(CORNER);
  rect(0, 0, width, height);

  textAlign(CENTER, CENTER);
  fill(titleColor);
  textSize(72);
  text(title, width/2, height/2 - 105);

  fill(230);
  textSize(24);
  text(subtitle, width/2, height/2 - 40);

  fill(235, 200, 90);
  textSize(26);
  text("Final Score: " + score + "   |   Enemies Slain: " + enemiesKilled, width/2, height/2 + 15);

  rectMode(CENTER);
  fill(btnColor);
  stroke(255);
  strokeWeight(2);
  rect(width/2, height/2 + 85, 260, 65, 10);

  fill(255);
  textSize(28);
  text(btnLabel, width/2, height/2 + 85);

  rectMode(CORNER);
  noStroke();
}

// Exit distance under the SCORE box + directional arrow around the player
void drawExitHint() {
  float ang = maze.hintAngle(p1.x, p1.y);

  if (!Float.isNaN(ang)) {
    int steps = maze.stepsToExit(p1.x, p1.y);

    // Placed on the left directly under the SCORE box
    rectMode(CORNER);
    noStroke();
    fill(20, 18, 15, 190);
    rect(24, 165, 235, 38, 6);

    textAlign(LEFT, CENTER);
    textSize(20);
    fill(235, 200, 90);
    text("Exit: " + steps + " cells away", 36, 184);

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

// Keybinds
void keyPressed() {
  if (!isStarted && key == ' ') {
    isStarted = true;
    restartGame();
    return;
  }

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
  if (!isStarted) {
    if (mouseX > 200 && mouseY > 207 && mouseX < 525 && mouseY < 333) {
      isStarted = true;
      restartGame();
    }
  } else if (isWin || isGameOver) {
    if (mouseX > width/2 - 130 && mouseX < width/2 + 130 &&
        mouseY > height/2 + 52 && mouseY < height/2 + 118) {
      restartGame();
    }dd
  } else {
    if (stamina > 7 && mouseButton == LEFT) {
      stamina -= 14;
      float angleToMouse = atan2(mouseY - height/2, mouseX - width/2);
      p1.attack(angleToMouse);
      
      // One hit on the Minotaur (30 hits to kill). He only takes damage once awake in the boss room.
      if (inBossRoom && minotaur.awake && minotaur.health > 0 && p1.checkHit(minotaur.x, minotaur.y, 300)) {
        minotaur.hit();
      }

      // Deal 50 damage to any snake within 110 pixels
      for (Enemy e : enemies) {
        if (e.health > 0 && p1.checkHit(e.x, e.y, 110)) {
          e.health -= 50;
        }
      }
    }
  }
}
