//! Offline: console instructions by name over dumped containers, a line each
//! `name count`: `opcount <container.bin>...` (local measuring tool).
use larp_shader::{Container, FourCC};
use std::collections::BTreeMap;
fn main() {
    let mut n: BTreeMap<String, u64> = BTreeMap::new();
    for path in std::env::args().skip(1) {
        let data = std::fs::read(&path).expect("read");
        let c = Container::parse(&data).expect("container");
        let dxil = c.part(FourCC::DXIL).expect("DXIL part");
        for p in larp_shader::native_programs(dxil.data).expect("programs") {
            if std::env::var_os("VGPRS").is_some() { println!("{path} wave64={} vgprs={}", p.wave64, p.vgprs); continue; }
            let Ok(list) = larp_shader::gfx10::decode(&p.code) else { continue };
            for i in list {
                *n.entry(i.name().unwrap_or("?").to_string()).or_default() += 1;
            }
        }
    }
    let mut v: Vec<_> = n.into_iter().collect();
    v.sort_by(|a, b| b.1.cmp(&a.1));
    for (k, c) in v { println!("{k} {c}"); }
}
