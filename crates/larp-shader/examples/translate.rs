//! Offline translation of a dumped program container (`LARP_LEAVE_OUT_DUMP`):
//! `translate <container.bin> <out.dxil>`. The `LARP_*` switches of the
//! environment apply as in the game (`LARP_LOOP_SHAPE=1`, ...);
//! `LARP_HOST_WAVE=32` translates for a host whose widest wave is 32 lanes
//! (NVIDIA), as the game does after asking the device.
fn main() {
    let args: Vec<String> = std::env::args().collect();
    let [_, input, output] = &args[..] else {
        eprintln!("usage: translate <container.bin> <out.dxil>");
        std::process::exit(2);
    };
    if let Some(lanes) = std::env::var("LARP_HOST_WAVE").ok().and_then(|v| v.parse().ok()) {
        larp_shader::emit::set_host_max_wave(lanes);
    }
    let container = std::fs::read(input).expect("read container");
    match larp_shader::emit::translate(&container) {
        Ok(s) => std::fs::write(output, &s.dxil).expect("write dxil"),
        Err(e) => {
            eprintln!("translate: {e}");
            std::process::exit(1);
        }
    }
}
