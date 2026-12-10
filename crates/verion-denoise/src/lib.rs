//! Intel Open Image Denoise (OIDN) loaded at run time (ADR-0013, REQ-ACC-001).
//!
//! The library is found through `VERION_OIDN_LIB`, the platform's default search path, or the
//! Homebrew prefix. Without it, `Denoiser::load` fails and callers keep the noisy image.

use std::{
    ffi::{CStr, c_char, c_void},
    fmt,
};

use libloading::Library;

/// OIDN device / filter handles are opaque pointers.
type Handle = *mut c_void;

/// Where OIDN runs. A GPU device needs an OIDN package that ships its module (the release zips ship
/// CUDA and HIP; Blender's copy ships the module of its platform, Metal on macOS) and that GPU;
/// asking for one that is not there is an `Error::Oidn`.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Device {
    #[default]
    Cpu,
    Cuda,
    Hip,
    Metal,
}

impl Device {
    /// `OIDNDeviceType` of `oidn.h`.
    fn raw(self) -> i32 {
        match self {
            Device::Cpu => 1,
            Device::Cuda => 3,
            Device::Hip => 4,
            Device::Metal => 5,
        }
    }
}

const FORMAT_FLOAT3: i32 = 3;

#[derive(Debug)]
pub enum Error {
    /// The OIDN library was not found or lacks a symbol.
    Load(String),
    /// OIDN reported an error.
    Oidn(String),
    /// Image buffers do not match the size.
    Size,
}

impl fmt::Display for Error {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Error::Load(m) => write!(f, "OIDN not available: {m}"),
            Error::Oidn(m) => write!(f, "OIDN: {m}"),
            Error::Size => write!(f, "image buffers do not match the size"),
        }
    }
}

impl std::error::Error for Error {}

static HOST_LIBRARY: std::sync::Mutex<Option<String>> = std::sync::Mutex::new(None);

/// A copy of OIDN the host application ships (Blender bundles one with its GPU modules). It is tried
/// after `VERION_OIDN_LIB` and before the system's own copies.
pub fn set_host_library(path: &str) {
    *HOST_LIBRARY.lock().unwrap_or_else(|e| e.into_inner()) = Some(path.to_owned());
}

fn candidates() -> Vec<String> {
    let mut v: Vec<String> = std::env::var("VERION_OIDN_LIB").into_iter().collect();
    v.extend(
        HOST_LIBRARY
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .clone(),
    );
    if cfg!(target_os = "macos") {
        v.push("libOpenImageDenoise.2.dylib".into());
        v.push("/opt/homebrew/lib/libOpenImageDenoise.2.dylib".into());
        v.push("/usr/local/lib/libOpenImageDenoise.2.dylib".into());
    } else if cfg!(windows) {
        v.push("OpenImageDenoise.dll".into());
    } else {
        v.push("libOpenImageDenoise.so.2".into());
    }
    v
}

/// Auxiliary feature images that guide the filter. Both should be noise-free.
#[derive(Clone, Copy, Default)]
pub struct Aux<'a> {
    /// Surface albedo, 0 to 1.
    pub albedo: Option<&'a [[f32; 3]]>,
    /// Shading normal, -1 to 1 (any space).
    pub normal: Option<&'a [[f32; 3]]>,
}

/// Resolved OIDN 2.x function pointers; valid while `Denoiser::lib` stays loaded.
struct OidnApi {
    release_device: unsafe extern "C" fn(Handle),
    get_error: unsafe extern "C" fn(Handle, *mut *const c_char) -> i32,
    new_filter: unsafe extern "C" fn(Handle, *const c_char) -> Handle,
    set_shared_image: unsafe extern "C" fn(
        Handle,
        *const c_char,
        *mut c_void,
        i32,
        usize,
        usize,
        usize,
        usize,
        usize,
    ),
    set_buffer_image:
        unsafe extern "C" fn(Handle, *const c_char, Handle, i32, usize, usize, usize, usize, usize),
    set_bool: unsafe extern "C" fn(Handle, *const c_char, bool),
    commit_filter: unsafe extern "C" fn(Handle),
    exec_filter: unsafe extern "C" fn(Handle),
    release_filter: unsafe extern "C" fn(Handle),
    new_buffer: unsafe extern "C" fn(Handle, usize) -> Handle,
    write_buffer: unsafe extern "C" fn(Handle, usize, usize, *const c_void),
    read_buffer: unsafe extern "C" fn(Handle, usize, usize, *mut c_void),
    release_buffer: unsafe extern "C" fn(Handle),
}

