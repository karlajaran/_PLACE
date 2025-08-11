import controlP5.*;

PImage img, logo;
ControlP5 cp5;

int canvasW = 1240;
int canvasH = 1748;
float displayScale = 0.5;

int stepSizeX = 12;
int stepSizeY = 15;
float intensity = 1.3;
float noiseScale = 0.02;
float colorIntensity = 1.0;
float colorWarp = 0.0;

color avgColor = color(200);
boolean saveFrameNext = false;
ArrayList<PVector> drawnPoints = new ArrayList<PVector>();
ArrayList<PVector> undoPoints = new ArrayList<PVector>();
PFont customFont;

String[] sliderNames = {"stepSizeX", "stepSizeY", "intensity", "noiseScale", "colorIntensity", "colorWarp"};
String[] sliderLabels = {"Nostalgia", "Chaoticness", "Excitement", "Safety", "Love", "Happiness"};

void settings() {
  size(int(canvasW * displayScale) + 300, int(canvasH * displayScale));
}

void setup() {
  selectInput("Select an image:", "fileSelected");
  logo = loadImage("logo place.png");
  cp5 = new ControlP5(this);
  customFont = createFont("OTNeueMontreal-SemiBoldSemiSqueezed.otf", 16);

  float[] minVals = {1, 1, 1.0, 0.0, 0.0, 0.0};
  float[] maxVals = {20, 20, 10.0, 10.0, 5.0, 0.5};
  float[] defaults = {stepSizeX, stepSizeY, intensity, noiseScale, colorIntensity, colorWarp};

  int startY = 130;
  for (int i = 0; i < sliderNames.length; i++) {
    Slider s = cp5.addSlider(sliderNames[i])
      .setPosition(30, startY + i * 50)
      .setSize(180, 20)
      .setRange(minVals[i], maxVals[i])
      .setValue(defaults[i])
      .setLabel("");
    styleSlider(s, customFont);
  }

  int btnY = startY + sliderNames.length * 50 + 30;
  Button undoBtn = cp5.addButton("Undo")
    .setPosition(30, btnY)
    .setSize(180, 25)
    .setId(3);
  styleButton(undoBtn, customFont, false);

  Button clearBtn = cp5.addButton("Clear")
    .setPosition(30, btnY + 40)
    .setSize(180, 25)
    .setId(2);
  styleButton(clearBtn, customFont, false);

  Button exportBtn = cp5.addButton("Export")
    .setPosition(30, btnY + 80)
    .setSize(180, 25)
    .setId(1);
  styleButton(exportBtn, customFont, true); // orange

  colorMode(RGB, 255);
  rectMode(CENTER);
  noStroke();
}

void draw() {
  background(255);

  stepSizeX = int(cp5.get(Slider.class, "stepSizeX").getValue());
  stepSizeY = int(cp5.get(Slider.class, "stepSizeY").getValue());
  intensity = cp5.get(Slider.class, "intensity").getValue();
  noiseScale = cp5.get(Slider.class, "noiseScale").getValue();
  colorIntensity = cp5.get(Slider.class, "colorIntensity").getValue();
  colorWarp = cp5.get(Slider.class, "colorWarp").getValue();

  // LOGO
  if (logo != null) {
    float logoScale = 0.35;
    image(logo, 30, 30, logo.width * logoScale, logo.height * logoScale);
  }

  // LABELI
  fill(0);
  textFont(customFont);
  textSize(16);
  int startY = 130;
  for (int i = 0; i < sliderLabels.length; i++) {
    text(sliderLabels[i], 30, startY + i * 50 - 8);
  }

  // UPUTE
  textSize(16);
  text("Draw across the picture to", 30, startY + sliderNames.length * 50 + 160);
  text("leave a personalized touch →", 30, startY + sliderNames.length * 50 + 180);

  if (img == null) {
    cp5.draw();
    cursor(ARROW);
    return;
  }

  img.loadPixels();
  float effectiveNoise = map(noiseScale, 0, 10, 0.1, 0.001);
  float smoothColorIntensity = pow(colorIntensity, 0.4);
  float smoothColorWarp = pow(colorWarp, 0.3);

  pushMatrix();
  translate(250, 0);
  scale(displayScale);

  fill(avgColor);
  noStroke();
  rectMode(CORNER);
  rect(0, 0, canvasW, canvasH);
  rectMode(CENTER);

  for (int y = 0; y < canvasH; y += stepSizeY) {
    for (int x = 0; x < canvasW; x += stepSizeX) {
      int px = x % canvasW;
      int py = y % canvasH;
      color c = img.get(px, py);
      float b = brightness(c);
      float radius = stepSizeX * (1 - b / 255.0) * intensity;

      float r = red(c);
      float g = green(c);
      float bCol = blue(c);

      float warp = noise(x * 0.02, y * 0.02, frameCount * 0.01) * smoothColorWarp * 255;
      r = abs(sin(radians(r + warp))) * 255;
      g = abs(sin(radians(g + warp * 1.2))) * 255;
      bCol = abs(sin(radians(bCol + warp * 1.4))) * 255;

      float n = noise(x * effectiveNoise, y * effectiveNoise);
      float nOffset = map(n, 0, 1, 0.5, 1.5);

      float cr = lerp(r, r * nOffset, smoothColorIntensity);
      float cg = lerp(g, g * (1.1 - nOffset + 0.5), smoothColorIntensity);
      float cb = lerp(bCol, bCol * sin(n * PI), smoothColorIntensity);

      fill(constrain(cr, 0, 255), constrain(cg, 0, 255), constrain(cb, 0, 255));
      rect(x, y, 3 * radius, stepSizeY);
    }
  }

  fill(255);
  for (PVector pt : drawnPoints) {
    rect(pt.x, pt.y, stepSizeX, stepSizeY);
  }

  popMatrix();
  cp5.draw();
  cursor(ARROW);

  if (saveFrameNext) {
    saveHighResImage();
    saveFrameNext = false;
  }
}

