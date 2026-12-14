// Marz
class MazeGen {
  // Member Variables
  int cols, rows;     // maze size in cells
  int gw, gh;         // grid size in tiles (2*cells + 1)
  int tile;           // size of one tile in pixels
  int[][] grid;       // 1 = wall, 0 = floor
  int[][] pathDist;   // walking distance (in tiles) from every floor tile to the exit
  boolean arena;      // true = open boss room instead of a maze

  // Constructor
  MazeGen(int cols, int rows, int tile) {
    this.cols = cols;
    this.rows = rows;
    this.tile = tile;
    gw = cols * 2 + 1;
    gh = rows * 2 + 1;
    grid = new int[gw][gh];
    arena = false;
  }

  // Builds a new random maze (recursive backtracker, no recursion)
  void generate() {
    arena = false;
    for (int x = 0; x < gw; x++) {
      for (int y = 0; y < gh; y++) {
        grid[x][y] = 1;
      }
    }

    ArrayList<int[]> stack = new ArrayList<int[]>();
    grid[1][1] = 0;
    stack.add(new int[] {1, 1});

    int[][] dirs = {{0, -2}, {2, 0}, {0, 2}, {-2, 0}};

    while (stack.size() > 0) {
      int[] cur = stack.get(stack.size() - 1);

      // find unvisited neighbors two tiles away
      ArrayList<int[]> options = new ArrayList<int[]>();
      for (int[] d : dirs) {
        int nx = cur[0] + d[0];
        int ny = cur[1] + d[1];
        if (nx > 0 && ny > 0 && nx < gw - 1 && ny < gh - 1 && grid[nx][ny] == 1) {
          options.add(new int[] {nx, ny, d[0] / 2, d[1] / 2});
        }
      }

      if (options.size() == 0) {
        stack.remove(stack.size() - 1);   // dead end, backtrack
      } else {
        int[] pick = options.get(int(random(options.size())));
        grid[cur[0] + pick[2]][cur[1] + pick[3]] = 0;  // knock down wall between
        grid[pick[0]][pick[1]] = 0;                    // carve new cell
        stack.add(new int[] {pick[0], pick[1]});
      }
    }

    // knock out a few extra walls so there are loops, not just one path
    int extras = cols * rows / 12;
    for (int i = 0; i < extras; i++) {
      int x = int(random(1, gw - 1));
      int y = int(random(1, gh - 1));
      // only walls that sit between two cells
      if ((x % 2 == 1) != (y % 2 == 1)) {
        grid[x][y] = 0;
      }
    }

    // Carve out a 3x3 room in the middle of the maze for the Minotaur
    int midX = gw / 2;
    int midY = gh / 2;
    for (int dx = -1; dx <= 1; dx++) {
      for (int dy = -1; dy <= 1; dy++) {
        grid[midX + dx][midY + dy] = 0;
      }
    }

    computeExitDistances();
  }

  // Builds the open boss room: walls around the edge, empty floor, and six 3x3 pillars
  void generateArena() {
    arena = true;
    pathDist = null;
    for (int x = 0; x < gw; x++) {
      for (int y = 0; y < gh; y++) {
        boolean edge = (x == 0 || y == 0 || x == gw - 1 || y == gh - 1);
        grid[x][y] = edge ? 1 : 0;
      }
    }

    // Pillars (top-left tile of each). Mirrored left/right and top/bottom around the center.
    int cx = gw / 2;
    int cy = gh / 2;
    addPillar(cx - 10, cy - 8);   // upper left
    addPillar(cx + 8, cy - 8);   // upper right
    addPillar(cx - 10, cy + 6);   // lower left
    addPillar(cx + 8, cy + 6);   // lower right
    addPillar(cx - 1, cy - 9);   // top middle
    addPillar(cx - 1, cy + 7);   // bottom middle
  }

  // Puts a 3x3 block of wall with its top-left corner at tile (tx, ty)
  void addPillar(int tx, int ty) {
    for (int x = tx; x < tx + 3; x++) {
      for (int y = ty; y < ty + 3; y++) {
        if (x > 0 && y > 0 && x < gw - 1 && y < gh - 1) grid[x][y] = 1;
      }
    }
  }

  // Flood fill from the exit so every floor tile knows how far it is from the exit
  void computeExitDistances() {
    pathDist = new int[gw][gh];
    for (int x = 0; x < gw; x++) {
      for (int y = 0; y < gh; y++) {
        pathDist[x][y] = -1;
      }
    }
    int[][] dirs = {{0, -1}, {1, 0}, {0, 1}, {-1, 0}};
    ArrayList<int[]> queue = new ArrayList<int[]>();
    queue.add(new int[] {gw - 2, gh - 2});
    pathDist[gw - 2][gh - 2] = 0;
    int head = 0;
    while (head < queue.size()) {
      int[] c = queue.get(head);
      head++;
      for (int[] d : dirs) {
        int nx = c[0] + d[0];
        int ny = c[1] + d[1];
        if (!isWall(nx, ny) && pathDist[nx][ny] == -1) {
          pathDist[nx][ny] = pathDist[c[0]][c[1]] + 1;
          queue.add(new int[] {nx, ny});
        }
      }
    }
  }

