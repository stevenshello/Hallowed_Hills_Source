(function () {
  "use strict";

  var state = {
    audio: null,
    cleanup: null,
    currentSrc: "",
    autoplayUntil: 0,
    retryTimer: null,
    retryCount: 0
  };

  function log(message) {
    // eslint-disable-next-line no-console
    console.log("[HH Audio Watchdog]", message);
  }

  function normalizeSrc(src) {
    return (src || "").trim();
  }

  function now() {
    return Date.now();
  }

  function clearRetryTimer() {
    if (state.retryTimer) {
      clearTimeout(state.retryTimer);
      state.retryTimer = null;
    }
  }

  function shouldAutoplay(audio) {
    if (!audio) return false;
    if (audio.ended) return false;
    if (audio.currentTime > 1) return false;
    return now() <= state.autoplayUntil;
  }

  function scheduleRetry(delayMs) {
    clearRetryTimer();
    state.retryTimer = setTimeout(function () {
      state.retryTimer = null;
      attemptPlay("retry");
    }, delayMs);
  }

  function attemptPlay(reason) {
    var audio = state.audio;
    if (!audio || !shouldAutoplay(audio)) return;
    if (audio.readyState < 2) {
      scheduleRetry(400);
      return;
    }
    if (!audio.paused) return;

    var playPromise;
    try {
      playPromise = audio.play();
      log("play attempt: " + reason);
    } catch (err) {
      log("play threw: " + (err && err.message ? err.message : err));
      scheduleRetry(1000);
      return;
    }

    if (playPromise && typeof playPromise.catch === "function") {
      playPromise
        .then(function () {
          state.retryCount = 0;
          clearRetryTimer();
          log("play recovered");
        })
        .catch(function (err) {
          state.retryCount = state.retryCount + 1;
          log("play retry failed: " + (err && err.message ? err.message : err));
          if (shouldAutoplay(audio)) {
            scheduleRetry(Math.min(3000, 400 + state.retryCount * 500));
          }
        });
    }
  }

  function armAutoplayWindow(audio, reason) {
    if (!audio) return;
    state.currentSrc = normalizeSrc(audio.currentSrc || audio.src);
    state.autoplayUntil = now() + 15000;
    state.retryCount = 0;
    log("autoplay armed: " + reason + " src=" + state.currentSrc);
    attemptPlay("armed");
  }

  function handleSrcCheck() {
    var audio = state.audio;
    if (!audio) return;
    var nextSrc = normalizeSrc(audio.currentSrc || audio.src);
    if (!nextSrc || nextSrc === state.currentSrc) return;
    armAutoplayWindow(audio, "src_change");
  }

  function bindAudio(audio) {
    if (!audio || state.audio === audio) return;

    if (state.cleanup) state.cleanup();
    clearRetryTimer();
    state.audio = audio;
    state.currentSrc = normalizeSrc(audio.currentSrc || audio.src);

    var events = [
      "loadstart",
      "loadedmetadata",
      "loadeddata",
      "canplay",
      "canplaythrough",
      "play",
      "playing",
      "pause",
      "stalled",
      "suspend",
      "waiting",
      "seeked",
      "ended"
    ];

    var handler = function (event) {
      handleSrcCheck();

      if (event.type === "loadstart") {
        armAutoplayWindow(audio, "loadstart");
        return;
      }

      if (event.type === "playing") {
        clearRetryTimer();
        state.retryCount = 0;
        return;
      }

      if (event.type === "pause" || event.type === "waiting" || event.type === "stalled" || event.type === "canplay" || event.type === "loadeddata") {
        attemptPlay(event.type);
      }
    };

    events.forEach(function (eventName) {
      audio.addEventListener(eventName, handler);
    });

    state.cleanup = function () {
      events.forEach(function (eventName) {
        audio.removeEventListener(eventName, handler);
      });
      clearRetryTimer();
    };

    armAutoplayWindow(audio, "bind");
    log("bound audio element");
  }

  function refreshAudioBinding() {
    bindAudio(document.querySelector("audio"));
  }

  function start() {
    refreshAudioBinding();

    var observer = new MutationObserver(function () {
      refreshAudioBinding();
      handleSrcCheck();
    });

    observer.observe(document.documentElement, {
      childList: true,
      subtree: true,
      attributes: true,
      attributeFilter: ["src"]
    });

    window.addEventListener("focus", function () {
      attemptPlay("window_focus");
    });

    document.addEventListener("visibilitychange", function () {
      if (document.visibilityState === "visible") {
        attemptPlay("visibility");
      }
    });

    document.addEventListener("click", function () {
      attemptPlay("click");
    }, true);

    document.addEventListener("keydown", function () {
      attemptPlay("keydown");
    }, true);

    log("watchdog enabled");
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", start);
  } else {
    start();
  }
})();
