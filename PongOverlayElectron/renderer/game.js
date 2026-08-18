const { ipcRenderer } = require('electron');

const canvas = document.getElementById('game');
const ctx = canvas.getContext('2d');

function resizeCanvas() {
  canvas.width = window.innerWidth;
  canvas.height = window.innerHeight;
}
resizeCanvas();
window.addEventListener('resize', resizeCanvas);

const PADDLE_WIDTH = 16;
const PADDLE_HEIGHT = 120;
const PADDLE_MARGIN = 24;
const PADDLE_SPEED = 8;
const BALL_RADIUS = 10;
const BASE_BALL_SPEED = 6;
const WIN_SCORE = 5;
const DASH_DURATION_MS = 200;
const DASH_COOLDOWN_MS = 3000;
const DASH_DISTANCE = 40;
const DASH_SPEED_MULTIPLIER = 1.5;

const GameStates = {
  PLAYING: 'playing',
  PAUSED: 'paused',
  ROUND_OVER: 'roundOver',
};

let state = GameStates.PAUSED;
let running = false;
let lastTime = 0;

const keys = new Set();

function makePlayer(side) {
  return {
    side,
    y: 0,
    score: 0,
    dashCooldownUntil: 0,
    dashUntil: 0,
  };
}

const left = makePlayer('left');
const right = makePlayer('right');

const ball = {
  x: 0,
  y: 0,
  dx: 0,
  dy: 0,
  moving: false,
};

let winner = null;
let lastScorer = null; // 다음 서브를 넣어야 하는 플레이어

function resetPositions() {
  left.y = canvas.height / 2 - PADDLE_HEIGHT / 2;
  right.y = canvas.height / 2 - PADDLE_HEIGHT / 2;
  ball.x = canvas.width / 2;
  ball.y = canvas.height / 2;
  ball.dx = 0;
  ball.dy = 0;
  ball.moving = false;
}

function resetMatch() {
  left.score = 0;
  right.score = 0;
  left.dashCooldownUntil = 0;
  right.dashCooldownUntil = 0;
  winner = null;
  lastScorer = null;
  resetPositions();
  state = GameStates.PLAYING;
}

resetMatch();

function paddleRect(player) {
  const x = player.side === 'left'
    ? PADDLE_MARGIN
    : canvas.width - PADDLE_MARGIN - PADDLE_WIDTH;
  return { x, y: player.y, w: PADDLE_WIDTH, h: PADDLE_HEIGHT };
}

function serveBall(server) {
  // 득점한 쪽이 서브 -> 공은 상대편 쪽으로 날아감
  const dir = server === 'left' ? 1 : -1;
  const angle = (Math.random() * 0.6 - 0.3); // 약간의 랜덤 수직 각도
  ball.dx = dir * BASE_BALL_SPEED;
  ball.dy = BASE_BALL_SPEED * angle;
  ball.moving = true;
}

function isServeKeyForSide(code, side) {
  if (side === 'left') {
    return code === 'KeyW' || code === 'KeyS' || code === 'ShiftLeft';
  }
  return code === 'ArrowUp' || code === 'ArrowDown' || code === 'ShiftRight';
}

function tryDash(player, now) {
  if (now < player.dashCooldownUntil) return;
  player.dashUntil = now + DASH_DURATION_MS;
  player.dashCooldownUntil = now + DASH_COOLDOWN_MS;
}

function handleKeydown(e) {
  keys.add(e.code);

  if (state === GameStates.ROUND_OVER) {
    if (e.code === 'KeyR') {
      resetMatch();
    }
    return;
  }

  if (state !== GameStates.PLAYING) return;

  if (!ball.moving && lastScorer) {
    if (isServeKeyForSide(e.code, lastScorer)) {
      serveBall(lastScorer);
      lastScorer = null;
    }
    return;
  }

  const now = performance.now();
  if (e.code === 'ShiftLeft') tryDash(left, now);
  if (e.code === 'ShiftRight') tryDash(right, now);
}

function handleKeyup(e) {
  keys.delete(e.code);
}

window.addEventListener('keydown', handleKeydown);
window.addEventListener('keyup', handleKeyup);

function movePaddles() {
  if (keys.has('KeyW')) left.y -= PADDLE_SPEED;
  if (keys.has('KeyS')) left.y += PADDLE_SPEED;
  if (keys.has('ArrowUp')) right.y -= PADDLE_SPEED;
  if (keys.has('ArrowDown')) right.y += PADDLE_SPEED;

  left.y = Math.max(0, Math.min(canvas.height - PADDLE_HEIGHT, left.y));
  right.y = Math.max(0, Math.min(canvas.height - PADDLE_HEIGHT, right.y));
}

function reflectOffPaddle(player) {
  const rect = paddleRect(player);
  const relativeIntersect = (ball.y - (rect.y + rect.h / 2)) / (rect.h / 2);
  const bounceAngle = relativeIntersect * (Math.PI / 3); // 최대 60도
  const speed = Math.hypot(ball.dx, ball.dy);
  const dir = player.side === 'left' ? 1 : -1;

  let newSpeed = speed;
  const now = performance.now();
  if (now < player.dashUntil) {
    newSpeed *= DASH_SPEED_MULTIPLIER;
  }

  ball.dx = dir * newSpeed * Math.cos(bounceAngle);
  ball.dy = newSpeed * Math.sin(bounceAngle);
}

function aabbHit(rect, cx, cy, r) {
  const closestX = Math.max(rect.x, Math.min(cx, rect.x + rect.w));
  const closestY = Math.max(rect.y, Math.min(cy, rect.y + rect.h));
  const dx = cx - closestX;
  const dy = cy - closestY;
  return dx * dx + dy * dy <= r * r;
}

