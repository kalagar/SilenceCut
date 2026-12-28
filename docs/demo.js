// The same idea as the app (mac/Sources/SilenceCore): find quiet stretches, close them.
const STEP = 0.045; // seconds per bar
const LONGER_THAN = 0.5;
const MARGIN = 0.1;
// Loudness of each bar, in dB below full volume.
const QUIET = [51,52,50,52,50,52,49,52,52,51,50,24,7,3,3,3,5,8,11,12,33,33,60,60,60,53,7,2,3,6,10,15,4,3,19,21,2,2,2,8,8,5,3,5,9,21,49,53,51,52,52,52,51,52,50,51,52,51,50,48,51,52,52,3,3,4,6,4,3,3,7,22,18,3,2,2,4,4,5,18,4,3,3,3,5,5,10,3,3,22,17,13,1,1,1,18,19,4,4,6,9,22,50,51,51,51,52,53,51,52,51,48,51,51,50,49,50,50,52,52,51,50,51,51,51,50,51,52,52,50,50,49,51,52,51,50,51,52,51,20,2,2,3,6,9,3,2,2,10,10,6,4,5,2,1,2,22,12,2,1,1,4,2,3,15,11,5,8,3,3,4,4,2,4,7,50,51,50,51,51,52,51,51,51,51,50,50,51,50,51,51,51,52,51,51,52,50,51,51,50,49,7,4,1,2,3,3,10,3,2,2,15,22,6,2,2,4,4,5,11,23,1,2,2,2,7,12,8,2,2,3,17,15,4,4,9,10,14,16,20,51,49,53,50,52,51,51,51,51,50,50,49,51,51,50,51,50,50,52,49,50,51,48,52,52,51,51,51,51,52,51,51,50,52,51,50,51,49,52,49,50,48,52,22,2,4,5,10,10,16,8,1,1,3,3,19,3,6,19,6,2,2,4,4,6,7,10,23,52,51,49,51,51,51,52,51,51,51,50,51,51,49,53,52,50,49,53,51,51,52,51,51,51,50,52,50,8,4,4,3,3,8,10,9,3,4,3,3,16,32,14,2,2,13,3,0,0,2,5,33,45,60,60,60,32,3,3,5,15,1,1,7,4,3,3,3,4,5,1,2,6,2,4,7,22,51,52,52,51,50,50,52,50,51,51,51,51,52,50,52,51,52,52,51,14,2,4,14,9,11,17,2,3,3,7,11,6,4,3,3,8,3,4,5,2,4,18,3,3,4,4,4,6,9,14,15,18,51,50,48,51,52,51,50,52,52,51,49,51];
const LENGTH = QUIET.length * STEP;
const WORDS = [
  ["First, rinse the filter.", 0.5, 2.05],
  ["Then add thirty grams of coffee.", 2.85, 4.57],
  ["Pour just enough water to wet it.", 6.27, 7.87],
  ["Now wait forty-five seconds.", 9.07, 10.77],
  ["That’s called the bloom.", 12.77, 13.84],
  ["You’ll see it puff up, and bubble a little.", 15.14, 17.31],
  ["That’s gas leaving the beans.", 18.21, 19.65],
];

const demo = document.querySelector(".demo");
const canvas = demo.querySelector("canvas");
const layer = demo.querySelector(".layer");
const slider = demo.querySelector("input");
const buttons = [...demo.querySelectorAll(".switch button")];
const calm = matchMedia("(prefers-reduced-motion: reduce)");

let level = -30;
let kept = []; // moments inside pauses the visitor wants to keep
let pauses = [];
let closed = 0; // 0 shows every gap, 1 has closed them all
let goal = 0;
let frame = 0;

const words = WORDS.map(([text]) => {
  const word = document.createElement("span");
  word.className = "word";
  word.textContent = text;
  layer.append(word);
  return word;
});

function findPauses() {
  const found = [];
  let start = -1;
  for (let i = 0; i <= QUIET.length; i++) {
    if (i < QUIET.length && -QUIET[i] < level) {
      if (start < 0) start = i;
    } else if (start >= 0) {
      const [from, to] = [start * STEP, i * STEP];
      if (to - from >= LONGER_THAN) {
        const cutFrom = from > 0 ? from + MARGIN : from;
        const cutTo = i < QUIET.length ? to - MARGIN : to;
        found.push({ from: cutFrom, to: cutTo, kept: kept.some((t) => t > from && t < to) });
      }
      start = -1;
    }
  }
  return found;
}

const cuts = () => pauses.filter((p) => !p.kept);

function position(time) {
  let gone = 0;
  for (const cut of cuts()) if (time > cut.from) gone += Math.min(time, cut.to) - cut.from;
  return time - gone * closed;
}

