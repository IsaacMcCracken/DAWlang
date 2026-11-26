package audio_lang

import "core:math"
Chunk_Header :: struct {

}

Scale :: struct {
    steps: []u8,   // semitone offsets from root, ascending
    root: u8,
}

MAJOR      :: []u8{0, 2, 4, 5, 7, 9, 11}
MINOR      :: []u8{0, 2, 3, 5, 7, 8, 10}
PENTATONIC :: []u8{0, 2, 4, 7, 9}
DORIAN     :: []u8{0, 2, 3, 5, 7, 9, 10}



Note :: struct {
    start, len: u32, key, vel: u8
}


Note_Track :: struct {
    notes: []Note // ordered by start
}


Note_Track_Playback :: struct {
    track: Note_Track,
    idx: int,
}


degree_to_key :: proc(sc: Scale, degree: i32) -> u8 {
    n := i32(len(sc.steps))
    if n == 0 { return sc.root }

    octave := math.floor_div(degree, n)
    idx    := math.floor_mod(degree, n)

    key := i32(sc.root) + octave*12 + i32(sc.steps[idx])
    return u8(clamp(key, 0, 127))
}

semitone_to_freq :: proc(semis: f64, a4: f64 = 440) -> f64 {
    return a4 * math.pow(2, (semis - 69) / 12)
}

key_to_freq :: proc(key: u8) -> f64 {
    return semitone_to_freq(f64(key))
}