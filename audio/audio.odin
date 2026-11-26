package audio_lang

import "core:rexcode/isa/x86/tablegen/generated"
import "core:strconv/decimal"
import ma "vendor:miniaudio"
import "base:runtime"
import "core:math"
import "core:os"

SAMPLE_RATE :: 48_000

Audio_State :: struct {
    odin_context: runtime.Context,
    phase, time, amp, inc: f64,
    playhead, lastnote: u64,
    idx: int

}

Global_State :: struct {
    audio_device: ma.device,
}

_AUDIO_STATE_: Audio_State
_GLOBAL_STATE_: Global_State


seq := []i32{0, 2, 4, 1, 3, 5, 2, 4, 6, 3, 5, 7}

audio_engine_playback :: proc(d: ^ma.device, s: ^Audio_State, out: []f32, frame_count: u32) {
    channel_count := d.playback.channels
    
    
    for i in 0..<frame_count {
        
        if s.playhead == 0 || s.playhead - s.lastnote >= SAMPLE_RATE / 2 {
            if s.playhead != 0 { s.idx = (s.idx + 1) % len(seq) }
            s.lastnote = s.playhead
            s.phase = 0
            s.amp = 0.3
            s.inc = math.TAU * key_to_freq(degree_to_key({MAJOR, 60}, seq[s.idx])) / SAMPLE_RATE
        }
        freq := key_to_freq(degree_to_key({MAJOR, 60}, seq[s.idx]))
        increment := 2.0 * math.PI * freq / SAMPLE_RATE
        sample := f32(s.amp * math.sin(s.phase))

        for j in 0..<channel_count {
            out[channel_count*i + j] = sample
        }

        s.phase += f64(increment)
        s.amp *= 0.9999
        if s.amp < 1e-6 { s.amp = 0 }
        s.phase = s.phase if s.phase < math.TAU else s.phase - math.TAU
        s.playhead += 1
    }
    
}


audio_engine_playback_proc :: proc "c" (d: ^ma.device, output_raw, input_raw: rawptr, frame_count: u32) {
    s := (^Audio_State)(d.pUserData)
    out := ([^]f32)(output_raw)
    context = s.odin_context
    audio_engine_playback(d, s, out[:frame_count * d.playback.channels], frame_count)
}

audio_engine_init :: proc() -> (ok: bool) {
    config := ma.device_config_init(.playback)
    config.playback = {format = .f32, channels = 2} // use floats and stereo
    config.pUserData = &_AUDIO_STATE_
    config.sampleRate = SAMPLE_RATE
    config.dataCallback = audio_engine_playback_proc

    _AUDIO_STATE_.odin_context = context

    if ma.device_init(nil, &config, &_GLOBAL_STATE_.audio_device) != .SUCCESS {
        return false
    }



    return true
}

audio_engine_deinit :: proc() {
    ma.device_uninit(&_GLOBAL_STATE_.audio_device)
}


main :: proc() {
    if !audio_engine_init() do return
    defer audio_engine_deinit()

    ma.device_start(&_GLOBAL_STATE_.audio_device)


    buf: [4]byte
    _, _ = os.read(os.stdin, buf[:])

    ma.device_stop(&_GLOBAL_STATE_.audio_device)

}