function draw() {
  const { clientWidth: width, clientHeight: height } = canvas;
  const edge = parseFloat(getComputedStyle(demo.querySelector(".bar")).paddingLeft);
  const scale = Math.max(62, (width - 2 * edge) / LENGTH); // points per second
  const x = (time) => edge + position(time) * scale;

  const ratio = devicePixelRatio || 1;
  canvas.width = width * ratio;
  canvas.height = height * ratio;
  const pen = canvas.getContext("2d");
  pen.scale(ratio, ratio);
  pen.fillStyle = "#0b0c10";
  const removed = cuts();
  QUIET.forEach((quiet, i) => {
    const time = (i + 0.5) * STEP;
    const cut = removed.some((c) => time > c.from && time < c.to);
    pen.globalAlpha = cut ? 0.45 * (1 - closed) : 1;
    if (!pen.globalAlpha) return;
    const tall = Math.max(4, ((60 - quiet) / 60) ** 2 * (height - 8));
    pen.beginPath();
    pen.roundRect(x(time) - 1.1, height - tall, 2.2, tall, 1.1);
    pen.fill();
  });
  pen.globalAlpha = 1;
  // The silence line
  const y = height - ((level + 60) / 60) ** 2 * (height - 8);
  pen.setLineDash([6, 5]);
  pen.lineWidth = 1.5;
  pen.strokeStyle = "#0b0c10";
  pen.beginPath();
  pen.moveTo(0, y);
  pen.lineTo(width, y);
  pen.stroke();

  words.forEach((word, i) => {
    const [, from, to] = WORDS[i];
    word.style.width = `${(to - from) * scale + 4}px`;
    word.style.transform = `translateX(${x(from)}px)`;
  });
  for (const pause of pauses) {
    const size = x(pause.to) - x(pause.from);
    pause.button.style.width = `${Math.max(0, size)}px`;
    pause.button.style.transform = `translateX(${x(pause.from)}px)`;
    pause.button.hidden = size < 1;
  }
}

const clock = (seconds) => `0:${String(Math.round(seconds)).padStart(2, "0")}`;

function update() {
  const focused = pauses.findIndex((p) => p.button === document.activeElement);
  layer.querySelectorAll(".pause").forEach((button) => button.remove());
  pauses = findPauses();
  for (const pause of pauses) {
    const button = document.createElement("button");
    button.type = "button";
    button.className = "pause";
    button.setAttribute("aria-pressed", pause.kept);
    button.setAttribute("aria-label", `Keep the ${(pause.to - pause.from).toFixed(1)} second pause at ${clock(pause.from)}`);
    button.onclick = () => {
      stopIntro();
      const inside = (t) => t > pause.from && t < pause.to;
      kept = pause.kept ? kept.filter((t) => !inside(t)) : [...kept, (pause.from + pause.to) / 2];
      update();
    };
    pause.button = button;
    layer.append(button);
  }
  if (focused >= 0) pauses[focused]?.button.focus();
  const removed = cuts().reduce((sum, c) => sum + c.to - c.from, 0);
  demo.querySelector(".time strong").textContent = clock(LENGTH - removed);
  demo.querySelector(".time span").textContent = `from ${clock(LENGTH)}`;
  demo.querySelector("output").textContent = `${level} dB`;
  draw();
}

function show(cut) {
  goal = cut;
  buttons.forEach((b) => b.setAttribute("aria-pressed", Number(b.dataset.cut) === cut));
  cancelAnimationFrame(frame);
  if (calm.matches) {
    closed = cut;
    return draw();
  }
  const from = closed;
  const begin = performance.now();
  const tick = (now) => {
    const t = Math.min(1, Math.max(0, (now - begin) / 900));
    closed = from + (goal - from) * (1 - (1 - t) ** 4);
    draw();
    if (t < 1) frame = requestAnimationFrame(tick);
  };
  frame = requestAnimationFrame(tick);
}

// Shows the trick once by itself, unless the visitor gets there first.
const intro = calm.matches ? 0 : setTimeout(() => show(1), 1600);
const stopIntro = () => clearTimeout(intro);

buttons.forEach((b) => (b.onclick = () => { stopIntro(); show(Number(b.dataset.cut)); }));
slider.oninput = () => { stopIntro(); level = Number(slider.value); update(); };
addEventListener("resize", draw);
document.fonts.ready.then(draw);
update();

const copy = document.querySelector(".copy");
copy.onclick = async () => {
  try {
    await navigator.clipboard.writeText(document.querySelector("pre").textContent);
    copy.textContent = "Copied";
  } catch {
    copy.textContent = "Select and copy";
  }
  setTimeout(() => (copy.textContent = "Copy"), 2000);
};
