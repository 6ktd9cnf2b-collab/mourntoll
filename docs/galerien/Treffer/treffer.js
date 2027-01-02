const video = document.querySelector("video");
const stage = document.querySelector("#stage");
const play = document.querySelector("#play");
const slider = document.querySelector("input");
const speed = document.querySelector("select");
const time = document.querySelector("#time");
const views = document.querySelectorAll(".views button");
const fps = 60;
const descriptions = {
    all: document.querySelector("#description").textContent,
    hero: "Der Pilger weicht mit der Schulter zurück. Er setzt den hinteren Fuß nach, fängt sich und antwortet mit der Startklinge.",
    skeleton: "Die Knochenwache biegt sich weit zurück. Der Schädel folgt dem Brustkorb, helle Splitter prallen vom Boden ab. Kein Blut.",
    hound: "Der Hetzer reißt den Fang auf, federt mit den Vorderläufen ab und schnellt zum Biss vor.",
    troll: "Der Steintroll weicht nur wenig zurück. Die schwere Keule zieht ihn nach vorn, bevor er sie zum Gegenschlag hebt."
};

function updateFrame() {
    const frame = Math.min(Number(slider.max), Math.floor(video.currentTime * fps));
    slider.value = frame;
    time.textContent = (frame / fps).toFixed(2).replace(".", ",") + " s";
}

function seek(frame) {
    video.pause();
    // Chromium springt sonst beim erneuten Anwählen des letzten Bilds auf Bild 0.
    video.loop = false;
    const target = Math.max(0, Math.min(Number(slider.max), frame));
    // In die Bildmitte springen, damit Rundung an der Grenze kein Nachbarbild zeigt.
    video.currentTime = (target + 0.5) / fps;
    updateFrame();
}

function start() {
    video.play().catch(() => { play.textContent = "Abspielen"; });
}

let animation;
function trackPlayback() {
    updateFrame();
    animation = requestAnimationFrame(trackPlayback);
}

video.addEventListener("play", () => {
    video.loop = true;
    play.textContent = "Pause";
    trackPlayback();
});
video.addEventListener("pause", () => {
    video.loop = false;
    cancelAnimationFrame(animation);
    play.textContent = "Abspielen";
    updateFrame();
});
video.addEventListener("seeked", updateFrame);
video.addEventListener("error", () => { document.querySelector("[role=alert]").hidden = false; });
play.onclick = () => video.paused ? start() : video.pause();
slider.oninput = () => seek(Number(slider.value));
document.querySelector("#back").onclick = () => seek(Number(slider.value) - 1);
document.querySelector("#next").onclick = () => seek(Number(slider.value) + 1);
speed.onchange = () => { video.playbackRate = Number(speed.value); };

for (const button of views) {
    button.onclick = () => {
        for (const other of views) other.setAttribute("aria-pressed", other === button);
        stage.dataset.view = button.dataset.view;
        document.querySelector("#description").textContent = descriptions[button.dataset.view];
    };
}

for (const button of document.querySelectorAll(".beats button")) {
    button.onclick = () => {
        // Beim Abspielen den Anflug zeigen, in Pause direkt zum Kontakt springen.
        if (video.paused) seek(Number(button.dataset.frame));
        else video.currentTime = (Number(button.dataset.frame) - 12) / fps;
    };
}

video.controls = false;
document.querySelector("#player").hidden = false;
video.defaultPlaybackRate = video.playbackRate = Number(speed.value);
if (matchMedia("(prefers-reduced-motion: reduce)").matches) seek(122);
else start();
