"use strict";

const dialog = document.querySelector("dialog");
const clip = dialog.querySelector("video");
const byId = id => document.getElementById(id);
const filters = document.querySelectorAll("#filter button");
const roads = ["Vorkrypta", "Salzstollen", "Glutgießerei"];
const units = new Intl.NumberFormat("de", { minimumFractionDigits: 2, maximumFractionDigits: 2 });

function locationName(index) {
  if (index < 13) return index === 0 ? "Pilger" : "Grundausstattung";
  if (index < 16) return roads[index - 13];
  return "Schacht · Ebene " + (2 * (index - 16) + 1);
}

function picture(element, index) {
  const plate = "tafel-" + (Math.floor(index / 6) + 1) + ".jpg";
  element.style.backgroundImage = "url(" + plate + ")";
  element.style.backgroundPosition = (index % 6) * 20 + "% center";
  return plate;
}

const entries = weapons.map((item, index) => {
  const link = document.createElement("a");
  link.href = "#" + item.id;
  link.dataset.group = index < 13 ? "base" : index < 16 ? "road" : "shaft";
  link.setAttribute("aria-haspopup", "dialog");
  const image = document.createElement("span");
  image.className = "niche";
  image.setAttribute("aria-hidden", "true");
  picture(image, index);
  const caption = document.createElement("small");
  caption.textContent = locationName(index);
  link.append(image, item.title, caption);
  byId("weapons").append(link);
  return link;
});

function filter(button) {
  const group = button.dataset.filter;
  for (const other of filters) other.setAttribute("aria-pressed", String(other === button));
  for (const link of entries) link.hidden = group !== "all" && link.dataset.group !== group;
}

function showSelection() {
  const index = weapons.findIndex(item => "#" + item.id === location.hash);
  if (index < 0) {
    dialog.close();
    return;
  }
  if (entries[index].hidden) filter(filters[0]);
  const item = weapons[index];
  const visible = entries.filter(link => !link.hidden);
  const offset = visible.indexOf(entries[index]);
  byId("counter").textContent = (offset + 1) + " / " + visible.length;
  byId("portrait").href = picture(byId("portrait"), index);
  byId("name").textContent = item.title;
  byId("place").textContent = locationName(index) + " · " + (item.hands === 2 ? "Zweihändig" : "Einhändig");
  byId("story").textContent = (item.origin ? item.origin + " · " : "") + item.text;
  byId("power").textContent = item.damage;
  byId("range").textContent = units.format(item.reach) + " m";
  byId("time").textContent = units.format(item.time) + " s";
  if (!dialog.open) dialog.showModal();
  dialog.scrollTop = 0;
  clip.src = "bewegung/" + item.id + ".mp4";
  clip.setAttribute("aria-label", "Schlagfolge mit " + item.title);
  if (!matchMedia("(prefers-reduced-motion: reduce)").matches) {
    clip.play().catch(() => { /* Die Wiedergabe bleibt über die Videosteuerung erreichbar. */ });
  }
  function move(step) {
    const next = visible[(offset + step + visible.length) % visible.length];
    history.replaceState(null, "", next.hash);
    showSelection();
  }
  byId("prev").onclick = () => move(-1);
  byId("next").onclick = () => move(1);
}

for (const button of filters) button.onclick = () => filter(button);
byId("close").onclick = () => dialog.close();
dialog.onclose = () => {
  clip.pause();
  if (entries.some(link => link.hash === location.hash)) {
    history.replaceState(null, "", location.pathname + location.search);
  }
};
window.addEventListener("hashchange", showSelection);
showSelection();
