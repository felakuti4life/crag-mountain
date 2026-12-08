"use strict";

(function (root, factory) {
  if (typeof module !== "undefined" && module.exports) {
    module.exports = factory();
  } else {
    root.Tapdeck = factory();
  }
})(typeof globalThis !== "undefined" ? globalThis : this, function () {

  const DEFAULT_ARENA_BYTES = 256 * 1024 * 1024;
  const WASM_PAGE_BYTES     = 65536;

  function growMemoryTo(memory, requiredBytes) {
    const have = memory.buffer.byteLength;
    if (have >= requiredBytes) return have;
    const pages = Math.ceil((requiredBytes - have) / WASM_PAGE_BYTES);
    const prev  = memory.grow(pages);
    if (prev < 0)
      throw new Error(
        `[tapir] Unable to grow WASM memory by ${pages} pages ` +
        `(${(pages * WASM_PAGE_BYTES) >> 20} MiB) to satisfy arena size`
      );
    return memory.buffer.byteLength;
  }

  function makeTapIRImports(heapState, memState) {
    return {
      env: {
        malloc(size) {
          const sz = typeof size === "bigint" ? Number(size) : size;
          if (!Number.isFinite(sz) || sz < 0) {
            const msg = "[tapir] malloc: invalid size " + size;
            heapState.lastError = msg;
            throw new RangeError(msg);
          }
          const aligned = (sz + 7) & ~7;
          const ptr     = heapState.ptr;
          const next    = ptr + aligned;
          if (heapState.end && next > heapState.end) {
            const msg =
              "[tapir] arena exhausted: requested " + sz +
              " bytes (aligned " + aligned + "), have " +
              (heapState.end - ptr) + " bytes free of " +
              (heapState.end - heapState.base) +
              " byte arena. Increase via Tapdeck.create(" +
              "wasmUrl, metaUrl, { arenaSize: <bytes> }).";
            heapState.lastError = msg;
            throw new RangeError(msg);
          }
          heapState.ptr        = next;
          heapState.allocCount = (heapState.allocCount | 0) + 1;
          if (next > (heapState.peak | 0)) heapState.peak = next;
          return ptr;
        },
        free(_ptr) { },

        memset(dst, val, size) {
          const n = typeof size === "bigint" ? Number(size) : size;
          const d = typeof dst  === "bigint" ? Number(dst)  : dst;
          if (memState.memory && n > 0)
            new Uint8Array(memState.memory.buffer, d, n).fill(val & 0xff);
          return dst;
        },
        memcpy(dst, src, size) {
          const n  = typeof size === "bigint" ? Number(size) : size;
          const d  = typeof dst  === "bigint" ? Number(dst)  : dst;
          const s  = typeof src  === "bigint" ? Number(src)  : src;
          if (memState.memory && n > 0) {
            const mem = new Uint8Array(memState.memory.buffer);
            mem.copyWithin(d, s, s + n);
          }
          return dst;
        },
        memmove(dst, src, size) {
          const n  = typeof size === "bigint" ? Number(size) : size;
          const d  = typeof dst  === "bigint" ? Number(dst)  : dst;
          const s  = typeof src  === "bigint" ? Number(src)  : src;
          if (memState.memory && n > 0) {
            const mem = new Uint8Array(memState.memory.buffer);
            mem.copyWithin(d, s, s + n);
          }
          return dst;
        },

        sinf: Math.sin.bind(Math),
        cosf: Math.cos.bind(Math),
        tanf: Math.tan.bind(Math),
        asinf: Math.asin.bind(Math),
        acosf: Math.acos.bind(Math),
        atanf: Math.atan.bind(Math),
        atan2f: Math.atan2.bind(Math),
        sqrtf: Math.sqrt.bind(Math),
        cbrtf: Math.cbrt.bind(Math),
        expf: Math.exp.bind(Math),
        exp2f: Math.pow.bind(Math, 2),
        expm1f: Math.expm1.bind(Math),
        logf: Math.log.bind(Math),
        log2f: Math.log2.bind(Math),
        log10f: Math.log10.bind(Math),
        log1pf: Math.log1p.bind(Math),
        powf: Math.pow.bind(Math),
        fabsf: Math.abs.bind(Math),
        floorf: Math.floor.bind(Math),
        ceilf: Math.ceil.bind(Math),
        truncf: Math.trunc.bind(Math),
        roundf: Math.round.bind(Math),
        fmodf: (a, b) => a - Math.trunc(a / b) * b,
        remainderf: (a, b) => a - Math.round(a / b) * b,
        fminf: Math.min.bind(Math),
        fmaxf: Math.max.bind(Math),
        fmaf: (x, y, z) => x * y + z,
        hypotf: Math.hypot.bind(Math),
        copysignf: (mag, sgn) => Math.abs(mag) * (sgn < 0 || (sgn === 0 && (1/sgn) === -Infinity) ? -1 : 1),
        sinhf: Math.sinh.bind(Math),
        coshf: Math.cosh.bind(Math),
        tanhf: Math.tanh.bind(Math),
        asinhf: Math.asinh.bind(Math),
        acoshf: Math.acosh.bind(Math),
        atanhf: Math.atanh.bind(Math),

        sin: Math.sin.bind(Math),
        cos: Math.cos.bind(Math),
        tan: Math.tan.bind(Math),
        asin: Math.asin.bind(Math),
        acos: Math.acos.bind(Math),
        atan: Math.atan.bind(Math),
        atan2: Math.atan2.bind(Math),
        sqrt: Math.sqrt.bind(Math),
        cbrt: Math.cbrt.bind(Math),
        exp: Math.exp.bind(Math),
        exp2: Math.pow.bind(Math, 2),
        expm1: Math.expm1.bind(Math),
        log: Math.log.bind(Math),
        log2: Math.log2.bind(Math),
        log10: Math.log10.bind(Math),
        log1p: Math.log1p.bind(Math),
        pow: Math.pow.bind(Math),
        fabs: Math.abs.bind(Math),
        floor: Math.floor.bind(Math),
        ceil: Math.ceil.bind(Math),
        trunc: Math.trunc.bind(Math),
        round: Math.round.bind(Math),
        fmod: (a, b) => a - Math.trunc(a / b) * b,
        remainder: (a, b) => a - Math.round(a / b) * b,
        fmin: Math.min.bind(Math),
        fmax: Math.max.bind(Math),
        fma: (x, y, z) => x * y + z,
        hypot: Math.hypot.bind(Math),
        copysign: (mag, sgn) => Math.abs(mag) * (sgn < 0 || (sgn === 0 && (1/sgn) === -Infinity) ? -1 : 1),
        sinh: Math.sinh.bind(Math),
        cosh: Math.cosh.bind(Math),
        tanh: Math.tanh.bind(Math),
        asinh: Math.asinh.bind(Math),
        acosh: Math.acosh.bind(Math),
        atanh: Math.atanh.bind(Math),

        tapir_rt_lambert_w(x) {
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
        },
      },
    };
  }

  function decodeWavToFloat32(buf) {
    const dv = new DataView(buf);

    if (dv.getUint32(0, false) !== 0x52494646)
      throw new Error("Not a RIFF file");
    if (dv.getUint32(8, false) !== 0x57415645)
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

      if (chunkId === 0x666d7420) {
        audioFormat   = dv.getUint16(pos,      true);
        bitsPerSample = dv.getUint16(pos + 14, true);
      } else if (chunkId === 0x64617461) {
        dataOffset = pos;
        dataSize   = Math.min(chunkSz, buf.byteLength - pos);
        break;
      }
      pos += chunkSz + (chunkSz & 1);
    }

    if (!dataOffset)
      throw new Error("No data chunk found in WAV");
    if (!((audioFormat === 3 && bitsPerSample === 32) ||
          (audioFormat === 1 && bitsPerSample === 16)))
      throw new Error(
        `Unsupported WAV format: audioFormat=${audioFormat}, bits=${bitsPerSample}`
      );

    const bytesPerSample = bitsPerSample >>> 3;
    const totalSamples   = Math.floor(dataSize / bytesPerSample);
    const out            = new Float32Array(totalSamples);

    if (audioFormat === 3) {
      for (let i = 0; i < totalSamples; i++)
        out[i] = dv.getFloat32(dataOffset + i * 4, true);
    } else {
      for (let i = 0; i < totalSamples; i++)
        out[i] = dv.getInt16(dataOffset + i * 2, true) / 32767.0;
    }

    return out;
  }

  const _TAPIR_WORKLET_CODE = `"use strict";

// Identical import-object builder to makeTapIRImports on the main thread.
// Duplicated here because the worklet scope cannot access the outer factory.
function _makeTapIRWorkletImports(heapState, memState) {
  return {
    env: {
      // Bounded, instrumented bump allocator (mirror of makeTapIRImports on
      // the main thread).  Throws a JS error when the arena is exhausted
      // so the caller sees a clear "arena exhausted" message instead of a
      // wasm "RuntimeError: index out of bounds" from a downstream load.
      malloc(size) {
        const sz      = typeof size === "bigint" ? Number(size) : size;
        if (!Number.isFinite(sz) || sz < 0) {
          const msg = "[tapir] malloc: invalid size " + size;
          heapState.lastError = msg;
          throw new RangeError(msg);
        }
        const aligned = (sz + 7) & ~7;
        const ptr     = heapState.ptr;
        const next    = ptr + aligned;
        if (heapState.end && next > heapState.end) {
          const msg =
            "[tapir] arena exhausted in AudioWorklet: requested " + sz +
            " bytes (aligned " + aligned + "), have " +
            (heapState.end - ptr) + " bytes free of " +
            (heapState.end - heapState.base) +
            " byte arena. Increase via Tapdeck.create(" +
            "wasmUrl, metaUrl, { arenaSize: <bytes> }).";
          heapState.lastError = msg;
          throw new RangeError(msg);
        }
        heapState.ptr        = next;
        heapState.allocCount = (heapState.allocCount | 0) + 1;
        if (next > (heapState.peak | 0)) heapState.peak = next;
        return ptr;
      },
      free(_ptr) {},
      memset(dst, val, size) {
        const n = typeof size === "bigint" ? Number(size) : size;
        const d = typeof dst  === "bigint" ? Number(dst)  : dst;
        if (memState.memory && n > 0)
          new Uint8Array(memState.memory.buffer, d, n).fill(val & 0xff);
        return dst;
      },
      memcpy(dst, src, size) {
        const n = typeof size === "bigint" ? Number(size) : size;
        const d = typeof dst  === "bigint" ? Number(dst)  : dst;
        const s = typeof src  === "bigint" ? Number(src)  : src;
        if (memState.memory && n > 0)
          new Uint8Array(memState.memory.buffer).copyWithin(d, s, s + n);
        return dst;
      },
      memmove(dst, src, size) {
        const n = typeof size === "bigint" ? Number(size) : size;
        const d = typeof dst  === "bigint" ? Number(dst)  : dst;
        const s = typeof src  === "bigint" ? Number(src)  : src;
        if (memState.memory && n > 0)
          new Uint8Array(memState.memory.buffer).copyWithin(d, s, s + n);
        return dst;
      },
      sinf: Math.sin.bind(Math),   cosf: Math.cos.bind(Math),
      tanf: Math.tan.bind(Math),   asinf: Math.asin.bind(Math),
      acosf: Math.acos.bind(Math), atanf: Math.atan.bind(Math),
      atan2f: Math.atan2.bind(Math), sqrtf: Math.sqrt.bind(Math),
      cbrtf: Math.cbrt.bind(Math), expf: Math.exp.bind(Math),
      exp2f: Math.pow.bind(Math, 2), expm1f: Math.expm1.bind(Math),
      logf: Math.log.bind(Math),   log2f: Math.log2.bind(Math),
      log10f: Math.log10.bind(Math), log1pf: Math.log1p.bind(Math),
      powf: Math.pow.bind(Math),   fabsf: Math.abs.bind(Math),
      floorf: Math.floor.bind(Math), ceilf: Math.ceil.bind(Math),
      truncf: Math.trunc.bind(Math), roundf: Math.round.bind(Math),
      fmodf:      (a, b) => a - Math.trunc(a / b) * b,
      remainderf: (a, b) => a - Math.round(a / b) * b,
      fminf: Math.min.bind(Math),  fmaxf: Math.max.bind(Math),
      fmaf: (x, y, z) => x * y + z,
      hypotf: Math.hypot.bind(Math),
      copysignf: (mag, sgn) => Math.abs(mag) * (sgn < 0 || (sgn === 0 && (1/sgn) === -Infinity) ? -1 : 1),
      sinhf: Math.sinh.bind(Math), coshf: Math.cosh.bind(Math),
      tanhf: Math.tanh.bind(Math), asinhf: Math.asinh.bind(Math),
      acoshf: Math.acosh.bind(Math), atanhf: Math.atanh.bind(Math),
      sin: Math.sin.bind(Math),    cos: Math.cos.bind(Math),
      tan: Math.tan.bind(Math),    asin: Math.asin.bind(Math),
      acos: Math.acos.bind(Math),  atan: Math.atan.bind(Math),
      atan2: Math.atan2.bind(Math), sqrt: Math.sqrt.bind(Math),
      cbrt: Math.cbrt.bind(Math),  exp: Math.exp.bind(Math),
      exp2: Math.pow.bind(Math, 2), expm1: Math.expm1.bind(Math),
      log: Math.log.bind(Math),    log2: Math.log2.bind(Math),
      log10: Math.log10.bind(Math), log1p: Math.log1p.bind(Math),
      pow: Math.pow.bind(Math),    fabs: Math.abs.bind(Math),
      floor: Math.floor.bind(Math), ceil: Math.ceil.bind(Math),
      trunc: Math.trunc.bind(Math), round: Math.round.bind(Math),
      fmod:      (a, b) => a - Math.trunc(a / b) * b,
      remainder: (a, b) => a - Math.round(a / b) * b,
      fmin: Math.min.bind(Math),   fmax: Math.max.bind(Math),
      fma: (x, y, z) => x * y + z,
      hypot: Math.hypot.bind(Math),
      copysign: (mag, sgn) => Math.abs(mag) * (sgn < 0 || (sgn === 0 && (1/sgn) === -Infinity) ? -1 : 1),
      sinh: Math.sinh.bind(Math),  cosh: Math.cosh.bind(Math),
      tanh: Math.tanh.bind(Math),  asinh: Math.asinh.bind(Math),
      acosh: Math.acosh.bind(Math), atanh: Math.atanh.bind(Math),

      // TapIR runtime helper — see top of this file for full notes.
      tapir_rt_lambert_w(x) {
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
      },
    },
  };
}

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
    this._heapState        = { ptr: 0 };
    this._fireEventFn      = null;
    this._fireEventF32Fn   = null;
    this._fireEventI32Fn   = null;
    this._fireEventStructFn = null;
    this._bindSamplerFn    = null;
    this._isStablePtr      = 0;
    this._unstableCheckIdxPtr = 0;
    this._vizFn            = null;
    this._vizOutputPtr     = 0;
    this._vizWidthFn       = null;
    this._vizHeightFn      = null;
    this._numVisualizers   = 0;
    this._vizDisabled      = new Set();
    this.port.onmessage    = (ev) => { this._onMessage(ev.data); };
    // Announce that the processor is constructed and its port is listening.
    // Chromium/Edge do NOT reliably deliver a message posted to the node's
    // port before the processor exists on the render thread — such a message
    // is silently dropped — so the main thread waits for this "hello" before
    // posting the heavy "init" payload (WASM module + seed params).  Firefox
    // queues the early message correctly, but the handshake is harmless there.
    // See _startInternal().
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
      case "visualize":
        this._handleVisualize(msg.idx);
        break;
      case "vizOnAudioThread":
        // The main thread could not render from a snapshot; go back to
        // rendering here.
        this._vizOffThread = false;
        break;
    }
  }

  async _handleInit(msg) {
    const { wasmBytes, heapPtr, channels,
            outputPtr, paramsPtr, paramsI32Ptr,
            initialParams, initialParamsI32,
            arenaSize } = msg;

    this._channels      = channels;
    // Re-initialize the arena state.  Bounds are populated below once
    // __heap_base is known; until then seed ptr from the main thread's value.
    this._heapState.ptr        = heapPtr;
    this._heapState.base       = heapPtr;
    this._heapState.end        = 0; // disabled until base + arenaSize is fixed
    this._heapState.peak       = heapPtr;
    this._heapState.allocCount = 0;
    this._heapState.lastError  = null;

    const heapState = this._heapState;
    const memState  = { memory: null };
    const imports   = _makeTapIRWorkletImports(heapState, memState);

    // Compile + instantiate from the raw bytes inside the worklet.  Passing a
    // BufferSource (not a Module) returns { module, instance }; we only need
    // the instance.  This is the cross-engine-safe path (Chromium/Edge cannot
    // receive a WebAssembly.Module over the AudioWorklet port).
    const { instance: inst } = await WebAssembly.instantiate(wasmBytes, imports);
    this._instance = inst;
    const e = inst.exports;

    memState.memory    = e.memory;
    this._memory       = e.memory;
    this._process      = e.tapir_process;
    this._blockSize    = e.tapir_block_size();

    // Honor the compiled __heap_base so the bump allocator doesn't collide
    // with WASM static data.
    if (e.__heap_base) heapState.ptr = e.__heap_base.value;

    // Establish the arena bounds and pre-grow linear memory so the entire
    // arena is backed before any malloc happens.  This prevents the wasm
    // module from trapping with "RuntimeError: index out of bounds" when a
    // large sampler payload pushes the bump pointer past the initial
    // memory size.
    const requestedArena = (typeof arenaSize === "number" && arenaSize > 0)
      ? arenaSize
      : ${DEFAULT_ARENA_BYTES};
    heapState.base = heapState.ptr;
    heapState.end  = heapState.base + requestedArena;
    heapState.peak = heapState.ptr;
    {
      const have = e.memory.buffer.byteLength;
      if (heapState.end > have) {
        const pages = Math.ceil((heapState.end - have) / 65536);
        const prev  = e.memory.grow(pages);
        if (prev < 0)
          throw new Error(
            "[tapir] AudioWorklet: failed to grow WASM memory by " + pages +
            " pages for " + (requestedArena >> 20) + " MiB arena"
          );
      }
    }

    this._outputPtr    = e.tapir_output    ? e.tapir_output.value    : outputPtr;
    this._paramsPtr    = e.tapir_params    ? e.tapir_params.value    : paramsPtr;
    this._paramsI32Ptr = e.tapir_params_i32 ? e.tapir_params_i32.value : paramsI32Ptr;

    this._fireEventFn    = e.tapir_fire_event        || null;
    this._fireEventF32Fn = e.tapir_fire_event_float  || null;
    this._fireEventI32Fn = e.tapir_fire_event_int    || null;
    this._fireEventStructFn = e.tapir_fire_event_struct || null;
    this._bindSamplerFn  = e.tapir_bind_audio_by_index || null;

    this._isStablePtr         = e.tapir_is_stable          ? e.tapir_is_stable.value          : 0;
    this._unstableCheckIdxPtr = e.tapir_unstable_check_idx ? e.tapir_unstable_check_idx.value : 0;

    this._vizFn        = e.tapir_visualize  || null;
    this._vizOutputPtr = e.tapir_viz_output ? e.tapir_viz_output.value : 0;
    // tapir_visualize_rgba8 renders and converts to 8-bit RGBA inside the
    // module; absent from binaries built before it existed.
    this._vizRgba8Fn   = e.tapir_visualize_rgba8  || null;
    this._vizRgba8Ptr  = e.tapir_viz_output_rgba8 ? e.tapir_viz_output_rgba8.value : 0;
    this._vizWidthFn   = e.tapir_viz_width  || null;
    this._vizHeightFn  = e.tapir_viz_height || null;
    this._numVisualizers = e.tapir_num_visualizers ? e.tapir_num_visualizers()
                         : (e.tapir_has_visualizer && e.tapir_has_visualizer() !== 0 ? 1 : 0);
    // Snapshot of what the visualizers read (see tapir-generate-viz-snapshot).
    // When the module has it and the main thread asked for it, a "visualize"
    // request copies these few kilobytes out and the main thread renders;
    // rendering here would hold the audio thread for a whole frame.
    this._vizSnapSave  = e.tapir_viz_snapshot_save || null;
    this._vizSnapPtr   = e.tapir_viz_snapshot ? e.tapir_viz_snapshot.value : 0;
    this._vizSnapSize  = e.tapir_viz_snapshot_size ? e.tapir_viz_snapshot_size() : 0;
    this._vizOffThread = !!(msg.vizOffThread && this._vizSnapSave &&
                            this._vizSnapPtr && this._vizSnapSize > 0);

    this._metersPtr    = e.tapir_meters    ? e.tapir_meters.value    : 0;
    this._metersI32Ptr = e.tapir_meters_i32 ? e.tapir_meters_i32.value : 0;
    this._numMeters    = e.tapir_num_meters    ? e.tapir_num_meters()    : 0;
    this._numMetersI32 = e.tapir_num_meters_i32 ? e.tapir_num_meters_i32() : 0;
    // Line meters (tapir.line_meter): a value per line, e.g. per voice.  They
    // are posted as one flat array, each meter's lines after the last one's.
    this._getLineMeter = e.tapir_get_line_meter || null;
    this._lineMeterLines = [];
    const numLineMeters = this._getLineMeter && e.tapir_num_line_meters ? e.tapir_num_line_meters() : 0;
    for (let k = 0; k < numLineMeters; ++k)
      this._lineMeterLines.push(e.tapir_line_meter_lines ? e.tapir_line_meter_lines(k) : 0);
    this._lineMeterTotal = this._lineMeterLines.reduce((a, n) => a + n, 0);

    // Seed parameter values sent from the main thread.
    if (initialParams && this._paramsPtr) {
      const f32 = new Float32Array(this._memory.buffer);
      for (let i = 0; i < initialParams.length; i++)
        f32[(this._paramsPtr >> 2) + i] = initialParams[i];
    }
    if (initialParamsI32 && this._paramsI32Ptr) {
      const i32 = new Int32Array(this._memory.buffer);
      for (let i = 0; i < initialParamsI32.length; i++)
        i32[(this._paramsI32Ptr >> 2) + i] = initialParamsI32[i];
    }

    // process() tops the accumulator up one TapIR block at a time until it
    // holds a full render quantum (128 frames), so it must fit a quantum plus
    // one block; a smaller buffer can never reach the quantum and the fill
    // loop would not terminate.  (_blockSize is interleaved samples.)
    this._accumulator = new Float32Array(
      Math.max(this._blockSize * 4, 128 * this._channels + this._blockSize));
    this._accumFill   = 0;
    this._ready       = true;

    this.port.postMessage({ type: "ready" });
  }

  _setParam(idx, value) {
    if (!this._ready || !this._paramsPtr) return;
    new Float32Array(this._memory.buffer)[(this._paramsPtr >> 2) + idx] = value;
  }

  _setParamInt(idx, value) {
    if (!this._ready || !this._paramsI32Ptr) return;
    new Int32Array(this._memory.buffer)[(this._paramsI32Ptr >> 2) + idx] = value | 0;
  }

  _bindSampler({ idx, samples }) {
    if (!this._ready || !this._bindSamplerFn) return;
    const numSamples = samples.length;
    const byteLen    = numSamples * 4;
    const aligned    = (byteLen + 7) & ~7;
    const mem        = this._memory;
    const heapState  = this._heapState;
    const ptr        = heapState.ptr;
    const next       = ptr + aligned;
    if (heapState.end && next > heapState.end) {
      const msg =
        "[tapir] arena exhausted in AudioWorklet sampler bind: requested " +
        byteLen + " bytes (" + (byteLen >> 20) + " MiB), have " +
        (heapState.end - ptr) + " bytes free of " +
        (heapState.end - heapState.base) +
        " byte arena. Increase via Tapdeck.create(" +
        "wasmUrl, metaUrl, { arenaSize: <bytes> }).";
      heapState.lastError = msg;
      this.port.postMessage({ type: "error", message: msg });
      return;
    }
    if (next > mem.buffer.byteLength) {
      const pages = Math.ceil((next - mem.buffer.byteLength) / 65536);
      if (mem.grow(pages) < 0) {
        const msg = "[tapir] AudioWorklet: failed to grow memory for sampler";
        heapState.lastError = msg;
        this.port.postMessage({ type: "error", message: msg });
        return;
      }
    }
    heapState.ptr = next;
    if (next > (heapState.peak | 0)) heapState.peak = next;
    new Float32Array(mem.buffer, ptr, numSamples).set(samples);
    this._bindSamplerFn(idx, BigInt(ptr), numSamples);
  }

  _fireWorkletEventStruct({ idx, sampleOffset, bytes }) {
    if (!this._ready || !this._fireEventStructFn) return;
    const byteLen = bytes.byteLength;
    if (byteLen <= 0 || byteLen > 65536) return; // sanity check — struct payloads are small
    const aligned   = (byteLen + 7) & ~7;
    const mem       = this._memory;
    const heapState = this._heapState;
    const ptr       = heapState.ptr;
    const next      = ptr + aligned;
    if (heapState.end && next > heapState.end) {
      heapState.lastError =
        "[tapir] arena exhausted in AudioWorklet fireEventStruct";
      return;
    }
    if (next > mem.buffer.byteLength) {
      const pages = Math.ceil((next - mem.buffer.byteLength) / 65536);
      if (mem.grow(pages) < 0) return;
    }
    heapState.ptr = next;
    if (next > (heapState.peak | 0)) heapState.peak = next;
    new Uint8Array(mem.buffer, ptr, byteLen).set(bytes);
    this._fireEventStructFn(idx | 0, sampleOffset | 0, BigInt(ptr), byteLen);
  }

  _handleVisualize(idx) {
    if (!this._vizFn || !this._vizOutputPtr) return;
    idx = idx | 0;
    if (idx < 0 || idx >= this._numVisualizers) return;
    if (this._vizDisabled.has(idx)) return;
    if (this._vizOffThread) {
      this._vizSnapSave();
      const state = new Uint8Array(this._memory.buffer, this._vizSnapPtr,
                                   this._vizSnapSize).slice();
      this.port.postMessage({ type: "vizState", idx, data: state.buffer },
                            [state.buffer]);
      return;
    }
    // Save the bump-allocator pointer before calling tapir_visualize so that
    // any heap allocations made inside the visualizer (e.g. the multiview
    // canvas and sub-texture memrefs allocated via memref.alloc) are reclaimed
    // after each frame.  Without this, 14+ MiB of textures would accumulate
    // in the arena on every visualize call and exhaust WASM memory.
    const heapBefore = this._heapState.ptr;
    const useRgba8 = !!(this._vizRgba8Fn && this._vizRgba8Ptr);
    try {
      if (useRgba8) this._vizRgba8Fn(idx);
      else this._vizFn(idx);
    } catch (_err) {
      // A buggy visualizer implementation should not kill audio playback.
      // Disable this index for the rest of this worklet lifetime.
      // Restoring the heap pointer here is safe: heapBefore was captured
      // before the call so it is always ≤ the current ptr (the bump
      // allocator only moves forward).  Restoring it reclaims any partial
      // allocations that happened before the trap, leaving the arena in the
      // same state as before the call.
      this._heapState.ptr = heapBefore;
      this._vizDisabled.add(idx);
      return;
    }
    this._heapState.ptr = heapBefore;
    const w = this._vizWidthFn  ? (this._vizWidthFn(idx)  | 0) : 0;
    const h = this._vizHeightFn ? (this._vizHeightFn(idx) | 0) : 0;
    if (w === 0 || h === 0) return;
    const pixels = w * h * 4;
    const bytesNeeded = pixels * 4;
    if (pixels <= 0 || bytesNeeded <= 0) return;
    let u8;
    if (useRgba8) {
      // Already 8-bit: copy the bytes out of WASM memory (the copy is what
      // gets transferred below).
      const byteOffset = this._vizRgba8Ptr | 0;
      if ((byteOffset + pixels) > this._memory.buffer.byteLength) return;
      u8 = new Uint8ClampedArray(this._memory.buffer, byteOffset, pixels).slice();
    } else {
      const byteOffset = this._vizOutputPtr | 0;
      if ((byteOffset + bytesNeeded) > this._memory.buffer.byteLength) return;
      const f32 = new Float32Array(this._memory.buffer, byteOffset, pixels);
      u8 = new Uint8ClampedArray(pixels);
      for (let i = 0; i < pixels; i++)
        u8[i] = Math.round(Math.min(Math.max(f32[i], 0), 1) * 255);
    }
    // Transfer the backing ArrayBuffer to avoid a copy.
    this.port.postMessage(
      { type: "vizData", idx, data: u8.buffer, width: w, height: h },
      [u8.buffer]
    );
  }

  _checkInstability() {
    if (!this._isStablePtr) return null;
    const i32 = new Int32Array(this._memory.buffer);
    if (i32[this._isStablePtr >> 2] !== 0) return null;
    const checkIdx = this._unstableCheckIdxPtr
      ? i32[this._unstableCheckIdxPtr >> 2] : -1;
    let graphName = "<unknown>";
    if (checkIdx >= 0 && this._instance) {
      const nameSym    = "tapir_instability_" + checkIdx + "_name";
      const nameExport = this._instance.exports[nameSym];
      if (nameExport) {
        const nameOffset = nameExport.value;
        const u8         = new Uint8Array(this._memory.buffer);
        let   name       = "";
        for (let i = nameOffset; u8[i] !== 0 && i < nameOffset + 256; i++)
          name += String.fromCharCode(u8[i]);
        graphName = name;
      }
    }
    return { checkIdx, graphName };
  }

  process(_inputs, outputs) {
    if (!this._ready || outputs[0].length === 0) return true;

    const bufSize = outputs[0][0].length;   // typically 128 samples per quantum

    while (this._accumFill < bufSize * this._channels) {
      // Snapshot/restore the bump-allocator pointer around tapir_process so
      // that transient per-block memref.alloc allocations (whose paired
      // memref.dealloc lowers to a no-op free in this host) do not leak
      // across blocks.  Without this, the WASM linear memory fills up and
      // a memref store eventually traps with "RuntimeError: index out of
      // bounds".  Persistent state (sampler bindings, parameters, output
      // buffer) lives in static globals or in heap regions allocated
      // outside tapir_process, so it is unaffected by the restore.
      const heapBefore = this._heapState.ptr;
      this._process();
      this._heapState.ptr = heapBefore;

      // Post meter values to main thread every 8 blocks.
      if (this._numMeters > 0 || this._numMetersI32 > 0) {
        this._meterPostCounter = (this._meterPostCounter || 0) + 1;
        if (this._meterPostCounter >= 8) {
          this._meterPostCounter = 0;
          const f32Arr = this._metersPtr
            ? new Float32Array(this._memory.buffer, this._metersPtr, this._numMeters).slice()
            : new Float32Array(0);
          const i32Arr = this._metersI32Ptr
            ? new Int32Array(this._memory.buffer, this._metersI32Ptr, this._numMetersI32).slice()
            : new Int32Array(0);
          const f32Buf = f32Arr.buffer;
          const i32Buf = i32Arr.buffer;
          this.port.postMessage({ type: "meterData", f32: f32Buf, i32: i32Buf },
                                [f32Buf, i32Buf]);
        }
      }
      if (this._lineMeterTotal > 0) {
        this._lineMeterPostCounter = (this._lineMeterPostCounter || 0) + 1;
        if (this._lineMeterPostCounter >= 8) {
          this._lineMeterPostCounter = 0;
          const values = new Float32Array(this._lineMeterTotal);
          let at = 0;
          for (let k = 0; k < this._lineMeterLines.length; ++k)
            for (let line = 0; line < this._lineMeterLines[k]; ++line)
              values[at++] = this._getLineMeter(k, line);
          this.port.postMessage({ type: "lineMeterData", lines: this._lineMeterLines, values: values.buffer },
                                [values.buffer]);
        }
      }

      const instability = this._checkInstability();
      if (instability) {
        this.port.postMessage({ type: "instability", ...instability });
        this._ready = false;
        // Return false to signal the processor should be removed.
        return false;
      }

      // tapir_block_size() (this._blockSize) is the TOTAL interleaved sample
      // count of tapir_output (frames * channels), so the view length is
      // this._blockSize — NOT this._blockSize * channels.
      const view = new Float32Array(
        this._memory.buffer, this._outputPtr, this._blockSize
      );
      const needed = Math.min(view.length, this._accumulator.length - this._accumFill);
      if (needed <= 0) break;   // accumulator full (or empty block): never spin
      this._accumulator.set(view.subarray(0, needed), this._accumFill);
      this._accumFill += needed;
    }

    for (let ch = 0; ch < outputs[0].length; ch++) {
      const chData = outputs[0][ch];
      for (let i = 0; i < bufSize; i++)
        chData[i] = this._accumulator[i * this._channels + ch] || 0;
    }

    const consumed = bufSize * this._channels;
    this._accumulator.copyWithin(0, consumed);
    this._accumFill -= consumed;
    if (this._accumFill < 0) this._accumFill = 0;

    return true;
  }
}

registerProcessor("tapir-processor", TapIRProcessor);
`;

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
      this._outputPtr = e.tapir_output ? e.tapir_output.value : 0;
      this._paramsPtr = e.tapir_params ? e.tapir_params.value : 0;

      this._numParamsI32 = e.tapir_num_params_i32 ? e.tapir_num_params_i32() : 0;
      this._paramsI32Ptr = e.tapir_params_i32 ? e.tapir_params_i32.value : 0;

      this._numEvents     = e.tapir_num_events     ? e.tapir_num_events()     : 0;
      this._numEventsF32  = e.tapir_num_events_f32 ? e.tapir_num_events_f32() : 0;
      this._numEventsI32  = e.tapir_num_events_i32 ? e.tapir_num_events_i32() : 0;
      this._fireEvent     = e.tapir_fire_event      || null;
      this._fireEventF32  = e.tapir_fire_event_float || null;
      this._fireEventI32  = e.tapir_fire_event_int  || null;
      this._fireEventStruct = e.tapir_fire_event_struct || null;

      this._numMeters    = e.tapir_num_meters    ? e.tapir_num_meters()    : 0;
      this._numMetersI32 = e.tapir_num_meters_i32 ? e.tapir_num_meters_i32() : 0;
      this._metersPtr    = e.tapir_meters    ? e.tapir_meters.value    : 0;
      this._metersI32Ptr = e.tapir_meters_i32 ? e.tapir_meters_i32.value : 0;

      this._numSamplers = e.tapir_num_audio ? e.tapir_num_audio() : 0;
      this._bindSamplerByIndex = e.tapir_bind_audio_by_index || null;
      this._samplerNames = (meta.samplers || []).slice();

      this._isStablePtr         = e.tapir_is_stable ? e.tapir_is_stable.value : 0;
      this._unstableCheckIdxPtr = e.tapir_unstable_check_idx
                                    ? e.tapir_unstable_check_idx.value : 0;
      this._instabilityCheckCount =
          e.tapir_instability_check_count ? e.tapir_instability_check_count() : 0;

      this._numVisualizers = e.tapir_num_visualizers ? e.tapir_num_visualizers()
                           : (e.tapir_has_visualizer && e.tapir_has_visualizer() !== 0 ? 1 : 0);
      this._hasVisualizer  = this._numVisualizers > 0;
      this._vizW = this._hasVisualizer && e.tapir_viz_width  ? e.tapir_viz_width(0)  : 0;
      this._vizH = this._hasVisualizer && e.tapir_viz_height ? e.tapir_viz_height(0) : 0;
      this._vizOutputPtr = e.tapir_viz_output ? e.tapir_viz_output.value : 0;
      this._tapir_visualize = e.tapir_visualize || null;
      this._tapir_viz_width_fn  = e.tapir_viz_width  || null;
      this._tapir_viz_height_fn = e.tapir_viz_height || null;
      this._vizRgba8Fn   = e.tapir_visualize_rgba8 || null;
      this._vizRgba8Ptr  = e.tapir_viz_output_rgba8 ? e.tapir_viz_output_rgba8.value : 0;
      this._vizSnapLoad  = e.tapir_viz_snapshot_load || null;
      this._vizSnapPtr   = e.tapir_viz_snapshot ? e.tapir_viz_snapshot.value : 0;
      this._vizSnapSize  = e.tapir_viz_snapshot_size ? e.tapir_viz_snapshot_size() : 0;
      this._vizOffThread = !!(this._vizRgba8Fn && this._vizRgba8Ptr &&
                              this._vizSnapLoad && this._vizSnapPtr &&
                              this._vizSnapSize > 0);

      this._audioCtx    = null;
      this._workletNode = null;
      this._workletReady = false;
      this._startAbort  = null;
      this._starting    = false;
      this._vizCache    = new Map();
      this._samplerData = new Map();
      this._running     = false;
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

    setParam(idx, value) {
      if (idx < 0 || idx >= this._numParams) return;
      const view = new Float32Array(this._memory.buffer);
      view[(this._paramsPtr >> 2) + idx] = value;
      if (this._workletNode && this._workletReady)
        this._workletNode.port.postMessage({ type: "setParam", idx, value });
    }

    getParam(idx) {
      if (idx < 0 || idx >= this._numParams) return 0;
      const view = new Float32Array(this._memory.buffer);
      return view[(this._paramsPtr >> 2) + idx];
    }

    setParamInt(idx, value) {
      if (idx < 0 || idx >= this._numParamsI32) return;
      const view = new Int32Array(this._memory.buffer);
      view[(this._paramsI32Ptr >> 2) + idx] = value | 0;
      if (this._workletNode && this._workletReady)
        this._workletNode.port.postMessage({ type: "setParamInt", idx, value: value | 0 });
    }

    getParamInt(idx) {
      if (idx < 0 || idx >= this._numParamsI32) return 0;
      const view = new Int32Array(this._memory.buffer);
      return view[(this._paramsI32Ptr >> 2) + idx];
    }

    getMeter(idx) {
      if (idx < 0 || idx >= this._numMeters || !this._metersPtr) return 0;
      const view = new Float32Array(this._memory.buffer);
      return view[(this._metersPtr >> 2) + idx];
    }

    getLineMeter(meter, line) {
      const start = this._lineMeterStart, values = this._lineMeterValues;
      if (!start || !values || meter < 0 || meter + 1 >= start.length) return 0;
      const at = start[meter] + line;
      return line >= 0 && at < start[meter + 1] ? values[at] : 0;
    }

    getMeterInt(idx) {
      if (idx < 0 || idx >= this._numMetersI32 || !this._metersI32Ptr) return 0;
      const view = new Int32Array(this._memory.buffer);
      return view[(this._metersI32Ptr >> 2) + idx];
    }

    fireEvent(idx, sampleOffset = 0) {
      if (idx < 0 || idx >= this._numEvents) return;
      if (this._fireEvent) {
        this._fireEvent(idx, sampleOffset | 0);
      }
      if (this._workletNode && this._workletReady)
        this._workletNode.port.postMessage({ type: "fireEvent", idx, sampleOffset: sampleOffset | 0 });
    }

    fireEventFloat(idx, sampleOffset, value) {
      if (idx < 0 || idx >= this._numEventsF32) return;
      if (this._fireEventF32) {
        this._fireEventF32(idx, sampleOffset | 0, +value);
      }
      if (this._workletNode && this._workletReady)
        this._workletNode.port.postMessage({ type: "fireEventFloat", idx, sampleOffset: sampleOffset | 0, value: +value });
    }

    fireEventInt(idx, sampleOffset, value) {
      if (idx < 0 || idx >= this._numEventsI32) return;
      if (this._fireEventI32) {
        this._fireEventI32(idx, sampleOffset | 0, value | 0);
      }
      if (this._workletNode && this._workletReady)
        this._workletNode.port.postMessage({ type: "fireEventInt", idx, sampleOffset: sampleOffset | 0, value: value | 0 });
    }

    fireEventStruct(idx, sampleOffset, bytes) {
      if (!this._fireEventStruct && !(this._workletNode && this._workletReady)) return;
      const byteLen = bytes.byteLength;
      if (byteLen <= 0 || byteLen > 65536) return;
      if (this._fireEventStruct) {
        const mem       = this._memory;
        const aligned   = (byteLen + 7) & ~7;
        const heapState = this._heapState;
        const ptr       = heapState.ptr;
        const next      = ptr + aligned;
        if (heapState.end && next > heapState.end) {
          const msg =
            "[tapir] arena exhausted in fireEventStruct: requested " +
            byteLen + " bytes, have " + (heapState.end - ptr) +
            " bytes free of " + (heapState.end - heapState.base) +
            " byte arena. Increase via Tapdeck.create(" +
            "wasmUrl, metaUrl, { arenaSize: <bytes> }).";
          heapState.lastError = msg;
          throw new RangeError(msg);
        }
        if (next > mem.buffer.byteLength) {
          const pages = Math.ceil((next - mem.buffer.byteLength) / 65536);
          if (mem.grow(pages) < 0)
            throw new Error("[tapir] failed to grow WASM memory for fireEventStruct");
        }
        heapState.ptr = next;
        if (next > (heapState.peak | 0)) heapState.peak = next;
        new Uint8Array(mem.buffer, ptr, byteLen).set(bytes);
        this._fireEventStruct(idx | 0, sampleOffset | 0, BigInt(ptr), byteLen);
      }
      if (this._workletNode && this._workletReady) {
        const copy = bytes.slice();
        this._workletNode.port.postMessage(
          { type: "fireEventStruct", idx, sampleOffset: sampleOffset | 0, bytes: copy },
          [copy.buffer]
        );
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
      if (!this._isStablePtr) return null;
      const i32View = new Int32Array(this._memory.buffer);
      const isStable = i32View[this._isStablePtr >> 2];
      if (isStable !== 0) return null;

      const checkIdx = this._unstableCheckIdxPtr
        ? i32View[this._unstableCheckIdxPtr >> 2]
        : -1;

      let graphName = "<unknown>";
      if (checkIdx >= 0) {
        const nameSym = "tapir_instability_" + checkIdx + "_name";
        const nameExport = this._instance.exports[nameSym];
        if (nameExport) {
          const nameOffset = nameExport.value;
          const u8 = new Uint8Array(this._memory.buffer);
          let name = "";
          for (let i = nameOffset; u8[i] !== 0 && i < nameOffset + 256; i++)
            name += String.fromCharCode(u8[i]);
          graphName = name;
        }
      }

      const params = [];
      for (let pi = 0; pi < this._numParams; pi++)
        params.push(this.getParam(pi));

      return { checkIdx, graphName, params };
    }

    async bindSamplerFromUrl(idx, url) {
      const resp = await fetch(url);
      if (!resp.ok)
        throw new Error(`Failed to fetch sampler WAV ${url}: ${resp.status}`);
      const arrayBuffer = await resp.arrayBuffer();
      this.bindSamplerFromArrayBuffer(idx, arrayBuffer);
    }

    bindSamplerFromArrayBuffer(idx, arrayBuffer) {
      if (idx < 0 || idx >= this._numSamplers)
        throw new RangeError(
          `Sampler index ${idx} out of range (0–${this._numSamplers - 1})`
        );
      if (!this._bindSamplerByIndex)
        throw new Error("tapir_bind_audio_by_index not exported by this WASM module");

      const samples = decodeWavToFloat32(arrayBuffer);
      this.bindSamplerFromFloat32(idx, samples);
    }

    bindSamplerFromFloat32(idx, samples) {
      if (idx < 0 || idx >= this._numSamplers)
        throw new RangeError(
          `Sampler index ${idx} out of range (0–${this._numSamplers - 1})`
        );
      if (!this._bindSamplerByIndex)
        throw new Error("tapir_bind_audio_by_index not exported by this WASM module");

      this._samplerData.set(idx, samples);

      if (this._workletNode && this._workletReady) {
        const copy = samples.slice();
        this._workletNode.port.postMessage(
          { type: "bindSampler", idx, samples: copy },
          [copy.buffer]
        );
      }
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
        throw e;
      } finally {
        this._starting = false;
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

      const blob    = new Blob([_TAPIR_WORKLET_CODE], { type: "application/javascript" });
      const blobUrl = URL.createObjectURL(blob);
      try {
        await this._audioCtx.audioWorklet.addModule(blobUrl);
      } finally {
        URL.revokeObjectURL(blobUrl);
      }
      checkAborted();

      const workletNode = new AudioWorkletNode(this._audioCtx, "tapir-processor", {
        numberOfInputs:     0,
        numberOfOutputs:    1,
        outputChannelCount: [channels],
      });

      workletNode.connect(this._audioCtx.destination);
      this._workletNode = workletNode;

      const initialParams = [];
      for (let i = 0; i < this._numParams; i++)
        initialParams.push(this.getParam(i));
      const initialParamsI32 = [];
      for (let i = 0; i < this._numParamsI32; i++)
        initialParamsI32.push(this.getParamInt(i));

      await new Promise((resolve, reject) => {
        const timeout = setTimeout(
          () => reject(new Error("[tapir] AudioWorklet initialization timed out")),
          10000
        );

        this._startAbort = () => {
          clearTimeout(timeout);
          reject(new Error("[tapir] start() aborted by stop()"));
        };

        workletNode.port.onmessage = (ev) => {
          const msg = ev.data;
          switch (msg.type) {
            case "hello":
              workletNode.port.postMessage({
                type:            "init",
                wasmBytes:       this._wasmBytes,
                heapPtr:         this._heapState.ptr,
                arenaSize:       this._arenaSize || DEFAULT_ARENA_BYTES,
                channels,
                outputPtr:       this._outputPtr,
                paramsPtr:       this._paramsPtr,
                paramsI32Ptr:    this._paramsI32Ptr,
                initialParams,
                initialParamsI32,
                vizOffThread:    this._vizOffThread,
              });
              break;
            case "ready":
              clearTimeout(timeout);
              this._startAbort    = null;
              this._workletReady  = true;
              for (const [samplerIdx, samples] of this._samplerData) {
                const copy = samples.slice();
                workletNode.port.postMessage(
                  { type: "bindSampler", idx: samplerIdx, samples: copy },
                  [copy.buffer]
                );
              }
              resolve();
              break;
            case "error":
              if (this._workletReady) {
                console.error("[tapir] AudioWorklet error: " + msg.message);
                break;
              }
              clearTimeout(timeout);
              this._startAbort = null;
              reject(new Error("[tapir] AudioWorklet init failed: " + msg.message));
              break;
            case "instability":
              console.error(
                "[tapir] INSTABILITY DETECTED in graph: '" +
                msg.graphName + "' (check index " + msg.checkIdx + ")"
              );
              this.stop();
              break;
            case "vizData": {
              const u8 = new Uint8ClampedArray(msg.data);
              this._vizCache.set(msg.idx, new ImageData(u8, msg.width, msg.height));
              break;
            }
            case "vizState":
              this._renderVizFromSnapshot(msg.idx, msg.data);
              break;
            case "lineMeterData": {
              this._lineMeterValues = new Float32Array(msg.values);
              if (!this._lineMeterStart || this._lineMeterStart.length !== msg.lines.length + 1) {
                this._lineMeterStart = [0];
                for (const n of msg.lines) this._lineMeterStart.push(this._lineMeterStart[this._lineMeterStart.length - 1] + n);
              }
              break;
            }
            case "meterData": {
              if (msg.f32 && msg.f32.byteLength > 0 && this._metersPtr) {
                const f32 = new Float32Array(msg.f32);
                const view = new Float32Array(this._memory.buffer);
                for (let i = 0; i < f32.length; i++)
                  view[(this._metersPtr >> 2) + i] = f32[i];
              }
              if (msg.i32 && msg.i32.byteLength > 0 && this._metersI32Ptr) {
                const i32 = new Int32Array(msg.i32);
                const view = new Int32Array(this._memory.buffer);
                for (let i = 0; i < i32.length; i++)
                  view[(this._metersI32Ptr >> 2) + i] = i32[i];
              }
              break;
            }
          }
        };
      });

      this._running = true;
    }

    visualize(idx = 0) {
      if (!this._hasVisualizer) return null;
      if (idx < 0 || idx >= this._numVisualizers) return null;
      if (this._workletNode && this._workletReady)
        this._workletNode.port.postMessage({ type: "visualize", idx });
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

    static async create(wasmUrl, metaUrl, options) {
      if (!metaUrl) metaUrl = wasmUrl + ".tapirmeta";
      const opts      = options || {};
      const arenaSize = (typeof opts.arenaSize === "number" && opts.arenaSize > 0)
        ? opts.arenaSize
        : DEFAULT_ARENA_BYTES;

      const meta = await fetch(metaUrl).then((r) => {
        if (!r.ok) throw new Error(`Failed to fetch ${metaUrl}: ${r.status}`);
        return r.json();
      });

      const heapState = {
        ptr:        8 * 1024 * 1024,
        base:       0,
        end:        0,
        peak:       0,
        allocCount: 0,
        lastError:  null,
      };
      const memState = { memory: null };

      const importObj = makeTapIRImports(heapState, memState);

      const wasmBytes = await fetch(wasmUrl).then((r) => {
        if (!r.ok) throw new Error(`Failed to fetch ${wasmUrl}: ${r.status}`);
        return r.arrayBuffer();
      });
      const { instance, module: wasmModule } =
        await WebAssembly.instantiate(wasmBytes, importObj);

      if (instance.exports.__heap_base) {
        heapState.ptr = instance.exports.__heap_base.value;
      }
      if (instance.exports.memory) {
        memState.memory = instance.exports.memory;
      }

      heapState.base = heapState.ptr;
      heapState.peak = heapState.ptr;
      heapState.end  = heapState.base + arenaSize;
      if (memState.memory) {
        growMemoryTo(memState.memory, heapState.end);
      }

      const player = new Tapdeck(instance, meta, heapState, wasmModule);
      player._wasmBytes = wasmBytes;
      player._arenaSize = arenaSize;
      let floatIdx = 0, intIdx = 0;
      (meta.parameters || []).forEach((p) => {
        const type = p.type || "float";
        if (type === "float") {
          const idx = p.float_index !== undefined ? p.float_index : floatIdx;
          player.setParam(idx, p.default !== undefined ? p.default : 0);
          if (p.float_index === undefined) floatIdx++;
        } else {
          const idx = p.int_index !== undefined ? p.int_index : intIdx;
          player.setParamInt(idx, p.default !== undefined ? p.default : 0);
          if (p.int_index === undefined) intIdx++;
        }
      });

      return player;
    }
  }

  return Tapdeck;
});
