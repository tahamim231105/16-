// Pathfinder - "Turtle Carry Snowman"
// WCOM1050 T3 2026, Group 4A [cite: 1]
//
// The turtle carries the snowman across an ice floor[cite: 1, 2]. Chickens fall from the
// sky[cite: 2]. The player moves the turtle with A and D, and fires the snowman's
// snowball with the space bar to shoot chickens down before they land[cite: 2].
//
// Issues covered so far:
//   #16  draw modular turtle figure using geometric primitives
//   #19  move the turtle left and right using A and D [cite: 3]
//   #20  chickens fall from the sky [cite: 3]
//   #21  fire a snowball by pressing the space bar [cite: 3]
//   #23  the ice floor cracks and eventually breaks if too many chickens [cite: 3]
//        reach the ground unhit [cite: 3]
//
// Each snowball and chicken is spread across matching arrays rather than held in [cite: 3]
// one object[cite: 4]. Index i means the same snowball in every snowball array, and index [cite: 4]
// j the same chicken in every chicken array: the X and Y arrays are where it is, [cite: 4]
// the Active array is whether it is still in play[cite: 4]. They only stay meaningful [cite: 4]
// while they are kept in step, so freeing a slot means setting Active to false, [cite: 5]
// not just moving the thing out of sight[cite: 5].
//
// Separation of concerns: the update functions decide where things are, and the [cite: 6]
// draw functions only put them on screen[cite: 6]. Either half can change on its own[cite: 7].

// ---- tuning constants -----------------------------------------------------

final int   MAX_CHICKENS        = 8;     // most chickens allowed on screen at once [cite: 7, 8]
final int   MAX_SNOWBALLS       = 10;    // most snowballs allowed on screen at once [cite: 8, 9]
final float TURTLE_SPEED        = 4;     // pixels the turtle moves per frame [cite: 9, 10]
final float CHICKEN_SPEED       = 1.5;   // pixels a chicken falls per frame [cite: 10, 11]
final float SNOWBALL_SPEED      = 7;     // pixels a snowball travels upward per frame [cite: 11, 12]
final float HIT_RADIUS          = 22;    // how close a snowball must get to count as a hit [cite: 12, 13]
final int   SPAWN_INTERVAL      = 90;    // a new chicken appears every 90 frames [cite: 13, 14]
final float FLOOR_Y             = 400;   // y position of the top of the ice floor [cite: 14, 15]

final int   ICE_DAMAGE_TO_BREAK = 10;   // unhit chickens the ice can take before it breaks [cite: 15, 16]
final float SINK_SPEED          = 2;     // pixels per frame the turtle and snowman sink once the ice breaks [cite: 16, 17]
final float MAX_SINK_OFFSET     = 120;   // how far they sink before settling, so they stay on screen [cite: 17, 18]

// ---- chickens -------------------------------------------------------------

float[]   chickenX      = new float[MAX_CHICKENS]; [cite: 18]
float[]   chickenY      = new float[MAX_CHICKENS]; [cite: 18, 19]
boolean[] chickenActive = new boolean[MAX_CHICKENS]; // false means the slot is free [cite: 19, 20]

// ---- snowballs ------------------------------------------------------------

float[]   snowballX      = new float[MAX_SNOWBALLS]; [cite: 20]
float[]   snowballY      = new float[MAX_SNOWBALLS]; [cite: 20, 21]
boolean[] snowballActive = new boolean[MAX_SNOWBALLS]; // false means the slot is free [cite: 21, 22]

// ---- player state ---------------------------------------------------------

float turtleX;                           // horizontal centre of the turtle [cite: 22, 23]
int   score = 0;                         // number of chickens shot down [cite: 23, 24]

// ---- ice floor state --------------------------------------------------------

int     iceDamage  = 0;                  // how many chickens have landed on the ice unhit [cite: 24, 25]
boolean iceBroken   = false;             // true once the ice has broken and the game has ended [cite: 25, 26]
float   sinkOffset  = 0;                 // how far the turtle and snowman have sunk since the ice broke [cite: 26, 27]

void setup() {
  size(640, 480); [cite: 27]
  turtleX = width / 2;                   // start the turtle in the middle of the ice [cite: 28]
}

