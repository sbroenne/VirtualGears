function animateRide(edit, duration, shiftAt) {
  const hip = {x: 116, y: -165};
  const crank = {x: 165, y: -25};
  const state = {angle: 0};

  function drawLeg(id, foot) {
    const dx = foot.x - hip.x;
    const dy = foot.y - hip.y;
    const distance = Math.hypot(dx, dy);
    const midpoint = distance / 2;
    const bend = Math.sqrt(Math.max(0, 107 * 107 - midpoint * midpoint));
    const kneeX = hip.x + dx / 2 + dy / distance * bend;
    const kneeY = hip.y + dy / 2 - dx / distance * bend;
    document.querySelector(id).setAttribute("d",
      `M${hip.x} ${hip.y} L${kneeX} ${kneeY} L${foot.x} ${foot.y}`);
  }

  function drawPedals() {
    const dx = Math.cos(state.angle) * 42;
    const dy = Math.sin(state.angle) * 42;
    const front = {x: crank.x + dx, y: crank.y + dy};
    const back = {x: crank.x - dx, y: crank.y - dy};
    drawLeg("#front-leg", front);
    drawLeg("#back-leg", back);
    document.querySelector("#crank-arms").setAttribute("d",
      `M${back.x} ${back.y} L${front.x} ${front.y}`);
    for (const [id, foot] of [["#front-foot", front], ["#back-foot", back]]) {
      document.querySelector(id).setAttribute("d", `M${foot.x - 8} ${foot.y} h22`);
    }
  }

  drawPedals();
  edit.to(state, {angle: Math.PI * 8, duration, ease: "none", onUpdate: drawPedals}, 0);
  edit.to("#rear-spokes, #front-spokes",
    {rotation: 720, transformOrigin: "50% 50%", duration, ease: "none"}, 0);
  edit.to("#speed", {x: -280, duration, ease: "none"}, 0);
  edit.set("#gear12", {opacity: 0}, shiftAt);
  edit.set("#gear11", {opacity: 1}, shiftAt);
}
