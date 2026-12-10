//! `video_eval <ref_prefix> <test_prefix> <frames>`: Temporal stability evaluation (M8 item 1,
//! REQ-QA-003) comparing a sequence `{test_prefix}_{i:04}.exr` against a high-sample reference
//! sequence `{ref_prefix}_{i:04}.exr` over `0..frames`.
//!
//! Metrics:
//! - `spatial_mae`: mean absolute luminance error vs reference divided by reference mean.
//! - `flicker_rms`: RMS of `((test[t] - test[t-1]) - (ref[t] - ref[t-1]))` over consecutive frame
//!   pairs (measures pure temporal flicker after removing true scene motion).
//! - `rel_flicker`: `flicker_rms / ref_mean`.
//! - `edge_flicker`: `flicker_rms` restricted to pixels with strong spatial gradient in the
//!   reference frame (Toon band edges and outlines).
//! - `flat_flicker`: `flicker_rms` over the remaining object pixels.

use std::path::Path;

use exr::prelude::*;

struct Frame {
    w: usize,
    h: usize,
    lum: Vec<f32>,
    id: Vec<u32>,
}

fn load(path: &str) -> Frame {
    let img = read()
        .no_deep_data()
        .largest_resolution_level()
        .all_channels()
        .first_valid_layer()
        .all_attributes()
        .from_file(Path::new(path))
        .unwrap_or_else(|e| {
            eprintln!("{path}: {e}");
            std::process::exit(2);
        });
    let size = img.layer_data.size;
    let list = &img.layer_data.channel_data.list;
    let get = |name: &str| {
        list.iter()
            .find(|c| c.name.to_string() == name)
            .unwrap_or_else(|| {
                eprintln!("{path}: no channel {name}");
                std::process::exit(2);
            })
    };
    let r: Vec<f32> = get("R").sample_data.values_as_f32().collect();
    let g: Vec<f32> = get("G").sample_data.values_as_f32().collect();
    let b: Vec<f32> = get("B").sample_data.values_as_f32().collect();
    let id = match &get("ObjectId").sample_data {
        FlatSamples::U32(v) => v.clone(),
        other => other.values_as_f32().map(|v| v as u32).collect(),
    };
    let lum = (0..r.len())
        .map(|i| 0.2126 * r[i] + 0.7152 * g[i] + 0.0722 * b[i])
        .collect();
    Frame {
        w: size.width(),
        h: size.height(),
        lum,
        id,
    }
}

fn grad(f: &Frame, x: usize, y: usize) -> f32 {
    let at = |x: usize, y: usize| f.lum[y * f.w + x];
    let gx = at(x + 1, y) - at(x - 1, y);
    let gy = at(x, y + 1) - at(x, y - 1);
    0.5 * (gx * gx + gy * gy).sqrt()
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    if args.len() != 3 {
        eprintln!("usage: video_eval <ref_prefix> <test_prefix> <frame_count>");
        std::process::exit(2);
    }
    let (ref_prefix, test_prefix) = (&args[0], &args[1]);
    let count: usize = args[2].parse().unwrap_or_else(|_| {
        eprintln!("invalid frame count `{}`", args[2]);
        std::process::exit(2);
    });
    if count < 2 {
        eprintln!("frame_count must be at least 2");
        std::process::exit(2);
    }

    let refs: Vec<Frame> = (0..count)
        .map(|i| load(&format!("{ref_prefix}_{i:04}.exr")))
        .collect();
    let tests: Vec<Frame> = (0..count)
        .map(|i| load(&format!("{test_prefix}_{i:04}.exr")))
        .collect();

    let (w, h) = (refs[0].w, refs[0].h);
    let mut spatial_ae = 0.0f64;
    let mut ref_sum = 0.0f64;
    let mut spatial_n = 0usize;

    for (r, t) in refs.iter().zip(&tests) {
        assert_eq!((r.w, r.h), (w, h));
        assert_eq!((t.w, t.h), (w, h));
        for i in 0..r.lum.len() {
            spatial_ae += (t.lum[i] - r.lum[i]).abs() as f64;
            ref_sum += r.lum[i] as f64;
            spatial_n += 1;
        }
    }
    let ref_mean = (ref_sum / spatial_n.max(1) as f64).max(1e-6);
    let spatial_mae = (spatial_ae / spatial_n.max(1) as f64) / ref_mean;

    let mut flick_sq = 0.0f64;
    let mut flick_n = 0usize;
    let mut edge_sq = 0.0f64;
    let mut edge_n = 0usize;
    let mut flat_sq = 0.0f64;
    let mut flat_n = 0usize;

    for t in 1..count {
        let (r0, r1) = (&refs[t - 1], &refs[t]);
        let (t0, t1) = (&tests[t - 1], &tests[t]);
        for y in 1..h - 1 {
            for x in 1..w - 1 {
                let i = y * w + x;
                let dr = (r1.lum[i] - r0.lum[i]) as f64;
                let dt = (t1.lum[i] - t0.lum[i]) as f64;
                let e2 = (dt - dr) * (dt - dr);
                flick_sq += e2;
                flick_n += 1;

                if r1.id[i] != 0 {
                    let g = grad(r1, x, y);
                    let denom = r1.lum[i].max(0.05);
                    if g / denom > 0.25 {
                        edge_sq += e2;
                        edge_n += 1;
                    } else {
                        flat_sq += e2;
                        flat_n += 1;
                    }
                }
            }
        }
    }

    let flicker_rms = (flick_sq / flick_n.max(1) as f64).sqrt();
    let rel_flicker = flicker_rms / ref_mean;
    let edge_flicker = (edge_sq / edge_n.max(1) as f64).sqrt();
    let flat_flicker = (flat_sq / flat_n.max(1) as f64).sqrt();

    println!(
        "{test_prefix}: spatial_mae={spatial_mae:.4} flicker_rms={flicker_rms:.5} rel_flicker={rel_flicker:.4} edge_flicker={edge_flicker:.5} ({edge_n} px) flat_flicker={flat_flicker:.5} ({flat_n} px)"
    );
}