void draw() {
  background(150, 200, 235);             // winter sky, repainted every frame [cite: 28, 29]
  drawIceFloor(); [cite: 29]

  if (!iceBroken) {
    moveTurtle();
    spawnChickenOnSchedule();
    updateChickens();
    updateSnowballs();

    drawChickens();
    drawSnowballs();
    drawTurtleAndSnowman(turtleX, FLOOR_Y); [cite: 30]
  } else {
    sinkTurtleAndSnowman();
    drawTurtleAndSnowman(turtleX, FLOOR_Y + sinkOffset); [cite: 30]
    drawGameOverText();
  }

  drawScore();                           // shown during play and on the game over screen [cite: 30, 31]
}

// Issue #19. [cite: 31]
// Moves the turtle while A or D is held, then wraps it to the [cite: 32]
// opposite edge when it leaves the window. [cite: 32, 33]
void moveTurtle() {
  if (keyPressed) {
    if (key == 'a' || key == 'A') {
      turtleX -= TURTLE_SPEED; [cite: 37]
    }
    if (key == 'd' || key == 'D') {
      turtleX += TURTLE_SPEED; [cite: 38]
    }
  }

  if (turtleX < 0) {
    turtleX = width;                     // left edge -> reappear on the right [cite: 39, 40]
  }
  if (turtleX > width) {
    turtleX = 0;                         // right edge -> reappear on the left [cite: 40, 41]
  }
}

// Issue #21. [cite: 41, 42]
void keyPressed() {
  if (!iceBroken && key == ' ') {
    fireSnowball();
  }
}

// Issue #21. [cite: 45, 46]
void fireSnowball() {
  for (int i = 0; i < MAX_SNOWBALLS; i++) {
    if (!snowballActive[i]) {
      snowballX[i]      = turtleX; [cite: 48]
      snowballY[i]      = FLOOR_Y - 120; [cite: 49]
      snowballActive[i] = true;
      return;                            // fire one snowball per key press, then stop looking [cite: 49, 50]
    }
  }
}

// Issue #21. [cite: 50, 51]
void updateSnowballs() {
  for (int i = 0; i < MAX_SNOWBALLS; i++) {
    if (!snowballActive[i]) {
      continue;                          // empty slot, nothing to move [cite: 53, 54]
    }

    snowballY[i] -= SNOWBALL_SPEED;      // snowballs travel upward [cite: 54, 55]

    if (snowballY[i] < 0) {
      snowballActive[i] = false;         // left the top of the screen, free the slot [cite: 55, 56]
      continue;                          // it can no longer hit anything [cite: 56, 57]
    }

    for (int j = 0; j < MAX_CHICKENS; j++) {
      if (!chickenActive[j]) {
        continue;                        // no chicken in this slot [cite: 57, 58]
      }
      if (dist(snowballX[i], snowballY[i], chickenX[j], chickenY[j]) < HIT_RADIUS) {
        chickenActive[j]  = false;       // the chicken is shot down [cite: 58, 59]
        snowballActive[i] = false;       // the snowball is used up [cite: 59, 60]
        score++;
        break;                           // one snowball hits at most one chicken [cite: 60, 61]
      }
    }
  }
}

// Issue #20. [cite: 61, 62]
void spawnChickenOnSchedule() {
  if (frameCount % SPAWN_INTERVAL == 0) {
    spawnChicken();
  }
}

// Issue #20. [cite: 63, 64]
void spawnChicken() {
  for (int j = 0; j < MAX_CHICKENS; j++) {
    if (!chickenActive[j]) {
      chickenX[j]      = random(30, width - 30); [cite: 66]
      chickenY[j]      = -20; [cite: 67]
      chickenActive[j] = true;
      return;                            // fill one slot, then stop looking [cite: 67, 68]
    }
  }
}

// Issue #20 / #21 / #23. [cite: 68]
void updateChickens() {
  for (int j = 0; j < MAX_CHICKENS; j++) {   // step through every chicken slot in turn [cite: 71]
    if (!chickenActive[j]) {                  // this slot holds no live chicken, [cite: 71]
      continue;                              // so skip it and move on to the next slot [cite: 71, 72]
    }

    chickenY[j] += CHICKEN_SPEED;            // live chicken: move it down by one step [cite: 72, 73]

    if (chickenY[j] > FLOOR_Y) {              // has it fallen past the top of the ice floor? [cite: 73]
      chickenActive[j] = false;               // yes: free the slot so a new chicken can reuse it [cite: 74]
      damageIceFloor();                      // and it landed unhit, so the ice takes damage [cite: 74, 75]
    }
  }
}