function scorePoint(scoringSide) {
  if (scoringSide === 'left') left.score += 1;
  else right.score += 1;

  ball.moving = false;
  ball.dx = 0;
  ball.dy = 0;
  ball.x = canvas.width / 2;
  ball.y = canvas.height / 2;

  if (left.score >= WIN_SCORE || right.score >= WIN_SCORE) {
    winner = left.score >= WIN_SCORE ? 'left' : 'right';
    state = GameStates.ROUND_OVER;
  } else {
    lastScorer = scoringSide;
  }
}

function updateBall() {
  if (!ball.moving) return;

  ball.x += ball.dx;
  ball.y += ball.dy;

  if (ball.y - BALL_RADIUS <= 0) {
    ball.y = BALL_RADIUS;
    ball.dy *= -1;
  } else if (ball.y + BALL_RADIUS >= canvas.height) {
    ball.y = canvas.height - BALL_RADIUS;
    ball.dy *= -1;
  }

  if (ball.dx < 0 && aabbHit(paddleRect(left), ball.x, ball.y, BALL_RADIUS)) {
    ball.x = paddleRect(left).x + paddleRect(left).w + BALL_RADIUS;
    reflectOffPaddle(left);
  } else if (ball.dx > 0 && aabbHit(paddleRect(right), ball.x, ball.y, BALL_RADIUS)) {
    ball.x = paddleRect(right).x - BALL_RADIUS;
    reflectOffPaddle(right);
  }

  if (ball.x < -BALL_RADIUS * 2) {
    scorePoint('right');
  } else if (ball.x > canvas.width + BALL_RADIUS * 2) {
    scorePoint('left');
  }
}

function update() {
  if (state !== GameStates.PLAYING) return;
  movePaddles();
  updateBall();
}

function drawCenterLine() {
  ctx.save();
  ctx.strokeStyle = 'rgba(255,255,255,0.7)';
  ctx.setLineDash([10, 14]);
  ctx.lineWidth = 3;
  ctx.beginPath();
  ctx.moveTo(canvas.width / 2, 0);
  ctx.lineTo(canvas.width / 2, canvas.height);
  ctx.stroke();
  ctx.restore();
}

function drawPaddle(player) {
  const rect = paddleRect(player);
  ctx.save();
  ctx.fillStyle = 'rgba(255,255,255,0.9)';
  ctx.strokeStyle = 'black';
  ctx.lineWidth = 2;
  ctx.fillRect(rect.x, rect.y, rect.w, rect.h);
  ctx.strokeRect(rect.x, rect.y, rect.w, rect.h);

  const now = performance.now();
  if (now < player.dashCooldownUntil) {
    const remain = ((player.dashCooldownUntil - now) / DASH_COOLDOWN_MS);
    ctx.fillStyle = 'rgba(255,80,80,0.85)';
    ctx.fillRect(rect.x, rect.y + rect.h + 6, rect.w * remain, 4);
  }
  ctx.restore();
}

function drawBall() {
  ctx.save();
  ctx.fillStyle = 'rgba(255,255,255,0.95)';
  ctx.strokeStyle = 'black';
  ctx.lineWidth = 2;
  ctx.beginPath();
  ctx.arc(ball.x, ball.y, BALL_RADIUS, 0, Math.PI * 2);
  ctx.fill();
  ctx.stroke();
  ctx.restore();
}

function drawScore() {
  ctx.save();
  ctx.fillStyle = 'white';
  ctx.strokeStyle = 'black';
  ctx.lineWidth = 3;
  ctx.font = 'bold 64px sans-serif';
  ctx.textAlign = 'center';
  ctx.strokeText(String(left.score), canvas.width / 2 - 80, 90);
  ctx.fillText(String(left.score), canvas.width / 2 - 80, 90);
  ctx.strokeText(String(right.score), canvas.width / 2 + 80, 90);
  ctx.fillText(String(right.score), canvas.width / 2 + 80, 90);
  ctx.restore();
}

function drawMessage(text) {
  ctx.save();
  ctx.fillStyle = 'white';
  ctx.strokeStyle = 'black';
  ctx.lineWidth = 4;
  ctx.font = 'bold 40px sans-serif';
  ctx.textAlign = 'center';
  ctx.strokeText(text, canvas.width / 2, canvas.height / 2 - 60);
  ctx.fillText(text, canvas.width / 2, canvas.height / 2 - 60);
  ctx.restore();
}

function render() {
  ctx.clearRect(0, 0, canvas.width, canvas.height);
  drawCenterLine();
  drawPaddle(left);
  drawPaddle(right);
  drawBall();
  drawScore();

  if (state === GameStates.ROUND_OVER) {
    const label = winner === 'left' ? '왼쪽 플레이어 승리!' : '오른쪽 플레이어 승리!';
    drawMessage(`${label}  (R키로 재시작)`);
  } else if (!ball.moving && lastScorer) {
    const side = lastScorer === 'left' ? '왼쪽' : '오른쪽';
    drawMessage(`${side} 플레이어 서브 대기 (아무 키나 입력)`);
  }
}

function loop(timestamp) {
  if (!running) return;
  update();
  render();
  requestAnimationFrame(loop);
}

function startLoop() {
  if (running) return;
  running = true;
  requestAnimationFrame(loop);
}

function stopLoop() {
  running = false;
}

ipcRenderer.on('play-mode', (_event, isPlaying) => {
  if (isPlaying) {
    if (state === GameStates.PAUSED) {
      state = GameStates.PLAYING;
    }
    keys.clear();
    resizeCanvas();
    startLoop();
  } else {
    if (state === GameStates.PLAYING) {
      state = GameStates.PAUSED;
    }
    stopLoop();
  }
});

// 초기 1회 렌더 (숨김 상태에서도 다음 표시 시 바로 보이도록)
render();
