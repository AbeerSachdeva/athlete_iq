// Bridges the browser camera + MediaPipe Pose Landmarker (BlazePose) to Flutter.
// The model runs fully on-device in WebAssembly/WebGL: no video leaves the phone.
(function () {
  const VERSION = '0.10.21';
  const CDN = 'https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@' + VERSION;
  const MODEL =
    'https://storage.googleapis.com/mediapipe-models/pose_landmarker/pose_landmarker_lite/float16/1/pose_landmarker_lite.task';

  let landmarker = null;
  let loading = null;
  let stream = null;
  let running = false;
  let raf = 0;

  async function createLandmarker(vision, delegate) {
    return vision.PoseLandmarker.createFromOptions(
      await vision.FilesetResolver.forVisionTasks(CDN + '/wasm'),
      {
        baseOptions: { modelAssetPath: MODEL, delegate: delegate },
        runningMode: 'VIDEO',
        numPoses: 1,
        minPoseDetectionConfidence: 0.5,
        minPosePresenceConfidence: 0.5,
        minTrackingConfidence: 0.5,
      }
    );
  }

  function load() {
    if (landmarker) return Promise.resolve(landmarker);
    if (!loading) {
      loading = (async () => {
        const vision = await import(CDN + '/vision_bundle.mjs');
        try {
          landmarker = await createLandmarker(vision, 'GPU');
        } catch (e) {
          landmarker = await createLandmarker(vision, 'CPU');
        }
        return landmarker;
      })().catch((e) => {
        loading = null;
        throw e;
      });
    }
    return loading;
  }

  async function start(video, onFrame) {
    if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
      throw new Error('SecureContext: mediaDevices unavailable');
    }
    stop();
    try {
      stream = await navigator.mediaDevices.getUserMedia({
        video: { facingMode: 'user', width: { ideal: 640 }, height: { ideal: 480 } },
        audio: false,
      });
    } catch (e) {
      throw new Error((e.name || 'Error') + ': ' + (e.message || ''));
    }
    video.srcObject = stream;
    video.muted = true;
    video.playsInline = true;
    await video.play();
    await load();
    running = true;

    let lastTime = -1;
    const empty = new Float32Array(0);
    const loop = () => {
      if (!running) return;
      raf = requestAnimationFrame(loop);
      if (video.readyState < 2 || video.currentTime === lastTime) return;
      lastTime = video.currentTime;
      let res;
      try {
        res = landmarker.detectForVideo(video, performance.now());
      } catch (e) {
        return;
      }
      const w = video.videoWidth, h = video.videoHeight;
      const lms = res && res.landmarks && res.landmarks[0];
      if (!lms) {
        onFrame(empty, w, h);
        return;
      }
      const out = new Float32Array(lms.length * 3);
      for (let i = 0; i < lms.length; i++) {
        out[i * 3] = lms[i].x;
        out[i * 3 + 1] = lms[i].y;
        out[i * 3 + 2] = lms[i].visibility === undefined ? 1 : lms[i].visibility;
      }
      onFrame(out, w, h);
    };
    loop();
  }

  function stop() {
    running = false;
    cancelAnimationFrame(raf);
    if (stream) {
      stream.getTracks().forEach((t) => t.stop());
      stream = null;
    }
  }

  window.poseBridge = { start: start, stop: stop };
})();
