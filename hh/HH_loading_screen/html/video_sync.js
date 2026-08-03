(function () {
  "use strict";

  var state = {
    audio: null,
    video: null,
    cleanupAudio: null,
    cleanupVideo: null,
    syncQueued: false,
    lastSyncedSrc: "",
    defaultVideoSrc: "",
    audioToVideo: Object.create(null)
  };

  function log(message) {
    // eslint-disable-next-line no-console
    console.log("[HH Video Sync]", message);
  }

  function normalizeSrc(src) {
    return (src || "").trim();
  }

  function resolveUrl(path) {
    if (!path) return "";
    try {
      return new URL(path, document.baseURI).href;
    } catch (err) {
      return "";
    }
  }

  function loadConfig() {
    fetch("./config.json")
      .then(function (response) {
        return response.json();
      })
      .then(function (config) {
        state.defaultVideoSrc = resolveUrl(config.backgroundVideo);
        state.audioToVideo = Object.create(null);

        if (config.music && Array.isArray(config.music)) {
          config.music.forEach(function (track) {
            var audioPath = resolveUrl(track.path);
            var videoPath = resolveUrl(track.videoPath || track.backgroundVideo || "");
            if (audioPath && videoPath) {
              state.audioToVideo[audioPath] = videoPath;
            }
          });
        }

        log("config loaded for video sync");
        queueSync();
      })
      .catch(function (err) {
        log("config load failed: " + (err && err.message ? err.message : err));
      });
  }

  function queueSync() {
    if (state.syncQueued) return;
    state.syncQueued = true;
    requestAnimationFrame(function () {
      state.syncQueued = false;
      syncVideoToAudio();
    });
  }

  function getAudioNode() {
    return document.querySelector("audio");
  }

  function getVideoNode() {
    return (
      document.querySelector("video.object-cover") ||
      document.querySelector("video[class*='object-cover']") ||
      document.querySelector("video")
    );
  }

  function syncSource(audio, video) {
    var audioSrc = normalizeSrc(audio.currentSrc || audio.src);
    var desiredVideoSrc = normalizeSrc(state.audioToVideo[audioSrc] || state.defaultVideoSrc);
    if (!desiredVideoSrc) return;

    if (state.lastSyncedSrc !== desiredVideoSrc || normalizeSrc(video.currentSrc || video.src) !== desiredVideoSrc) {
      state.lastSyncedSrc = desiredVideoSrc;
      video.pause();
      video.loop = false;
      video.muted = true;
      video.defaultMuted = true;
      video.playsInline = true;
      video.setAttribute("muted", "");
      video.setAttribute("playsinline", "");
      video.src = desiredVideoSrc;
      video.load();
      log("background video source -> " + desiredVideoSrc);
    }
  }

  function syncTime(audio, video) {
    if (!isFinite(audio.currentTime) || !isFinite(video.currentTime)) return;
    if (Math.abs(video.currentTime - audio.currentTime) > 0.35) {
      try {
        video.currentTime = audio.currentTime;
      } catch (err) {
        log("seek sync failed: " + (err && err.message ? err.message : err));
      }
    }
  }

  function syncPlayback(audio, video) {
    video.loop = false;
    video.muted = true;
    video.defaultMuted = true;

    if (typeof audio.playbackRate === "number" && isFinite(audio.playbackRate)) {
      video.playbackRate = audio.playbackRate;
    }

    if (audio.paused) {
      video.pause();
      return;
    }

    var playPromise = video.play();
    if (playPromise && typeof playPromise.catch === "function") {
      playPromise.catch(function (err) {
        log("video.play() failed: " + (err && err.message ? err.message : err));
      });
    }
  }

  function syncVideoToAudio() {
    var audio = state.audio;
    var video = state.video;
    if (!audio || !video) return;

    syncSource(audio, video);
    syncTime(audio, video);
    syncPlayback(audio, video);
  }

  function bindAudio(audio) {
    if (!audio || state.audio === audio) return;

    if (state.cleanupAudio) state.cleanupAudio();
    state.audio = audio;

    var events = ["loadedmetadata", "canplay", "play", "pause", "seeking", "seeked", "timeupdate", "ratechange", "volumechange", "ended"];
    var handler = function () {
      queueSync();
    };

    events.forEach(function (eventName) {
      audio.addEventListener(eventName, handler);
    });

    state.cleanupAudio = function () {
      events.forEach(function (eventName) {
        audio.removeEventListener(eventName, handler);
      });
    };

    log("bound audio element");
    queueSync();
  }

  function bindVideo(video) {
    if (!video || state.video === video) return;

    if (state.cleanupVideo) state.cleanupVideo();
    state.video = video;

    var events = ["loadedmetadata", "canplay", "ended"];
    var handler = function () {
      queueSync();
    };

    events.forEach(function (eventName) {
      video.addEventListener(eventName, handler);
    });

    state.cleanupVideo = function () {
      events.forEach(function (eventName) {
        video.removeEventListener(eventName, handler);
      });
    };

    log("bound background video element");
    queueSync();
  }

  function refreshBindings() {
    bindAudio(getAudioNode());
    bindVideo(getVideoNode());
  }

  function start() {
    loadConfig();
    refreshBindings();

    var observer = new MutationObserver(function () {
      refreshBindings();
    });

    observer.observe(document.documentElement, {
      childList: true,
      subtree: true,
      attributes: true,
      attributeFilter: ["src", "class"]
    });

    log("video sync enabled");
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", start);
  } else {
    start();
  }
})();
