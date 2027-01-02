"use strict";

(function (root, factory) {
  if (typeof module !== "undefined" && module.exports) {
    module.exports = factory();
  } else {
    root.Tapdeck = factory();
  }
})(typeof globalThis !== "undefined" ? globalThis : this, function () {

  const DEFAULT_ARENA_BYTES = 256 * 1024 * 1024;

  // This function and installTapIRProcessor are also run from their source text
  // in the AudioWorklet scope, so they must not refer to anything outside
  // themselves.
  function createTapIRRuntime() {
    const WASM_PAGE_BYTES        = 65536;
    const MAX_CHECK_NAME_BYTES   = 256;
    const MAX_EVENT_STRUCT_BYTES = 65536;

    const toNumber = (v) => (typeof v === "bigint" ? Number(v) : v);
    const alignTo8 = (bytes) => (bytes + 7) & ~7;

    function makeHeapState(ptr) {
      return { ptr, base: 0, end: 0, peak: 0, allocCount: 0, lastError: null };
    }

    function heapFits(heapState, byteLen) {
      return !heapState.end || heapState.ptr + alignTo8(byteLen) <= heapState.end;
    }

    function bumpHeap(heapState, byteLen) {
      const ptr = heapState.ptr;
      heapState.ptr = ptr + alignTo8(byteLen);
      if (heapState.ptr > (heapState.peak | 0)) heapState.peak = heapState.ptr;
      return ptr;
    }

    function arenaExhausted(heapState, where, request) {
      const msg =
        "[tapir] arena exhausted" + where + ": requested " + request +
        ", have " + (heapState.end - heapState.ptr) + " bytes free of " +
        (heapState.end - heapState.base) +
        " byte arena. Increase via Tapdeck.create(" +
        "wasmUrl, metaUrl, { arenaSize: <bytes> }).";
      heapState.lastError = msg;
      return msg;
    }

    function pagesToGrow(memory, requiredBytes) {
      const missing = requiredBytes - memory.buffer.byteLength;
      return missing > 0 ? Math.ceil(missing / WASM_PAGE_BYTES) : 0;
    }

    function growMemoryTo(memory, requiredBytes) {
      const pages = pagesToGrow(memory, requiredBytes);
      return pages === 0 || memory.grow(pages) >= 0;
    }

    function reserveArena(heapState, memory, arenaBytes) {
      heapState.base = heapState.ptr;
      heapState.peak = heapState.ptr;
      heapState.end  = heapState.base + arenaBytes;
      if (memory && !growMemoryTo(memory, heapState.end))
        throw new Error(
          `[tapir] Unable to grow WASM memory by ` +
          `${pagesToGrow(memory, heapState.end)} pages to satisfy a ` +
          `${arenaBytes >> 20} MiB arena`
        );
    }

    function lambertW(x) {
      if (!isFinite(x)) return x;
      const minArg = -1.0 / Math.E;
      if (x < minArg) return NaN;
      if (x === 0)   return 0;
      let w = x < 1.0 ? x : Math.log(x);
      for (let i = 0; i < 32; i++) {
        const ew  = Math.exp(w);
        const wew = w * ew;
        const denom = ew * (w + 1) - ((w + 2) * (wew - x)) / (2 * w + 2);
        const dw  = (wew - x) / denom;
        w -= dw;
        if (Math.abs(dw) < 1e-7) break;
      }
      return w;
    }

    // The C functions whose namesakes in Math, if any, answer differently:
    // Math.round takes halves up, Math.min and Math.max pass on a NaN, and
    // Math.pow(1, NaN) is NaN.
    const awayFromZero = (whole, x) => whole + Math.sign(x);
    const round = (x) => {
      const whole = Math.trunc(x);
      return Math.abs(x - whole) >= 0.5 ? awayFromZero(whole, x) : whole;
    };
    const roundEven = (x) => {
      const whole = Math.trunc(x), rest = Math.abs(x - whole);
      const up = rest > 0.5 || (rest === 0.5 && whole % 2 !== 0);
      return up ? awayFromZero(whole, x) : whole;
    };
    // The same as %, which is several times slower.  The subtraction is exact
    // because floats are computed with as doubles, which have 29 bits more.
    const fmodf = (x, y) => {
      const times = Math.trunc(x / y);
      if (times === 0) return x;
      if (!(Math.abs(times) < 2 ** 29)) return x % y;
      return x - times * y || x * 0;
    };
    const isNegative = (x) => x < 0 || Object.is(x, -0);
    const remainder = (x, y) => {
      const step = Math.abs(y);
      let rest = Math.abs(x % (2 * step));
      if (2 * rest > step) {
        rest -= step;
        if (2 * rest >= step) rest -= step;
      }
      return isNegative(x) ? -rest : rest;
    };
    const pow = (x, y) =>
      x === 1 || (x === -1 && Math.abs(y) === Infinity) ? 1 : Math.pow(x, y);

    // The error function, which Math lacks: a series near 0 and a continued
    // fraction for its small difference from 1 elsewhere.
    const erf = (x) => {
      if (Math.abs(x) >= 2) return x < 0 ? erfc(-x) - 1 : 1 - erfc(x);
      let term = x, sum = x;
      for (let n = 1; Math.abs(term) > 1e-17 * Math.abs(sum); ++n) {
        term *= (2 * x * x) / (2 * n + 1);
        sum += term;
      }
      return (2 / Math.sqrt(Math.PI)) * Math.exp(-x * x) * sum;
    };
    const erfc = (x) => {
      if (x < 0) return 2 - erfc(-x);
      if (!(x >= 2)) return 1 - erf(x);
      let rest = 0;
      for (let k = 60; k > 0; --k) rest = k / 2 / (x + rest);
      return Math.exp(-x * x) / Math.sqrt(Math.PI) / (x + rest);
    };

    // Every function of the C library that compiled graphs import, under its
    // own name and the one for floats.
    function mathImports() {
      const sameNameInJs = [
        "sin", "cos", "tan", "asin", "acos", "atan", "atan2",
        "sinh", "cosh", "tanh", "asinh", "acosh", "atanh",
        "exp", "expm1", "log", "log2", "log10", "log1p",
        "sqrt", "cbrt", "hypot", "floor", "ceil", "trunc",
      ];
      const functions = {
        round, remainder, pow, erf, erfc,
        roundeven: roundEven, rint: roundEven, nearbyint: roundEven,
        exp2: (x) => Math.pow(2, x),
        fabs: (x) => Math.abs(x),
        fmin: (a, b) => (a !== a ? b : b !== b ? a : Math.min(a, b)),
        fmax: (a, b) => (a !== a ? b : b !== b ? a : Math.max(a, b)),
        fma: (x, y, z) => x * y + z,
        fmod: (a, b) => a % b,
        copysign: (mag, sgn) =>
          isNegative(sgn) ? -Math.abs(mag) : Math.abs(mag),
      };
      for (const name of sameNameInJs) functions[name] = Math[name].bind(Math);
      const imports = { tapir_rt_lambert_w: lambertW };
      for (const name of Object.keys(functions)) {
        imports[name]       = functions[name];
        imports[name + "f"] = functions[name];
      }
      imports.fmodf = fmodf;
      return imports;
    }

    function makeImports(heapState, memState, scopeLabel) {
      const copyWithinMemory = (dst, src, size) => {
        const n = toNumber(size), d = toNumber(dst), s = toNumber(src);
        if (memState.memory && n > 0)
          new Uint8Array(memState.memory.buffer).copyWithin(d, s, s + n);
        return dst;
      };
      const env = {
        ...mathImports(),
        malloc(size) {
          const bytes = toNumber(size);
          if (!Number.isFinite(bytes) || bytes < 0) {
            heapState.lastError = "[tapir] malloc: invalid size " + size;
            throw new RangeError(heapState.lastError);
          }
          if (!heapFits(heapState, bytes))
            throw new RangeError(arenaExhausted(
              heapState, scopeLabel,
              bytes + " bytes (aligned " + alignTo8(bytes) + ")"));
          heapState.allocCount = (heapState.allocCount | 0) + 1;
          return bumpHeap(heapState, bytes);
        },
        free(_ptr) {},
        memset(dst, val, size) {
          const n = toNumber(size);
          if (memState.memory && n > 0)
            new Uint8Array(memState.memory.buffer, toNumber(dst), n)
              .fill(val & 0xff);
          return dst;
        },
        memcpy:  copyWithinMemory,
        memmove: copyWithinMemory,
      };
      return { env };
    }

    const globalAddress = (exports, name) =>
      exports[name] ? exports[name].value : 0;
    const callCount = (exports, name) => (exports[name] ? exports[name]() : 0);

    function countVisualizers(exports) {
      if (exports.tapir_num_visualizers) return exports.tapir_num_visualizers();
      return callCount(exports, "tapir_has_visualizer") !== 0 ? 1 : 0;
    }

    function readCheckName(exports, memory, checkIdx) {
      const nameExport = exports["tapir_instability_" + checkIdx + "_name"];
      if (checkIdx < 0 || !nameExport) return "<unknown>";
      const start = nameExport.value;
      const bytes = new Uint8Array(memory.buffer);
      let name = "";
      for (let i = start; bytes[i] !== 0 && i < start + MAX_CHECK_NAME_BYTES; i++)
        name += String.fromCharCode(bytes[i]);
      return name;
    }

    function findInstability(exports, memory, isStablePtr, unstableCheckIdxPtr) {
      if (!isStablePtr) return null;
      const i32 = new Int32Array(memory.buffer);
      if (i32[isStablePtr >> 2] !== 0) return null;
      const checkIdx = unstableCheckIdxPtr ? i32[unstableCheckIdxPtr >> 2] : -1;
      return { checkIdx, graphName: readCheckName(exports, memory, checkIdx) };
    }

    return {
      MAX_EVENT_STRUCT_BYTES,
      makeHeapState, heapFits, bumpHeap, arenaExhausted,
      growMemoryTo, reserveArena, mathImports, makeImports,
      globalAddress, callCount, countVisualizers, findInstability,
    };
  }

  const runtime = createTapIRRuntime();

  function decodeWavToFloat32(buf) {
    const RIFF = 0x52494646, WAVE = 0x57415645;
    const FMT  = 0x666d7420, DATA = 0x64617461;
    const PCM = 1, IEEE_FLOAT = 3;
    const dv = new DataView(buf);

    if (dv.getUint32(0, false) !== RIFF)
      throw new Error("Not a RIFF file");
    if (dv.getUint32(8, false) !== WAVE)
      throw new Error("Not a WAVE file");

    let audioFormat   = 0;
    let bitsPerSample = 0;
    let dataOffset    = 0;
    let dataSize      = 0;

    let pos = 12;
    while (pos + 8 <= buf.byteLength) {
      const chunkId = dv.getUint32(pos, false);
      const chunkSz = dv.getUint32(pos + 4, true);
      pos += 8;

      if (chunkId === FMT) {
        audioFormat   = dv.getUint16(pos,      true);
        bitsPerSample = dv.getUint16(pos + 14, true);
      } else if (chunkId === DATA) {
        dataOffset = pos;
        dataSize   = Math.min(chunkSz, buf.byteLength - pos);
        break;
      }
      pos += chunkSz + (chunkSz & 1);
    }

    if (!dataOffset)
      throw new Error("No data chunk found in WAV");
    if (!((audioFormat === IEEE_FLOAT && bitsPerSample === 32) ||
          (audioFormat === PCM && bitsPerSample === 16)))
      throw new Error(
        `Unsupported WAV format: audioFormat=${audioFormat}, bits=${bitsPerSample}`
      );

    const bytesPerSample = bitsPerSample >>> 3;
    const totalSamples   = Math.floor(dataSize / bytesPerSample);
    const out            = new Float32Array(totalSamples);

    if (audioFormat === IEEE_FLOAT) {
      for (let i = 0; i < totalSamples; i++)
        out[i] = dv.getFloat32(dataOffset + i * 4, true);
    } else {
      for (let i = 0; i < totalSamples; i++)
        out[i] = dv.getInt16(dataOffset + i * 2, true) / 32767.0;
    }

    return out;
  }

  function installTapIRProcessor(runtime) {
    const {
      MAX_EVENT_STRUCT_BYTES,
      makeHeapState, heapFits, bumpHeap, arenaExhausted,
      growMemoryTo, reserveArena, mathImports, makeImports,
      globalAddress, callCount, countVisualizers, findInstability,
    } = runtime;
    const RENDER_QUANTUM_FRAMES = 128;
    const BLOCKS_PER_METER_POST = 8;

    class TapIRProcessor extends AudioWorkletProcessor {
      constructor() {
        super();
        this._ready            = false;
        this._instance         = null;
        this._memory           = null;
        this._process          = null;
        this._outputPtr        = 0;
        this._paramsPtr        = 0;
        this._paramsI32Ptr     = 0;
        this._blockSize        = 0;
        this._channels         = 1;
        this._accumulator      = null;
        this._accumFill        = 0;
        this._heapState        = makeHeapState(0);
        this._fireEventFn      = null;
        this._fireEventF32Fn   = null;
        this._fireEventI32Fn   = null;
        this._fireEventStructFn = null;
        this._noteQueues       = new Map();
        this._heldNotes        = [];
        this._bindSamplerFn    = null;
        this._isStablePtr      = 0;
        this._unstableCheckIdxPtr = 0;
        this._vizFn            = null;
        this._vizOutputPtr     = 0;
        this._vizWidthFn       = null;
        this._vizHeightFn      = null;
        this._numVisualizers   = 0;
        this._vizDisabled      = new Set();
        this._meterPostCountdown     = BLOCKS_PER_METER_POST;
        this._lineMeterPostCountdown = BLOCKS_PER_METER_POST;
        this.port.onmessage    = (ev) => { this._onMessage(ev.data); };
        // Chromium/Edge can drop messages posted to the node's port before the
        // processor exists, so the main thread waits for this before "init".
        this.port.postMessage({ type: "hello" });
      }

      _onMessage(msg) {
        switch (msg.type) {
          case "init":
            this._handleInit(msg).catch((err) => {
              this.port.postMessage({ type: "error", message: err.message || String(err) });
            });
            break;
          case "setParam":
            this._setParam(msg.idx, msg.value);
            break;
          case "setParamInt":
            this._setParamInt(msg.idx, msg.value);
            break;
          case "bindSampler":
            this._bindSampler(msg);
            break;
          case "fireEvent":
          case "fireEventFloat":
          case "fireEventInt":
          case "fireEventStruct":
            if (!this._holdNote(msg)) this._fire(msg);
            break;
          case "visualize":
            this._handleVisualize(msg.idx);
            break;
          case "vizOnAudioThread":
            this._vizOffThread = false;
            break;
        }
      }

      _fire(msg) {
        switch (msg.type) {
          case "fireEvent":
            if (this._fireEventFn)
              this._fireEventFn(msg.idx, msg.sampleOffset | 0);
            break;
          case "fireEventFloat":
            if (this._fireEventF32Fn)
              this._fireEventF32Fn(msg.idx, msg.sampleOffset | 0, +msg.value);
            break;
          case "fireEventInt":
            if (this._fireEventI32Fn)
              this._fireEventI32Fn(msg.idx, msg.sampleOffset | 0, msg.value | 0);
            break;
          case "fireEventStruct":
            this._fireWorkletEventStruct(msg);
            break;
        }
      }

      // An event keeps as many firings per block as its queue is deep, and one
      // more replaces the last.  Notes past that wait for the next block, and
      // every note after them waits too, so that a note-off cannot overtake the
      // note-on it ends.
      _holdNote(msg) {
        const queue = this._noteQueues.get(msg.type + msg.idx);
        if (!queue) return false;
        if (this._heldNotes.length === 0 && queue.used < queue.depth) {
          queue.used++;
          return false;
        }
        this._heldNotes.push(msg);
        return true;
      }

      _fireHeldNotes() {
        for (const queue of this._noteQueues.values()) queue.used = 0;
        const held = this._heldNotes;
        if (held.length === 0) return;
        this._heldNotes = [];
        for (const msg of held)
          if (!this._holdNote(msg)) this._fire(msg);
      }

      async _handleInit(msg) {
        this._channels = msg.channels;
        const heapState = this._heapState = makeHeapState(msg.heapPtr);
        const memState  = { memory: null };
        const imports   = makeImports(heapState, memState, " in AudioWorklet");

        // Chromium/Edge cannot receive a WebAssembly.Module over the AudioWorklet
        // port, so the module is compiled here from the raw bytes.
        const { instance } = await WebAssembly.instantiate(msg.wasmBytes, imports);
        const exports = instance.exports;
        this._instance  = instance;
        this._memory    = memState.memory = exports.memory;
        this._process   = exports.tapir_process;
        this._blockSize = exports.tapir_block_size();

        if (exports.__heap_base) heapState.ptr = exports.__heap_base.value;
        reserveArena(heapState, this._memory, msg.arenaSize);

        this._bindExports(exports, msg);
        this._bindVisualizerExports(exports, msg.vizOffThread);
        this._bindMeterExports(exports);
        this._seedParams(msg);
        for (const { key, depth } of msg.noteQueues || [])
          this._noteQueues.set(key, { depth, used: 0 });

        // process() adds whole TapIR blocks until a render quantum is buffered, so
        // a buffer that cannot hold a quantum plus one block would never fill.
        // _blockSize counts interleaved samples.
        this._accumulator = new Float32Array(
          Math.max(this._blockSize * 4,
                   RENDER_QUANTUM_FRAMES * this._channels + this._blockSize));
        this._accumFill   = 0;
        this._ready       = true;

        this.port.postMessage({ type: "ready" });
      }

      _bindExports(exports, fallback) {
        this._outputPtr    = globalAddress(exports, "tapir_output")     || fallback.outputPtr;
        this._paramsPtr    = globalAddress(exports, "tapir_params")     || fallback.paramsPtr;
        this._paramsI32Ptr = globalAddress(exports, "tapir_params_i32") || fallback.paramsI32Ptr;

        this._fireEventFn       = exports.tapir_fire_event          || null;
        this._fireEventF32Fn    = exports.tapir_fire_event_float    || null;
        this._fireEventI32Fn    = exports.tapir_fire_event_int      || null;
        this._fireEventStructFn = exports.tapir_fire_event_struct   || null;
        this._bindSamplerFn     = exports.tapir_bind_audio_by_index || null;

        this._isStablePtr         = globalAddress(exports, "tapir_is_stable");
        this._unstableCheckIdxPtr = globalAddress(exports, "tapir_unstable_check_idx");
      }

      _bindVisualizerExports(exports, vizOffThread) {
        this._vizFn          = exports.tapir_visualize || null;
        this._vizOutputPtr   = globalAddress(exports, "tapir_viz_output");
        this._vizRgba8Fn     = exports.tapir_visualize_rgba8 || null;
        this._vizRgba8Ptr    = globalAddress(exports, "tapir_viz_output_rgba8");
        this._vizWidthFn     = exports.tapir_viz_width  || null;
        this._vizHeightFn    = exports.tapir_viz_height || null;
        this._numVisualizers = countVisualizers(exports);

        this._vizSnapSave  = exports.tapir_viz_snapshot_save || null;
        this._vizSnapPtr   = globalAddress(exports, "tapir_viz_snapshot");
        this._vizSnapSize  = callCount(exports, "tapir_viz_snapshot_size");
        this._vizOffThread = !!(vizOffThread && this._vizSnapSave &&
                                this._vizSnapPtr && this._vizSnapSize > 0);
      }

      _bindMeterExports(exports) {
        this._metersPtr    = globalAddress(exports, "tapir_meters");
        this._metersI32Ptr = globalAddress(exports, "tapir_meters_i32");
        this._numMeters    = callCount(exports, "tapir_num_meters");
        this._numMetersI32 = callCount(exports, "tapir_num_meters_i32");

        this._getLineMeter   = exports.tapir_get_line_meter || null;
        this._lineMeterLines = [];
        const numLineMeters =
          this._getLineMeter ? callCount(exports, "tapir_num_line_meters") : 0;
        for (let k = 0; k < numLineMeters; ++k)
          this._lineMeterLines.push(
            exports.tapir_line_meter_lines ? exports.tapir_line_meter_lines(k) : 0);
        this._lineMeterTotal = this._lineMeterLines.reduce((a, n) => a + n, 0);
      }

      _seedParams({ initialParams, initialParamsI32 }) {
        if (initialParams && this._paramsPtr)
          new Float32Array(this._memory.buffer)
            .set(initialParams, this._paramsPtr >> 2);
        if (initialParamsI32 && this._paramsI32Ptr)
          new Int32Array(this._memory.buffer)
            .set(initialParamsI32, this._paramsI32Ptr >> 2);
      }

      _setParam(idx, value) {
        if (!this._ready || !this._paramsPtr) return;
        new Float32Array(this._memory.buffer)[(this._paramsPtr >> 2) + idx] = value;
      }

      _setParamInt(idx, value) {
        if (!this._ready || !this._paramsI32Ptr) return;
        new Int32Array(this._memory.buffer)[(this._paramsI32Ptr >> 2) + idx] = value | 0;
      }

      _reportError(message) {
        this._heapState.lastError = message;
        this.port.postMessage({ type: "error", message });
      }

      _bindSampler({ idx, samples }) {
        if (!this._ready || !this._bindSamplerFn) return;
        const heapState = this._heapState;
        const byteLen   = samples.byteLength;
        if (!heapFits(heapState, byteLen)) {
          this._reportError(arenaExhausted(
            heapState, " in AudioWorklet sampler bind",
            byteLen + " bytes (" + (byteLen >> 20) + " MiB)"));
          return;
        }
        if (!growMemoryTo(this._memory, heapState.ptr + byteLen)) {
          this._reportError("[tapir] AudioWorklet: failed to grow memory for sampler");
          return;
        }
        const ptr = bumpHeap(heapState, byteLen);
        new Float32Array(this._memory.buffer, ptr, samples.length).set(samples);
        this._bindSamplerFn(idx, BigInt(ptr), samples.length);
      }

      _fireWorkletEventStruct({ idx, sampleOffset, bytes }) {
        if (!this._ready || !this._fireEventStructFn) return;
        const heapState = this._heapState;
        const byteLen   = bytes.byteLength;
        if (byteLen <= 0 || byteLen > MAX_EVENT_STRUCT_BYTES) return;
        if (!heapFits(heapState, byteLen)) {
          heapState.lastError =
            "[tapir] arena exhausted in AudioWorklet fireEventStruct";
          return;
        }
        if (!growMemoryTo(this._memory, heapState.ptr + byteLen)) return;
        const ptr = bumpHeap(heapState, byteLen);
        new Uint8Array(this._memory.buffer, ptr, byteLen).set(bytes);
        this._fireEventStructFn(idx | 0, sampleOffset | 0, BigInt(ptr), byteLen);
      }

      _handleVisualize(idx) {
        if (!this._vizFn || !this._vizOutputPtr) return;
        idx = idx | 0;
        if (idx < 0 || idx >= this._numVisualizers) return;
        if (this._vizDisabled.has(idx)) return;
        if (this._vizOffThread)
          this._postVisualizerSnapshot(idx);
        else if (this._renderVisualizer(idx))
          this._postVisualizerPixels(idx);
      }

      _postVisualizerSnapshot(idx) {
        this._vizSnapSave();
        const state = new Uint8Array(this._memory.buffer, this._vizSnapPtr,
                                     this._vizSnapSize).slice();
        this.port.postMessage({ type: "vizState", idx, data: state.buffer },
                              [state.buffer]);
      }

      _rendersRgba8() {
        return !!(this._vizRgba8Fn && this._vizRgba8Ptr);
      }

      _renderVisualizer(idx) {
        const heapBefore = this._heapState.ptr;
        try {
          if (this._rendersRgba8()) this._vizRgba8Fn(idx);
          else this._vizFn(idx);
          return true;
        } catch (_err) {
          this._vizDisabled.add(idx);
          return false;
        } finally {
          this._heapState.ptr = heapBefore;
        }
      }

      _postVisualizerPixels(idx) {
        const width  = this._vizWidthFn  ? (this._vizWidthFn(idx)  | 0) : 0;
        const height = this._vizHeightFn ? (this._vizHeightFn(idx) | 0) : 0;
        const components = width * height * 4;
        if (components <= 0) return;
        const pixels = this._rendersRgba8()
          ? this._copyRgba8Pixels(components)
          : this._convertFloatPixels(components);
        if (pixels)
          this.port.postMessage(
            { type: "vizData", idx, data: pixels.buffer, width, height },
            [pixels.buffer]
          );
      }

      _copyRgba8Pixels(components) {
        const buffer = this._memory.buffer;
        const offset = this._vizRgba8Ptr | 0;
        if (offset + components > buffer.byteLength) return null;
        return new Uint8ClampedArray(buffer, offset, components).slice();
      }

      _convertFloatPixels(components) {
        const buffer = this._memory.buffer;
        const offset = this._vizOutputPtr | 0;
        if (offset + components * 4 > buffer.byteLength) return null;
        const f32 = new Float32Array(buffer, offset, components);
        const u8  = new Uint8ClampedArray(components);
        for (let i = 0; i < components; i++)
          u8[i] = Math.round(Math.min(Math.max(f32[i], 0), 1) * 255);
        return u8;
      }

      _runBlock() {
        // free() is a no-op in this host, so restoring the bump pointer is what
        // releases the buffers a block allocates.
        const heapBefore = this._heapState.ptr;
        this._process();
        this._heapState.ptr = heapBefore;
        this._fireHeldNotes();
      }

      _postMeters() {
        if (this._numMeters === 0 && this._numMetersI32 === 0) return;
        if (--this._meterPostCountdown > 0) return;
        this._meterPostCountdown = BLOCKS_PER_METER_POST;
        const buffer = this._memory.buffer;
        const f32 = this._metersPtr
          ? new Float32Array(buffer, this._metersPtr, this._numMeters).slice()
          : new Float32Array(0);
        const i32 = this._metersI32Ptr
          ? new Int32Array(buffer, this._metersI32Ptr, this._numMetersI32).slice()
          : new Int32Array(0);
        this.port.postMessage({ type: "meterData", f32: f32.buffer, i32: i32.buffer },
                              [f32.buffer, i32.buffer]);
      }

      _postLineMeters() {
        if (this._lineMeterTotal === 0) return;
        if (--this._lineMeterPostCountdown > 0) return;
        this._lineMeterPostCountdown = BLOCKS_PER_METER_POST;
        const values = new Float32Array(this._lineMeterTotal);
        let at = 0;
        for (let k = 0; k < this._lineMeterLines.length; ++k)
          for (let line = 0; line < this._lineMeterLines[k]; ++line)
            values[at++] = this._getLineMeter(k, line);
        this.port.postMessage(
          { type: "lineMeterData", lines: this._lineMeterLines, values: values.buffer },
          [values.buffer]);
      }

      _accumulateBlock() {
        const block = new Float32Array(
          this._memory.buffer, this._outputPtr, this._blockSize);
        const count = Math.min(block.length, this._accumulator.length - this._accumFill);
        if (count <= 0) return false;
        this._accumulator.set(block.subarray(0, count), this._accumFill);
        this._accumFill += count;
        return true;
      }

      _writeOutput(outputs, numFrames) {
        for (let ch = 0; ch < outputs.length; ch++) {
          const channel = outputs[ch];
          for (let i = 0; i < numFrames; i++)
            channel[i] = this._accumulator[i * this._channels + ch] || 0;
        }
        const consumed = numFrames * this._channels;
        this._accumulator.copyWithin(0, consumed);
        this._accumFill = Math.max(this._accumFill - consumed, 0);
      }

      process(_inputs, outputs) {
        if (!this._ready || outputs[0].length === 0) return true;

        const numFrames = outputs[0][0].length;
        while (this._accumFill < numFrames * this._channels) {
          this._runBlock();
          this._postMeters();
          this._postLineMeters();
          const instability = findInstability(
            this._instance.exports, this._memory, this._isStablePtr,
            this._unstableCheckIdxPtr);
          if (instability) {
            this.port.postMessage({ type: "instability", ...instability });
            this._ready = false;
            return false;
          }
          if (!this._accumulateBlock()) break;
        }
        this._writeOutput(outputs[0], numFrames);
        return true;
      }
    }

    registerProcessor("tapir-processor", TapIRProcessor);
  }

  const WORKLET_SOURCE =
    `"use strict";\n(${installTapIRProcessor})((${createTapIRRuntime})());\n`;

  const { globalAddress, callCount } = runtime;
  const WORKLET_START_TIMEOUT_MS     = 10000;
  const HEAP_START_WITHOUT_HEAP_BASE = 8 * 1024 * 1024;

  // The metadata lists the samplers as the graph declares them, which need not
  // be the order of the indices that the module binds them by.
  function samplerNamesByIndex(exports, count) {
    const memory = new Uint8Array(exports.memory.buffer);
    return Array.from({ length: count }, (_, index) => {
      const start = globalAddress(exports, `tapir_sampler_${index}_name`);
      const end = memory.indexOf(0, start);
      return new TextDecoder().decode(memory.subarray(start, end));
    });
  }

  // The events that are bound to MIDI notes, by the message that fires each, and
  // how many firings each keeps per block.
  function noteQueues(meta) {
    const queues = [];
    for (const e of meta.events || []) {
      const midi = e.midi && e.midi.type;
      if (midi !== "note_on" && midi !== "note_off") continue;
      const key = e.type === "void"   ? "fireEvent"       + e.void_index
                : e.type === "float"  ? "fireEventFloat"  + e.float_index
                : e.type === "int"    ? "fireEventInt"    + e.int_index
                : e.type === "struct" ? "fireEventStruct" + e.int_index
                : null;
      if (key) queues.push({ key, depth: Math.max(1, e.queue || 1) });
    }
    return queues;
  }

  async function fetchOrThrow(url) {
    const response = await fetch(url);
    if (!response.ok)
      throw new Error(`Failed to fetch ${url}: ${response.status}`);
    return response;
  }

  class Tapdeck {
    constructor(instance, meta, heapState, wasmModule) {
      this._instance = instance;
      this.meta = meta;
      this._heapState = heapState;
      this._wasmModule = wasmModule || null;
      this._wasmBytes = null;

      const e = instance.exports;
      this._memory    = e.memory;
      this._process   = e.tapir_process;
      this._blockSize = e.tapir_block_size();
      this._numParams = e.tapir_num_params();
      this._outputPtr = globalAddress(e, "tapir_output");
      this._paramsPtr = globalAddress(e, "tapir_params");

      this._numParamsI32 = callCount(e, "tapir_num_params_i32");
      this._paramsI32Ptr = globalAddress(e, "tapir_params_i32");

      this._numEvents       = callCount(e, "tapir_num_events");
      this._numEventsF32    = callCount(e, "tapir_num_events_f32");
      this._numEventsI32    = callCount(e, "tapir_num_events_i32");
      this._fireEvent       = e.tapir_fire_event        || null;
      this._fireEventF32    = e.tapir_fire_event_float  || null;
      this._fireEventI32    = e.tapir_fire_event_int    || null;
      this._fireEventStruct = e.tapir_fire_event_struct || null;

      this._numMeters    = callCount(e, "tapir_num_meters");
      this._numMetersI32 = callCount(e, "tapir_num_meters_i32");
      this._metersPtr    = globalAddress(e, "tapir_meters");
      this._metersI32Ptr = globalAddress(e, "tapir_meters_i32");

      this._numSamplers        = callCount(e, "tapir_num_audio");
      this._bindSamplerByIndex = e.tapir_bind_audio_by_index || null;
      this._samplerNames       = samplerNamesByIndex(e, this._numSamplers);

      this._isStablePtr           = globalAddress(e, "tapir_is_stable");
      this._unstableCheckIdxPtr   = globalAddress(e, "tapir_unstable_check_idx");
      this._instabilityCheckCount = callCount(e, "tapir_instability_check_count");

      this._bindVisualizerExports(e);

      this._audioCtx    = null;
      this._workletNode = null;
      this._workletReady = false;
      this._startAbort  = null;
      this._starting    = false;
      this._vizCache    = new Map();
      this._samplerData = new Map();
      this._running     = false;
    }

    _bindVisualizerExports(e) {
      this._numVisualizers = runtime.countVisualizers(e);
      this._hasVisualizer  = this._numVisualizers > 0;
      this._tapir_visualize     = e.tapir_visualize  || null;
      this._tapir_viz_width_fn  = e.tapir_viz_width  || null;
      this._tapir_viz_height_fn = e.tapir_viz_height || null;
      this._vizW = this._hasVisualizer && e.tapir_viz_width  ? e.tapir_viz_width(0)  : 0;
      this._vizH = this._hasVisualizer && e.tapir_viz_height ? e.tapir_viz_height(0) : 0;
      this._vizOutputPtr = globalAddress(e, "tapir_viz_output");
      this._vizRgba8Fn   = e.tapir_visualize_rgba8 || null;
      this._vizRgba8Ptr  = globalAddress(e, "tapir_viz_output_rgba8");
      this._vizSnapLoad  = e.tapir_viz_snapshot_load || null;
      this._vizSnapPtr   = globalAddress(e, "tapir_viz_snapshot");
      this._vizSnapSize  = callCount(e, "tapir_viz_snapshot_size");
      this._vizOffThread = !!(this._vizRgba8Fn && this._vizRgba8Ptr &&
                              this._vizSnapLoad && this._vizSnapPtr &&
                              this._vizSnapSize > 0);
    }

    get blockSize() { return this._blockSize; }
    get numParams() { return this._numParams; }
    get numParamsI32() { return this._numParamsI32; }
    get numSamplers() { return this._numSamplers; }
    get samplerNames() { return this._samplerNames; }
    get numVisualizers() { return this._numVisualizers; }
    get hasVisualizer() { return this._hasVisualizer; }
    get vizWidth()  { return this._vizW; }
    get vizHeight() { return this._vizH; }
    get numEvents()    { return this._numEvents; }
    get numEventsF32() { return this._numEventsF32; }
    get numEventsI32() { return this._numEventsI32; }
    get numMeters()    { return this._numMeters; }
    get numMetersI32() { return this._numMetersI32; }

    _postToWorklet(message, transfer = []) {
      if (this._workletNode && this._workletReady)
        this._workletNode.port.postMessage(message, transfer);
    }

    _floatAt(ptr, idx) {
      return new Float32Array(this._memory.buffer)[(ptr >> 2) + idx];
    }

    _intAt(ptr, idx) {
      return new Int32Array(this._memory.buffer)[(ptr >> 2) + idx];
    }

    setParam(idx, value) {
      if (idx < 0 || idx >= this._numParams) return;
      new Float32Array(this._memory.buffer)[(this._paramsPtr >> 2) + idx] = value;
      this._postToWorklet({ type: "setParam", idx, value });
    }

    getParam(idx) {
      if (idx < 0 || idx >= this._numParams) return 0;
      return this._floatAt(this._paramsPtr, idx);
    }

    setParamInt(idx, value) {
      if (idx < 0 || idx >= this._numParamsI32) return;
      new Int32Array(this._memory.buffer)[(this._paramsI32Ptr >> 2) + idx] = value | 0;
      this._postToWorklet({ type: "setParamInt", idx, value: value | 0 });
    }

    getParamInt(idx) {
      if (idx < 0 || idx >= this._numParamsI32) return 0;
      return this._intAt(this._paramsI32Ptr, idx);
    }

    getMeter(idx) {
      if (idx < 0 || idx >= this._numMeters || !this._metersPtr) return 0;
      return this._floatAt(this._metersPtr, idx);
    }

    getMeterInt(idx) {
      if (idx < 0 || idx >= this._numMetersI32 || !this._metersI32Ptr) return 0;
      return this._intAt(this._metersI32Ptr, idx);
    }

    getLineMeter(meter, line) {
      const start = this._lineMeterStart, values = this._lineMeterValues;
      if (!start || !values || meter < 0 || meter + 1 >= start.length) return 0;
      const at = start[meter] + line;
      return line >= 0 && at < start[meter + 1] ? values[at] : 0;
    }

    fireEvent(idx, sampleOffset = 0) {
      if (idx < 0 || idx >= this._numEvents) return;
      sampleOffset = sampleOffset | 0;
      if (this._fireEvent) this._fireEvent(idx, sampleOffset);
      this._postToWorklet({ type: "fireEvent", idx, sampleOffset });
    }

    fireEventFloat(idx, sampleOffset, value) {
      if (idx < 0 || idx >= this._numEventsF32) return;
      sampleOffset = sampleOffset | 0;
      value = +value;
      if (this._fireEventF32) this._fireEventF32(idx, sampleOffset, value);
      this._postToWorklet({ type: "fireEventFloat", idx, sampleOffset, value });
    }

    fireEventInt(idx, sampleOffset, value) {
      if (idx < 0 || idx >= this._numEventsI32) return;
      sampleOffset = sampleOffset | 0;
      value = value | 0;
      if (this._fireEventI32) this._fireEventI32(idx, sampleOffset, value);
      this._postToWorklet({ type: "fireEventInt", idx, sampleOffset, value });
    }

    fireEventStruct(idx, sampleOffset, bytes) {
      if (!this._fireEventStruct && !(this._workletNode && this._workletReady)) return;
      const byteLen = bytes.byteLength;
      if (byteLen <= 0 || byteLen > runtime.MAX_EVENT_STRUCT_BYTES) return;
      sampleOffset = sampleOffset | 0;
      if (this._fireEventStruct) {
        const heapState = this._heapState;
        if (!runtime.heapFits(heapState, byteLen))
          throw new RangeError(runtime.arenaExhausted(
            heapState, " in fireEventStruct", byteLen + " bytes"));
        if (!runtime.growMemoryTo(this._memory, heapState.ptr + byteLen))
          throw new Error("[tapir] failed to grow WASM memory for fireEventStruct");
        const ptr = runtime.bumpHeap(heapState, byteLen);
        new Uint8Array(this._memory.buffer, ptr, byteLen).set(bytes);
        this._fireEventStruct(idx | 0, sampleOffset, BigInt(ptr), byteLen);
      }
      if (this._workletNode && this._workletReady) {
        const copy = bytes.slice();
        this._postToWorklet(
          { type: "fireEventStruct", idx, sampleOffset, bytes: copy },
          [copy.buffer]);
      }
    }

    createEventButton(idx, label, container) {
      const evMeta  = (this.meta.events || [])[idx];
      const btnLabel = label
        || (evMeta && evMeta.name ? evMeta.name : "Trigger");
      const btn = document.createElement("button");
      btn.textContent = btnLabel;
      btn.addEventListener("click", () => this.fireEvent(idx, 0));
      if (container) container.appendChild(btn);
      return btn;
    }

    checkInstability() {
      if (this._workletNode) return null;
      const instability = runtime.findInstability(
        this._instance.exports, this._memory, this._isStablePtr,
        this._unstableCheckIdxPtr);
      if (!instability) return null;
      const params = [];
      for (let i = 0; i < this._numParams; i++) params.push(this.getParam(i));
      return { ...instability, params };
    }

    _requireSamplerSlot(idx) {
      if (idx < 0 || idx >= this._numSamplers)
        throw new RangeError(
          `Sampler index ${idx} out of range (0–${this._numSamplers - 1})`
        );
      if (!this._bindSamplerByIndex)
        throw new Error("tapir_bind_audio_by_index not exported by this WASM module");
    }

    async bindSamplerFromUrl(idx, url) {
      const resp = await fetch(url);
      if (!resp.ok)
        throw new Error(`Failed to fetch sampler WAV ${url}: ${resp.status}`);
      const arrayBuffer = await resp.arrayBuffer();
      this.bindSamplerFromArrayBuffer(idx, arrayBuffer);
    }

    bindSamplerFromArrayBuffer(idx, arrayBuffer) {
      this._requireSamplerSlot(idx);
      this.bindSamplerFromFloat32(idx, decodeWavToFloat32(arrayBuffer));
    }

    bindSamplerFromFloat32(idx, samples) {
      this._requireSamplerSlot(idx);
      this._samplerData.set(idx, samples);
      if (this._workletReady) this._sendSampler(idx, samples);
    }

    _sendSampler(idx, samples) {
      const copy = samples.slice();
      this._postToWorklet({ type: "bindSampler", idx, samples: copy },
                          [copy.buffer]);
    }

    async start() {
      if (this._running || this._starting) return;
      this._stopRequested = false;
      if (!this._wasmBytes)
        throw new Error("[tapir] No WASM bytes available for AudioWorklet. " +
          "Ensure Tapdeck.create() was used to construct this player.");

      this._starting = true;
      try {
        await this._startInternal();
      } catch (e) {
        this._startAbort = null;
        this._closeAudio();
        throw e;
      } finally {
        this._starting = false;
      }
    }

    _closeAudio() {
      if (this._workletNode) {
        this._workletNode.port.onmessage = null;
        this._workletNode.disconnect();
        this._workletNode  = null;
        this._workletReady = false;
      }
      if (this._audioCtx) {
        this._audioCtx.close();
        this._audioCtx = null;
      }
    }

    async _startInternal() {
      const sampleRate = this.meta.sample_rate || 48000;
      const channels   = this.meta.channels    || 1;

      this._audioCtx = new (window.AudioContext || window.webkitAudioContext)(
        { sampleRate }
      );

      const checkAborted = () => {
        if (this._stopRequested)
          throw new Error("[tapir] start() aborted by stop()");
      };

      await this._audioCtx.resume();
      checkAborted();

      await this._loadWorklet();
      checkAborted();

      const workletNode = new AudioWorkletNode(this._audioCtx, "tapir-processor", {
        numberOfInputs:     0,
        numberOfOutputs:    1,
        outputChannelCount: [channels],
      });

      workletNode.connect(this._audioCtx.destination);
      this._workletNode = workletNode;

      await this._waitUntilWorkletReady(workletNode, this._initMessage(channels));
      this._running = true;
    }

    async _loadWorklet() {
      const blob = new Blob([WORKLET_SOURCE], { type: "application/javascript" });
      const blobUrl = URL.createObjectURL(blob);
      try {
        await this._audioCtx.audioWorklet.addModule(blobUrl);
      } finally {
        URL.revokeObjectURL(blobUrl);
      }
    }

    _initMessage(channels) {
      const initialParams = [];
      for (let i = 0; i < this._numParams; i++)
        initialParams.push(this.getParam(i));
      const initialParamsI32 = [];
      for (let i = 0; i < this._numParamsI32; i++)
        initialParamsI32.push(this.getParamInt(i));
      return {
        type:         "init",
        wasmBytes:    this._wasmBytes,
        heapPtr:      this._heapState.ptr,
        arenaSize:    this._arenaSize || DEFAULT_ARENA_BYTES,
        channels,
        outputPtr:    this._outputPtr,
        paramsPtr:    this._paramsPtr,
        paramsI32Ptr: this._paramsI32Ptr,
        initialParams,
        initialParamsI32,
        noteQueues:   noteQueues(this.meta),
        vizOffThread: this._vizOffThread,
      };
    }

    _waitUntilWorkletReady(workletNode, initMessage) {
      return new Promise((resolve, reject) => {
        const timeout = setTimeout(
          () => reject(new Error("[tapir] AudioWorklet initialization timed out")),
          WORKLET_START_TIMEOUT_MS
        );
        const settle = () => {
          clearTimeout(timeout);
          this._startAbort = null;
        };

        this._startAbort = () => {
          clearTimeout(timeout);
          reject(new Error("[tapir] start() aborted by stop()"));
        };

        workletNode.port.onmessage = (ev) => {
          const msg = ev.data;
          switch (msg.type) {
            case "hello":
              workletNode.port.postMessage(initMessage);
              break;
            case "ready":
              settle();
              this._workletReady = true;
              for (const [idx, samples] of this._samplerData)
                this._sendSampler(idx, samples);
              resolve();
              break;
            case "error":
              if (this._workletReady) {
                console.error("[tapir] AudioWorklet error: " + msg.message);
                break;
              }
              settle();
              reject(new Error("[tapir] AudioWorklet init failed: " + msg.message));
              break;
            default:
              this._onPlaybackMessage(msg);
          }
        };
      });
    }

    _onPlaybackMessage(msg) {
      switch (msg.type) {
        case "instability":
          console.error(
            "[tapir] INSTABILITY DETECTED in graph: '" +
            msg.graphName + "' (check index " + msg.checkIdx + ")"
          );
          this.stop();
          break;
        case "vizData":
          this._vizCache.set(msg.idx, new ImageData(
            new Uint8ClampedArray(msg.data), msg.width, msg.height));
          break;
        case "vizState":
          this._renderVizFromSnapshot(msg.idx, msg.data);
          break;
        case "lineMeterData":
          this._storeLineMeters(msg);
          break;
        case "meterData":
          this._storeMeters(msg);
          break;
      }
    }

    _storeLineMeters({ lines, values }) {
      this._lineMeterValues = new Float32Array(values);
      if (this._lineMeterStart && this._lineMeterStart.length === lines.length + 1)
        return;
      let start = 0;
      this._lineMeterStart = [0];
      for (const count of lines) this._lineMeterStart.push(start += count);
    }

    _storeMeters({ f32, i32 }) {
      if (f32 && this._metersPtr)
        new Float32Array(this._memory.buffer)
          .set(new Float32Array(f32), this._metersPtr >> 2);
      if (i32 && this._metersI32Ptr)
        new Int32Array(this._memory.buffer)
          .set(new Int32Array(i32), this._metersI32Ptr >> 2);
    }

    visualize(idx = 0) {
      if (!this._hasVisualizer) return null;
      if (idx < 0 || idx >= this._numVisualizers) return null;
      this._postToWorklet({ type: "visualize", idx });
      return this._vizCache.get(idx) || null;
    }

    _renderVizFromSnapshot(idx, data) {
      if (!this._vizOffThread || data.byteLength !== this._vizSnapSize) return;
      const heapBefore = this._heapState.ptr;
      try {
        new Uint8Array(this._memory.buffer, this._vizSnapPtr, this._vizSnapSize)
          .set(new Uint8Array(data));
        this._vizSnapLoad();
        this._vizRgba8Fn(idx);
      } catch (_err) {
        this._heapState.ptr = heapBefore;
        this._vizOffThread = false;
        if (this._workletNode)
          this._workletNode.port.postMessage({ type: "vizOnAudioThread" });
        return;
      }
      this._heapState.ptr = heapBefore;
      const w = this._tapir_viz_width_fn  ? (this._tapir_viz_width_fn(idx)  | 0) : 0;
      const h = this._tapir_viz_height_fn ? (this._tapir_viz_height_fn(idx) | 0) : 0;
      const bytes = w * h * 4;
      if (bytes <= 0 || this._vizRgba8Ptr + bytes > this._memory.buffer.byteLength)
        return;
      const u8 = new Uint8ClampedArray(this._memory.buffer, this._vizRgba8Ptr,
                                       bytes).slice();
      this._vizCache.set(idx, new ImageData(u8, w, h));
    }

    stop() {
      if (this._starting && !this._startAbort) {
        this._stopRequested = true;
        return;
      }
      if (!this._running && !this._startAbort) return;
      if (this._startAbort) {
        this._startAbort();
        this._startAbort = null;
      }
      this._closeAudio();
      this._running = false;
    }

    getAllocatorStats() {
      const h = this._heapState;
      const memBytes = this._memory ? this._memory.buffer.byteLength : 0;
      return {
        base:        h.base | 0,
        ptr:         h.ptr  | 0,
        end:         h.end  | 0,
        peak:        h.peak | 0,
        used:        (h.ptr  - h.base) | 0,
        capacity:    (h.end  - h.base) | 0,
        free:        (h.end  - h.ptr ) | 0,
        allocCount:  h.allocCount | 0,
        memoryBytes: memBytes,
        lastError:   h.lastError || null,
      };
    }

    // What a module needs under "env" besides memory: for hosts with a loader of
    // their own.
    static mathImports() {
      return runtime.mathImports();
    }

    static async create(wasmUrl, metaUrl, options) {
      if (!metaUrl) metaUrl = wasmUrl + ".tapirmeta";
      const requested = (options || {}).arenaSize;
      const arenaSize = typeof requested === "number" && requested > 0
        ? requested
        : DEFAULT_ARENA_BYTES;

      const meta      = await (await fetchOrThrow(metaUrl)).json();
      const wasmBytes = await (await fetchOrThrow(wasmUrl)).arrayBuffer();

      const heapState = runtime.makeHeapState(HEAP_START_WITHOUT_HEAP_BASE);
      const memState  = { memory: null };
      const { instance, module: wasmModule } = await WebAssembly.instantiate(
        wasmBytes, runtime.makeImports(heapState, memState, ""));

      if (instance.exports.__heap_base)
        heapState.ptr = instance.exports.__heap_base.value;
      memState.memory = instance.exports.memory || null;
      runtime.reserveArena(heapState, memState.memory, arenaSize);

      const player = new Tapdeck(instance, meta, heapState, wasmModule);
      player._wasmBytes = wasmBytes;
      player._arenaSize = arenaSize;
      player._applyDefaultParams();
      return player;
    }

    _applyDefaultParams() {
      let nextFloatIdx = 0, nextIntIdx = 0;
      for (const param of this.meta.parameters || []) {
        const value = param.default !== undefined ? param.default : 0;
        if ((param.type || "float") === "float")
          this.setParam(
            param.float_index !== undefined ? param.float_index : nextFloatIdx++,
            value);
        else
          this.setParamInt(
            param.int_index !== undefined ? param.int_index : nextIntIdx++,
            value);
      }
    }
  }

  return Tapdeck;
});
