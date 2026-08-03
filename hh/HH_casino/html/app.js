var resourceName = typeof GetParentResourceName === "function" ? GetParentResourceName() : "HH_casino";

var state = {
    visible: false,
    loading: false,
    selectedHorseId: null,
    config: null,
    race: null,
    animationFrame: null,
    animationStartedAt: 0
};

var app = document.getElementById("track-app");
var horseList = document.getElementById("horseList");
var selectedHorseLabel = document.getElementById("selectedHorseLabel");
var chipCount = document.getElementById("chipCount");
var betLimits = document.getElementById("betLimits");
var betInput = document.getElementById("betInput");
var statusLine = document.getElementById("statusLine");
var startRaceBtn = document.getElementById("startRaceBtn");
var refreshBtn = document.getElementById("refreshBtn");
var closeBtn = document.getElementById("closeBtn");
var raceStateLabel = document.getElementById("raceStateLabel");
var raceSummary = document.getElementById("raceSummary");
var trackBoard = document.getElementById("trackBoard");
var resultCard = document.getElementById("resultCard");
var resultMessage = document.getElementById("resultMessage");
var resultMeta = document.getElementById("resultMeta");

function debugLog() {
    var args = Array.prototype.slice.call(arguments);
    args.unshift("[HH_casino NUI]");
    console.log.apply(console, args);
}

function hardHide() {
    document.documentElement.style.background = "transparent";
    document.body.style.background = "transparent";
    document.body.style.display = "none";
    document.body.style.pointerEvents = "none";
    document.body.classList.remove("visible");
    app.classList.remove("visible");
    state.visible = false;
}

function showUi() {
    document.documentElement.style.background = "transparent";
    document.body.style.background = "transparent";
    document.body.style.display = "block";
    document.body.style.pointerEvents = "auto";
    document.body.classList.add("visible");
    app.classList.add("visible");
    state.visible = true;
}

function setLoading(loading) {
    state.loading = loading;
    startRaceBtn.disabled = loading || !state.selectedHorseId;
    refreshBtn.disabled = loading;
}

function setStatus(text, tone) {
    statusLine.textContent = text;
    statusLine.classList.remove("ok");
    statusLine.classList.remove("err");
    if (tone == "ok") {
        statusLine.classList.add("ok");
    } else if (tone == "err") {
        statusLine.classList.add("err");
    }
}

function formatNumber(value) {
    return new Intl.NumberFormat("en-US").format(Number(value) || 0);
}

function sendNui(endpoint, payload) {
    return fetch("https://" + resourceName + "/" + endpoint, {
        method: "POST",
        headers: {
            "Content-Type": "application/json"
        },
        body: JSON.stringify(payload || {})
    }).then(function (response) {
        return response.json();
    }).catch(function () {
        return { ok: false, message: "NUI request failed." };
    });
}

function selectHorse(id) {
    state.selectedHorseId = id;
    var horses = state.config && state.config.horses ? state.config.horses : [];
    var selected = null;
    for (var i = 0; i < horses.length; i++) {
        if (horses[i].id == id) {
            selected = horses[i];
            break;
        }
    }

    selectedHorseLabel.textContent = selected ? selected.name + " selected" : "None selected";
    setLoading(state.loading);
    renderHorseList();
}

function renderHorseList() {
    var horses = state.config && state.config.horses ? state.config.horses : [];
    horseList.innerHTML = "";

    for (var i = 0; i < horses.length; i++) {
        (function (horse) {
            var row = document.createElement("button");
            row.type = "button";
            row.className = "horse-item";
            if (horse.id == state.selectedHorseId) {
                row.classList.add("selected");
            }

            var top = document.createElement("div");
            top.className = "horse-top";

            var left = document.createElement("div");
            var badge = document.createElement("span");
            badge.className = "horse-badge";
            badge.style.background = horse.accent || "#f7ca67";
            badge.textContent = horse.number;
            left.appendChild(badge);
            left.appendChild(document.createTextNode(horse.name));

            var right = document.createElement("strong");
            right.textContent = horse.odds + ":1";

            top.appendChild(left);
            top.appendChild(right);
            row.appendChild(top);

            row.addEventListener("click", function () {
                selectHorse(horse.id);
                setStatus("Ticket staged on " + horse.name + ".", "ok");
            });

            horseList.appendChild(row);
        })(horses[i]);
    }
}

function buildTrack(horses) {
    trackBoard.innerHTML = "";
    for (var i = 0; i < horses.length; i++) {
        var horse = horses[i];
        var lane = document.createElement("div");
        lane.className = "lane";
        lane.setAttribute("data-horse-id", horse.id);

        var info = document.createElement("div");
        info.innerHTML = "<strong>#" + horse.number + " " + horse.name + "</strong><br><small>" + horse.odds + ":1</small>";

        var laneTrack = document.createElement("div");
        laneTrack.className = "runner-track";
        var runner = document.createElement("div");
        runner.className = "runner";
        runner.style.background = horse.accent || "#f7ca67";
        runner.textContent = horse.number;
        laneTrack.appendChild(runner);

        var position = document.createElement("div");
        position.className = "lane-pos";
        position.textContent = "-";

        lane.appendChild(info);
        lane.appendChild(laneTrack);
        lane.appendChild(position);
        trackBoard.appendChild(lane);
    }
}

function stopAnimation() {
    if (state.animationFrame) {
        cancelAnimationFrame(state.animationFrame);
        state.animationFrame = null;
    }
}

function finishRaceCard(race) {
    resultCard.classList.remove("hidden");
    resultMessage.textContent = race.message || "Race complete.";
    resultMeta.textContent = "Winner: " + (race.winnerName || "Unknown") + " | Balance: " + formatNumber(race.chips || 0);
    chipCount.textContent = formatNumber(race.chips || 0);
    raceStateLabel.textContent = "Results";
    setStatus(race.message || "Race complete.", race.payout && race.payout > 0 ? "ok" : "err");
    setLoading(false);
}