impl OidnApi {
    /// # Safety
    /// `lib` must outlive the returned table and expose OIDN 2.x symbols.
    unsafe fn load(lib: &Library) -> Result<Self, Error> {
        unsafe fn sym<T: Copy>(lib: &Library, name: &[u8]) -> Result<T, Error> {
            // SAFETY: caller guarantees `T` matches the C signature of `name` and `lib` outlives it.
            let s = unsafe { lib.get::<T>(name) }.map_err(|e| Error::Load(e.to_string()))?;
            Ok(*s)
        }
        // SAFETY: signatures match `OpenImageDenoise/oidn.h` (2.x).
        unsafe {
            Ok(Self {
                release_device: sym(lib, b"oidnReleaseDevice\0")?,
                get_error: sym(lib, b"oidnGetDeviceError\0")?,
                new_filter: sym(lib, b"oidnNewFilter\0")?,
                set_shared_image: sym(lib, b"oidnSetSharedFilterImage\0")?,
                set_buffer_image: sym(lib, b"oidnSetFilterImage\0")?,
                set_bool: sym(lib, b"oidnSetFilterBool\0")?,
                commit_filter: sym(lib, b"oidnCommitFilter\0")?,
                exec_filter: sym(lib, b"oidnExecuteFilter\0")?,
                release_filter: sym(lib, b"oidnReleaseFilter\0")?,
                new_buffer: sym(lib, b"oidnNewBuffer\0")?,
                write_buffer: sym(lib, b"oidnWriteBuffer\0")?,
                read_buffer: sym(lib, b"oidnReadBuffer\0")?,
                release_buffer: sym(lib, b"oidnReleaseBuffer\0")?,
            })
        }
    }
}

/// An OIDN device. Reuse it across images: creating one loads the network weights.
pub struct Denoiser {
    device: Handle,
    kind: Device,
    api: OidnApi,
    // Dropped last so `api` symbols and `device` remain valid until `Drop` finishes.
    _lib: Library,
}

// SAFETY: OIDN devices are thread-safe for use from one thread at a time; `&mut self` on
// `denoise` serialises calls.
unsafe impl Send for Denoiser {}

impl Denoiser {
    /// A CPU device.
    pub fn load() -> Result<Self, Error> {
        Self::load_on(Device::Cpu)
    }

    pub fn load_on(device: Device) -> Result<Self, Error> {
        let mut last = String::new();
        for name in candidates() {
            // SAFETY: loading OIDN runs only its own initialisers.
            match unsafe { Library::new(&name) } {
                Ok(lib) => return Self::with_library(lib, device),
                Err(e) => last = format!("{name}: {e}"),
            }
        }
        Err(Error::Load(last))
    }

    fn with_library(lib: Library, device_kind: Device) -> Result<Self, Error> {
        // SAFETY: signatures match `OpenImageDenoise/oidn.h` (2.x), and `_lib` is stored in `Self`.
        let (api, device) = unsafe {
            let api = OidnApi::load(&lib)?;
            let new: libloading::Symbol<unsafe extern "C" fn(i32) -> Handle> = lib
                .get(b"oidnNewDevice\0")
                .map_err(|e| Error::Load(e.to_string()))?;
            let commit: libloading::Symbol<unsafe extern "C" fn(Handle)> = lib
                .get(b"oidnCommitDevice\0")
                .map_err(|e| Error::Load(e.to_string()))?;
            let d = new(device_kind.raw());
            if d.is_null() {
                return Err(Error::Oidn(format!(
                    "could not create a {device_kind:?} device"
                )));
            }
            commit(d);
            (api, d)
        };
        let me = Self {
            device,
            kind: device_kind,
            api,
            _lib: lib,
        };
        me.check()?;
        Ok(me)
    }

