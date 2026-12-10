use std::{env, fs, path::PathBuf};

fn main() {
    let crate_dir = PathBuf::from(env::var("CARGO_MANIFEST_DIR").unwrap());
    let out_path = crate_dir.join("include").join("verion.h");

    println!("cargo:rerun-if-changed=cbindgen.toml");
    println!("cargo:rerun-if-changed=src");

    let config =
        cbindgen::Config::from_file(crate_dir.join("cbindgen.toml")).expect("read cbindgen.toml");
    let bindings = cbindgen::Builder::new()
        .with_crate(&crate_dir)
        .with_config(config)
        .generate()
        .expect("generate C bindings with cbindgen");

    let mut buf = Vec::new();
    bindings.write(&mut buf);
    let unchanged = fs::read(&out_path).is_ok_and(|existing| existing == buf);
    if !unchanged {
        if let Some(parent) = out_path.parent() {
            fs::create_dir_all(parent).expect("create include directory");
        }
        fs::write(&out_path, buf).expect("write include/verion.h");
    }
}
