use std::borrow::Cow;
use std::path::{Path, PathBuf};
use crate::Error;
use super::{LinuxClipboardKind, WaitConfig};

#[derive(Debug)]
pub(crate) struct Clipboard;

impl Clipboard {
    pub(crate) fn new() -> Result<Self, Error> {
        Ok(Self)
    }
    pub(crate) fn get_text(&self, _selection: LinuxClipboardKind) -> Result<String, Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    #[cfg(feature = "image-data")]
    pub(crate) fn get_image(&self, _selection: LinuxClipboardKind) -> Result<crate::ImageData<'static>, Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    pub(crate) fn get_html(&self, _selection: LinuxClipboardKind) -> Result<String, Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    pub(crate) fn get_file_list(&self, _selection: LinuxClipboardKind) -> Result<Vec<PathBuf>, Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    pub(crate) fn set_text(&self, _text: Cow<str>, _selection: LinuxClipboardKind, _wait: WaitConfig, _exclude: bool) -> Result<(), Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    pub(crate) fn set_html(&self, _html: Cow<str>, _alt: Option<Cow<str>>, _selection: LinuxClipboardKind, _wait: WaitConfig, _exclude: bool) -> Result<(), Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    #[cfg(feature = "image-data")]
    pub(crate) fn set_image(&self, _image: crate::ImageData<'_>, _selection: LinuxClipboardKind, _wait: WaitConfig, _exclude: bool) -> Result<(), Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    pub(crate) fn set_file_list(&self, _file_list: &[impl AsRef<Path>], _selection: LinuxClipboardKind, _wait: WaitConfig, _exclude: bool) -> Result<(), Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    pub(crate) fn clear(&self, _selection: LinuxClipboardKind) -> Result<(), Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
}