    fn check(&self) -> Result<(), Error> {
        // SAFETY: `device` is live; OIDN owns the message string until the next call.
        unsafe {
            let mut msg: *const c_char = std::ptr::null();
            let code = (self.api.get_error)(self.device, &mut msg);
            if code == 0 {
                return Ok(());
            }
            let text = if msg.is_null() {
                format!("error code {code}")
            } else {
                CStr::from_ptr(msg).to_string_lossy().into_owned()
            };
            Err(Error::Oidn(text))
        }
    }

    /// Denoises HDR radiance in place with the `RT` filter. Buffers are row-major, `width * height` long.
    pub fn denoise(
        &mut self,
        color: &mut [[f32; 3]],
        aux: Aux,
        width: usize,
        height: usize,
    ) -> Result<(), Error> {
        self.denoise_many(&mut [color], aux, width, height)
    }

    /// Denoises multiple HDR radiance planes sharing `aux` and dimensions, reusing one RT filter
    /// and (on GPU devices) the uploaded auxiliary buffers across all planes.
    pub fn denoise_many(
        &mut self,
        planes: &mut [&mut [[f32; 3]]],
        aux: Aux,
        width: usize,
        height: usize,
    ) -> Result<(), Error> {
        if planes.is_empty() {
            return Ok(());
        }
        let n = width * height;
        if n == 0
            || planes.iter().any(|p| p.len() != n)
            || aux.albedo.is_some_and(|a| a.len() != n)
            || aux.normal.is_some_and(|a| a.len() != n)
        {
            return Err(Error::Size);
        }
        // OIDN needs a normal only alongside an albedo.
        let normal = aux.albedo.and(aux.normal);
        let api = &self.api;
        // SAFETY: every image pointer covers `n` packed float3 values and outlives the filter;
        // OIDN writes only to "output", which aliases each `color` (in-place filtering is supported).
        unsafe {
            let filter = (api.new_filter)(self.device, c"RT".as_ptr());
            if filter.is_null() {
                self.check()?;
                return Err(Error::Oidn("could not create the RT filter".into()));
            }
            let bytes = n * size_of::<[f32; 3]>();
            let mut buffers: Vec<Handle> = Vec::new();
            let mut upload_buf = |name: &CStr, ptr: *const [f32; 3]| {
                if self.kind == Device::Cpu {
                    (api.set_shared_image)(
                        filter,
                        name.as_ptr(),
                        ptr.cast_mut().cast(),
                        FORMAT_FLOAT3,
                        width,
                        height,
                        0,
                        0,
                        0,
                    );
                    return;
                }
                let buffer = (api.new_buffer)(self.device, bytes);
                if !buffer.is_null() {
                    (api.write_buffer)(buffer, 0, bytes, ptr.cast());
                    buffers.push(buffer);
                    (api.set_buffer_image)(
                        filter,
                        name.as_ptr(),
                        buffer,
                        FORMAT_FLOAT3,
                        width,
                        height,
                        0,
                        0,
                        0,
                    );
                }
            };
            if let Some(a) = aux.albedo {
                upload_buf(c"albedo", a.as_ptr());
            }
            if let Some(a) = normal {
                upload_buf(c"normal", a.as_ptr());
            }
            (api.set_bool)(filter, c"hdr".as_ptr(), true);
            // Our albedo and normal come from one noise-free primary ray per pixel.
            (api.set_bool)(filter, c"cleanAux".as_ptr(), aux.albedo.is_some());

            let gpu_io = if self.kind != Device::Cpu {
                let buf = (api.new_buffer)(self.device, bytes);
                if !buf.is_null() {
                    buffers.push(buf);
                    (api.set_buffer_image)(
                        filter,
                        c"color".as_ptr(),
                        buf,
                        FORMAT_FLOAT3,
                        width,
                        height,
                        0,
                        0,
                        0,
                    );
                    (api.set_buffer_image)(
                        filter,
                        c"output".as_ptr(),
                        buf,
                        FORMAT_FLOAT3,
                        width,
                        height,
                        0,
                        0,
                        0,
                    );
                    (api.commit_filter)(filter);
                }
                buf
            } else {
                std::ptr::null_mut()
            };

            let mut result = self.check();
            if result.is_ok() {
                for color in planes {
                    if self.kind == Device::Cpu {
                        let ptr = color.as_mut_ptr().cast();
                        (api.set_shared_image)(
                            filter,
                            c"color".as_ptr(),
                            ptr,
                            FORMAT_FLOAT3,
                            width,
                            height,
                            0,
                            0,
                            0,
                        );
                        (api.set_shared_image)(
                            filter,
                            c"output".as_ptr(),
                            ptr,
                            FORMAT_FLOAT3,
                            width,
                            height,
                            0,
                            0,
                            0,
                        );
                        (api.commit_filter)(filter);
                        result = self.check();
                        if result.is_err() {
                            break;
                        }
                        (api.exec_filter)(filter);
                    } else if !gpu_io.is_null() {
                        (api.write_buffer)(gpu_io, 0, bytes, color.as_ptr().cast());
                        (api.exec_filter)(filter);
                        (api.read_buffer)(gpu_io, 0, bytes, color.as_mut_ptr().cast());
                    }
                    result = self.check();
                    if result.is_err() {
                        break;
                    }
                }
            }
            (api.release_filter)(filter);
            for buffer in buffers {
                (api.release_buffer)(buffer);
            }
            result.and_then(|_| self.check())
        }
    }
}