function animateRace(race) {
    stopAnimation();
    state.race = race;
    state.animationStartedAt = performance.now();
    raceStateLabel.textContent = "Race running";
    raceSummary.textContent = "Ticket locked on " + (race.selectedHorseName || "your horse") + ".";
    resultCard.classList.add("hidden");

    var laneNodes = {};
    var lanes = trackBoard.querySelectorAll(".lane");
    for (var i = 0; i < lanes.length; i++) {
        var lane = lanes[i];
        laneNodes[lane.getAttribute("data-horse-id")] = {
            lane: lane,
            runner: lane.querySelector(".runner"),
            runnerTrack: lane.querySelector(".runner-track"),
            position: lane.querySelector(".lane-pos")
        };
    }

    function frame(now) {
        var elapsed = now - state.animationStartedAt;
        var finished = 0;

        for (var j = 0; j < race.horses.length; j++) {
            var horse = race.horses[j];
            var node = laneNodes[horse.id];
            if (!node) {
                continue;
            }

            var maxX = Math.max(0, node.runnerTrack.clientWidth - node.runner.clientWidth - 6);
            var progress = Math.min(1, elapsed / horse.finishTimeMs);
            var eased = 1 - Math.pow(1 - progress, 2.1);
            var x = Math.max(0, Math.min(maxX, eased * maxX));
            node.runner.style.transform = "translateX(" + x + "px)";

            if (progress >= 1) {
                finished = finished + 1;
                node.position.textContent = "#" + horse.placement;
            }
        }

        if (finished >= race.horses.length) {
            finishRaceCard(race);
            return;
        }

        state.animationFrame = requestAnimationFrame(frame);
    }

    state.animationFrame = requestAnimationFrame(frame);
}

function openHorseRacing(payload) {
    state.config = payload || {};
    var horses = payload && payload.horses ? payload.horses : [];
    state.selectedHorseId = horses.length > 0 ? horses[0].id : null;
    showUi();

    var minBet = Number(payload.minBet || 0);
    var maxBet = Number(payload.maxBet || 0);

    chipCount.textContent = formatNumber(payload.chips || 0);
    betLimits.textContent = formatNumber(minBet) + " - " + formatNumber(maxBet);
    betInput.min = minBet > 0 ? String(minBet) : "1";
    betInput.max = maxBet > 0 ? String(maxBet) : "";
    betInput.value = minBet > 0 ? String(minBet) : "";
    raceStateLabel.textContent = "Waiting";
    raceSummary.textContent = "Place your bet to begin the race.";
    resultCard.classList.add("hidden");
    setStatus("Choose a horse to begin.");

    renderHorseList();
    if (state.selectedHorseId) {
        selectHorse(state.selectedHorseId);
    } else {
        selectedHorseLabel.textContent = "None selected";
    }
    buildTrack(horses);
    setLoading(false);
}

startRaceBtn.addEventListener("click", function () {
    if (!state.selectedHorseId || state.loading) {
        return;
    }

    var amount = Math.floor(Number(betInput.value || 0));
    var minBet = Number(state.config && state.config.minBet ? state.config.minBet : 1);
    var maxBet = Number(state.config && state.config.maxBet ? state.config.maxBet : 0);

    if (!amount || amount <= 0) {
        setStatus("Enter a valid bet amount.", "err");
        return;
    }

    if (minBet > 0 && amount < minBet) {
        setStatus("Minimum bet is " + formatNumber(minBet) + " chips.", "err");
        betInput.value = String(minBet);
        return;
    }

    if (maxBet > 0 && amount > maxBet) {
        setStatus("Maximum bet is " + formatNumber(maxBet) + " chips.", "err");
        betInput.value = String(maxBet);
        return;
    }

    setLoading(true);
    setStatus("Submitting race ticket...");

    sendNui("placeHorseBet", {
        horseId: state.selectedHorseId,
        amount: amount
    }).then(function (result) {
        if (!result || !result.ok) {
            setLoading(false);
            setStatus(result && result.message ? result.message : "Unable to start race.", "err");
            return;
        }
        setStatus(result.message || "Race started.", "ok");
    });
});

refreshBtn.addEventListener("click", function () {
    if (state.loading) {
        return;
    }

    sendNui("refreshHorseChips").then(function (result) {
        if (result && result.ok) {
            chipCount.textContent = formatNumber(result.chips || 0);
            setStatus("Chip balance refreshed.", "ok");
        } else {
            setStatus("Unable to refresh chips.", "err");
        }
    });
});

closeBtn.addEventListener("click", function () {
    stopAnimation();
    hardHide();
    sendNui("closeHorseRacing");
});

document.addEventListener("keydown", function (event) {
    if (event.key == "Escape" && state.visible) {
        stopAnimation();
        hardHide();
        sendNui("closeHorseRacing");
    }
});

window.addEventListener("message", function (event) {
    var payload = event && event.data ? event.data : {};
    debugLog("message", payload.action || "unknown");

    if (payload.action == "openHorseRacing") {
        openHorseRacing(payload.data || {});
    } else if (payload.action == "closeHorseRacing") {
        stopAnimation();
        hardHide();
    } else if (payload.action == "raceStarted") {
        if (payload.data && payload.data.horses) {
            buildTrack(payload.data.horses);
            animateRace(payload.data);
        }
    }
});

window.onerror = function (message, source, line, column) {
    console.log("[HH_casino NUI][error]", message, source, line, column);
};

window.onunhandledrejection = function (event) {
    console.log("[HH_casino NUI][promise]", event.reason);
};

hardHide();