// Issue #23. [cite: 75, 76]
void damageIceFloor() {
  iceDamage++;

  if (iceDamage >= ICE_DAMAGE_TO_BREAK) {
    iceBroken = true;
  }
}

// Issue #23. [cite: 78, 79]
void sinkTurtleAndSnowman() {
  if (sinkOffset < MAX_SINK_OFFSET) {
    sinkOffset += SINK_SPEED;
  }
}

// ---- drawing --------------------------------------------------------------

void drawIceFloor() {
  noStroke();

  if (iceBroken) {
    fill(20, 70, 130);                   // open water where the ice used to be [cite: 84, 85]
  } else {
    fill(225, 240, 250);                 // solid ice [cite: 85, 86]
  }
  rect(0, FLOOR_Y, width, height - FLOOR_Y);
}

// Issue #20. [cite: 86, 87]
void drawChickens() {
  for (int j = 0; j < MAX_CHICKENS; j++) {
    if (chickenActive[j]) {
      drawChicken(chickenX[j], chickenY[j]); [cite: 88]
    }
  }
}

// Issue #20. [cite: 89, 90]
void drawChicken(float x, float y) {
  noStroke();
  fill(255, 245, 200);
  ellipse(x, y, 26, 22);                     // body [cite: 90, 91]
  ellipse(x + 10, y - 12, 16, 14);           // head [cite: 91]
  fill(230, 60, 60);
  triangle(x + 14, y - 16, x + 12, y - 20, x + 18, y - 18); // comb [cite: 92, 93]
  fill(240, 160, 40);
  triangle(x + 17, y - 12, x + 24, y - 10, x + 17, y - 8);  // beak [cite: 93, 94]
  fill(0);
  ellipse(x + 13, y - 13, 3, 3);             // eye [cite: 94]
}

// Issue #21. [cite: 94, 95]
void drawSnowballs() {
  noStroke();
  fill(255);
  for (int i = 0; i < MAX_SNOWBALLS; i++) { [cite: 96]
    if (snowballActive[i]) {
      ellipse(snowballX[i], snowballY[i], 12, 12);
    }
  }
}

// Issue #16.
// Draws the turtle with the snowman riding on its shell, centred on x and standing
// on the ice floor (or sinking into the water) at floorY.
void drawTurtleAndSnowman(float x, float floorY) {
  pushMatrix();
  translate(x, floorY);
  
  stroke(40);
  strokeWeight(2);
  
  // 1. Turtle Legs
  fill(100, 165, 90);
  ellipse(-22, -4, 16, 10); // Back leg
  ellipse(22, -4, 16, 10);  // Front leg
  
  // 2. Turtle Head & Eye
  fill(110, 180, 100);
  ellipse(38, -21, 24, 20); // Head sticking out
  
  fill(255);                // Outer Eye
  ellipse(43, -24, 7, 7);
  fill(0);                  // Pupil
  ellipse(44, -24, 3, 3);
  
  // 3. Turtle Shell
  fill(50, 120, 60);
  arc(0, -6, 70, 55, PI, TWO_PI, CHORD); // Main dome shell
  
  // 4. Snowman Riding on Shell
  noStroke();
  float baseY = -34; // Positioned atop the turtle shell
  fill(255);
  ellipse(0, baseY, 40, 40);          // Bottom snowball
  ellipse(0, baseY - 28, 28, 28);     // Middle snowball
  ellipse(0, baseY - 48, 20, 20);     // Head
  
  fill(0);
  ellipse(-4, baseY - 51, 3, 3);      // Left eye
  ellipse(4, baseY - 51, 3, 3);       // Right eye
  
  fill(255, 140, 0);
  triangle(0, baseY - 47, 0, baseY - 43, 9, baseY - 45); // Carrot nose
  
  popMatrix();
}

// Issue #23. [cite: 108, 109]
void drawGameOverText() {
  fill(0);
  textAlign(CENTER, CENTER);
  textSize(32);
  text("GAME OVER", width / 2, height / 2 - 30); [cite: 110]
  textSize(16);
  text("The ice broke after " + ICE_DAMAGE_TO_BREAK + " missed chickens.", width / 2, height / 2); [cite: 111, 112]
}

void drawScore() {
  fill(20);
  textAlign(LEFT, BASELINE);
  textSize(16);
  text("Chickens shot down: " + score, 12, 24); [cite: 113]
}