impl Drop for Denoiser {
    fn drop(&mut self) {
        // SAFETY: the device is released once, before `_lib` is unloaded.
        unsafe {
            (self.api.release_device)(self.device);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rejects_mismatched_sizes_before_calling_oidn() {
        // Runs only where OIDN is installed; CI has none.
        let Ok(mut d) = Denoiser::load() else { return };
        let mut c = vec![[0.0; 3]; 4];
        assert!(matches!(
            d.denoise(&mut c, Aux::default(), 3, 1),
            Err(Error::Size)
        ));
    }

    #[test]
    fn flattens_noise_on_a_flat_image() {
        let Ok(mut d) = Denoiser::load() else { return };
        let (w, h) = (64, 64);
        let mut state = 1u32;
        let mut c: Vec<[f32; 3]> = (0..w * h)
            .map(|_| {
                state = state.wrapping_mul(1664525).wrapping_add(1013904223);
                let v = (state >> 8) as f32 / 16777216.0;
                [v; 3]
            })
            .collect();
        let albedo = vec![[0.5f32; 3]; w * h];
        let normal = vec![[0.0f32, 0.0, 1.0]; w * h];
        let var = |c: &[[f32; 3]]| {
            let m = c.iter().map(|p| p[0]).sum::<f32>() / c.len() as f32;
            c.iter().map(|p| (p[0] - m).powi(2)).sum::<f32>() / c.len() as f32
        };
        let before = var(&c);
        d.denoise(
            &mut c,
            Aux {
                albedo: Some(&albedo),
                normal: Some(&normal),
            },
            w,
            h,
        )
        .unwrap();
        assert!(var(&c) < before * 0.1, "{} -> {}", before, var(&c));
    }

    #[test]
    fn denoise_many_matches_single_plane_denoising() {
        let Ok(mut d) = Denoiser::load() else { return };
        let (w, h) = (32, 32);
        let mut p1 = vec![[0.25f32, 0.5, 0.75]; w * h];
        p1[0] = [1.0, 0.0, 0.0];
        let mut p2 = p1.clone();
        let mut ref_p = p1.clone();
        let albedo = vec![[0.5f32; 3]; w * h];
        let normal = vec![[0.0f32, 0.0, 1.0]; w * h];
        let aux = Aux {
            albedo: Some(&albedo),
            normal: Some(&normal),
        };
        d.denoise(&mut ref_p, aux, w, h).unwrap();
        d.denoise_many(&mut [&mut p1, &mut p2], aux, w, h).unwrap();
        assert_eq!(p1, ref_p);
        assert_eq!(p2, ref_p);
    }
}