  // Angle (radians) the player should walk to follow the real path to the exit.
  // Returns NaN if there is no path info (boss room).
  float hintAngle(float px, float py) {
    if (arena || pathDist == null) return Float.NaN;
    int cx = floor(px / tile);
    int cy = floor(py / tile);
    if (cx < 0 || cy < 0 || cx >= gw || cy >= gh || pathDist[cx][cy] < 0) return Float.NaN;

    int[][] dirs = {{0, -1}, {1, 0}, {0, 1}, {-1, 0}};
    // look 4 tiles down the path so the arrow doesn't flicker at corners
    for (int i = 0; i < 4; i++) {
      for (int[] d : dirs) {
        int nx = cx + d[0];
        int ny = cy + d[1];
        if (!isWall(nx, ny) && pathDist[nx][ny] == pathDist[cx][cy] - 1) {
          cx = nx;
          cy = ny;
          break;
        }
      }
    }
    return atan2((cy + 0.5) * tile - py, (cx + 0.5) * tile - px);
  }

  // How many maze cells of walking are left to the exit (-1 if unknown)
  int stepsToExit(float px, float py) {
    if (arena || pathDist == null) return -1;
    int cx = floor(px / tile);
    int cy = floor(py / tile);
    if (cx < 0 || cy < 0 || cx >= gw || cy >= gh || pathDist[cx][cy] < 0) return -1;
    return (pathDist[cx][cy] + 1) / 2;
  }

  // Is this tile a wall? (outside the maze counts as wall)
  boolean isWall(int tx, int ty) {
    if (tx < 0 || ty < 0 || tx >= gw || ty >= gh) return true;
    return grid[tx][ty] == 1;
  }

  // For the tile art only: is this tile a wall? Outside the map counts as open, so the
  // outer wall gets its decorated border facing outward.
  boolean artWall(int tx, int ty) {
    if (tx < 0 || ty < 0 || tx >= gw || ty >= gh) return false;
    return grid[tx][ty] == 1;
  }

  // Picks the right wall picture (and rotation) from which of the 4 sides touch another wall:
  // lone [] / I straight / R corner / T junction / X crossing
  PImage wallTileFor(int tx, int ty) {
    boolean n = artWall(tx, ty - 1);
    boolean e = artWall(tx + 1, ty);
    boolean s = artWall(tx, ty + 1);
    boolean w = artWall(tx - 1, ty);
    int count = (n ? 1 : 0) + (e ? 1 : 0) + (s ? 1 : 0) + (w ? 1 : 0);

    if (count == 0) return wallLone;
    if (count == 1) {                           // end of a wall: endcap picture is drawn open at the top
      if (n) return wallEnd[0];
      if (e) return wallEnd[1];
      if (s) return wallEnd[2];
      return wallEnd[3];
    }
    if (count == 2) {
      if (n && s) return wallI[0];            // vertical
      if (e && w) return wallI[1];            // horizontal
      if (e && s) return wallR[0];            // corner pieces, picture drawn with borders top + left
      if (w && s) return wallR[1];
      if (n && w) return wallR[2];
      return wallR[3];                        // n + e
    }
    if (count == 3) {
      if (!n) return wallT[0];                // border on the side with no wall
      if (!e) return wallT[1];
      if (!s) return wallT[2];
      return wallT[3];
    }
    return wallX;
  }

  // Player hitbox: a 28x28 box around the player's feet.
  boolean hitsWall(float px, float py) {
    float half = 14;
    float cy = py + 16;
    return isWall(floor((px - half) / tile), floor((cy - half) / tile)) ||
      isWall(floor((px + half) / tile), floor((cy - half) / tile)) ||
      isWall(floor((px - half) / tile), floor((cy + half) / tile)) ||
      isWall(floor((px + half) / tile), floor((cy + half) / tile));
  }

  // World position of the start cell (top-left)
  float startX() {
    return tile * 1.5;
  }
  float startY() {
    return tile * 1.5;
  }

  // World position of the center of the maze
  float centerX() {
    return (gw / 2 + 0.5) * tile;
  }
  float centerY() {
    return (gh / 2 + 0.5) * tile;
  }

  // Has the player reached the exit (bottom-right cell)? Never true in the boss room.
  boolean atExit(float px, float py) {
    if (arena) return false;
    return floor(px / tile) == gw - 2 && floor(py / tile) == gh - 2;
  }

  // Draws only the tiles the camera can see. Call inside the camera translate.
  void display(float camX, float camY) {
    int x0 = max(0, floor((camX - width / 2) / tile));
    int x1 = min(gw - 1, floor((camX + width / 2) / tile));
    int y0 = max(0, floor((camY - height / 2) / tile));
    int y1 = min(gh - 1, floor((camY + height / 2) / tile));

    float pulse = (sin(frameCount * 0.15) + 1) / 2;
    boolean exitVisible = false;

    noStroke();
    imageMode(CORNER);
    for (int x = x0; x <= x1; x++) {
      for (int y = y0; y <= y1; y++) {
        PImage img = (grid[x][y] == 1) ? wallTileFor(x, y) : groundTile;
        if (img != null) {
          image(img, x * tile, y * tile, tile, tile);
        } else {
          // art missing: plain colors
          if (grid[x][y] == 1) fill(60, 50, 45);
          else fill(150, 140, 125);
          rect(x * tile, y * tile, tile, tile);
        }
        if (!arena && x == gw - 2 && y == gh - 2) exitVisible = true;
      }
    }
    imageMode(CENTER);

    // glow + the Arch.png gateway in the exit corner
    if (exitVisible) {
      float cx = (gw - 1.5) * tile;
      float cy = (gh - 1.5) * tile;
      fill(255, 230, 100, 90);
      ellipse(cx, cy, tile * (2.2 + pulse), tile * (2.2 + pulse));
      if (archImg != null) {
        imageMode(CENTER);
        image(archImg, cx, cy, tile, tile);
      }
    }
  }
}