void fileSelected(File selection) {
  if (selection == null) {
    println("No image selected.");
  } else {
    img = loadImage(selection.getAbsolutePath());
    img.resize(canvasW, canvasH);
    img.loadPixels();
    float sumR = 0, sumG = 0, sumB = 0;
    for (int i = 0; i < img.pixels.length; i++) {
      sumR += red(img.pixels[i]);
      sumG += green(img.pixels[i]);
      sumB += blue(img.pixels[i]);
    }
    avgColor = color(sumR / img.pixels.length, sumG / img.pixels.length, sumB / img.pixels.length);
  }
}

void controlEvent(ControlEvent e) {
  if (e.isFrom("Export")) saveFrameNext = true;
  if (e.isFrom("Clear")) {
    undoPoints.clear();
    undoPoints.addAll(drawnPoints);
    drawnPoints.clear();
  }
  if (e.isFrom("Undo")) {
    drawnPoints.clear();
    drawnPoints.addAll(undoPoints);
  }
}

void mouseDragged() {
  if (img != null) {
    int gx = floor((mouseX - 250) / (stepSizeX * displayScale)) * stepSizeX;
    int gy = floor(mouseY / (stepSizeY * displayScale)) * stepSizeY;
    drawnPoints.add(new PVector(gx, gy));
  }
}

void saveHighResImage() {
  PGraphics pg = createGraphics(canvasW, canvasH);
  pg.beginDraw();
  pg.background(avgColor);
  pg.noStroke();
  pg.rectMode(CENTER);
  img.loadPixels();
  float effectiveNoise = map(noiseScale, 0, 10, 0.1, 0.001);
  float smoothColorIntensity = pow(colorIntensity, 0.4);
  float smoothColorWarp = pow(colorWarp, 0.3);

  for (int y = 0; y < canvasH; y += stepSizeY) {
    for (int x = 0; x < canvasW; x += stepSizeX) {
      int px = x % canvasW;
      int py = y % canvasH;
      color c = img.get(px, py);
      float b = brightness(c);
      float radius = stepSizeX * (1 - b / 255.0) * intensity;

      float r = red(c);
      float g = green(c);
      float bCol = blue(c);

      float warp = noise(x * 0.02, y * 0.02, frameCount * 0.01) * smoothColorWarp * 255;
      r = abs(sin(radians(r + warp))) * 255;
      g = abs(sin(radians(g + warp * 1.2))) * 255;
      bCol = abs(sin(radians(bCol + warp * 1.4))) * 255;

      float n = noise(x * effectiveNoise, y * effectiveNoise);
      float nOffset = map(n, 0, 1, 0.5, 1.5);

      float cr = lerp(r, r * nOffset, smoothColorIntensity);
      float cg = lerp(g, g * (1.1 - nOffset + 0.5), smoothColorIntensity);
      float cb = lerp(bCol, bCol * sin(n * PI), smoothColorIntensity);

      pg.fill(constrain(cr, 0, 255), constrain(cg, 0, 255), constrain(cb, 0, 255));
      pg.rect(x, y, 3 * radius, stepSizeY);
    }
  }

  pg.fill(255);
  for (PVector pt : drawnPoints) {
    pg.rect(pt.x, pt.y, stepSizeX, stepSizeY);
  }

  pg.endDraw();

  String path = System.getProperty("user.home") + "/Desktop/<>PLACE-" + nf(frameCount, 4) + ".png";
  pg.save(path);
  println("Saved to: " + path);
}

void styleSlider(Slider s, PFont f) {
  s.setColorForeground(color(255));
  s.setColorBackground(color(255, 79, 20));
  s.setColorActive(color(255));
  s.setColorValue(color(0));
  s.getCaptionLabel().setVisible(false);
  s.getValueLabel().setVisible(false);
  s.setSliderMode(Slider.FLEXIBLE);
}

void styleButton(Button b, PFont f, boolean isExport) {
  if (isExport) {
    b.setColorForeground(color(255));
    b.setColorBackground(color(255, 79, 20)); // orange
  } else {
    b.setColorForeground(color(255));
    b.setColorBackground(color(30));
  }
  b.getCaptionLabel().setFont(f).setSize(16);
}
