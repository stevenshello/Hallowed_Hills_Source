(function () {
  "use strict";

  var MAX_LINES = 20;
  var seenElements = new WeakSet();

  function nowTs() {
    var d = new Date();
    return d.toLocaleTimeString();
  }

  function el(tag, cssText) {
    var node = document.createElement(tag);
    if (cssText) node.style.cssText = cssText;
    return node;
  }

  var panel = el(
    "div",
    [
      "position:fixed",
      "left:12px",
      "bottom:12px",
      "z-index:2147483647",
      "width:min(760px,95vw)",
      "max-height:42vh",
      "overflow:auto",
      "padding:10px 12px",
      "background:rgba(0,0,0,0.75)",
      "border:1px solid rgba(255,255,255,0.25)",
      "border-radius:8px",
      "font:12px/1.35 Consolas, monospace",
      "color:#d1f7ff",
      "white-space:pre-wrap",
      "pointer-events:none"
    ].join(";")
  );

  var title = el(
    "div",
    "font-weight:700;color:#7dd3fc;margin-bottom:6px;pointer-events:none;"
  );
  title.textContent = "HH Media Debug";
  panel.appendChild(title);

  var lines = [];
  function pushLine(msg) {
    var text = "[" + nowTs() + "] " + msg;
    lines.push(text);
    if (lines.length > MAX_LINES) lines.shift();
    panel.textContent = "HH Media Debug\n" + lines.join("\n");
    // Keep title styling while still easy to update text.
    panel.firstChild && panel.removeChild(panel.firstChild);
    panel.insertBefore(title, panel.firstChild);
    // Console mirror for F8.
    // eslint-disable-next-line no-console
    console.log("[HH Media Debug]", msg);
  }

  function mediaErrorToText(err) {
    if (!err) return "no error object";
    var map = {
      1: "MEDIA_ERR_ABORTED",
      2: "MEDIA_ERR_NETWORK",
      3: "MEDIA_ERR_DECODE",
      4: "MEDIA_ERR_SRC_NOT_SUPPORTED"
    };
    return (map[err.code] || "MEDIA_ERR_UNKNOWN") + " (code=" + err.code + ")";
  }

  function safeCurrentSrc(node) {
    return node.currentSrc || node.src || "(empty src)";
  }

  function bindMediaNode(node) {
    if (!node || seenElements.has(node)) return;
    seenElements.add(node);

    var kind = node.tagName ? node.tagName.toLowerCase() : "media";
    pushLine(kind + " detected src=" + safeCurrentSrc(node));

    [
      "loadstart",
      "loadedmetadata",
      "loadeddata",
      "canplay",
      "canplaythrough",
      "play",
      "playing",
      "pause",
      "stalled",
      "waiting",
      "suspend",
      "abort",
      "ended"
    ].forEach(function (evt) {
      node.addEventListener(evt, function () {
        var extra = "";
        if (evt === "loadedmetadata") {
          extra =
            " duration=" +
            node.duration +
            " size=" +
            (node.videoWidth || "-") +
            "x" +
            (node.videoHeight || "-");
        }
        if (evt === "playing" || evt === "canplay" || evt === "pause") {
          extra +=
            " t=" +
            Math.floor(node.currentTime || 0) +
            " vol=" +
            node.volume +
            " muted=" +
            node.muted;
        }
        pushLine(kind + " " + evt + extra + " src=" + safeCurrentSrc(node));
      });
    });

    node.addEventListener("error", function () {
      pushLine(
        kind +
          " error " +
          mediaErrorToText(node.error) +
          " src=" +
          safeCurrentSrc(node)
      );
    });
  }

  var originalPlay = HTMLMediaElement.prototype.play;
  HTMLMediaElement.prototype.play = function () {
    var node = this;
    var kind = node.tagName ? node.tagName.toLowerCase() : "media";
    pushLine(kind + ".play() called src=" + safeCurrentSrc(node));
    try {
      var p = originalPlay.apply(node, arguments);
      if (p && typeof p.then === "function") {
        p.then(function () {
          pushLine(kind + ".play() resolved src=" + safeCurrentSrc(node));
        }).catch(function (err) {
          pushLine(kind + ".play() rejected: " + (err && err.message ? err.message : err));
        });
      }
      return p;
    } catch (err) {
      pushLine(kind + ".play() threw: " + (err && err.message ? err.message : err));
      throw err;
    }
  };

  window.addEventListener("error", function (evt) {
    pushLine("window error: " + evt.message);
  });

  window.addEventListener("unhandledrejection", function (evt) {
    var reason = evt.reason && evt.reason.message ? evt.reason.message : String(evt.reason);
    pushLine("unhandled rejection: " + reason);
  });

  function scanAll() {
    document.querySelectorAll("audio,video").forEach(bindMediaNode);
  }

  var observer = new MutationObserver(function () {
    scanAll();
  });

  function start() {
    document.body.appendChild(panel);
    pushLine("debug enabled");
    scanAll();
    observer.observe(document.documentElement, { childList: true, subtree: true });
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", start);
  } else {
    start();
  }
})();

